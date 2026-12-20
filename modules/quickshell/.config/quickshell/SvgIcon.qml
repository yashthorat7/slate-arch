import QtQuick
import QtQuick.Effects

Item {
    id: root
    property string name: ""
    property int size: 14
    property color color: Theme.fgPrimary

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Image {
        id: srcImg
        anchors.fill: parent
        source: root.name.length > 0 ? Qt.resolvedUrl("icons/" + root.name + ".svg") : ""
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        smooth: true
        mipmap: true
        visible: false
    }

    MultiEffect {
        anchors.fill: srcImg
        source: srcImg
        colorization: 1.0
        colorizationColor: root.color
    }
}
