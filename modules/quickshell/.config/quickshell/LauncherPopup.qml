import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

PanelWindow {
    id: launcher
    property bool open: false

    readonly property int cardWidth: 620
    readonly property int cardHeight: 332
    readonly property int headerHeight: 44
    readonly property int listPadH: 14
    readonly property int listPadV: 8
    readonly property int rowHeight: 34
    readonly property int cols: 2

    property real progress: open ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: launcher.open ? Theme.animModalOpen : Theme.animModalClose
            easing.type: Easing.BezierSpline
            easing.bezierCurve: launcher.open ? Theme.curveEnter : Theme.curveExit
        }
    }

    property string query: ""
    property int selectedIndex: 0
    property real targetScrollY: 0

    visible: open || progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: cardWidth
    implicitHeight: cardHeight
    color: "transparent"

    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        active: launcher.open
        windows: [ launcher ]
        onCleared: launcher.open = false
    }

    onOpenChanged: {
        if (open) {
            query = "";
            selectedIndex = 0;
            targetScrollY = 0;
            grid.contentY = 0;
            rebuildModel();
            focusTimer.restart();
        } else {
            searchInput.focus = false;
        }
    }

    Timer {
        id: focusTimer
        interval: 20
        repeat: false
        onTriggered: {
            if (launcher.open) searchInput.forceActiveFocus();
        }
    }

    ListModel { id: filteredModel }

    function escapeHtml(s) {
        return String(s || "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;");
    }

    // Returns { score: number, indices: int[] } or null if no match
    function matchScore(entry, qLower) {
        let name = String(entry.name || "");
        let nLower = name.toLowerCase();
        if (!qLower) return { score: 0, indices: [] };

        // 1. Exact / prefix match on name
        if (nLower === qLower) {
            let idx = [];
            for (let i = 0; i < qLower.length; i++) idx.push(i);
            return { score: 1000, indices: idx };
        }
        if (nLower.startsWith(qLower)) {
            let idx = [];
            for (let i = 0; i < qLower.length; i++) idx.push(i);
            return { score: 800 - Math.min(80, nLower.length), indices: idx };
        }

        // 2. Word-boundary / substring match on name
        let subPos = nLower.indexOf(qLower);
        if (subPos !== -1) {
            let isBoundary = subPos === 0 || /[\s\-_./]/.test(nLower[subPos - 1]);
            let idx = [];
            for (let i = 0; i < qLower.length; i++) idx.push(subPos + i);
            return { score: (isBoundary ? 620 : 480) - subPos, indices: idx };
        }

        // 3. Fuzzy subsequence match on name
        let fIdx = [];
        let qi = 0;
        let consec = 0;
        let bestConsec = 0;
        let prev = -2;
        for (let ni = 0; ni < nLower.length && qi < qLower.length; ni++) {
            if (nLower[ni] === qLower[qi]) {
                fIdx.push(ni);
                consec = (ni === prev + 1) ? consec + 1 : 1;
                if (consec > bestConsec) bestConsec = consec;
                prev = ni;
                qi++;
            }
        }
        if (qi === qLower.length) {
            return { score: 250 + bestConsec * 25 - (fIdx[fIdx.length - 1] - fIdx[0]), indices: fIdx };
        }

        // 4. Secondary fields (genericName, comment, keywords, id)
        let extra = (
            String(entry.genericName || "") + " " +
            String(entry.comment || "") + " " +
            String(entry.id || "") + " " +
            (entry.keywords ? entry.keywords.join(" ") : "")
        ).toLowerCase();
        if (extra.indexOf(qLower) !== -1) {
            return { score: 120, indices: [] };
        }

        return null;
    }

    function formatHighlighted(name, indices, isSelected) {
        if (!indices || indices.length === 0) return escapeHtml(name);
        let color = isSelected ? String(Theme.accent) : String(Theme.accentCyan);
        let mark = {};
        for (let i = 0; i < indices.length; i++) mark[indices[i]] = true;
        let out = "";
        for (let i = 0; i < name.length; i++) {
            let ch = escapeHtml(name[i]);
            if (mark[i]) out += "<font color=\"" + color + "\">" + ch + "</font>";
            else out += ch;
        }
        return out;
    }

    property var currentEntries: []

    function rebuildModel() {
        let vals = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        let qLower = query.trim().toLowerCase();
        let results = [];
        let seen = {};

        for (let i = 0; i < vals.length; i++) {
            let e = vals[i];
            if (!e || e.noDisplay) continue;
            let name = String(e.name || "").trim();
            if (!name) continue;
            let dedupKey = name.toLowerCase() + "|" + String(e.icon || "");
            if (seen[dedupKey]) continue;

            let m = matchScore(e, qLower);
            if (!m) continue;
            seen[dedupKey] = true;
            results.push({
                entry: e,
                name: name,
                icon: String(e.icon || ""),
                score: m.score,
                indices: m.indices
            });
        }

        results.sort(function(a, b) {
            if (b.score !== a.score) return b.score - a.score;
            return a.name.toLowerCase().localeCompare(b.name.toLowerCase());
        });

        currentEntries = results;
        filteredModel.clear();
        for (let i = 0; i < results.length; i++) {
            let r = results[i];
            filteredModel.append({
                idx: i,
                name: r.name,
                iconName: r.icon,
                iconSrc: r.icon ? Quickshell.iconPath(r.icon, true) : "",
                htmlNormal: formatHighlighted(r.name, r.indices, false),
                htmlSelected: formatHighlighted(r.name, r.indices, true)
            });
        }

        if (filteredModel.count === 0) {
            selectedIndex = -1;
        } else {
            selectedIndex = 0;
        }
        scrollToTarget(0, true);
    }

    function maxScrollY() {
        return Math.max(0, grid.contentHeight - grid.height);
    }

    function scrollToTarget(y, instant) {
        let clamped = Math.max(0, Math.min(maxScrollY(), y));
        targetScrollY = clamped;
        if (instant) {
            scrollAnim.stop();
            grid.contentY = clamped;
        } else {
            scrollAnim.stop();
            scrollAnim.from = grid.contentY;
            scrollAnim.to = clamped;
            scrollAnim.start();
        }
    }

    function ensureVisible(index) {
        if (index < 0 || filteredModel.count === 0) return;
        let row = Math.floor(index / cols);
        let itemTop = row * rowHeight;
        let itemBottom = itemTop + rowHeight;
        let viewTop = targetScrollY;
        let viewBottom = viewTop + grid.height;

        if (itemTop < viewTop) {
            scrollToTarget(itemTop, false);
        } else if (itemBottom > viewBottom) {
            scrollToTarget(itemBottom - grid.height, false);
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

    function launchSelected() {
        if (selectedIndex < 0 || selectedIndex >= currentEntries.length) return;
        let item = currentEntries[selectedIndex];
        if (item && item.entry) {
            launcher.open = false;
            item.entry.execute();
        }
    }

    onQueryChanged: {
        if (open) rebuildModel();
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            if (launcher.open) launcher.rebuildModel();
        }
    }

    NumberAnimation {
        id: scrollAnim
        target: grid
        property: "contentY"
        duration: Theme.animBase
        easing.type: Easing.OutCubic
    }

    // Outer animated card
    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusPopup
        color: Theme.bgBase
        border.width: Theme.borderWidth
        border.color: Theme.accent
        opacity: launcher.progress
        scale: 0.965 + 0.035 * launcher.progress
        transformOrigin: Item.Center
        clip: true

        // Top minimal search bar (no arrow prompt, no cluttered icon)
        Item {
            id: header
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            height: launcher.headerHeight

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
                text: launcher.query
                onTextChanged: launcher.query = text

                cursorDelegate: Rectangle {
                    width: 1.5
                    color: Theme.accent
                    visible: searchInput.activeFocus
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: searchInput.activeFocus && launcher.open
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
                    text: "Search apps..."
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXl
                    font.weight: Font.Normal
                    color: Theme.fgDim
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        launcher.open = false;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        launcher.launchSelected();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        launcher.moveSelection(launcher.cols);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up) {
                        launcher.moveSelection(-launcher.cols);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Right && searchInput.cursorPosition === searchInput.text.length) {
                        launcher.moveSelection(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Left && searchInput.cursorPosition === 0) {
                        launcher.moveSelection(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab) {
                        launcher.moveSelection(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        launcher.moveSelection(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown) {
                        launcher.moveSelection(launcher.cols * 4);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageUp) {
                        launcher.moveSelection(-launcher.cols * 4);
                        event.accepted = true;
                    }
                }
            }

            // Subtle result count & clear button on the right
            Row {
                id: rightMeta
                anchors {
                    verticalCenter: parent.verticalCenter
                    right: parent.right
                    rightMargin: 14
                }
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: launcher.query.length > 0 && filteredModel.count > 0
                    text: filteredModel.count.toString()
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXs
                    font.weight: Font.Medium
                    color: Theme.fgDim
                }

                Item {
                    width: 20
                    height: 20
                    visible: launcher.query.length > 0
                    opacity: clearMa.containsMouse ? 1.0 : 0.65
                    Behavior on opacity { NumberAnimation { duration: Theme.animQuick } }

                    SvgIcon {
                        anchors.centerIn: parent
                        name: "x"
                        size: 13
                        color: clearMa.containsMouse ? Theme.fgPrimary : Theme.fgDim
                    }

                    MouseArea {
                        id: clearMa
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

        // Scrollable 2-column app grid
        Item {
            id: gridContainer
            anchors {
                top: header.bottom
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                topMargin: launcher.listPadV
                bottomMargin: launcher.listPadV
                leftMargin: launcher.listPadH
                rightMargin: launcher.listPadH
            }

            GridView {
                id: grid
                anchors.fill: parent
                clip: true
                model: filteredModel
                cellWidth: Math.floor(width / launcher.cols)
                cellHeight: launcher.rowHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: false

                delegate: Item {
                    width: grid.cellWidth
                    height: grid.cellHeight

                    readonly property bool isActive: index === launcher.selectedIndex

                    // Minimal content row (no accent notch, no background block, no translate)
                    RowLayout {
                        anchors {
                            verticalCenter: parent.verticalCenter
                            left: parent.left
                            right: parent.right
                            leftMargin: 6
                            rightMargin: 10
                        }
                        spacing: 10

                        // App icon (with clean minimal monogram fallback)
                        Item {
                            Layout.preferredWidth: 22
                            Layout.preferredHeight: 22
                            opacity: isActive ? 1.0 : 0.78

                            IconImage {
                                id: appIcon
                                anchors.fill: parent
                                source: iconSrc
                                mipmap: true
                                asynchronous: true
                                visible: iconSrc !== "" && status !== Image.Error
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.radiusInput
                                color: Theme.bgElevated
                                visible: iconSrc === "" || appIcon.status === Image.Error

                                Text {
                                    anchors.centerIn: parent
                                    text: name.length > 0 ? name.charAt(0).toUpperCase() : "?"
                                    font.family: Theme.uiFont
                                    font.pixelSize: Theme.textSm
                                    font.weight: Font.Medium
                                    color: isActive ? Theme.fgPrimary : Theme.fgMuted
                                }
                            }
                        }

                        // App label — brighter white on hover/selection, zero jitter
                        Text {
                            Layout.fillWidth: true
                            text: isActive ? htmlSelected : htmlNormal
                            textFormat: Text.StyledText
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.textLg
                            font.weight: Font.Medium
                            color: isActive ? Theme.fgBright : Theme.fgMuted
                            opacity: isActive ? 1.0 : 0.8
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: {
                            if (launcher.selectedIndex !== index) {
                                launcher.selectedIndex = index;
                            }
                        }
                        onClicked: {
                            launcher.selectedIndex = index;
                            launcher.launchSelected();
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
                        : -(wheel.angleDelta.y / 120) * (launcher.rowHeight * 2);
                    launcher.scrollToTarget(launcher.targetScrollY + dy, false);
                    wheel.accepted = true;
                }
            }

            // Empty search state
            Text {
                anchors.centerIn: parent
                visible: filteredModel.count === 0
                text: "No apps found"
                font.family: Theme.uiFont
                font.pixelSize: Theme.textXl
                font.weight: Font.Medium
                color: Theme.fgDim
            }
        }
    }
}
