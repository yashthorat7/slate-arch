import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: toastWin
    property var model: null
    property bool barShown: true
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

    // Constant Wayland surface overlapping the top bar's 1px bottom border so shoulders fuse seamlessly
    visible: hasToasts || progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins {
        top: toastWin.barShown ? (Theme.barHeight - Theme.borderWidth) : 0
        right: 0
    }

    implicitWidth: 272 + leftShoulderW + rightShoulderW
    implicitHeight: 380 + Theme.borderWidth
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
        anchors.topMargin: Theme.borderWidth
        anchors.left: parent.left
        anchors.leftMargin: toastWin.leftShoulderW
        anchors.right: parent.right
        anchors.rightMargin: toastWin.rightShoulderW
        height: Math.min(parent.height - Theme.borderWidth, toastList.contentHeight) + Theme.borderWidth
    }

    // Covers the top bar's 1px bottom border directly across the toast opening (no seam)
    Rectangle {
        x: toastWin.leftShoulderW
        y: 0
        width: toastWin.implicitWidth - toastWin.leftShoulderW - toastWin.rightShoulderW
        height: Theme.borderWidth
        color: Theme.bgSurface
        visible: toastWin.hasToasts || toastWin.progress > 0.001
        z: 2
    }

    // Left concave outer shoulder — concentric filled quarter-circles matching DrawerShell
    Shape {
        id: leftSh
        readonly property real b: Theme.borderWidth
        readonly property real sh: toastWin.leftShoulderW
        width: leftSh.sh + leftSh.b
        height: leftSh.sh + leftSh.b
        anchors.left: parent.left
        anchors.top: parent.top
        visible: (toastWin.hasToasts || toastWin.progress > 0.001) && toastWin.shoulderScale > 0.001
        z: 2
        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
        transformOrigin: Item.TopRight
        scale: toastWin.shoulderScale

        ShapePath {
            fillColor: Theme.borderBar
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: leftSh.sh + leftSh.b; y: 0 }
            PathLine { x: leftSh.sh + leftSh.b; y: leftSh.sh + leftSh.b }
            PathLine { x: leftSh.sh; y: leftSh.sh + leftSh.b }
            PathArc {
                x: 0; y: leftSh.b
                radiusX: leftSh.sh; radiusY: leftSh.sh
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
        ShapePath {
            fillColor: Theme.bgSurface
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: leftSh.sh + leftSh.b; y: 0 }
            PathLine { x: leftSh.sh + leftSh.b; y: leftSh.sh + leftSh.b }
            PathArc {
                x: 0; y: 0
                radiusX: leftSh.sh + leftSh.b; radiusY: leftSh.sh + leftSh.b
                direction: PathArc.Counterclockwise
            }
        }
    }

    // Right concave outer shoulder — 4px circular radius matching Hyprland gap_outer
    Shape {
        id: rightSh
        readonly property real b: Theme.borderWidth
        readonly property real sh: toastWin.rightShoulderW
        width: rightSh.sh + rightSh.b
        height: rightSh.sh + rightSh.b
        anchors.right: parent.right
        anchors.top: parent.top
        visible: (toastWin.hasToasts || toastWin.progress > 0.001) && toastWin.shoulderScale > 0.001
        z: 2
        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
        transformOrigin: Item.TopLeft
        scale: toastWin.shoulderScale

        ShapePath {
            fillColor: Theme.borderBar
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: rightSh.sh + rightSh.b; y: 0 }
            PathLine { x: rightSh.sh + rightSh.b; y: rightSh.b }
            PathArc {
                x: rightSh.b; y: rightSh.sh + rightSh.b
                radiusX: rightSh.sh; radiusY: rightSh.sh
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: rightSh.sh + rightSh.b }
            PathLine { x: 0; y: 0 }
        }
        ShapePath {
            fillColor: Theme.bgSurface
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: rightSh.sh + rightSh.b; y: 0 }
            PathArc {
                x: 0; y: rightSh.sh + rightSh.b
                radiusX: rightSh.sh + rightSh.b; radiusY: rightSh.sh + rightSh.b
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }

    // Clipped container starting directly below the top bar's 1px border row (hides top border)
    Item {
        id: clipBox
        z: 1
        anchors.top: parent.top
        anchors.topMargin: toastWin.barShown ? Theme.borderWidth : 0
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: toastWin.leftShoulderW
        anchors.right: parent.right
        anchors.rightMargin: toastWin.rightShoulderW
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
                    interval: card.timeoutMs > 0 ? card.timeoutMs : 3080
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
