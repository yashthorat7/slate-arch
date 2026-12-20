import QtQuick
import QtQuick.Layouts

DrawerShell {
    id: notifDrawer
    property bool dnd: false
    property var model: null
    signal dndToggled(bool enabled)
    signal dismissOne(int nid)
    signal invokeAction(int nid, int actionIdx)
    signal clearAll()

    readonly property int totalCount: model ? model.count : 0

    contentWidth: 272
    contentHeight: Math.min(360, Math.max(56, mainCol.implicitHeight))
    alignRight: true
    rightOffset: 4

    Flickable {
        anchors.fill: parent
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: mainCol
            width: parent.width
            spacing: 0

            // Header (only visible when manually opened via bell icon)
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                Layout.topMargin: 6
                Layout.bottomMargin: 6
                spacing: 8

                Text {
                    text: "Notifications"
                    color: Theme.fgPrimary
                    font.family: Theme.uiFont
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.textSm
                    Layout.fillWidth: true
                }

                Text {
                    visible: notifDrawer.totalCount > 0
                    text: "Clear"
                    color: clrMa.containsMouse ? Theme.fgPrimary : Theme.fgMuted
                    font.family: Theme.uiFont
                    font.weight: Font.Medium
                    font.pixelSize: Theme.textXs
                    MouseArea {
                        id: clrMa
                        anchors.fill: parent
                        anchors.margins: -3
                        hoverEnabled: true
                        onClicked: notifDrawer.clearAll()
                    }
                }
            }

            // Full edge-to-edge separator under header
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                visible: notifDrawer.totalCount === 0
                text: notifDrawer.dnd ? "Do Not Disturb is on" : "-"
                color: Theme.fgDim
                font.family: Theme.uiFont
                font.pixelSize: Theme.textXs
                horizontalAlignment: notifDrawer.dnd ? Text.AlignLeft : Text.AlignHCenter
                Layout.fillWidth: true
                Layout.leftMargin: notifDrawer.dnd ? 10 : 0
                Layout.topMargin: 8
                Layout.bottomMargin: 10
            }

            ListView {
                id: histList
                visible: notifDrawer.totalCount > 0
                Layout.fillWidth: true
                Layout.preferredHeight: contentHeight
                model: notifDrawer.model
                spacing: 0
                interactive: false

                remove: Transition {
                    NumberAnimation { property: "opacity"; to: 0.0; duration: Theme.animQuick; easing.type: Easing.InCubic }
                }
                displaced: Transition {
                    NumberAnimation { property: "y"; duration: Theme.animFade; easing.type: Easing.OutCubic }
                }

                delegate: Item {
                    id: row
                    required property int index
                    required property int nid
                    required property string summary
                    required property string body
                    required property bool urgent

                    width: histList.width
                    implicitHeight: rowCol.implicitHeight + 12
                    height: implicitHeight
                    opacity: nMa.containsMouse ? 1.0 : 0.85

                    // Full edge-to-edge separator between rows
                    Rectangle {
                        visible: row.index > 0
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 1
                        color: Theme.borderSubtle
                    }

                    ColumnLayout {
                        id: rowCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        anchors.topMargin: 6
                        anchors.bottomMargin: 6
                        spacing: 2

                        Text {
                            text: row.summary
                            color: row.urgent ? Theme.statusErr : Theme.fgPrimary
                            font.family: Theme.uiFont
                            font.weight: Font.Medium
                            font.pixelSize: Theme.textSm
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: row.body.length > 0
                            text: row.body
                            color: Theme.fgMuted
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.textXs
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            lineHeight: 1.2
                            Layout.fillWidth: true
                        }
                    }

                    MouseArea {
                        id: nMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: notifDrawer.dismissOne(row.nid)
                    }
                }
            }
        }
    }
}
