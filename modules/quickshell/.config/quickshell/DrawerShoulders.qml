import QtQuick
import QtQuick.Shapes

// Shared top seam cover + left/right concave outer shoulders for top-edge drawers and notification toasts.
// Always shown whenever active (including when the top bar is hidden or fullscreen) so outer corner
// roundness is preserved seamlessly against both the top bar and the top edge of the screen.
Item {
    id: root
    property int leftShoulderW: Theme.radiusFillet
    property int rightShoulderW: Theme.radiusFillet
    property int leftShoulderH: leftShoulderW
    property int rightShoulderH: rightShoulderW
    property real shoulderScale: 1.0
    property bool active: true

    readonly property real b: Theme.borderWidth
    readonly property bool showShoulders: root.active && root.shoulderScale > 0.001

    anchors.left: parent.left
    anchors.right: parent.right
    height: Math.max(root.leftShoulderH, root.rightShoulderH) + root.b
    z: 2

    // Covers the top bar's 1px bottom border (or top edge seam) across the body opening
    Rectangle {
        x: root.leftShoulderW
        y: 0
        width: Math.max(0, root.width - root.leftShoulderW - root.rightShoulderW)
        height: root.b
        color: Theme.bgSurface
        visible: root.active
    }

    // Left concave outer shoulder — concentric filled quarter-circles for a crisp, unclipped 1px border
    Shape {
        id: leftSh
        readonly property real lw: root.leftShoulderW
        readonly property real sh: root.leftShoulderH
        width: leftSh.lw + root.b
        height: leftSh.sh + root.b
        anchors.left: parent.left
        anchors.top: parent.top
        visible: root.showShoulders && root.leftShoulderW > 0
        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
        transformOrigin: Item.TopRight
        scale: root.shoulderScale

        // Outer border band (meets top bar bottom 1px row & bodyRect left 1px column seamlessly)
        ShapePath {
            fillColor: Theme.borderBar
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: leftSh.lw + root.b; y: 0 }
            PathLine { x: leftSh.lw + root.b; y: leftSh.sh + root.b }
            PathLine { x: leftSh.lw; y: leftSh.sh + root.b }
            PathArc {
                x: 0; y: root.b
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
            PathLine { x: leftSh.lw + root.b; y: 0 }
            PathLine { x: leftSh.lw + root.b; y: leftSh.sh + root.b }
            PathArc {
                x: 0; y: 0
                radiusX: leftSh.lw + root.b; radiusY: leftSh.sh + root.b
                direction: PathArc.Counterclockwise
            }
        }
    }

    // Right concave outer shoulder — exact mirror with uniform 1px concentric border
    Shape {
        id: rightSh
        readonly property real rw: root.rightShoulderW
        readonly property real sh: root.rightShoulderH
        width: rightSh.rw + root.b
        height: rightSh.sh + root.b
        anchors.right: parent.right
        anchors.top: parent.top
        visible: root.showShoulders && root.rightShoulderW > 0
        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
        transformOrigin: Item.TopLeft
        scale: root.shoulderScale

        // Outer border band
        ShapePath {
            fillColor: Theme.borderBar
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: rightSh.rw + root.b; y: 0 }
            PathLine { x: rightSh.rw + root.b; y: root.b }
            PathArc {
                x: root.b; y: rightSh.sh + root.b
                radiusX: rightSh.rw; radiusY: rightSh.sh
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: rightSh.sh + root.b }
            PathLine { x: 0; y: 0 }
        }
        // Inner bgSurface fill
        ShapePath {
            fillColor: Theme.bgSurface
            strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: rightSh.rw + root.b; y: 0 }
            PathArc {
                x: 0; y: rightSh.sh + root.b
                radiusX: rightSh.rw + root.b; radiusY: rightSh.sh + root.b
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }
}
