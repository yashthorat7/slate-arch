import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

DrawerShell {
    id: pwrDrawer
    contentWidth: 148
    contentHeight: 152
    alignRight: true
    rightOffset: 4

    property bool keyboardMode: false
    property int selectedIndex: -1

    readonly property var actions: [
        { icon: "lock",      label: "Lock",     cmd: ["hyprlock"],                    danger: false },
        { icon: "moon",      label: "Suspend",  cmd: ["systemctl", "suspend"],        danger: false },
        { icon: "log-out",   label: "Logout",   cmd: ["hyprctl", "dispatch", "exit"], danger: false },
        { icon: "rotate-cw", label: "Reboot",   cmd: ["systemctl", "reboot"],         danger: true  },
        { icon: "power",     label: "Shutdown", cmd: ["systemctl", "poweroff"],       danger: true  }
    ]

    function triggerAction(idx) {
        if (idx < 0 || idx >= actions.length) return;
        let cmd = actions[idx].cmd;
        pwrDrawer.open = false;
        Quickshell.execDetached(cmd);
    }

    onOpenChanged: {
        if (open) {
            if (keyboardMode) {
                selectedIndex = 0;
                focusTimer.restart();
            } else {
                selectedIndex = -1;
            }
        } else {
            keyboardMode = false;
            selectedIndex = -1;
        }
    }

    Timer {
        id: focusTimer
        interval: 20
        repeat: false
        onTriggered: {
            if (pwrDrawer.open && pwrDrawer.keyboardMode) {
                keyCatcher.forceActiveFocus();
            }
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: pwrDrawer.open && pwrDrawer.keyboardMode

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                pwrDrawer.escapePressed();
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                if (!pwrDrawer.keyboardMode) {
                    pwrDrawer.keyboardMode = true;
                    pwrDrawer.selectedIndex = 0;
                } else {
                    pwrDrawer.selectedIndex = (pwrDrawer.selectedIndex + 1) % pwrDrawer.actions.length;
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                if (!pwrDrawer.keyboardMode) {
                    pwrDrawer.keyboardMode = true;
                    pwrDrawer.selectedIndex = pwrDrawer.actions.length - 1;
                } else {
                    pwrDrawer.selectedIndex = (pwrDrawer.selectedIndex - 1 + pwrDrawer.actions.length) % pwrDrawer.actions.length;
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (pwrDrawer.selectedIndex >= 0) {
                    pwrDrawer.triggerAction(pwrDrawer.selectedIndex);
                }
                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 0

            Repeater {
                model: pwrDrawer.actions

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    radius: Theme.radiusControl
                    color: (pwrDrawer.keyboardMode && pwrDrawer.selectedIndex === index)
                        ? Theme.bgElevated
                        : "transparent"

                    readonly property bool isActive: (pwrDrawer.keyboardMode && pwrDrawer.selectedIndex === index) || pMa.containsMouse

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 8
                        opacity: parent.isActive ? 1.0 : 0.78

                        SvgIcon {
                            name: modelData.icon
                            size: 13
                            color: (parent.parent.isActive && modelData.danger) ? Theme.statusErr : Theme.fgPrimary
                        }
                        Text {
                            text: modelData.label
                            color: (parent.parent.isActive && modelData.danger) ? Theme.statusErr : Theme.fgPrimary
                            font.family: Theme.uiFont
                            font.weight: Font.Medium
                            font.pixelSize: Theme.textSm
                            Layout.fillWidth: true
                        }
                    }

                    MouseArea {
                        id: pMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: {
                            if (pwrDrawer.keyboardMode && pwrDrawer.selectedIndex !== index) {
                                pwrDrawer.selectedIndex = index;
                            }
                        }
                        onClicked: pwrDrawer.triggerAction(index)
                    }
                }
            }
        }
    }
}
