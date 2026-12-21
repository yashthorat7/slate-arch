import QtQuick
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
    property real barEdgeY: Theme.barHeight - Theme.borderWidth
    property bool holdsKeyboardFocus: false
    signal escapePressed()
    signal activated()
    default property alias body: innerSlot.data

    readonly property int shoulderSize: Theme.radiusFillet

    // Computed position anchored to the center of anchorItem, clamped inside [edgePad, barWidth - edgePad].
    // Preserves the last valid bodyLeft if barWidth or anchorItem geometry is transiently 0.
    property int bodyLeft: Math.round(((screen ? screen.width : 1920) - contentWidth) / 2)

    function recalcPosition() {
        let bw = barWidth > 0 ? barWidth : (screen ? screen.width : 1920);
        if (bw < contentWidth) return;
        if (anchorItem) {
            if (anchorItem.width <= 0) return;
            let cx = anchorItem.mapToItem(null, anchorItem.width / 2, 0).x;
            if (cx <= 0) return;
            let ideal = Math.round(cx - contentWidth / 2);
            bodyLeft = Math.max(edgePad, Math.min(bw - edgePad - contentWidth, ideal));
            return;
        }
        if (alignRight) {
            bodyLeft = Math.max(edgePad, bw - rightOffset - contentWidth);
            return;
        }
        bodyLeft = Math.round((bw - contentWidth) / 2);
    }

    Component.onCompleted: recalcPosition()
    onContentWidthChanged: recalcPosition()
    onBarWidthChanged: recalcPosition()
    onAnchorItemChanged: recalcPosition()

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

    // Fixed Wayland surface anchored at top: 0 (never unmaps/remaps or drops focus grab on bar toggle or workspace switch).
    // Input mask excludes the transparent top-bar strip when barEdgeY > 0 so top-bar clicks pass straight through.
    visible: open || progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins {
        top: 0
        right: Math.max(0, rightGap - rightShoulderW)
    }

    implicitWidth: contentWidth + leftShoulderW + rightShoulderW
    implicitHeight: contentHeight + Theme.barHeight
    color: "transparent"

    mask: Region {
        item: maskRegion
    }

    Item {
        id: maskRegion
        x: 0
        // Only change input region at endpoints (not 60x/sec mid-slide) to avoid wl_surface.set_input_region lag
        y: drawer.barEdgeY > 0 ? (Theme.barHeight - Theme.borderWidth) : 0
        width: drawer.implicitWidth
        height: drawer.barEdgeY > 0 ? (drawer.contentHeight + Theme.borderWidth) : drawer.contentHeight
    }

    WlrLayershell.namespace: "quickshell:drawer"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (open && holdsKeyboardFocus)
        ? WlrKeyboardFocus.Exclusive
        : (open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)

    // Shared top seam cover + left/right concave outer shoulders locked 1:1 to barEdgeY
    DrawerShoulders {
        y: drawer.barEdgeY
        leftShoulderW: drawer.leftShoulderW
        rightShoulderW: drawer.rightShoulderW
        leftShoulderH: drawer.leftShoulderH
        rightShoulderH: drawer.rightShoulderH
        shoulderScale: drawer.shoulderScale
        active: drawer.progress > 0.001
    }

    // Clipped curtain box for the main drawer body (starts directly below the top bar's 1px border row)
    Item {
        id: clipBox
        z: 1
        anchors.top: parent.top
        anchors.topMargin: drawer.barEdgeY + Theme.borderWidth
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: drawer.leftShoulderW
        anchors.rightMargin: drawer.rightShoulderW
        height: drawer.contentHeight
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
