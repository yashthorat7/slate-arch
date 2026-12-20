import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: kbPopup
    property bool open: false

    // Exact visual parity with LauncherPopup.qml & ClipboardPopup.qml
    readonly property int cardWidth: 620
    readonly property int cardHeight: 332
    readonly property int headerHeight: 44
    readonly property int listPadH: 14
    readonly property int listPadV: 8
    readonly property int rowHeight: 34

    property real progress: open ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: kbPopup.open ? Theme.animModalOpen : Theme.animModalClose
            easing.type: Easing.BezierSpline
            easing.bezierCurve: kbPopup.open ? Theme.curveEnter : Theme.curveExit
        }
    }

    property string query: ""
    property int selectedIndex: 0
    property real targetScrollY: 0
    property var rawBinds: []
    property var currentEntries: []
    property string jsonBuffer: ""

    // Live inline rebinding state
    property bool recording: false
    property int recordingIndex: -1
    property string statusMsg: ""
    property bool statusIsError: false

    visible: open || progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: cardWidth
    implicitHeight: cardHeight
    color: "transparent"

    WlrLayershell.namespace: "quickshell:keybinds"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        active: kbPopup.open
        windows: [ kbPopup ]
        onCleared: {
            kbPopup.recording = false;
            kbPopup.recordingIndex = -1;
            kbPopup.open = false;
        }
    }

    onOpenChanged: {
        if (open) {
            query = "";
            recording = false;
            recordingIndex = -1;
            statusMsg = "";
            selectedIndex = 0;
            targetScrollY = 0;
            listView.contentY = 0;
            reloadBinds();
            focusTimer.restart();
        } else {
            recording = false;
            recordingIndex = -1;
            searchInput.focus = false;
            recorder.focus = false;
        }
    }

    Timer {
        id: focusTimer
        interval: 20
        repeat: false
        onTriggered: {
            if (kbPopup.open) {
                if (kbPopup.recording) recorder.forceActiveFocus();
                else searchInput.forceActiveFocus();
            }
        }
    }

    Timer {
        id: statusTimer
        interval: 2200
        repeat: false
        onTriggered: kbPopup.statusMsg = ""
    }

    ListModel { id: filteredModel }

    Process {
        id: bindsProc
        command: ["hyprctl", "-j", "binds"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: chunk => { kbPopup.jsonBuffer += chunk; }
        }
        onExited: {
            try {
                let parsed = JSON.parse(kbPopup.jsonBuffer || "[]");
                let cleaned = [];
                let seen = {};
                for (let i = 0; i < parsed.length; i++) {
                    let b = parsed[i];
                    if (!b || b.mouse) continue;
                    let key = String(b.key || "");
                    if (!key) continue;
                    let submap = String(b.submap || "");
                    let modmask = Number(b.modmask || 0);
                    let desc = String(b.description || "").trim();
                    if (!desc) {
                        desc = String(b.dispatcher || "").replace(/^HL\.Dispatcher\((.+)\)$/, "$1");
                        let arg = String(b.arg || "").trim();
                        if (arg && !/^\d+$/.test(arg)) desc += " " + arg;
                    }
                    let dedup = submap + "|" + modmask + "|" + key + "|" + desc;
                    if (seen[dedup]) continue;
                    seen[dedup] = true;
                    cleaned.push({
                        submap: submap,
                        modmask: modmask,
                        key: key,
                        desc: desc,
                        keys: kbPopup.buildKeyList(modmask, key),
                        searchText: (submap ? submap + " " : "") + desc + " " + kbPopup.buildKeyList(modmask, key).join(" ")
                    });
                }
                kbPopup.rawBinds = cleaned;
            } catch (e) {
                kbPopup.rawBinds = [];
            }
            kbPopup.jsonBuffer = "";
            kbPopup.rebuildModel();
        }
    }

    Process {
        id: rebindProc
        property string outBuf: ""
        stdout: SplitParser {
            splitMarker: ""
            onRead: chunk => { rebindProc.outBuf += chunk; }
        }
        onExited: {
            try {
                let res = JSON.parse((rebindProc.outBuf || "{}").trim());
                kbPopup.statusMsg = res.message || (res.ok ? "Updated" : "Failed");
                kbPopup.statusIsError = !res.ok;
            } catch (e) {
                kbPopup.statusMsg = "Could not update";
                kbPopup.statusIsError = true;
            }
            rebindProc.outBuf = "";
            statusTimer.restart();
            kbPopup.recording = false;
            kbPopup.recordingIndex = -1;
            kbPopup.reloadBinds();
            focusTimer.restart();
        }
    }

    function reloadBinds() {
        jsonBuffer = "";
        bindsProc.running = false;
        bindsProc.running = true;
    }

    function prettyKey(k) {
        let map = {
            "Return": "Enter",
            "BackSpace": "Bksp",
            "Escape": "Esc",
            "Space": "Space",
            "slash": "/",
            "minus": "−",
            "equal": "=",
            "Left": "←",
            "Right": "→",
            "Up": "↑",
            "Down": "↓",
            "mouse_down": "Scroll ↓",
            "mouse_up": "Scroll ↑",
            "XF86AudioRaiseVolume": "Vol +",
            "XF86AudioLowerVolume": "Vol −",
            "XF86AudioMute": "Mute",
            "XF86Calculator": "Calc",
            "Print": "PrtSc"
        };
        if (map[k]) return map[k];
        return k;
    }

    function buildKeyList(modmask, key) {
        let arr = [];
        if (modmask & 64) arr.push("Super");
        if (modmask & 1)  arr.push("Shift");
        if (modmask & 4)  arr.push("Ctrl");
        if (modmask & 8)  arr.push("Alt");
        arr.push(prettyKey(key));
        return arr;
    }

    function qtKeyToHypr(keyCode) {
        let special = {
            [Qt.Key_Return]: "Return",
            [Qt.Key_Enter]: "Return",
            [Qt.Key_Backspace]: "BackSpace",
            [Qt.Key_Tab]: "Tab",
            [Qt.Key_Space]: "Space",
            [Qt.Key_Slash]: "slash",
            [Qt.Key_Minus]: "minus",
            [Qt.Key_Equal]: "equal",
            [Qt.Key_Left]: "Left",
            [Qt.Key_Right]: "Right",
            [Qt.Key_Up]: "Up",
            [Qt.Key_Down]: "Down",
            [Qt.Key_Print]: "Print",
            [Qt.Key_Delete]: "Delete",
            [Qt.Key_Home]: "Home",
            [Qt.Key_End]: "End",
            [Qt.Key_PageUp]: "Page_Up",
            [Qt.Key_PageDown]: "Page_Down",
            [Qt.Key_Comma]: "comma",
            [Qt.Key_Period]: "period",
            [Qt.Key_Semicolon]: "semicolon",
            [Qt.Key_BracketLeft]: "bracketleft",
            [Qt.Key_BracketRight]: "bracketright",
            [Qt.Key_Backslash]: "backslash",
            [Qt.Key_QuoteLeft]: "grave",
            [Qt.Key_Apostrophe]: "apostrophe"
        };
        if (special[keyCode]) return special[keyCode];
        if (keyCode >= Qt.Key_A && keyCode <= Qt.Key_Z) {
            return String.fromCharCode(keyCode);
        }
        if (keyCode >= Qt.Key_0 && keyCode <= Qt.Key_9) {
            return String.fromCharCode(keyCode);
        }
        if (keyCode >= Qt.Key_F1 && keyCode <= Qt.Key_F12) {
            return "F" + (keyCode - Qt.Key_F1 + 1);
        }
        return "";
    }

    function startRebind(idx) {
        if (idx < 0 || idx >= currentEntries.length) return;
        let item = currentEntries[idx];
        if (!item) return;
        if (item.submap !== "") {
            statusMsg = "Submap bind — edit binds.lua";
            statusIsError = true;
            statusTimer.restart();
            return;
        }
        recording = true;
        recordingIndex = idx;
        statusMsg = "";
        recorder.forceActiveFocus();
    }

    function cancelRebind() {
        recording = false;
        recordingIndex = -1;
        searchInput.forceActiveFocus();
    }

    function applyRebind(newMod, newKey) {
        if (recordingIndex < 0 || recordingIndex >= currentEntries.length) {
            cancelRebind();
            return;
        }
        let item = currentEntries[recordingIndex];
        rebindProc.outBuf = "";
        rebindProc.command = [
            "python3",
            Quickshell.env("HOME") + "/.local/bin/rebind-key.py",
            "--desc", String(item.desc),
            "--old-mod", String(item.modmask),
            "--old-key", String(item.key),
            "--new-mod", String(newMod),
            "--new-key", String(newKey)
        ];
        rebindProc.running = false;
        rebindProc.running = true;
    }

    function escapeHtml(s) {
        return String(s || "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;");
    }

    function matchScore(text, qLower) {
        let tLower = String(text || "").toLowerCase();
        if (!qLower) return { score: 0, indices: [] };
        if (tLower === qLower) {
            let idx = [];
            for (let i = 0; i < qLower.length; i++) idx.push(i);
            return { score: 1000, indices: idx };
        }
        if (tLower.startsWith(qLower)) {
            let idx = [];
            for (let i = 0; i < qLower.length; i++) idx.push(i);
            return { score: 800 - Math.min(80, tLower.length), indices: idx };
        }
        let subPos = tLower.indexOf(qLower);
        if (subPos !== -1) {
            let isBoundary = subPos === 0 || /[\s\-_./+]/.test(tLower[subPos - 1]);
            let idx = [];
            for (let i = 0; i < qLower.length; i++) idx.push(subPos + i);
            return { score: (isBoundary ? 620 : 480) - Math.min(200, subPos), indices: idx };
        }
        let fIdx = [];
        let qi = 0, consec = 0, bestConsec = 0, prev = -2;
        for (let ni = 0; ni < tLower.length && qi < qLower.length; ni++) {
            if (tLower[ni] === qLower[qi]) {
                fIdx.push(ni);
                consec = (ni === prev + 1) ? consec + 1 : 1;
                if (consec > bestConsec) bestConsec = consec;
                prev = ni;
                qi++;
            }
        }
        if (qi === qLower.length) {
            return { score: 250 + bestConsec * 25 - Math.min(200, fIdx[fIdx.length - 1] - fIdx[0]), indices: fIdx };
        }
        return null;
    }

    function formatHighlighted(text, indices, isSelected) {
        if (!indices || indices.length === 0) return escapeHtml(text);
        let color = isSelected ? String(Theme.accent) : String(Theme.accentCyan);
        let mark = {};
        for (let i = 0; i < indices.length; i++) mark[indices[i]] = true;
        let out = "";
        for (let i = 0; i < text.length; i++) {
            let ch = escapeHtml(text[i]);
            if (mark[i]) out += "<font color=\"" + color + "\">" + ch + "</font>";
            else out += ch;
        }
        return out;
    }

    function rebuildModel() {
        let qLower = query.trim().toLowerCase();
        let results = [];
        for (let i = 0; i < rawBinds.length; i++) {
            let b = rawBinds[i];
            let m = matchScore(b.desc, qLower);
            if (!m && qLower.length > 0) {
                let bm = matchScore(b.searchText, qLower);
                if (bm) m = { score: Math.min(180, bm.score), indices: [] };
            }
            if (!m) continue;
            results.push({
                submap: b.submap,
                modmask: b.modmask,
                key: b.key,
                desc: b.desc,
                keys: b.keys,
                score: m.score,
                indices: m.indices,
                order: i
            });
        }

        if (qLower.length > 0) {
            results.sort(function(a, b) {
                if (b.score !== a.score) return b.score - a.score;
                return a.order - b.order;
            });
        }

        currentEntries = results;
        filteredModel.clear();
        for (let i = 0; i < results.length; i++) {
            let r = results[i];
            filteredModel.append({
                submap: r.submap,
                desc: r.desc,
                keysJson: JSON.stringify(r.keys),
                htmlNormal: formatHighlighted(r.desc, r.indices, false),
                htmlSelected: formatHighlighted(r.desc, r.indices, true)
            });
        }

        if (filteredModel.count === 0) selectedIndex = -1;
        else if (selectedIndex < 0 || selectedIndex >= filteredModel.count) selectedIndex = 0;
        scrollToTarget(0, true);
    }

    function maxScrollY() {
        return Math.max(0, listView.contentHeight - listView.height);
    }

    function scrollToTarget(y, instant) {
        let clamped = Math.max(0, Math.min(maxScrollY(), y));
        targetScrollY = clamped;
        if (instant) {
            scrollAnim.stop();
            listView.contentY = clamped;
        } else {
            scrollAnim.stop();
            scrollAnim.from = listView.contentY;
            scrollAnim.to = clamped;
            scrollAnim.start();
        }
    }

    function ensureVisible(index) {
        if (index < 0 || filteredModel.count === 0) return;
        let itemTop = index * rowHeight;
        let itemBottom = itemTop + rowHeight;
        let viewTop = targetScrollY;
        let viewBottom = viewTop + listView.height;
        if (itemTop < viewTop) scrollToTarget(itemTop, false);
        else if (itemBottom > viewBottom) scrollToTarget(itemBottom - listView.height, false);
    }

    function moveSelection(delta) {
        let n = filteredModel.count;
        if (n === 0) return;
        let next = selectedIndex + delta;
        if (next < 0) next = 0;
        if (next >= n) next = n - 1;
        selectedIndex = next;
        ensureVisible(next);
    }

    onQueryChanged: {
        if (open) rebuildModel();
    }

    NumberAnimation {
        id: scrollAnim
        target: listView
        property: "contentY"
        duration: Theme.animBase
        easing.type: Easing.OutCubic
    }

    // Reusable tactile physical keycap (outline only: 1px top/left/right, 2px bottom lip)
    component Keycap: Rectangle {
        id: cap
        property string label: ""
        property bool active: false
        property bool accentCap: false

        implicitHeight: 22
        implicitWidth: Math.max(22, capLbl.implicitWidth + 12)
        radius: Theme.radiusInput
        color: cap.accentCap ? Theme.accent : (cap.active ? Theme.fgMuted : Theme.borderSubtle)

        // Hollow interior cutout — leaves 1px top/left/right and 2px bottom border!
        Rectangle {
            anchors {
                fill: parent
                topMargin: 1
                leftMargin: 1
                rightMargin: 1
                bottomMargin: 2
            }
            radius: Theme.radiusSm
            color: Theme.bgBase
        }

        Text {
            id: capLbl
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -0.5
            text: cap.label
            font.family: Theme.monoFont
            font.pixelSize: Theme.textBadge
            font.weight: Font.Medium
            color: cap.accentCap ? Theme.accent : (cap.active ? Theme.fgPrimary : Theme.fgMuted)
        }
    }

    // Invisible shortcut capture receiver during live rebind mode
    Item {
        id: recorder
        focus: false
        Keys.onPressed: event => {
            if (!kbPopup.recording) return;
            if (event.key === Qt.Key_Escape) {
                kbPopup.cancelRebind();
                event.accepted = true;
                return;
            }
            // Ignore bare modifier presses until a non-modifier key arrives
            let k = event.key;
            if (k === Qt.Key_Super_L || k === Qt.Key_Super_R || k === Qt.Key_Meta ||
                k === Qt.Key_Shift || k === Qt.Key_Control || k === Qt.Key_Alt ||
                k === Qt.Key_AltGr || k === Qt.Key_CapsLock) {
                event.accepted = true;
                return;
            }
            let hyprKey = kbPopup.qtKeyToHypr(k);
            if (!hyprKey) {
                event.accepted = true;
                return;
            }
            let mod = 0;
            if (event.modifiers & Qt.MetaModifier)    mod |= 64;
            if (event.modifiers & Qt.ShiftModifier)   mod |= 1;
            if (event.modifiers & Qt.ControlModifier) mod |= 4;
            if (event.modifiers & Qt.AltModifier)     mod |= 8;
            kbPopup.applyRebind(mod, hyprKey);
            event.accepted = true;
        }
    }

    // Outer animated card — exact visual twin of LauncherPopup.qml & ClipboardPopup.qml
    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusPopup
        color: Theme.bgBase
        border.width: Theme.borderWidth
        border.color: Theme.accent
        opacity: kbPopup.progress
        scale: 0.965 + 0.035 * kbPopup.progress
        transformOrigin: Item.Center
        clip: true

        // Top minimal search bar
        Item {
            id: header
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            height: kbPopup.headerHeight

            TextInput {
                id: searchInput
                anchors {
                    verticalCenter: parent.verticalCenter
                    left: parent.left
                    right: rightMeta.left
                    leftMargin: 20
                    rightMargin: 12
                }
                font.family: Theme.uiFont
                font.pixelSize: Theme.textXl
                font.weight: Font.Medium
                color: Theme.fgPrimary
                selectionColor: Theme.accent
                selectedTextColor: Theme.bgBase
                clip: true
                enabled: !kbPopup.recording
                text: kbPopup.query
                onTextChanged: kbPopup.query = text

                cursorDelegate: Rectangle {
                    width: 1.5
                    color: Theme.accent
                    visible: searchInput.activeFocus && !kbPopup.recording
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: searchInput.activeFocus && kbPopup.open && !kbPopup.recording
                        NumberAnimation { to: 1.0; duration: 0 }
                        PauseAnimation { duration: 520 }
                        NumberAnimation { to: 0.0; duration: Theme.animQuick }
                        PauseAnimation { duration: 400 }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    visible: searchInput.text.length === 0
                    text: kbPopup.recording ? "Press new shortcut..." : "Search keybinds..."
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXl
                    font.weight: Font.Normal
                    color: kbPopup.recording ? Theme.accent : Theme.fgDim
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        kbPopup.open = false;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        kbPopup.startRebind(kbPopup.selectedIndex);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                        kbPopup.moveSelection(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                        kbPopup.moveSelection(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown) {
                        kbPopup.moveSelection(8);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageUp) {
                        kbPopup.moveSelection(-8);
                        event.accepted = true;
                    }
                }
            }

            // Right meta: status feedback / count / reset 'x'
            Row {
                id: rightMeta
                anchors {
                    verticalCenter: parent.verticalCenter
                    right: parent.right
                    rightMargin: 14
                }
                spacing: 10

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: kbPopup.recording
                    text: "Esc to cancel"
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXs
                    font.weight: Font.Medium
                    color: Theme.fgDim
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !kbPopup.recording && kbPopup.statusMsg !== ""
                    text: kbPopup.statusMsg
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXs
                    font.weight: Font.Medium
                    color: kbPopup.statusIsError ? Theme.statusErr : Theme.accent
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !kbPopup.recording && kbPopup.statusMsg === "" && filteredModel.count > 0
                    text: filteredModel.count.toString()
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXs
                    font.weight: Font.Medium
                    color: Theme.fgDim
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    visible: !kbPopup.recording && kbPopup.query.length > 0
                    opacity: resetMa.containsMouse ? 1.0 : 0.65

                    SvgIcon {
                        anchors.centerIn: parent
                        name: "x"
                        size: 13
                        color: resetMa.containsMouse ? Theme.fgPrimary : Theme.fgDim
                    }

                    MouseArea {
                        id: resetMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            searchInput.text = "";
                            searchInput.forceActiveFocus();
                        }
                    }
                }
            }

            Rectangle {
                anchors {
                    bottom: parent.bottom
                    left: parent.left
                    right: parent.right
                }
                height: 1
                color: Theme.borderSubtle
                opacity: 0.65
            }
        }

        // Scrollable keybindings list with tactile rounded outline keycaps
        Item {
            id: listContainer
            anchors {
                top: header.bottom
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                topMargin: kbPopup.listPadV
                bottomMargin: kbPopup.listPadV
                leftMargin: kbPopup.listPadH
                rightMargin: kbPopup.listPadH
            }

            ListView {
                id: listView
                anchors.fill: parent
                clip: true
                model: filteredModel
                boundsBehavior: Flickable.StopAtBounds
                interactive: false

                delegate: Item {
                    id: rowItem
                    required property int index
                    required property string submap
                    required property string desc
                    required property string keysJson
                    required property string htmlNormal
                    required property string htmlSelected

                    width: ListView.view.width
                    height: kbPopup.rowHeight

                    readonly property bool isActive: rowItem.index === kbPopup.selectedIndex
                    readonly property bool isRecordingRow: kbPopup.recording && rowItem.index === kbPopup.recordingIndex
                    readonly property var parsedKeys: {
                        try { return JSON.parse(rowItem.keysJson || "[]"); }
                        catch (e) { return []; }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: {
                            if (!kbPopup.recording && kbPopup.selectedIndex !== rowItem.index) {
                                kbPopup.selectedIndex = rowItem.index;
                            }
                        }
                        onClicked: {
                            kbPopup.selectedIndex = rowItem.index;
                            kbPopup.startRebind(rowItem.index);
                        }
                    }

                    RowLayout {
                        anchors {
                            verticalCenter: parent.verticalCenter
                            left: parent.left
                            right: parent.right
                            leftMargin: 6
                            rightMargin: 6
                        }
                        spacing: 10

                        // Optional subtle submap badge (outline only, zero fill)
                        Rectangle {
                            visible: rowItem.submap !== ""
                            Layout.preferredHeight: 18
                            Layout.preferredWidth: smLbl.implicitWidth + 10
                            radius: Theme.radiusSm
                            color: "transparent"
                            border.width: Theme.borderWidth
                            border.color: Theme.borderSubtle

                            Text {
                                id: smLbl
                                anchors.centerIn: parent
                                text: rowItem.submap
                                font.family: Theme.monoFont
                                font.pixelSize: Theme.textMicro
                                font.weight: Font.Medium
                                color: Theme.fgDim
                            }
                        }

                        // Action description
                        Text {
                            Layout.fillWidth: true
                            text: rowItem.isActive ? rowItem.htmlSelected : rowItem.htmlNormal
                            textFormat: Text.StyledText
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.textMd
                            font.weight: Font.Medium
                            color: rowItem.isActive ? Theme.fgBright : Theme.fgMuted
                            opacity: rowItem.isActive ? 1.0 : 0.85
                            elide: Text.ElideRight
                        }

                        // Right-aligned tactile keycap sequence (outline only, 1px sides/top + 2px bottom!)
                        Row {
                            spacing: 4
                            visible: !rowItem.isRecordingRow

                            Repeater {
                                model: rowItem.parsedKeys
                                delegate: Keycap {
                                    required property string modelData
                                    label: modelData
                                    active: rowItem.isActive
                                    accentCap: false
                                }
                            }
                        }

                        Keycap {
                            visible: rowItem.isRecordingRow
                            label: "Press keys..."
                            active: true
                            accentCap: true
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: wheel => {
                    let dy = wheel.pixelDelta.y !== 0
                        ? -wheel.pixelDelta.y
                        : -(wheel.angleDelta.y / 120) * (kbPopup.rowHeight * 2);
                    kbPopup.scrollToTarget(kbPopup.targetScrollY + dy, false);
                    wheel.accepted = true;
                }
            }

            Text {
                anchors.centerIn: parent
                visible: filteredModel.count === 0
                text: "No matching keybinds"
                font.family: Theme.uiFont
                font.pixelSize: Theme.textXl
                font.weight: Font.Medium
                color: Theme.fgDim
            }
        }
    }
}
