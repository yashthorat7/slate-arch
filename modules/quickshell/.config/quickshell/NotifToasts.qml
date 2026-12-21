import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: toastWin
    property var model: null
    property real barEdgeY: Theme.barHeight - Theme.borderWidth
    signal dismissToast(int nid)
    signal invokeToastAction(int nid, int actionIdx)

    readonly property int toastCount: model ? model.count : 0
    readonly property bool hasToasts: toastCount > 0
    readonly property int leftShoulderW: Theme.radiusFillet
    readonly property int rightShoulderW: Theme.gapOuter

    property real lastContentHeight: 56
    readonly property real effectiveContentHeight: Math.min(380, (hasToasts && toastList.contentHeight > 0) ? toastList.contentHeight : lastContentHeight)
    readonly property real bodyHeight: effectiveContentHeight + Theme.borderWidth

    // Exact same curtain-draw enter/exit animation as DrawerShell.qml
    property real progress: hasToasts ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: toastWin.hasToasts ? Theme.animEnter : Theme.animExit
            easing.type: Easing.BezierSpline
            easing.bezierCurve: toastWin.hasToasts ? Theme.curveEnter : Theme.curveExit
        }
    }

    readonly property real drawnHeight: toastWin.progress * toastWin.bodyHeight
    readonly property real shoulderScale: Math.max(0.0, Math.min(1.0, drawnHeight / 14.0))

    // Fixed Wayland surface anchored at top: 0, locked 1:1 to barEdgeY (same as DrawerShell)
    visible: hasToasts || progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins {
        top: 0
        right: 0
    }

    implicitWidth: 272 + leftShoulderW + rightShoulderW
    implicitHeight: 380 + Theme.barHeight
    color: "transparent"

    mask: Region {
        item: clickRegion
    }

    WlrLayershell.namespace: "quickshell:toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: clickRegion
        anchors.top: parent.top
        anchors.topMargin: Math.max(0, toastWin.barEdgeY + Theme.borderWidth)
        anchors.left: parent.left
        anchors.leftMargin: toastWin.leftShoulderW
        anchors.right: parent.right
        anchors.rightMargin: toastWin.rightShoulderW
        height: Math.min(380, toastList.contentHeight) + Theme.borderWidth
    }

    // Shared top seam cover + left/right concave outer shoulders locked 1:1 to barEdgeY
    DrawerShoulders {
        y: toastWin.barEdgeY
        leftShoulderW: toastWin.leftShoulderW
        rightShoulderW: toastWin.rightShoulderW
        shoulderScale: toastWin.shoulderScale
        active: toastWin.hasToasts || toastWin.progress > 0.001
    }

    // Clipped container starting directly below the top bar's 1px border row (hides top border)
    Item {
        id: clipBox
        z: 1
        anchors.top: parent.top
        anchors.topMargin: toastWin.barEdgeY + Theme.borderWidth
        anchors.left: parent.left
        anchors.leftMargin: toastWin.leftShoulderW
        anchors.right: parent.right
        anchors.rightMargin: toastWin.rightShoulderW
        height: 380
        clip: true

        // Stacked pile container (exact same Theme.bgSurface & borderBar as DrawerShell, max 3 toasts)
        Rectangle {
            id: bodyRect
            x: 0
            y: -Theme.borderWidth
            width: parent.width
            height: toastWin.bodyHeight + Theme.borderWidth
            visible: toastWin.hasToasts || toastWin.progress > 0.001
            color: Theme.bgSurface
            border.width: Theme.borderWidth
            border.color: Theme.borderBar
            topLeftRadius: 0
            topRightRadius: 0
            bottomLeftRadius: Theme.radiusPopup
            bottomRightRadius: Theme.radiusPopup
            clip: true
            antialiasing: true
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4

            transform: Translate {
                y: (toastWin.progress - 1.0) * toastWin.bodyHeight
            }

            ListView {
                id: toastList
                onContentHeightChanged: {
                    if (toastWin.hasToasts && contentHeight > 0) {
                        toastWin.lastContentHeight = contentHeight;
                    }
                }
                anchors.fill: parent
                anchors.topMargin: Theme.borderWidth
                anchors.leftMargin: Theme.borderWidth
                anchors.rightMargin: Theme.borderWidth
                anchors.bottomMargin: Theme.borderWidth
                model: toastWin.model
            spacing: 0
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            verticalLayoutDirection: ListView.TopToBottom

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: Theme.animToastIn; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEnter }
                    NumberAnimation { property: "y"; from: -24; duration: Theme.animToastSlide; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEnter }
                }
            }
            remove: Transition {
                NumberAnimation { property: "opacity"; to: 0.0; duration: Theme.animToastOut; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            }
            displaced: Transition {
                NumberAnimation { property: "y"; duration: Theme.animToastShift; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveEnter }
            }

            delegate: Item {
                id: card
                required property int index
                required property int nid
                required property string summary
                required property string body
                required property bool urgent
                required property int timeoutMs

                width: toastList.width
                implicitHeight: contentCol.implicitHeight + 16
                height: implicitHeight

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                }
                opacity: cardMa.containsMouse ? 1.0 : 0.88

                // Edge-to-edge 1px hairline separator between stacked notifications
                Rectangle {
                    visible: card.index > 0
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: Theme.borderSubtle
                }

                Timer {
                    interval: card.timeoutMs > 0 ? card.timeoutMs : 1540
                    running: card.timeoutMs > 0 && !cardMa.containsMouse
                    repeat: false
                    onTriggered: toastWin.dismissToast(card.nid)
                }

                ColumnLayout {
                    id: contentCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 2

                    Text {
                        text: card.summary
                        color: card.urgent ? Theme.statusErr : Theme.fgPrimary
                        font.family: Theme.uiFont
                        font.weight: Font.DemiBold
                        font.pixelSize: Theme.textSm
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        visible: card.body.length > 0
                        text: card.body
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
                    id: cardMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: toastWin.dismissToast(card.nid)
                }
            }
        }
        }
    }
}
