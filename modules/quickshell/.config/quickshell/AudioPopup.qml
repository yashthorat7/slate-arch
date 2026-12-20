import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

DrawerShell {
    id: audioDrawer
    signal setVolumeRequested(real val)
    signal toggleMuteRequested()

    readonly property var allNodes: Pipewire.nodes ? Pipewire.nodes.values : []
    readonly property var sinks: allNodes.filter(n => n && n.audio && n.isSink && !n.isStream)
    readonly property var sources: allNodes.filter(n => n && n.audio && !n.isSink && !n.isStream)
    readonly property var streams: allNodes.filter(n => n && n.audio && n.isSink && n.isStream)
    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource

    readonly property real masterVol: (defaultSink && defaultSink.audio && !isNaN(defaultSink.audio.volume)) ? defaultSink.audio.volume : 0
    readonly property bool masterMuted: (defaultSink && defaultSink.audio) ? defaultSink.audio.muted : false
    readonly property real micVol: (defaultSource && defaultSource.audio && !isNaN(defaultSource.audio.volume)) ? defaultSource.audio.volume : 0
    readonly property bool micMuted: (defaultSource && defaultSource.audio) ? defaultSource.audio.muted : false

    function volIcon(v, m) {
        if (m || v <= 0.001) return "volume-x";
        if (v <= 0.15) return "volume";
        if (v <= 0.55) return "volume-1";
        return "volume-2";
    }

    function nodeLabel(n) {
        if (!n) return "Unknown";
        let props = n.properties || {};
        return props["node.description"] || props["application.name"] || n.description || n.name || "Unknown";
    }

    PwObjectTracker {
        objects: {
            let list = [];
            if (audioDrawer.defaultSink) list.push(audioDrawer.defaultSink);
            if (audioDrawer.defaultSource) list.push(audioDrawer.defaultSource);
            return list.concat(audioDrawer.sinks).concat(audioDrawer.sources).concat(audioDrawer.streams);
        }
    }

    contentWidth: 272
    contentHeight: 420 > mainCol.implicitHeight + 12 ? (mainCol.implicitHeight + 12) : 420
    alignRight: true
    rightOffset: 4

    Flickable {
        anchors.fill: parent
        anchors.margins: 6
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: mainCol
            width: parent.width
            spacing: 8

            // Master Output
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Item {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        SvgIcon {
                            anchors.centerIn: parent
                            name: audioDrawer.volIcon(audioDrawer.masterVol, audioDrawer.masterMuted)
                            size: 15
                            color: audioDrawer.masterMuted ? Theme.fgMuted : Theme.fgPrimary
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: audioDrawer.toggleMuteRequested()
                        }
                    }
                    Text {
                        text: "Output"
                        color: Theme.fgPrimary
                        font.family: Theme.uiFont
                        font.weight: Font.DemiBold
                        font.pixelSize: Theme.textMd
                        Layout.fillWidth: true
                    }
                    Text {
                        text: audioDrawer.masterMuted ? "0%" : (Math.round(audioDrawer.masterVol * 100) + "%")
                        color: Theme.fgMuted
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        radius: Theme.radiusBar
                        color: Theme.bgElevated
                        Rectangle {
                            width: audioDrawer.masterMuted ? 0 : Math.round(parent.width * Math.max(0, Math.min(1, audioDrawer.masterVol)))
                            height: parent.height
                            radius: Theme.radiusBar
                            color: Theme.accent
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        function apply(mx) { audioDrawer.setVolumeRequested(Math.max(0, Math.min(1, mx / width))); }
                        onPressed: mouse => apply(mouse.x)
                        onPositionChanged: mouse => { if (pressed) apply(mouse.x); }
                    }
                }

                // Output Device Selector
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Repeater {
                        model: audioDrawer.sinks
                        Rectangle {
                            required property var modelData
                            readonly property bool isCurrent: audioDrawer.defaultSink && audioDrawer.defaultSink.id === modelData.id
                            Layout.fillWidth: true
                            Layout.preferredHeight: 24
                            color: "transparent"
                            opacity: (isCurrent || sinkMa.containsMouse) ? 1.0 : 0.65
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 2
                                anchors.rightMargin: 2
                                spacing: 7
                                Rectangle {
                                    Layout.preferredWidth: 5
                                    Layout.preferredHeight: 5
                                    radius: 2.5
                                    color: isCurrent ? Theme.accent : "transparent"
                                }
                                Text {
                                    text: audioDrawer.nodeLabel(modelData)
                                    color: isCurrent ? Theme.fgPrimary : Theme.fgMuted
                                    font.family: Theme.uiFont
                                    font.weight: isCurrent ? Font.Medium : Font.Normal
                                    font.pixelSize: Theme.textSm
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: sinkMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    Pipewire.preferredDefaultAudioSink = modelData;
                                    Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)]);
                                }
                            }
                        }
                    }
                }
            }

            // Input / Microphone
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Item {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        SvgIcon {
                            anchors.centerIn: parent
                            name: audioDrawer.micMuted ? "mic-off" : "mic"
                            size: 15
                            color: audioDrawer.micMuted ? Theme.fgMuted : Theme.fgPrimary
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                let next = !audioDrawer.micMuted;
                                if (audioDrawer.defaultSource && audioDrawer.defaultSource.audio) {
                                    audioDrawer.defaultSource.audio.muted = next;
                                } else {
                                    Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", next ? "1" : "0"]);
                                }
                            }
                        }
                    }
                    Text {
                        text: "Input"
                        color: Theme.fgPrimary
                        font.family: Theme.uiFont
                        font.weight: Font.DemiBold
                        font.pixelSize: Theme.textMd
                        Layout.fillWidth: true
                    }
                    Text {
                        text: audioDrawer.micMuted ? "0%" : (Math.round(audioDrawer.micVol * 100) + "%")
                        color: Theme.fgMuted
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        radius: Theme.radiusBar
                        color: Theme.bgElevated
                        Rectangle {
                            width: audioDrawer.micMuted ? 0 : Math.round(parent.width * Math.max(0, Math.min(1, audioDrawer.micVol)))
                            height: parent.height
                            radius: Theme.radiusBar
                            color: Theme.accent
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        function apply(mx) {
                            let v = Math.max(0, Math.min(1, mx / width));
                            if (audioDrawer.defaultSource && audioDrawer.defaultSource.audio) {
                                audioDrawer.defaultSource.audio.muted = false;
                                audioDrawer.defaultSource.audio.volume = v;
                            }
                            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SOURCE@", v.toFixed(2)]);
                        }
                        onPressed: mouse => apply(mouse.x)
                        onPositionChanged: mouse => { if (pressed) apply(mouse.x); }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    visible: audioDrawer.sources.length > 1
                    Repeater {
                        model: audioDrawer.sources
                        Rectangle {
                            required property var modelData
                            readonly property bool isCurrent: audioDrawer.defaultSource && audioDrawer.defaultSource.id === modelData.id
                            Layout.fillWidth: true
                            Layout.preferredHeight: 24
                            color: "transparent"
                            opacity: (isCurrent || srcMa.containsMouse) ? 1.0 : 0.65
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 2
                                anchors.rightMargin: 2
                                spacing: 7
                                Rectangle {
                                    Layout.preferredWidth: 5
                                    Layout.preferredHeight: 5
                                    radius: 2.5
                                    color: isCurrent ? Theme.accent : "transparent"
                                }
                                Text {
                                    text: audioDrawer.nodeLabel(modelData)
                                    color: isCurrent ? Theme.fgPrimary : Theme.fgMuted
                                    font.family: Theme.uiFont
                                    font.weight: isCurrent ? Font.Medium : Font.Normal
                                    font.pixelSize: Theme.textSm
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: srcMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    Pipewire.preferredDefaultAudioSource = modelData;
                                    Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)]);
                                }
                            }
                        }
                    }
                }
            }

            // Per-App Streams (only visible when applications are playing audio)
            ColumnLayout {
                visible: audioDrawer.streams.length > 0
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "Apps"
                    color: Theme.fgDim
                    font.family: Theme.uiFont
                    font.weight: Font.Medium
                    font.pixelSize: Theme.textXs
                }

                Repeater {
                    model: audioDrawer.streams
                    ColumnLayout {
                        required property var modelData
                        readonly property real sVol: (modelData.audio && !isNaN(modelData.audio.volume)) ? modelData.audio.volume : 0
                        readonly property bool sMuted: modelData.audio ? modelData.audio.muted : false
                        Layout.fillWidth: true
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            SvgIcon {
                                name: audioDrawer.volIcon(sVol, sMuted)
                                size: 13
                                color: sMuted ? Theme.statusErr : Theme.fgMuted
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (modelData.audio) modelData.audio.muted = !modelData.audio.muted
                                }
                            }
                            Text {
                                text: audioDrawer.nodeLabel(modelData)
                                color: Theme.fgPrimary
                                font.family: Theme.uiFont
                                font.pixelSize: Theme.textSm
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: sMuted ? "Muted" : (Math.round(sVol * 100) + "%")
                                color: sMuted ? Theme.statusErr : Theme.fgMuted
                                font.family: Theme.uiFont
                                font.pixelSize: Theme.textXs
                                font.features: ({ "tnum": 1 })
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 12
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 3
                                radius: Theme.radiusHair
                                color: Theme.bgElevated
                                Rectangle {
                                    width: Math.round(parent.width * Math.max(0, Math.min(1, sVol)))
                                    height: parent.height
                                    radius: Theme.radiusHair
                                    color: sMuted ? Theme.statusErr : Theme.accent
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                function apply(mx) {
                                    if (!modelData.audio) return;
                                    let v = Math.max(0, Math.min(1, mx / width));
                                    modelData.audio.muted = false;
                                    modelData.audio.volume = v;
                                }
                                onPressed: mouse => apply(mouse.x)
                                onPositionChanged: mouse => { if (pressed) apply(mouse.x); }
                            }
                        }
                    }
                }
            }
        }
    }
}
