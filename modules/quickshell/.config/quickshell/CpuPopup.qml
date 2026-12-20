import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

DrawerShell {
    id: cpuDrawer
    property int cpuPercent: 0
    property string ramText: "0.0 / 24.0 GB"
    property int ramPercent: 0

    property string cpuModel: "CPU"
    property string cpuTemp: "--°C"
    property string loadAvg: "--"
    property string uptimeStr: ""
    property string gpuName: "GPU"
    property int gpuPercent: 0
    property string gpuTemp: "--°C"
    property string gpuVram: "--"
    property string diskText: "--"
    property int diskPercent: 0
    property var topProcs: []
    property var cpuHistory: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var prevCores: []
    property var corePcts: []

    contentWidth: 272
    contentHeight: 312
    alignRight: true
    rightOffset: 4

    onCpuPercentChanged: {
        let next = cpuHistory.slice(1);
        next.push(cpuPercent);
        cpuHistory = next;
    }

    Process {
        id: detailProc
        command: ["sh", "-c", "model=$(awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo | sed -E 's/.*Core\\(TM\\) //; s/ CPU.*//'); temp=$(sensors 2>/dev/null | awk '/Package id 0:/{gsub(/[+°C]/,\"\",$4); printf \"%.0f°C\", $4; exit}'); load=$(awk '{print $1}' /proc/loadavg); up=$(awk '{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); if(d>0) printf \"%dd %dh\", d, h; else if(h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime); gpu=$(nvidia-smi --query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -n1 | awk -F', ' '{gsub(/NVIDIA GeForce /,\"\",$1); printf \"%s\\037%d\\037%.0f°C\\037%s / %s MB\", $1, $2, $3, $4, $5}'); disk=$(df -h / | awk 'NR==2{gsub(/%/,\"\",$5); printf \"%s / %s\\037%d\", $3, $2, $5}'); procs=$(ps -eo comm,%cpu,%mem --sort=-%cpu --no-headers | head -n 5 | awk '{printf \"%s~%s%%~%s%%;\", $1, $2, $3}'); cores=$(awk '/^cpu[0-9]+ /{printf \"%s,%s;\", $2+$3+$4+$7+$8, $5+$6}' /proc/stat); printf '%s\\037%s\\037%s\\037%s\\037%s\\037%s\\037%s\\037%s' \"${model:-CPU}\" \"${temp:---°C}\" \"${load:---}\" \"$up\" \"${gpu:-GPU\\0370\\037--°C\\037--}\" \"${disk:---\\0370}\" \"$procs\" \"$cores\""]
        stdout: SplitParser {
            onRead: data => {
                let p = data.trim().split("\x1f");
                if (p.length >= 12) {
                    cpuDrawer.cpuModel = p[0] || "CPU";
                    cpuDrawer.cpuTemp = p[1] || "--°C";
                    cpuDrawer.loadAvg = p[2] || "--";
                    cpuDrawer.uptimeStr = p[3] || "";
                    cpuDrawer.gpuName = p[4] || "GPU";
                    cpuDrawer.gpuPercent = parseInt(p[5]) || 0;
                    cpuDrawer.gpuTemp = p[6] || "--°C";
                    cpuDrawer.gpuVram = p[7] || "--";
                    cpuDrawer.diskText = p[8] || "--";
                    cpuDrawer.diskPercent = parseInt(p[9]) || 0;
                    cpuDrawer.topProcs = (p[10] || "").split(";").filter(s => s.length > 0).map(s => {
                        let cols = s.split("~");
                        return { name: cols[0] || "", cpu: cols[1] || "0%", mem: cols[2] || "0%" };
                    });
                    let cur = (p[11] || "").split(";").filter(s => s.length > 0).map(s => {
                        let kv = s.split(",");
                        return { busy: parseFloat(kv[0]) || 0, idle: parseFloat(kv[1]) || 0 };
                    });
                    if (cpuDrawer.prevCores.length === cur.length && cur.length > 0) {
                        let pcts = [];
                        for (let i = 0; i < cur.length; i++) {
                            let dB = cur[i].busy - cpuDrawer.prevCores[i].busy;
                            let dI = cur[i].idle - cpuDrawer.prevCores[i].idle;
                            let dT = dB + dI;
                            pcts.push(dT > 0 ? Math.max(0, Math.min(100, Math.round((dB * 100) / dT))) : 0);
                        }
                        cpuDrawer.corePcts = pcts;
                    } else if (cpuDrawer.corePcts.length !== cur.length) {
                        cpuDrawer.corePcts = cur.map(() => 0);
                    }
                    cpuDrawer.prevCores = cur;
                }
            }
        }
    }

    Timer {
        interval: 2000
        running: cpuDrawer.open
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!detailProc.running) detailProc.running = true
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 7

        // Header + Hero CPU %
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: cpuDrawer.cpuModel
                    color: Theme.fgPrimary
                    font.family: Theme.uiFont
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.textMd
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: cpuDrawer.cpuTemp + "  Load " + cpuDrawer.loadAvg + (cpuDrawer.uptimeStr ? "  Up " + cpuDrawer.uptimeStr : "")
                    color: Theme.fgMuted
                    font.family: Theme.uiFont
                    font.pixelSize: Theme.textXs
                    font.features: ({ "tnum": 1 })
                }
            }

            Text {
                text: cpuDrawer.cpuPercent + "%"
                color: Theme.fgPrimary
                font.family: Theme.uiFont
                font.weight: Font.DemiBold
                font.pixelSize: Theme.textHero
                font.features: ({ "tnum": 1 })
            }
        }

        // Clean 24-bar CPU Sparkline
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            spacing: 2
            Repeater {
                model: cpuDrawer.cpuHistory
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: Math.max(2, Math.round(parent.height * Math.min(1, modelData / 100.0)))
                        radius: Theme.radiusXs
                        color: Theme.accent
                        opacity: 0.35 + 0.65 * (index / 23.0)
                    }
                }
            }
        }

        // Per-Thread Live CPU Activity Bars (all logical cores)
        ColumnLayout {
            visible: cpuDrawer.corePcts.length > 0
            Layout.fillWidth: true
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 16
                spacing: 3
                Repeater {
                    model: cpuDrawer.corePcts
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radiusHair
                        color: Theme.bgElevated
                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: Math.max(1, Math.round(parent.height * Math.min(1, modelData / 100.0)))
                            radius: Theme.radiusHair
                            color: modelData >= 80 ? Theme.statusErr : Theme.accent
                        }
                    }
                }
            }
        }

        // Memory, GPU, Disk Bars
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            ColumnLayout {
                Layout.fillWidth: true; spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Memory"; color: Theme.fgMuted; font.family: Theme.uiFont; font.pixelSize: Theme.textSm; Layout.fillWidth: true }
                    Text { text: cpuDrawer.ramText + "  " + cpuDrawer.ramPercent + "%"; color: Theme.fgPrimary; font.family: Theme.uiFont; font.pixelSize: Theme.textSm; font.features: ({ "tnum": 1 }) }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 4; radius: Theme.radiusBar; color: Theme.bgElevated
                    Rectangle {
                        width: Math.round(parent.width * Math.min(1, cpuDrawer.ramPercent / 100.0))
                        height: parent.height; radius: Theme.radiusBar; color: Theme.accentCyan
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 4
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Text { text: cpuDrawer.gpuName; color: Theme.fgMuted; font.family: Theme.uiFont; font.pixelSize: Theme.textSm; Layout.fillWidth: true; elide: Text.ElideRight }
                    Text { text: cpuDrawer.gpuTemp + "  " + cpuDrawer.gpuPercent + "%  " + cpuDrawer.gpuVram; color: Theme.fgPrimary; font.family: Theme.uiFont; font.pixelSize: Theme.textSm; font.features: ({ "tnum": 1 }) }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 4; radius: Theme.radiusBar; color: Theme.bgElevated
                    Rectangle {
                        width: Math.round(parent.width * Math.min(1, cpuDrawer.gpuPercent / 100.0))
                        height: parent.height; radius: Theme.radiusBar; color: Theme.accent
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Root /"; color: Theme.fgMuted; font.family: Theme.uiFont; font.pixelSize: Theme.textSm; Layout.fillWidth: true }
                    Text { text: cpuDrawer.diskText + "  " + cpuDrawer.diskPercent + "%"; color: Theme.fgPrimary; font.family: Theme.uiFont; font.pixelSize: Theme.textSm; font.features: ({ "tnum": 1 }) }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 4; radius: Theme.radiusBar; color: Theme.bgElevated
                    Rectangle {
                        width: Math.round(parent.width * Math.min(1, cpuDrawer.diskPercent / 100.0))
                        height: parent.height; radius: Theme.radiusBar; color: Theme.statusOk
                    }
                }
            }
        }

        // Top 5 Processes (self-contained, no external top app)
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                Text { text: "Processes"; color: Theme.fgDim; font.family: Theme.uiFont; font.weight: Font.Medium; font.pixelSize: Theme.textXs; Layout.fillWidth: true }
                Text { text: "CPU"; color: Theme.fgDim; font.family: Theme.uiFont; font.weight: Font.Medium; font.pixelSize: Theme.textXs; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight }
                Text { text: "MEM"; color: Theme.fgDim; font.family: Theme.uiFont; font.weight: Font.Medium; font.pixelSize: Theme.textXs; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight }
            }

            Repeater {
                model: cpuDrawer.topProcs
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: modelData.name
                        color: Theme.fgPrimary
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.textSm
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: modelData.cpu
                        color: Theme.fgMuted
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                        Layout.preferredWidth: 46
                        horizontalAlignment: Text.AlignRight
                    }
                    Text {
                        text: modelData.mem
                        color: Theme.fgDim
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                        Layout.preferredWidth: 46
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }

        // Minimal developer-driven link to launch system monitor in terminal
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "See more"
            color: Theme.fgPrimary
            opacity: monMa.containsMouse ? 1.0 : 0.7
            Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
            font.family: Theme.uiFont
            font.weight: Font.Medium
            font.pixelSize: Theme.textXs

            MouseArea {
                id: monMa
                anchors.fill: parent
                anchors.margins: -3
                hoverEnabled: true
                onClicked: {
                    cpuDrawer.open = false;
                    Quickshell.execDetached(["ghostty", "--title=btop", "-e", "btop"]);
                }
            }
        }
    }
}
