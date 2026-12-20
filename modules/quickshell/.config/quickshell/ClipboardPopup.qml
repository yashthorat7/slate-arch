import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: clipPopup
    property bool open: false

    readonly property int cardWidth: 620
    readonly property int cardHeight: 388
    readonly property int headerHeight: 44
    readonly property int listPadH: 14
    readonly property int listPadV: 8
    readonly property int rowHeight: 54

    property real progress: open ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: clipPopup.open ? Theme.animModalOpen : Theme.animModalClose
            easing.type: Easing.BezierSpline
            easing.bezierCurve: clipPopup.open ? Theme.curveEnter : Theme.curveExit
        }
    }

    property string query: ""
    property int selectedIndex: 0
    property real targetScrollY: 0
    property bool clearedNotice: false
    property var rawItems: []
    property var currentEntries: []
    property var pendingLines: []
    property var customOrder: []
    property var decodedThumbs: ({})

    // Drag-to-reorder state
    property bool isDragging: false
    property bool suppressClick: false
    property int dragFromIndex: -1
    property int dragTargetIndex: -1
    property real dragStartListY: 0
    property real dragOffsetY: 0

    visible: open || progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: cardWidth
    implicitHeight: cardHeight
    color: "transparent"

    WlrLayershell.namespace: "quickshell:clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        active: clipPopup.open
        windows: [ clipPopup ]
        onCleared: clipPopup.open = false
    }

    onOpenChanged: {
        if (open) {
            query = "";
            clearedNotice = false;
            selectedIndex = 0;
            targetScrollY = 0;
            listView.contentY = 0;
            resetDragState();
            reloadClipboard();
            focusTimer.restart();
        } else {
            resetDragState();
            searchInput.focus = false;
        }
    }

    Timer {
        id: focusTimer
        interval: 20
        repeat: false
        onTriggered: {
            if (clipPopup.open) searchInput.forceActiveFocus();
        }
    }

    Timer {
        id: clearedResetTimer
        interval: 1600
        repeat: false
        onTriggered: clipPopup.clearedNotice = false
    }

    ListModel { id: filteredModel }

    // Fetch live entries from cliphist (safe line-by-line parser)
    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: SplitParser {
            onRead: line => {
                if (!line) return;
                let tabIdx = line.indexOf("\t");
                if (tabIdx <= 0) return;
                let id = line.slice(0, tabIdx).trim();
                let body = line.slice(tabIdx + 1);
                if (!id || !/^[0-9]+$/.test(id)) return;
                clipPopup.pendingLines.push({
                    id: id,
                    raw: line,
                    text: body,
                    isBinary: body.indexOf("[[ binary data ") === 0
                });
            }
        }
        onExited: {
            clipPopup.rawItems = clipPopup.pendingLines.slice();
            clipPopup.pendingLines = [];
            clipPopup.rebuildModel();
            clipPopup.decodeMissingThumbs();
        }
    }

    // Decode binary image entries into /tmp/ws-clip-thumbs for crisp previews
    Process {
        id: thumbProc
        stdout: SplitParser {
            onRead: line => {
                if (!line || line.indexOf("OK ") !== 0) return;
                let parts = line.split(" ");
                if (parts.length < 3) return;
                let id = parts[1];
                let path = parts.slice(2).join(" ").trim();
                if (!id || !path) return;
                let map = clipPopup.decodedThumbs;
                map[id] = path;
                clipPopup.decodedThumbs = map;
                for (let i = 0; i < filteredModel.count; i++) {
                    if (filteredModel.get(i).itemId === id) {
                        filteredModel.setProperty(i, "thumbPath", path);
                    }
                }
            }
        }
    }

    Process {
        id: actionProc
    }

    Process {
        id: deleteProc
        onExited: {
            if (clipPopup.open) clipPopup.reloadClipboard();
        }
    }

    Process {
        id: wipeProc
        onExited: {
            clipPopup.rawItems = [];
            clipPopup.currentEntries = [];
            clipPopup.customOrder = [];
            clipPopup.decodedThumbs = ({});
            clipPopup.resetDragState();
            filteredModel.clear();
            clipPopup.selectedIndex = -1;
            clipPopup.query = "";
            clipPopup.clearedNotice = true;
            clearedResetTimer.restart();
            if (clipPopup.open) searchInput.forceActiveFocus();
        }
    }

    function resetDragState() {
        isDragging = false;
        suppressClick = false;
        dragFromIndex = -1;
        dragTargetIndex = -1;
        dragStartListY = 0;
        dragOffsetY = 0;
    }

    function decodeMissingThumbs() {
        let args = [];
        for (let i = 0; i < rawItems.length; i++) {
            let item = rawItems[i];
            if (!item.isBinary) continue;
            let disp = formatDisplay(item);
            args.push(String(item.id) + ":" + disp.ext);
        }
        if (args.length === 0) return;
        let script =
            "dir=/tmp/ws-clip-thumbs; mkdir -p \"$dir\" || exit 0; " +
            "for pair in \"$@\"; do " +
            "  id=\"${pair%%:*}\"; ext=\"${pair#*:}\"; " +
            "  case \"$ext\" in png|jpg|jpeg|webp|gif|bmp) ;; *) ext=png ;; esac; " +
            "  out=\"$dir/$id.$ext\"; " +
            "  if [ -s \"$out\" ]; then printf 'OK %s %s\\n' \"$id\" \"$out\"; continue; fi; " +
            "  tmp=\"$out.tmp\"; " +
            "  if cliphist list | awk -F'\\t' -v id=\"$id\" '$1==id{print; exit}' | cliphist decode > \"$tmp\" && [ -s \"$tmp\" ]; then " +
            "    mv -f \"$tmp\" \"$out\"; printf 'OK %s %s\\n' \"$id\" \"$out\"; " +
            "  else rm -f \"$tmp\"; fi; " +
            "done";
        thumbProc.command = ["sh", "-c", script, "sh"].concat(args);
        thumbProc.running = false;
        thumbProc.running = true;
    }

    function reorderItem(fromIdx, toIdx) {
        if (query.trim().length > 0) return;
        if (fromIdx < 0 || toIdx < 0 || fromIdx === toIdx) return;
        if (fromIdx >= filteredModel.count || toIdx >= filteredModel.count) return;

        filteredModel.move(fromIdx, toIdx, 1);

        let entries = currentEntries.slice();
        let moved = entries.splice(fromIdx, 1)[0];
        entries.splice(toIdx, 0, moved);
        currentEntries = entries;

        let order = [];
        for (let i = 0; i < filteredModel.count; i++) {
            order.push(String(filteredModel.get(i).itemId));
        }
        customOrder = order;
        selectedIndex = toIdx;
    }

    function reloadClipboard() {
        pendingLines = [];
        listProc.running = false;
        listProc.running = true;
    }

    // Safe ID-based cliphist decode -> wl-copy (never interpolates clipboard text into shell)
    function selectItem(index) {
        if (index < 0 || index >= currentEntries.length) return;
        let item = currentEntries[index];
        if (!item || !item.id) return;
        clipPopup.open = false;
        actionProc.command = [
            "sh", "-c",
            "cliphist list | awk -F'\\t' -v id=\"$1\" '$1==id{print; exit}' | cliphist decode | wl-copy",
            "sh", String(item.id)
        ];
        actionProc.running = false;
        actionProc.running = true;
    }

    function deleteItem(index) {
        if (index < 0 || index >= currentEntries.length) return;
        let item = currentEntries[index];
        if (!item || !item.id) return;
        let idStr = String(item.id);
        delete decodedThumbs[idStr];
        customOrder = customOrder.filter(function(oid) { return String(oid) !== idStr; });
        deleteProc.command = [
            "sh", "-c",
            "rm -f /tmp/ws-clip-thumbs/\"$1\".* && cliphist list | awk -F'\\t' -v id=\"$1\" '$1==id{print; exit}' | cliphist delete",
            "sh", idStr
        ];
        deleteProc.running = false;
        deleteProc.running = true;
    }

    function clearAll() {
        wipeProc.command = ["sh", "-c", "cliphist wipe && wl-copy --clear && rm -rf /tmp/ws-clip-thumbs"];
        wipeProc.running = false;
        wipeProc.running = true;
    }

    function escapeHtml(s) {
        return String(s || "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;");
    }

    function formatDisplay(item) {
        if (!item.isBinary) {
            return { label: item.text.replace(/\s+/g, " ").trim(), badge: "", ext: "png" };
        }
        // e.g. "[[ binary data 79 KiB png 1008x327 ]]" -> badge "PNG", label "1008×327" (no storage size)
        let m = item.text.match(/binary data\s+(?:[0-9.]+\s*[KMG]?i?B)\s+(\w+)(?:\s+(\d+x\d+))?/i);
        if (m) {
            let fmt = m[1].toUpperCase();
            let ext = m[1].toLowerCase().replace(/[^a-z0-9]/g, "") || "png";
            let dims = m[2] ? m[2].replace("x", "×") : fmt;
            return { label: dims, badge: fmt, ext: ext };
        }
        return { label: "Image", badge: "IMG", ext: "png" };
    }

    // Same fuzzy scoring + character highlight logic as LauncherPopup.qml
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
            let isBoundary = subPos === 0 || /[\s\-_./:]/.test(tLower[subPos - 1]);
            let idx = [];
            for (let i = 0; i < qLower.length; i++) idx.push(subPos + i);
            return { score: (isBoundary ? 620 : 480) - Math.min(200, subPos), indices: idx };
        }

        let fIdx = [];
        let qi = 0;
        let consec = 0;
        let bestConsec = 0;
        let prev = -2;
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

        for (let i = 0; i < rawItems.length; i++) {
            let item = rawItems[i];
            let disp = formatDisplay(item);
            let searchText = disp.badge ? (disp.badge + " " + disp.label + " image") : disp.label;
            let m = matchScore(disp.label, qLower);
            if (!m && disp.badge) {
                let bm = matchScore(searchText, qLower);
                if (bm) m = { score: Math.min(180, bm.score), indices: [] };
            }
            if (!m) continue;
            results.push({
                id: item.id,
                label: disp.label,
                badge: disp.badge,
                isBinary: item.isBinary,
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
        } else if (customOrder && customOrder.length > 0) {
            let rank = {};
            for (let i = 0; i < customOrder.length; i++) rank[String(customOrder[i])] = i;
            results.sort(function(a, b) {
                let ra = rank.hasOwnProperty(String(a.id)) ? rank[String(a.id)] : -1;
                let rb = rank.hasOwnProperty(String(b.id)) ? rank[String(b.id)] : -1;
                if (ra === -1 && rb === -1) return a.order - b.order;
                if (ra === -1) return -1;
                if (rb === -1) return 1;
                return ra - rb;
            });
        }

        currentEntries = results;
        filteredModel.clear();
        for (let i = 0; i < results.length; i++) {
            let r = results[i];
            let tPath = (r.isBinary && decodedThumbs[String(r.id)]) ? decodedThumbs[String(r.id)] : "";
            filteredModel.append({
                itemId: r.id,
                label: r.label,
                badge: r.badge,
                isBinary: r.isBinary,
                thumbPath: tPath,
                htmlNormal: formatHighlighted(r.label, r.indices, false),
                htmlSelected: formatHighlighted(r.label, r.indices, true)
            });
        }

        if (filteredModel.count === 0) {
            selectedIndex = -1;
        } else if (selectedIndex < 0 || selectedIndex >= filteredModel.count) {
            selectedIndex = 0;
        }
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

        if (itemTop < viewTop) {
            scrollToTarget(itemTop, false);
        } else if (itemBottom > viewBottom) {
            scrollToTarget(itemBottom - listView.height, false);
        }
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

    // Outer animated card — exact visual match to LauncherPopup.qml
    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusPopup
        color: Theme.bgBase
        border.width: Theme.borderWidth
        border.color: Theme.accent
        opacity: clipPopup.progress
        scale: 0.965 + 0.035 * clipPopup.progress
        transformOrigin: Item.Center
        clip: true

        // Top minimal fuzzy search bar + Clear button
        Item {
            id: header
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            height: clipPopup.headerHeight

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
                text: clipPopup.query
                onTextChanged: clipPopup.query = text

                cursorDelegate: Rectangle {
                    width: 1.5
                    color: Theme.accent
                    visible: searchInput.activeFocus
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: searchInput.activeFocus && clipPopup.open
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
                    text: "Search clipboard..."
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXl
                    font.weight: Font.Normal
                    color: Theme.fgDim
                }

                Keys.onPressed: event => {
                    let ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                    let shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                    if (event.key === Qt.Key_Escape) {
                        clipPopup.open = false;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        clipPopup.selectItem(clipPopup.selectedIndex);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        clipPopup.moveSelection(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up) {
                        clipPopup.moveSelection(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab) {
                        clipPopup.moveSelection(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        clipPopup.moveSelection(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown) {
                        clipPopup.moveSelection(6);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageUp) {
                        clipPopup.moveSelection(-6);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete || (ctrl && event.key === Qt.Key_D)) {
                        clipPopup.deleteItem(clipPopup.selectedIndex);
                        event.accepted = true;
                    } else if (ctrl && shift && event.key === Qt.Key_Backspace) {
                        clipPopup.clearAll();
                        event.accepted = true;
                    }
                }
            }

            // Right meta: search reset 'x' and minimal 'Clear' action
            Row {
                id: rightMeta
                anchors {
                    verticalCenter: parent.verticalCenter
                    right: parent.right
                    rightMargin: 14
                }
                spacing: 10

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    visible: clipPopup.query.length > 0
                    opacity: resetMa.containsMouse ? 1.0 : 0.65
                    Behavior on opacity { NumberAnimation { duration: Theme.animQuick } }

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

                // Minimal text-only Clear button (matches top bar hover style, zero boxy fill)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: clipPopup.rawItems.length > 0
                    text: "Clear"
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textSm
                    font.weight: Font.Medium
                    color: clearAllMa.containsMouse ? Theme.statusErr : Theme.fgMuted
                    Behavior on color { ColorAnimation { duration: Theme.animQuick } }

                    MouseArea {
                        id: clearAllMa
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: clipPopup.clearAll()
                    }
                }
            }

            // Edge-to-edge hairline separator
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

        // Scrollable single-column clipboard history list
        Item {
            id: listContainer
            anchors {
                top: header.bottom
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                topMargin: clipPopup.listPadV
                bottomMargin: clipPopup.listPadV
                leftMargin: clipPopup.listPadH
                rightMargin: clipPopup.listPadH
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
                    required property string itemId
                    required property string label
                    required property string badge
                    required property bool isBinary
                    required property string thumbPath
                    required property string htmlNormal
                    required property string htmlSelected

                    width: ListView.view.width
                    height: clipPopup.rowHeight
                    z: isBeingDragged ? 20 : 1

                    readonly property bool isActive: !clipPopup.isDragging && rowItem.index === clipPopup.selectedIndex
                    readonly property bool isBeingDragged: clipPopup.isDragging && clipPopup.dragFromIndex === rowItem.index
                    readonly property bool showDropBefore: clipPopup.isDragging
                        && clipPopup.dragTargetIndex === rowItem.index
                        && clipPopup.dragFromIndex > rowItem.index
                    readonly property bool showDropAfter: clipPopup.isDragging
                        && clipPopup.dragTargetIndex === rowItem.index
                        && clipPopup.dragFromIndex < rowItem.index

                    HoverHandler {
                        id: rowHover
                    }

                    // Drop indicator bars
                    Rectangle {
                        visible: rowItem.showDropBefore
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            leftMargin: 6
                            rightMargin: 6
                        }
                        height: 2
                        radius: Theme.radiusXs
                        color: Theme.accent
                        z: 30
                    }

                    Rectangle {
                        visible: rowItem.showDropAfter
                        anchors {
                            bottom: parent.bottom
                            left: parent.left
                            right: parent.right
                            leftMargin: 6
                            rightMargin: 6
                        }
                        height: 2
                        radius: Theme.radiusXs
                        color: Theme.accent
                        z: 30
                    }

                    // Fixed hit area for hover, click, and drag-to-reorder (no feedback loop with visual transform)
                    MouseArea {
                        id: rowMa
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: clipPopup.isDragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        onPressed: mouse => {
                            let posInList = mapToItem(listContainer, mouse.x, mouse.y).y + listView.contentY;
                            clipPopup.dragFromIndex = rowItem.index;
                            clipPopup.dragTargetIndex = rowItem.index;
                            clipPopup.dragStartListY = posInList;
                            clipPopup.dragOffsetY = 0;
                            clipPopup.isDragging = false;
                            clipPopup.suppressClick = false;
                        }
                        onPositionChanged: mouse => {
                            if (pressed && clipPopup.query.trim().length === 0 && filteredModel.count > 1) {
                                let posInList = mapToItem(listContainer, mouse.x, mouse.y).y + listView.contentY;
                                let deltaY = posInList - clipPopup.dragStartListY;
                                if (!clipPopup.isDragging && Math.abs(deltaY) > 6) {
                                    clipPopup.isDragging = true;
                                    clipPopup.suppressClick = true;
                                }
                                if (clipPopup.isDragging) {
                                    clipPopup.dragOffsetY = deltaY;
                                    let target = Math.floor(posInList / clipPopup.rowHeight);
                                    target = Math.max(0, Math.min(filteredModel.count - 1, target));
                                    clipPopup.dragTargetIndex = target;
                                    return;
                                }
                            }
                            if (!clipPopup.isDragging && clipPopup.selectedIndex !== rowItem.index) {
                                clipPopup.selectedIndex = rowItem.index;
                            }
                        }
                        onReleased: {
                            if (clipPopup.isDragging) {
                                let from = clipPopup.dragFromIndex;
                                let to = clipPopup.dragTargetIndex;
                                clipPopup.isDragging = false;
                                clipPopup.dragFromIndex = -1;
                                clipPopup.dragTargetIndex = -1;
                                clipPopup.dragOffsetY = 0;
                                clipPopup.reorderItem(from, to);
                            } else {
                                clipPopup.dragFromIndex = -1;
                                clipPopup.dragTargetIndex = -1;
                                clipPopup.dragOffsetY = 0;
                            }
                        }
                        onCanceled: clipPopup.resetDragState()
                        onClicked: {
                            if (clipPopup.suppressClick) {
                                clipPopup.suppressClick = false;
                                return;
                            }
                            clipPopup.selectedIndex = rowItem.index;
                            clipPopup.selectItem(rowItem.index);
                        }
                    }

                    // Visual row container (shifts smoothly while dragging)
                    Rectangle {
                        anchors {
                            fill: parent
                            topMargin: 2
                            bottomMargin: 2
                        }
                        radius: Theme.radiusSm
                        color: rowItem.isBeingDragged ? Theme.bgElevated : "transparent"
                        border.width: rowItem.isBeingDragged ? 1 : 0
                        border.color: Theme.accent
                        opacity: rowItem.isBeingDragged ? 0.96 : 1.0
                        transform: Translate {
                            y: rowItem.isBeingDragged ? clipPopup.dragOffsetY : 0
                        }

                        RowLayout {
                            anchors {
                                verticalCenter: parent.verticalCenter
                                left: parent.left
                                right: parent.right
                                leftMargin: 6
                                rightMargin: 6
                            }
                            spacing: 12

                            // Image preview thumbnail for binary items
                            Rectangle {
                                visible: rowItem.isBinary
                                Layout.preferredWidth: 72
                                Layout.preferredHeight: 40
                                radius: Theme.radiusSm
                                color: Theme.bgElevated
                                border.width: 1
                                border.color: (rowItem.isActive || rowItem.isBeingDragged) ? Theme.accent : Theme.borderSubtle
                                clip: true

                                Image {
                                    id: thumbImg
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    source: rowItem.thumbPath ? ("file://" + rowItem.thumbPath) : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    smooth: true
                                    mipmap: true
                                    visible: status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: thumbImg.status !== Image.Ready
                                    text: rowItem.badge
                                    font.family: Theme.monoFont
                                    font.pixelSize: Theme.textBadge
                                    font.weight: Font.Medium
                                    color: Theme.fgDim
                                }
                            }

                            // Subtle format badge + dimensions for image rows, or 2-line wrapped text for text rows
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                RowLayout {
                                    visible: rowItem.isBinary
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredHeight: 18
                                        Layout.preferredWidth: badgeLbl.implicitWidth + 10
                                        radius: Theme.radiusTip
                                        color: Theme.bgElevated

                                        Text {
                                            id: badgeLbl
                                            anchors.centerIn: parent
                                            text: rowItem.badge
                                            font.family: Theme.monoFont
                                            font.pixelSize: Theme.textBadge
                                            font.weight: Font.Medium
                                            color: rowItem.isActive ? Theme.fgPrimary : Theme.fgMuted
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: rowItem.isActive ? rowItem.htmlSelected : rowItem.htmlNormal
                                        textFormat: Text.StyledText
                                        font.family: Theme.monoFont
                                        font.pixelSize: Theme.textSm
                                        font.weight: Font.Medium
                                        color: rowItem.isActive ? Theme.fgBright : Theme.fgMuted
                                        opacity: rowItem.isActive ? 1.0 : 0.85
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                    }
                                }

                                // Copied text — cleanly wrapped to 2 lines
                                Text {
                                    visible: !rowItem.isBinary
                                    Layout.fillWidth: true
                                    text: rowItem.isActive ? rowItem.htmlSelected : rowItem.htmlNormal
                                    textFormat: Text.StyledText
                                    font.family: Theme.uiFont
                                    font.pixelSize: Theme.textLg
                                    font.weight: Font.Medium
                                    color: rowItem.isActive ? Theme.fgBright : Theme.fgMuted
                                    opacity: rowItem.isActive ? 1.0 : 0.84
                                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                    elide: Text.ElideRight
                                    maximumLineCount: 2
                                    lineHeight: 1.2
                                }
                            }

                            // Per-item delete 'x' icon (only visible on active/hovered row, hidden while dragging)
                            Item {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                opacity: (!clipPopup.isDragging && (rowItem.isActive || rowHover.hovered)) ? (delMa.containsMouse ? 1.0 : 0.55) : 0.0
                                enabled: !clipPopup.isDragging && (rowItem.isActive || rowHover.hovered)
                                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                                SvgIcon {
                                    anchors.centerIn: parent
                                    name: "x"
                                    size: 12
                                    color: delMa.containsMouse ? Theme.statusErr : Theme.fgDim
                                }

                                MouseArea {
                                    id: delMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: clipPopup.deleteItem(rowItem.index)
                                }
                            }
                        }
                    }
                }
            }

            // Smooth mouse wheel scrolling overlay
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: wheel => {
                    let dy = wheel.pixelDelta.y !== 0
                        ? -wheel.pixelDelta.y
                        : -(wheel.angleDelta.y / 120) * (clipPopup.rowHeight * 2);
                    clipPopup.scrollToTarget(clipPopup.targetScrollY + dy, false);
                    wheel.accepted = true;
                }
            }

            // Quiet empty / cleared state
            Text {
                anchors.centerIn: parent
                visible: filteredModel.count === 0
                text: clipPopup.clearedNotice
                    ? "Clipboard cleared"
                    : (clipPopup.query.length > 0 ? "No matches" : "Clipboard is empty")
                font.family: Theme.uiFont
                font.pixelSize: Theme.textXl
                font.weight: Font.Medium
                color: clipPopup.clearedNotice ? Theme.accent : Theme.fgDim
            }
        }
    }
}
