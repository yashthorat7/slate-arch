import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: drawer
    property bool open: false
    property int contentWidth: 300
    property int contentHeight: 240
    property bool alignRight: true
    property int rightOffset: 4
    property Item anchorItem: null
    property int barWidth: screen ? screen.width : 1920
    property int edgePad: Theme.gapOuter
    property bool holdsKeyboardFocus: false
    signal escapePressed()
    signal activated()
    default property alias body: innerSlot.data

    readonly property int shoulderSize: Theme.radiusFillet

    // Computed position anchored to the center of anchorItem, clamped inside [edgePad, barWidth - edgePad]
    property int bodyLeft: {
        if (anchorItem) {
            let cx = anchorItem.mapToItem(null, anchorItem.width / 2, 0).x;
            let ideal = Math.round(cx - contentWidth / 2);
            return Math.max(edgePad, Math.min(barWidth - edgePad - contentWidth, ideal));
        }
        if (alignRight) {
            return Math.max(edgePad, barWidth - rightOffset - contentWidth);
        }
        return Math.round((barWidth - contentWidth) / 2);
    }

    function recalcPosition() {
        if (!anchorItem) return;
        let cx = anchorItem.mapToItem(null, anchorItem.width / 2, 0).x;
        let ideal = Math.round(cx - contentWidth / 2);
        bodyLeft = Math.max(edgePad, Math.min(barWidth - edgePad - contentWidth, ideal));
    }

    readonly property int leftGap: Math.max(0, bodyLeft)
    readonly property int rightGap: Math.max(0, barWidth - (bodyLeft + contentWidth))
    readonly property int leftShoulderW: Math.min(shoulderSize, leftGap)
    readonly property int rightShoulderW: Math.min(shoulderSize, rightGap)
    readonly property int leftShoulderH: leftShoulderW
    readonly property int rightShoulderH: rightShoulderW

    property real progress: open ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: drawer.open ? Theme.animEnter : Theme.animExit
            easing.type: Easing.BezierSpline
            easing.bezierCurve: drawer.open ? Theme.curveEnter : Theme.curveExit
        }
    }

    // Outer concave shoulders evolve smoothly across the very first 14px drawn down
    readonly property real drawnHeight: drawer.progress * drawer.contentHeight
    readonly property real shoulderScale: Math.max(0.0, Math.min(1.0, drawnHeight / 14.0))

    onOpenChanged: if (open) recalcPosition()

    // Constant-height Wayland surface overlapping the top bar's 1px bottom border so shoulders fuse seamlessly
    visible: open || progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins {
        top: Theme.barHeight - Theme.borderWidth
        right: Math.max(0, rightGap - rightShoulderW)
    }

    implicitWidth: contentWidth + leftShoulderW + rightShoulderW
    implicitHeight: contentHeight + Theme.borderWidth
    color: "transparent"

    WlrLayershell.namespace: "quickshell:drawer"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (open && holdsKeyboardFocus)
        ? WlrKeyboardFocus.Exclusive
        : (open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)

    // Covers the top bar's 1px bottom border directly across the drawer opening (no seam)
    Rectangle {
        x: drawer.leftShoulderW
        y: 0
        width: drawer.contentWidth
        height: Theme.borderWidth
        color: Theme.bgSurface
        visible: drawer.progress > 0.001
        z: 2
    }

    // Pinned left concave outer shoulder — concentric filled quarter-circles for a crisp, unclipped 1px border
    Shape {
        id: leftSh
        readonly property real b: Theme.borderWidth
        readonly property real lw: drawer.leftShoulderW
        readonly property real sh: drawer.leftShoulderH
        width: leftSh.lw + leftSh.b
        height: leftSh.sh + leftSh.b
        anchors.left: parent.left
        anchors.top: parent.top
        visible: drawer.leftShoulderW > 0 && drawer.shoulderScale > 0.001
        z: 2
        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
        transformOrigin: Item.TopRight
        scale: drawer.shoulderScale

        // Outer border band (meets top bar bottom 1px row & bodyRect left 1px column seamlessly)
        ShapePath {
            fillColor: Theme.borderBar
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: leftSh.lw + leftSh.b; y: 0 }
            PathLine { x: leftSh.lw + leftSh.b; y: leftSh.sh + leftSh.b }
            PathLine { x: leftSh.lw; y: leftSh.sh + leftSh.b }
            PathArc {
                x: 0; y: leftSh.b
                radiusX: leftSh.lw; radiusY: leftSh.sh
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
        // Inner bgSurface fill (concentric radius + b leaves an exact uniform 1px border curve)
        ShapePath {
            fillColor: Theme.bgSurface
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: leftSh.lw + leftSh.b; y: 0 }
            PathLine { x: leftSh.lw + leftSh.b; y: leftSh.sh + leftSh.b }
            PathArc {
                x: 0; y: 0
                radiusX: leftSh.lw + leftSh.b; radiusY: leftSh.sh + leftSh.b
                direction: PathArc.Counterclockwise
            }
        }
    }

    // Pinned right concave outer shoulder — exact mirror with uniform 1px concentric border
    Shape {
        id: rightSh
        readonly property real b: Theme.borderWidth
        readonly property real rw: drawer.rightShoulderW
        readonly property real sh: drawer.rightShoulderH
        width: rightSh.rw + rightSh.b
        height: rightSh.sh + rightSh.b
        anchors.right: parent.right
        anchors.top: parent.top
        visible: drawer.rightShoulderW > 0 && drawer.shoulderScale > 0.001
        z: 2
        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
        transformOrigin: Item.TopLeft
        scale: drawer.shoulderScale

        // Outer border band
        ShapePath {
            fillColor: Theme.borderBar
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: rightSh.rw + rightSh.b; y: 0 }
            PathLine { x: rightSh.rw + rightSh.b; y: rightSh.b }
            PathArc {
                x: rightSh.b; y: rightSh.sh + rightSh.b
                radiusX: rightSh.rw; radiusY: rightSh.sh
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: rightSh.sh + rightSh.b }
            PathLine { x: 0; y: 0 }
        }
        // Inner bgSurface fill
        ShapePath {
            fillColor: Theme.bgSurface
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: rightSh.rw + rightSh.b; y: 0 }
            PathArc {
                x: 0; y: rightSh.sh + rightSh.b
                radiusX: rightSh.rw + rightSh.b; radiusY: rightSh.sh + rightSh.b
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }

    // Clipped curtain box for the main drawer body (starts directly below the top bar's 1px border row)
    Item {
        id: clipBox
        z: 1
        anchors.top: parent.top
        anchors.topMargin: Theme.borderWidth
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: drawer.leftShoulderW
        anchors.rightMargin: drawer.rightShoulderW
        clip: true

        Rectangle {
            id: bodyRect
            width: parent.width
            height: drawer.contentHeight + Theme.borderWidth
            color: Theme.bgSurface
            border.width: Theme.borderWidth
            border.color: Theme.borderBar
            antialiasing: true
            bottomLeftRadius: Theme.radiusPopup
            bottomRightRadius: Theme.radiusPopup
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4

            transform: Translate {
                y: (drawer.progress - 1.0) * drawer.contentHeight - Theme.borderWidth
            }

            focus: drawer.open
            Keys.onEscapePressed: drawer.escapePressed()

            TapHandler {
                grabPermissions: PointerHandler.TakeOverForbidden
                onPressedChanged: if (pressed) drawer.activated()
            }

            Item {
                id: innerSlot
                anchors.fill: parent
                anchors.topMargin: Theme.borderWidth
            }
        }
    }
}
