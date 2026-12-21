import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

DrawerShell {
    id: wifiDrawer
    property string wifiSsid: "Offline"
    property string ipAddr: ""
    property bool wifiEnabled: true
    property bool scanning: false
    property var networks: []
    property var savedSsids: ({})
    property string passwordTargetSsid: ""
    property string passwordDraft: ""
    property bool showPassword: false
    property string statusMsg: ""
    property bool statusError: false
    signal refreshBarRequested()

    contentWidth: 272
    contentHeight: Math.min(340, Math.max(58, mainCol.implicitHeight + 12))
    alignRight: true
    rightOffset: 4

    function startScan(forceRescan) {
        if (scanProc.running) return;
        wifiDrawer.scanning = true;
        wifiDrawer.statusMsg = "";
        wifiDrawer.statusError = false;
        scanProc.command = ["sh", "-c",
            "radio=$(nmcli radio wifi 2>/dev/null); " +
            "saved=$(nmcli -t -f TYPE,NAME connection show 2>/dev/null | awk -F: '$1==\"802-11-wireless\"{sub(/^802-11-wireless:/,\"\"); print}' | paste -sd '\\036' -); " +
            "printf 'RADIO\\037%s\\n' \"$radio\"; " +
            "printf 'SAVED\\037%s\\n' \"$saved\"; " +
            (forceRescan
                ? "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan yes 2>/dev/null"
                : "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list 2>/dev/null") +
            " | awk -F: '{inuse=$1; sig=$2; sec=$3; ssid=\"\"; for(i=4;i<=NF;i++){ssid=ssid (i>4?\":\":\"\") $i}; gsub(/\\\\:/,\":\",ssid); if(ssid!=\"\") printf \"NET\\037%s\\037%s\\037%s\\037%s\\n\", inuse, sig, sec, ssid}'"
        ];
        scanProc.running = true;
    }

    onOpenChanged: {
        if (open) {
            passwordTargetSsid = "";
            passwordDraft = "";
            startScan(false);
        }
    }

    Process {
        id: scanProc
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = text.trim().split("\n");
                let enabled = true;
                let savedMap = {};
                let bestBySsid = {};
                for (let line of lines) {
                    if (!line) continue;
                    let p = line.split("\x1f");
                    if (p[0] === "RADIO") {
                        enabled = (p[1] || "").trim() === "enabled";
                    } else if (p[0] === "SAVED") {
                        let list = (p[1] || "").split("\x1e");
                        for (let s of list) {
                            if (s) savedMap[s] = true;
                        }
                    } else if (p[0] === "NET" && p.length >= 5) {
                        let active = p[1] === "*";
                        let sig = parseInt(p[2]) || 0;
                        let sec = p[3] || "";
                        let ssid = p[4] || "";
                        if (!ssid) continue;
                        if (!bestBySsid[ssid] || active || (!bestBySsid[ssid].active && sig > bestBySsid[ssid].signal)) {
                            bestBySsid[ssid] = {
                                active: active,
                                signal: sig,
                                secured: sec.length > 0 && sec !== "--",
                                security: sec,
                                ssid: ssid,
                                saved: !!savedMap[ssid]
                            };
                        }
                    }
                }
                let arr = Object.values(bestBySsid);
                arr.sort((a, b) => {
                    if (a.active !== b.active) return a.active ? -1 : 1;
                    if (a.saved !== b.saved) return a.saved ? -1 : 1;
                    return b.signal - a.signal;
                });
                wifiDrawer.wifiEnabled = enabled;
                wifiDrawer.savedSsids = savedMap;
                wifiDrawer.networks = arr;
                wifiDrawer.scanning = false;
            }
        }
    }

    Process {
        id: actionProc
        property string targetSsid: ""
        property string pendingPassword: ""
        stdout: StdioCollector {
            onStreamFinished: {
                wifiDrawer.refreshBarRequested();
                wifiDrawer.startScan(false);
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                let err = text.trim();
                if (err.length > 0) {
                    let lower = err.toLowerCase();
                    if (lower.indexOf("802-11-wireless-security.psk") !== -1 || lower.indexOf("secrets were required") !== -1 || lower.indexOf("no secrets") !== -1) {
                        wifiDrawer.statusError = false;
                        wifiDrawer.statusMsg = "Enter password for " + actionProc.targetSsid;
                        wifiDrawer.passwordTargetSsid = actionProc.targetSsid;
                        wifiDrawer.passwordDraft = "";
                    } else {
                        wifiDrawer.statusError = true;
                        wifiDrawer.statusMsg = err.split("\n")[0].replace(/^(Error|Warning):\s*/, "");
                    }
                }
            }
        }
    }

    function connectNetwork(ssid, password) {
        if (actionProc.running) return;
        actionProc.targetSsid = ssid;
        wifiDrawer.statusError = false;
        wifiDrawer.statusMsg = "Connecting to " + ssid + "...";
        if (password && password.length > 0) {
            // Delete any stale profile for this SSID so mobile hotspots with missing/changed PSK always connect cleanly
            actionProc.command = ["sh", "-c", "nmcli connection delete \"$1\" >/dev/null 2>&1 || true; nmcli device wifi connect \"$1\" password \"$2\"", "--", ssid, password];
        } else {
            actionProc.command = ["nmcli", "device", "wifi", "connect", ssid];
        }
        actionProc.running = true;
        wifiDrawer.passwordTargetSsid = "";
        wifiDrawer.passwordDraft = "";
    }

    function disconnectActive(ssid) {
        if (actionProc.running) return;
        wifiDrawer.statusError = false;
        wifiDrawer.statusMsg = "Disconnecting...";
        actionProc.command = ["nmcli", "connection", "down", ssid];
        actionProc.running = true;
    }

    function forgetNetwork(ssid) {
        if (actionProc.running) return;
        wifiDrawer.statusError = false;
        wifiDrawer.statusMsg = "Removed " + ssid;
        actionProc.command = ["nmcli", "connection", "delete", ssid];
        actionProc.running = true;
    }

    function toggleRadio() {
        if (actionProc.running) return;
        let next = !wifiDrawer.wifiEnabled;
        wifiDrawer.wifiEnabled = next;
        actionProc.command = ["nmcli", "radio", "wifi", next ? "on" : "off"];
        actionProc.running = true;
    }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        spacing: 6

        // Header: Title + Refresh + Radio Toggle
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "Wi-Fi"
                color: Theme.fgPrimary
                font.family: Theme.uiFont
                font.weight: Font.DemiBold
                font.pixelSize: Theme.textLg
                Layout.fillWidth: true
            }

            Rectangle {
                visible: wifiDrawer.wifiEnabled
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                radius: Theme.radiusControl
                color: "transparent"
                opacity: (wifiDrawer.scanning || refMa.containsMouse) ? 1.0 : 0.7
                SvgIcon {
                    id: refreshIcon
                    anchors.centerIn: parent
                    name: "refresh-cw"
                    size: 13
                    color: wifiDrawer.scanning ? Theme.accent : Theme.fgPrimary
                    transformOrigin: Item.Center

                    RotationAnimator {
                        target: refreshIcon
                        from: 0
                        to: 360
                        duration: 700
                        loops: Animation.Infinite
                        running: wifiDrawer.scanning
                        onRunningChanged: if (!running) refreshIcon.rotation = 0
                    }
                }
                MouseArea {
                    id: refMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: wifiDrawer.startScan(true)
                }
            }

            // Minimal pill radio toggle
            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 18
                radius: 9
                color: wifiDrawer.wifiEnabled ? Theme.accent : Theme.bgElevated
                Rectangle {
                    width: 12
                    height: 12
                    radius: Theme.radiusControl
                    y: 3
                    x: wifiDrawer.wifiEnabled ? 19 : 3
                    color: wifiDrawer.wifiEnabled ? Theme.bgBase : Theme.fgMuted
                    Behavior on x { NumberAnimation { duration: Theme.animSwitch; easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: wifiDrawer.toggleRadio()
                }
            }
        }

        // Inline status / error message
        Text {
            visible: wifiDrawer.statusMsg.length > 0
            text: wifiDrawer.statusMsg
            color: wifiDrawer.statusError ? Theme.statusErr : Theme.fgMuted
            font.family: Theme.uiFont
            font.pixelSize: Theme.textXs
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }

        // Disabled state
        Text {
            visible: !wifiDrawer.wifiEnabled
            text: "Wi-Fi is turned off"
            color: Theme.fgMuted
            font.family: Theme.uiFont
            font.pixelSize: Theme.textSm
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }

        // Available & Connected Networks List
        ColumnLayout {
            visible: wifiDrawer.wifiEnabled
            Layout.fillWidth: true
            spacing: 3

            Text {
                visible: wifiDrawer.networks.length === 0 && wifiDrawer.scanning
                text: "Scanning..."
                color: Theme.fgMuted
                font.family: Theme.uiFont
                font.pixelSize: Theme.textSm
            }

            Text {
                visible: wifiDrawer.networks.length === 0 && !wifiDrawer.scanning
                text: "-"
                color: Theme.fgDim
                font.family: Theme.uiFont
                font.pixelSize: Theme.textSm
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            Repeater {
                model: wifiDrawer.networks.slice(0, 8)
                ColumnLayout {
                    required property var modelData
                    readonly property bool isPwOpen: wifiDrawer.passwordTargetSsid === modelData.ssid
                    Layout.fillWidth: true
                    spacing: 4

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: modelData.active ? 40 : 28
                        color: "transparent"
                        opacity: (modelData.active || rowMa.containsMouse) ? 1.0 : 0.65

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 2
                            anchors.rightMargin: 2
                            spacing: 8

                            SvgIcon {
                                name: "wifi"
                                size: 14
                                color: modelData.active ? Theme.accent : Theme.fgMuted
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: modelData.ssid
                                    color: Theme.fgPrimary
                                    font.family: Theme.uiFont
                                    font.weight: modelData.active ? Font.Medium : Font.Normal
                                    font.pixelSize: Theme.textSm
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    visible: modelData.active
                                    text: (wifiDrawer.ipAddr ? wifiDrawer.ipAddr + "  " : "") + modelData.signal + "%"
                                    color: Theme.fgMuted
                                    font.family: Theme.uiFont
                                    font.pixelSize: Theme.textXs
                                    font.features: ({ "tnum": 1 })
                                }
                            }

                            SvgIcon {
                                visible: modelData.secured && !modelData.active
                                name: "lock"
                                size: 12
                                color: Theme.fgDim
                            }

                            Text {
                                visible: !modelData.active
                                text: modelData.signal + "%"
                                color: Theme.fgDim
                                font.family: Theme.uiFont
                                font.pixelSize: Theme.textXs
                                font.features: ({ "tnum": 1 })
                            }

                            Text {
                                visible: modelData.active
                                text: "Disconnect"
                                color: discMa.containsMouse ? Theme.fgPrimary : Theme.fgMuted
                                font.family: Theme.uiFont
                                font.pixelSize: Theme.textXs
                                MouseArea {
                                    id: discMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: wifiDrawer.disconnectActive(modelData.ssid)
                                }
                            }

                            Text {
                                visible: !modelData.active && modelData.saved && rowMa.containsMouse
                                text: "Forget"
                                color: fgtMa.containsMouse ? Theme.statusErr : Theme.fgDim
                                font.family: Theme.uiFont
                                font.pixelSize: Theme.textXs
                                MouseArea {
                                    id: fgtMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: wifiDrawer.forgetNetwork(modelData.ssid)
                                }
                            }
                        }

                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            anchors.rightMargin: modelData.active ? 72 : (modelData.saved ? 48 : 0)
                            hoverEnabled: true
                            onClicked: {
                                if (modelData.active) return;
                                if (!modelData.secured || modelData.saved) {
                                    wifiDrawer.connectNetwork(modelData.ssid, "");
                                } else {
                                    wifiDrawer.passwordTargetSsid = isPwOpen ? "" : modelData.ssid;
                                    wifiDrawer.passwordDraft = "";
                                }
                            }
                        }
                    }

                    // Inline Password Input — full-width, minimal, neatly padded
                    RowLayout {
                        visible: isPwOpen
                        Layout.fillWidth: true
                        Layout.leftMargin: 2
                        Layout.rightMargin: 2
                        Layout.topMargin: 2
                        Layout.bottomMargin: 4
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            radius: Theme.radiusControl
                            color: Theme.bgElevated
                            border.width: Theme.borderWidth
                            border.color: pwInput.activeFocus ? Theme.accent : Theme.borderBar
                            Behavior on border.color { ColorAnimation { duration: Theme.animSwitch; easing.type: Easing.OutCubic } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 8
                                spacing: 6

                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: "Password"
                                        color: Theme.fgDim
                                        font.family: Theme.uiFont
                                        font.pixelSize: Theme.textSm
                                        visible: pwInput.text.length === 0
                                    }

                                    TextInput {
                                        id: pwInput
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        color: Theme.fgPrimary
                                        selectionColor: Theme.accent
                                        selectedTextColor: Theme.bgBase
                                        font.family: Theme.uiFont
                                        font.pixelSize: Theme.textSm
                                        text: wifiDrawer.passwordDraft
                                        onTextEdited: wifiDrawer.passwordDraft = text
                                        echoMode: wifiDrawer.showPassword ? TextInput.Normal : TextInput.Password
                                        clip: true
                                        focus: isPwOpen
                                        onAccepted: if (wifiDrawer.passwordDraft.length > 0) wifiDrawer.connectNetwork(modelData.ssid, wifiDrawer.passwordDraft)
                                    }
                                }

                                SvgIcon {
                                    name: wifiDrawer.showPassword ? "eye-off" : "eye"
                                    size: 13
                                    color: Theme.fgMuted
                                    opacity: eyeMa.containsMouse ? 1.0 : 0.7
                                    Behavior on opacity { NumberAnimation { duration: Theme.animSwitch; easing.type: Easing.OutCubic } }
                                    MouseArea {
                                        id: eyeMa
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        onClicked: wifiDrawer.showPassword = !wifiDrawer.showPassword
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 30
                            radius: Theme.radiusControl
                            color: wifiDrawer.passwordDraft.length > 0 ? Theme.accent : Theme.bgElevated
                            border.width: wifiDrawer.passwordDraft.length > 0 ? 0 : Theme.borderWidth
                            border.color: Theme.borderBar
                            Behavior on color { ColorAnimation { duration: Theme.animSwitch; easing.type: Easing.OutCubic } }

                            Text {
                                id: connLbl
                                anchors.centerIn: parent
                                text: "Join"
                                color: wifiDrawer.passwordDraft.length > 0 ? Theme.bgBase : Theme.fgDim
                                font.family: Theme.uiFont
                                font.weight: Font.Medium
                                font.pixelSize: Theme.textSm
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: if (wifiDrawer.passwordDraft.length > 0) wifiDrawer.connectNetwork(modelData.ssid, wifiDrawer.passwordDraft)
                            }
                        }
                    }
                }
            }
        }
    }
}
