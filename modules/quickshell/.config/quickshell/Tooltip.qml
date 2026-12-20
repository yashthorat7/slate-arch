import QtQuick
import Quickshell

PopupWindow {
    id: tip
    property Item anchorItem: null
    property string text: ""
    property var parts: []
    property bool active: false
    property bool immediate: false
    property int delayMs: 550

    property bool delayedActive: false

    readonly property var segments: (parts && parts.length > 0) ? parts : (text.length > 0 ? [text] : [])

    onActiveChanged: {
        if (!active) {
            showTimer.stop();
            delayedActive = false;
        } else if (immediate || delayMs <= 0) {
            showTimer.stop();
            delayedActive = true;
        } else {
            showTimer.restart();
        }
    }

    onImmediateChanged: {
        if (active && immediate) {
            showTimer.stop();
            delayedActive = true;
        }
    }

    Timer {
        id: showTimer
        interval: tip.delayMs
        repeat: false
        onTriggered: if (tip.active) tip.delayedActive = true
    }

    visible: delayedActive && segments.length > 0 && anchorItem !== null
    color: "transparent"
    implicitWidth: contentRow.implicitWidth
    implicitHeight: Math.max(22, contentRow.implicitHeight)

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 0

    Rectangle {
        anchors.fill: parent
        color: Theme.bgSurface
        radius: Theme.radiusTip + 2
        border.width: Theme.borderWidth
        border.color: Theme.borderBar
        antialiasing: true
        clip: true
        opacity: tip.delayedActive ? 1.0 : 0.0
        Behavior on opacity {
            NumberAnimation {
                duration: tip.delayedActive ? 160 : 110
                easing.type: Easing.BezierSpline
                easing.bezierCurve: tip.delayedActive ? Theme.curveEnter : Theme.curveExit
            }
        }

        Row {
            id: contentRow
            anchors.centerIn: parent
            height: parent.height

            Repeater {
                model: tip.segments

                Row {
                    required property string modelData
                    required property int index
                    height: contentRow.height

                    // Edge-to-edge 1px vertical divider between tooltip segments
                    Rectangle {
                        visible: index > 0
                        width: 1
                        height: parent.height
                        color: Theme.borderBar
                    }

                    Item {
                        width: segLabel.implicitWidth + 14
                        height: parent.height

                        Text {
                            id: segLabel
                            anchors.centerIn: parent
                            text: modelData
                            color: Theme.fgPrimary
                            font.family: Theme.uiFont
                            font.weight: Font.Medium
                            font.pixelSize: Theme.tipSize
                            font.features: ({ "tnum": 1 })
                        }
                    }
                }
            }
        }
    }
}
