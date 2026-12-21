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
    property var allProcs: []
    property string sortBy: "cpu"
    property var cpuHistory: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var prevCores: []
    property var corePcts: []

    contentWidth: 272
    contentHeight: mainCol.implicitHeight + 12
    alignRight: true
    rightOffset: 4

    function updateTopProcs() {
        let arr = allProcs.slice();
        if (sortBy === "mem") {
            arr.sort((a, b) => b.rssKb - a.rssKb || b.cpuVal - a.cpuVal);
        } else {
            arr.sort((a, b) => b.cpuVal - a.cpuVal || b.rssKb - a.rssKb);
        }
        topProcs = arr.slice(0, 6);
    }

    onSortByChanged: updateTopProcs()

    onCpuPercentChanged: {
        let next = cpuHistory.slice(1);
        next.push(cpuPercent);
        cpuHistory = next;
    }

    Process {
        id: detailProc
        command: ["sh", "-c", "model=$(awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo | sed -E 's/.*Core\\(TM\\) //; s/ CPU.*//'); temp=$(sensors 2>/dev/null | awk '/Package id 0:/{gsub(/[+°C]/,\"\",$4); printf \"%.0f°C\", $4; exit}'); load=$(awk '{print $1}' /proc/loadavg); up=$(awk '{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); if(d>0) printf \"%dd %dh\", d, h; else if(h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime); gpu=$(nvidia-smi --query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -n1 | awk -F', ' '{gsub(/NVIDIA GeForce /,\"\",$1); printf \"%s\\037%d\\037%.0f°C\\037%s / %s MB\", $1, $2, $3, $4, $5}'); disk=$(df -h / | awk 'NR==2{gsub(/%/,\"\",$5); printf \"%s / %s\\037%d\", $3, $2, $5}'); ncores=$(nproc 2>/dev/null || echo 1); procs=$(ps -eo %cpu,rss,comm --no-headers | awk -v nc=\"$ncores\" '{cpu=$1+0; rss=$2+0; $1=\"\"; $2=\"\"; sub(/^[[:space:]]+/,\"\"); name=$0; if(name==\"\") next; gsub(/[~;\\037]/,\" \",name); c[name]+=cpu; r[name]+=rss; n[name]++} END{for(k in c){printf \"%s~%.1f~%.0f~%d;\", k, c[k]/nc, r[k], n[k]}}'); cores=$(awk '/^cpu[0-9]+ /{printf \"%s,%s;\", $2+$3+$4+$7+$8, $5+$6}' /proc/stat); printf '%s\\037%s\\037%s\\037%s\\037%s\\037%s\\037%s\\037%s' \"${model:-CPU}\" \"${temp:---°C}\" \"${load:---}\" \"$up\" \"${gpu:-GPU\\0370\\037--°C\\037--}\" \"${disk:---\\0370}\" \"$procs\" \"$cores\""]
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
                    cpuDrawer.allProcs = (p[10] || "").split(";").filter(s => s.length > 0).map(s => {
                        let cols = s.split("~");
                        let cpuVal = parseFloat(cols[1]) || 0;
                        let rssKb = parseFloat(cols[2]) || 0;
                        let count = parseInt(cols[3]) || 1;
                        let memMb = rssKb / 1024.0;
                        let memStr = memMb >= 1024 ? (memMb / 1024.0).toFixed(1) + "G" : Math.round(memMb) + "M";
                        return {
                            name: cols[0] || "",
                            cpuVal: cpuVal,
                            cpu: cpuVal.toFixed(1) + "%",
                            rssKb: rssKb,
                            mem: memStr,
                            count: count
                        };
                    });
                    cpuDrawer.updateTopProcs();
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
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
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

        // Top 6 Consolidated Apps (grouped by program name, click CPU/MEM to sort)
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: "Apps"
                    color: Theme.fgDim
                    font.family: Theme.uiFont
                    font.weight: Font.Medium
                    font.pixelSize: Theme.textXs
                    Layout.fillWidth: true
                }
                Text {
                    text: "CPU"
                    color: cpuDrawer.sortBy === "cpu" ? Theme.accent : (cpuSortMa.containsMouse ? Theme.fgPrimary : Theme.fgDim)
                    font.family: Theme.uiFont
                    font.weight: cpuDrawer.sortBy === "cpu" ? Font.DemiBold : Font.Medium
                    font.pixelSize: Theme.textXs
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                    MouseArea {
                        id: cpuSortMa
                        anchors.fill: parent
                        anchors.margins: -3
                        hoverEnabled: true
                        onClicked: cpuDrawer.sortBy = "cpu"
                    }
                }
                Text {
                    text: "MEM"
                    color: cpuDrawer.sortBy === "mem" ? Theme.accent : (memSortMa.containsMouse ? Theme.fgPrimary : Theme.fgDim)
                    font.family: Theme.uiFont
                    font.weight: cpuDrawer.sortBy === "mem" ? Font.DemiBold : Font.Medium
                    font.pixelSize: Theme.textXs
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                    MouseArea {
                        id: memSortMa
                        anchors.fill: parent
                        anchors.margins: -3
                        hoverEnabled: true
                        onClicked: cpuDrawer.sortBy = "mem"
                    }
                }
            }

            Repeater {
                model: cpuDrawer.topProcs
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: modelData.name
                            color: Theme.fgPrimary
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.textSm
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: modelData.count > 1
                            text: "×" + modelData.count
                            color: Theme.fgDim
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.textXs
                            font.features: ({ "tnum": 1 })
                        }
                    }
                    Text {
                        text: modelData.cpu
                        color: cpuDrawer.sortBy === "cpu" ? Theme.fgPrimary : Theme.fgMuted
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                        Layout.preferredWidth: 44
                        horizontalAlignment: Text.AlignRight
                    }
                    Text {
                        text: modelData.mem
                        color: cpuDrawer.sortBy === "mem" ? Theme.fgPrimary : Theme.fgDim
                        font.family: Theme.uiFont
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                        Layout.preferredWidth: 44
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
