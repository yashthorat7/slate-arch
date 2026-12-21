import QtQuick
import QtQuick.Layouts

DrawerShell {
    id: cal
    property date now: new Date()

    // Mode: "clock" | "timer" | "sw" | "alarm"
    property string mode: "clock"

    // Background-owned timer / stopwatch / alarm state from shell.qml
    property int timerDurationSec: 300
    property int timerRemainingSec: 300
    property bool timerRunning: false
    property bool timerDoneFlash: false

    property bool swRunning: false
    property real swElapsedMs: 0
    property var swLaps: []

    property var alarms: []

    signal setTimerSecondsRequested(int sec)
    signal toggleTimerRequested()
    signal resetTimerRequested()
    signal toggleStopwatchRequested()
    signal lapStopwatchRequested()
    signal resetStopwatchRequested()
    signal addAlarmRequested(int hour24, int minute)
    signal toggleAlarmRequested(var alarmId)
    signal deleteAlarmRequested(var alarmId)

    // Inline alarm creator state
    property int newAlarmHour12: 7
    property int newAlarmMin: 0
    property bool newAlarmPm: false

    // Stopwatch laps bottom sheet state
    property bool lapsSheetOpen: false
    property bool lapsDragActive: false
    property real lapsDragY: 0

    contentWidth: 432
    contentHeight: 236
    alignRight: false

    property int viewYear: now.getFullYear()
    property int viewMonth: now.getMonth()
    readonly property bool viewingCurrentMonth: viewYear === now.getFullYear() && viewMonth === now.getMonth()
    readonly property color sundayColor: Qt.rgba(Theme.statusErr.r, Theme.statusErr.g, Theme.statusErr.b, 0.85)

    function firstDayOffset() { return new Date(viewYear, viewMonth, 1).getDay(); }
    function daysInMonth() { return new Date(viewYear, viewMonth + 1, 0).getDate(); }
    function prevMonthDays() { return new Date(viewYear, viewMonth, 0).getDate(); }
    function hourMin12(d) {
        let h = d.getHours() % 12;
        if (h === 0) h = 12;
        let hs = (h < 10 ? "0" : "") + h;
        let ms = (d.getMinutes() < 10 ? "0" : "") + d.getMinutes();
        return hs + ":" + ms;
    }
    function fmtCountdown(sec) {
        let s = Math.max(0, Math.floor(sec));
        let m = Math.floor(s / 60);
        let r = s % 60;
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r;
    }
    function fmtStopwatch(ms) {
        let totalTenths = Math.floor(Math.max(0, ms) / 100);
        let t = totalTenths % 10;
        let totalSec = Math.floor(totalTenths / 10);
        let s = totalSec % 60;
        let m = Math.floor(totalSec / 60);
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s + "." + t;
    }
    function fmtAlarm(h24, m) {
        let h12 = h24 % 12; if (h12 === 0) h12 = 12;
        let ap = h24 >= 12 ? "PM" : "AM";
        return (h12 < 10 ? "0" : "") + h12 + ":" + (m < 10 ? "0" : "") + m + " " + ap;
    }
    function pad2(n) { return (n < 10 ? "0" : "") + n; }

    function paintActiveCanvas() {
        if (!open) return;
        if (mode === "clock") analogClock.requestPaint();
        else if (mode === "timer") timerDial.requestPaint();
        else if (mode === "sw") swDial.requestPaint();
    }

    onNowChanged: if (open && mode === "clock") analogClock.requestPaint()
    function modeTitle(m) {
        if (m === "timer") return "Timer";
        if (m === "sw") return "Stopwatch";
        if (m === "alarm") return "Alarm";
        return "Clock";
    }

    property string tipText: ""
    property Item tipAnchor: null

    Tooltip {
        anchorItem: cal.tipAnchor
        active: cal.open && cal.tipAnchor !== null && cal.tipText.length > 0
        text: cal.tipText
    }

    onOpenChanged: {
        if (open) {
            paintActiveCanvas();
        } else {
            tipAnchor = null;
            tipText = "";
            lapsSheetOpen = false;
            lapsDragActive = false;
        }
    }
    onModeChanged: {
        paintActiveCanvas();
        if (mode !== "sw") {
            lapsSheetOpen = false;
            lapsDragActive = false;
        }
    }
    onSwLapsChanged: {
        if (swLaps.length === 0) {
            lapsSheetOpen = false;
            lapsDragActive = false;
        }
    }
    onTimerRemainingSecChanged: if (open && mode === "timer") timerDial.requestPaint()
    onTimerDurationSecChanged: if (open && mode === "timer") timerDial.requestPaint()
    onTimerDoneFlashChanged: if (open && mode === "timer") timerDial.requestPaint()
    onSwElapsedMsChanged: if (open && mode === "sw") swDial.requestPaint()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        // SHARED HEADER ROW — mathematically locks Clock, mode icons, Month title, and arrows on the exact same horizontal line
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            Layout.minimumHeight: 24
            Layout.maximumHeight: 24
            spacing: 12

            // LEFT HEADER: Expanding icon+title tabs on the left (matches clock column width: 184)
            Row {
                Layout.preferredWidth: 184
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                Repeater {
                    model: [
                        { id: "clock", icon: "clock",       label: "Clock" },
                        { id: "timer", icon: "hourglass",   label: "Timer" },
                        { id: "sw",    icon: "timer",       label: "Stopwatch" },
                        { id: "alarm", icon: "alarm-clock", label: "Alarm" }
                    ]

                    Item {
                        id: modeTab
                        required property var modelData
                        readonly property bool active: cal.mode === modelData.id
                        readonly property real targetWidth: active ? (14 + 6 + modeLabel.implicitWidth + 10) : 20

                        height: 22
                        width: targetWidth
                        clip: true

                        Behavior on width { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusControl
                            color: modeTab.active
                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                                : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.animFade } }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: modeTab.active ? 5 : 3
                            spacing: 6

                            SvgIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: modeTab.modelData.icon
                                size: 14
                                color: Theme.fgPrimary
                                opacity: (modeTab.active || tabMa.containsMouse) ? 1.0 : 0.45
                                Behavior on opacity { NumberAnimation { duration: Theme.animHover; easing.type: Easing.OutCubic } }
                            }

                            Text {
                                id: modeLabel
                                anchors.verticalCenter: parent.verticalCenter
                                text: modeTab.modelData.label
                                color: Theme.fgPrimary
                                font.family: Theme.uiFont
                                font.weight: Font.DemiBold
                                font.pixelSize: Theme.textSm
                                opacity: modeTab.active ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: Theme.animSwitch; easing.type: Easing.OutCubic } }
                            }
                        }

                        MouseArea {
                            id: tabMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: {
                                if (!modeTab.active) {
                                    cal.tipAnchor = modeTab;
                                    cal.tipText = modeTab.modelData.label;
                                }
                            }
                            onExited: {
                                if (cal.tipAnchor === modeTab) {
                                    cal.tipAnchor = null;
                                    cal.tipText = "";
                                }
                            }
                            onClicked: {
                                cal.mode = modeTab.modelData.id;
                                cal.tipAnchor = null;
                                cal.tipText = "";
                            }
                        }
                    }
                }
            }

            // RIGHT HEADER: Month/Year aligned with Sunday column + Today + chevrons
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.alignment: Qt.AlignVCenter
                    text: Qt.formatDate(new Date(cal.viewYear, cal.viewMonth, 1), "MMMM yyyy")
                    color: Theme.fgPrimary
                    font.family: Theme.uiFont
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.textLg
                    verticalAlignment: Text.AlignVCenter
                }

                Text {
                    visible: !cal.viewingCurrentMonth
                    Layout.alignment: Qt.AlignVCenter
                    text: "Today"
                    color: todayMa.containsMouse ? Theme.fgPrimary : Theme.accent
                    font.family: Theme.uiFont
                    font.weight: Font.Medium
                    font.pixelSize: Theme.textSm
                    verticalAlignment: Text.AlignVCenter
                    MouseArea {
                        id: todayMa; anchors.fill: parent; hoverEnabled: true
                        onClicked: { cal.viewYear = cal.now.getFullYear(); cal.viewMonth = cal.now.getMonth(); }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    Layout.alignment: Qt.AlignVCenter
                    radius: Theme.radiusSm
                    color: "transparent"
                    opacity: prevMa.containsMouse ? 1.0 : 0.7
                    SvgIcon {
                        anchors.centerIn: parent
                        name: "chevron-left"
                        size: 14
                        color: Theme.fgPrimary
                    }
                    MouseArea {
                        id: prevMa; anchors.fill: parent; hoverEnabled: true
                        onClicked: { if (cal.viewMonth === 0) { cal.viewMonth = 11; cal.viewYear--; } else cal.viewMonth--; }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    Layout.alignment: Qt.AlignVCenter
                    radius: Theme.radiusSm
                    color: "transparent"
                    opacity: nextMa.containsMouse ? 1.0 : 0.7
                    SvgIcon {
                        anchors.centerIn: parent
                        name: "chevron-right"
                        size: 14
                        color: Theme.fgPrimary
                    }
                    MouseArea {
                        id: nextMa; anchors.fill: parent; hoverEnabled: true
                        onClicked: { if (cal.viewMonth === 11) { cal.viewMonth = 0; cal.viewYear++; } else cal.viewMonth++; }
                    }
                }
            }
        }

        // SHARED BODY ROW
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // LEFT: Smooth crossfade stack (Clock / Timer / Stopwatch / Alarm)
            Item {
                Layout.preferredWidth: 184
                Layout.fillHeight: true

                // ── MODE: CLOCK (Perfectly vertically centered) ──
                Item {
                    anchors.fill: parent
                    opacity: cal.mode === "clock" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.InOutCubic } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 10

                        Canvas {
                            id: analogClock
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 140
                            height: 140
                            antialiasing: true
                            renderTarget: Canvas.FramebufferObject

                            onPaint: {
                                let ctx = getContext("2d");
                                let w = width, h = height;
                                let cx = w / 2, cy = h / 2;
                                let r = Math.min(cx, cy) - 2;

                                ctx.clearRect(0, 0, w, h);

                                // Soft borderless dial face
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.fillStyle = Qt.rgba(Theme.bgElevated.r, Theme.bgElevated.g, Theme.bgElevated.b, 0.58).toString();
                                ctx.fill();

                                // Minimal 4 cardinal hairlines (12 / 3 / 6 / 9)
                                for (let i = 0; i < 4; i++) {
                                    let a = (i * 90 - 90) * Math.PI / 180;
                                    let rOut = r - 8;
                                    let rIn = r - 14;
                                    ctx.beginPath();
                                    ctx.moveTo(cx + Math.cos(a) * rIn, cy + Math.sin(a) * rIn);
                                    ctx.lineTo(cx + Math.cos(a) * rOut, cy + Math.sin(a) * rOut);
                                    ctx.lineWidth = 1.6;
                                    ctx.lineCap = "round";
                                    ctx.strokeStyle = Qt.rgba(Theme.fgMuted.r, Theme.fgMuted.g, Theme.fgMuted.b, 0.65).toString();
                                    ctx.stroke();
                                }

                                let sec = cal.now.getSeconds();
                                let min = cal.now.getMinutes() + sec / 60.0;
                                let hr = (cal.now.getHours() % 12) + min / 60.0;

                                function drawHand(angleDeg, length, widthPx, colorStr) {
                                    let rad = (angleDeg - 90) * Math.PI / 180;
                                    ctx.beginPath();
                                    ctx.moveTo(cx, cy);
                                    ctx.lineTo(cx + Math.cos(rad) * length, cy + Math.sin(rad) * length);
                                    ctx.lineWidth = widthPx;
                                    ctx.lineCap = "round";
                                    ctx.strokeStyle = colorStr;
                                    ctx.stroke();
                                }

                                // Clean rounded Apple-style hands
                                drawHand(hr * 30, r * 0.46, 3.2, Theme.fgPrimary.toString());
                                drawHand(min * 6, r * 0.70, 2.2, Theme.fgPrimary.toString());
                                drawHand(sec * 6, r * 0.78, 1.3, Theme.accent.toString());

                                // Crisp minimal center cap
                                ctx.beginPath();
                                ctx.arc(cx, cy, 3.2, 0, Math.PI * 2);
                                ctx.fillStyle = Theme.fgPrimary.toString();
                                ctx.fill();
                                ctx.beginPath();
                                ctx.arc(cx, cy, 1.5, 0, Math.PI * 2);
                                ctx.fillStyle = Theme.accent.toString();
                                ctx.fill();
                            }
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 5
                            Text {
                                id: timeMain
                                text: cal.hourMin12(cal.now) + ":" + Qt.formatDateTime(cal.now, "ss")
                                color: Theme.fgPrimary
                                font.family: Theme.monoFont
                                font.weight: Font.DemiBold
                                font.pixelSize: Theme.textClock
                                font.features: ({ "tnum": 1 })
                            }
                            Text {
                                anchors.baseline: timeMain.baseline
                                text: Qt.formatDateTime(cal.now, "AP")
                                color: Theme.fgMuted
                                font.family: Theme.uiFont
                                font.weight: Font.DemiBold
                                font.pixelSize: Theme.textMd
                                font.letterSpacing: 0.6
                            }
                        }
                    }
                }

                // ── MODE: INTERACTIVE TIMER (drag or scroll dial to set minutes) ──
                ColumnLayout {
                    anchors.fill: parent
                    opacity: cal.mode === "timer" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    spacing: 8
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.InOutCubic } }

                    Item { Layout.fillHeight: true }

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 140
                        Layout.preferredHeight: 140

                        Canvas {
                            id: timerDial
                            anchors.fill: parent
                            antialiasing: true
                            renderTarget: Canvas.FramebufferObject

                            onPaint: {
                                let ctx = getContext("2d");
                                let w = width, h = height;
                                let cx = w / 2, cy = h / 2;
                                let r = Math.min(cx, cy) - 6;

                                ctx.clearRect(0, 0, w, h);

                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.fillStyle = Qt.rgba(Theme.bgElevated.r, Theme.bgElevated.g, Theme.bgElevated.b, 0.58).toString();
                                ctx.fill();

                                for (let i = 0; i < 4; i++) {
                                    let a = (i * 90 - 90) * Math.PI / 180;
                                    let rOut = r - 7;
                                    let rIn = r - 13;
                                    ctx.beginPath();
                                    ctx.moveTo(cx + Math.cos(a) * rIn, cy + Math.sin(a) * rIn);
                                    ctx.lineTo(cx + Math.cos(a) * rOut, cy + Math.sin(a) * rOut);
                                    ctx.lineWidth = 1.5;
                                    ctx.lineCap = "round";
                                    ctx.strokeStyle = Qt.rgba(Theme.fgMuted.r, Theme.fgMuted.g, Theme.fgMuted.b, 0.55).toString();
                                    ctx.stroke();
                                }

                                let frac = Math.max(0, Math.min(1, cal.timerRemainingSec / 3600.0));
                                let startA = -Math.PI / 2;
                                let endA = startA + frac * Math.PI * 2;
                                let accentColor = cal.timerDoneFlash ? Theme.statusErr : Theme.accent;

                                if (frac > 0.002) {
                                    ctx.beginPath();
                                    ctx.moveTo(cx, cy);
                                    ctx.arc(cx, cy, r - 1, startA, endA);
                                    ctx.closePath();
                                    ctx.fillStyle = Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.18).toString();
                                    ctx.fill();

                                    ctx.beginPath();
                                    ctx.arc(cx, cy, r, startA, endA);
                                    ctx.lineWidth = 2.0;
                                    ctx.lineCap = "round";
                                    ctx.strokeStyle = accentColor.toString();
                                    ctx.stroke();
                                }

                                if (!cal.timerRunning) {
                                    let tx = cx + Math.cos(endA) * r;
                                    let ty = cy + Math.sin(endA) * r;
                                    ctx.beginPath();
                                    ctx.arc(tx, ty, 4.0, 0, Math.PI * 2);
                                    ctx.fillStyle = accentColor.toString();
                                    ctx.fill();
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cal.fmtCountdown(cal.timerRemainingSec)
                            color: cal.timerDoneFlash ? cal.sundayColor : Theme.fgPrimary
                            font.family: Theme.monoFont
                            font.weight: Font.DemiBold
                            font.pixelSize: Theme.textTimer
                            font.features: ({ "tnum": 1 })
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            function applyAngle(mx, my) {
                                if (cal.timerRunning) return;
                                let cx = width / 2, cy = height / 2;
                                let ang = Math.atan2(my - cy, mx - cx) + Math.PI / 2;
                                if (ang < 0) ang += Math.PI * 2;
                                let mins = Math.round((ang / (Math.PI * 2)) * 60);
                                if (mins <= 0) mins = 60;
                                cal.setTimerSecondsRequested(mins * 60);
                            }
                            onPressed: mouse => applyAngle(mouse.x, mouse.y)
                            onPositionChanged: mouse => { if (pressed) applyAngle(mouse.x, mouse.y); }
                            onWheel: wheel => {
                                if (cal.timerRunning) return;
                                let delta = wheel.angleDelta.y > 0 ? 60 : -60;
                                cal.setTimerSecondsRequested(cal.timerRemainingSec + delta);
                            }
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 16

                        Text {
                            text: "-1"
                            color: Theme.fgPrimary
                            opacity: tMinusMa.containsMouse ? 1.0 : 0.65
                            font.family: Theme.monoFont
                            font.pixelSize: Theme.textSm
                            MouseArea {
                                id: tMinusMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: cal.setTimerSecondsRequested(Math.max(60, cal.timerRemainingSec - 60))
                            }
                        }

                        Item {
                            width: 18; height: 18
                            opacity: tPlayMa.containsMouse ? 1.0 : 0.85
                            SvgIcon {
                                anchors.centerIn: parent
                                name: cal.timerRunning ? "pause" : "play"
                                size: 14
                                color: Theme.accent
                            }
                            MouseArea {
                                id: tPlayMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: cal.toggleTimerRequested()
                            }
                        }

                        Item {
                            width: 18; height: 18
                            opacity: tResetMa.containsMouse ? 1.0 : 0.65
                            SvgIcon {
                                anchors.centerIn: parent
                                name: "rotate-cw"
                                size: 13
                                color: Theme.fgPrimary
                            }
                            MouseArea {
                                id: tResetMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: cal.resetTimerRequested()
                            }
                        }

                        Text {
                            text: "+1"
                            color: Theme.fgPrimary
                            opacity: tPlusMa.containsMouse ? 1.0 : 0.65
                            font.family: Theme.monoFont
                            font.pixelSize: Theme.textSm
                            MouseArea {
                                id: tPlusMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: cal.setTimerSecondsRequested(Math.min(3600, cal.timerRemainingSec + 60))
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }

                // ── MODE: STOPWATCH ──
                ColumnLayout {
                    anchors.fill: parent
                    opacity: cal.mode === "sw" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    spacing: 6
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.InOutCubic } }

                    Item { Layout.fillHeight: true }

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 140
                        Layout.preferredHeight: 140

                        Canvas {
                            id: swDial
                            anchors.fill: parent
                            antialiasing: true
                            renderTarget: Canvas.FramebufferObject

                            onPaint: {
                                let ctx = getContext("2d");
                                let w = width, h = height;
                                let cx = w / 2, cy = h / 2;
                                let r = Math.min(cx, cy) - 5;

                                ctx.clearRect(0, 0, w, h);

                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.fillStyle = Qt.rgba(Theme.bgElevated.r, Theme.bgElevated.g, Theme.bgElevated.b, 0.58).toString();
                                ctx.fill();

                                for (let i = 0; i < 4; i++) {
                                    let a = (i * 90 - 90) * Math.PI / 180;
                                    let rOut = r - 7;
                                    let rIn = r - 13;
                                    ctx.beginPath();
                                    ctx.moveTo(cx + Math.cos(a) * rIn, cy + Math.sin(a) * rIn);
                                    ctx.lineTo(cx + Math.cos(a) * rOut, cy + Math.sin(a) * rOut);
                                    ctx.lineWidth = 1.5;
                                    ctx.lineCap = "round";
                                    ctx.strokeStyle = Qt.rgba(Theme.fgMuted.r, Theme.fgMuted.g, Theme.fgMuted.b, 0.55).toString();
                                    ctx.stroke();
                                }

                                let secFrac = ((cal.swElapsedMs % 60000) / 60000.0);
                                if (secFrac > 0.001) {
                                    ctx.beginPath();
                                    ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + secFrac * Math.PI * 2);
                                    ctx.lineWidth = 2.0;
                                    ctx.lineCap = "round";
                                    ctx.strokeStyle = Theme.accent.toString();
                                    ctx.stroke();
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cal.fmtStopwatch(cal.swElapsedMs)
                            color: Theme.fgPrimary
                            font.family: Theme.monoFont
                            font.weight: Font.DemiBold
                            font.pixelSize: Theme.textTitle
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 18

                        Item {
                            width: 18; height: 18
                            opacity: swPlayMa.containsMouse ? 1.0 : 0.85
                            SvgIcon {
                                anchors.centerIn: parent
                                name: cal.swRunning ? "pause" : "play"
                                size: 14
                                color: Theme.accent
                            }
                            MouseArea {
                                id: swPlayMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: cal.toggleStopwatchRequested()
                            }
                        }

                        Text {
                            text: "Lap"
                            color: Theme.fgPrimary
                            opacity: cal.swElapsedMs > 0 ? (swLapMa.containsMouse ? 1.0 : 0.7) : 0.3
                            font.family: Theme.uiFont
                            font.pixelSize: Theme.textSm
                            MouseArea {
                                id: swLapMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: if (cal.swElapsedMs > 0) cal.lapStopwatchRequested()
                            }
                        }

                        Item {
                            width: 18; height: 18
                            opacity: swResetMa.containsMouse ? 1.0 : 0.65
                            SvgIcon {
                                anchors.centerIn: parent
                                name: "rotate-cw"
                                size: 13
                                color: Theme.fgPrimary
                            }
                            MouseArea {
                                id: swResetMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: cal.resetStopwatchRequested()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 20
                        visible: cal.swLaps.length > 0
                        radius: Theme.radiusSm
                        color: swLapPreviewMa.containsMouse
                            ? Qt.darker(Theme.bgBase, 1.32)
                            : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.animHover } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            spacing: 6

                            Text {
                                text: "#" + cal.swLaps.length
                                color: Theme.fgDim
                                font.family: Theme.monoFont
                                font.pixelSize: Theme.textXs
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: cal.swLaps.length > 0 ? cal.swLaps[0] : ""
                                color: Theme.fgMuted
                                font.family: Theme.monoFont
                                font.pixelSize: Theme.textXs
                                font.features: ({ "tnum": 1 })
                            }
                        }

                        MouseArea {
                            id: swLapPreviewMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            property real pressY: 0
                            property bool didDrag: false
                            onPressed: mouse => {
                                pressY = mapToItem(lapsSheetClip, 0, mouse.y).y;
                                didDrag = false;
                            }
                            onPositionChanged: mouse => {
                                if (!pressed) return;
                                let curY = mapToItem(lapsSheetClip, 0, mouse.y).y;
                                let delta = curY - pressY;
                                if (!didDrag && Math.abs(delta) > 4) {
                                    didDrag = true;
                                    cal.lapsDragActive = true;
                                }
                                if (didDrag) {
                                    let base = cal.lapsSheetOpen ? 0 : lapsSheetClip.height;
                                    cal.lapsDragY = Math.max(0, Math.min(lapsSheetClip.height, base + delta));
                                }
                            }
                            onReleased: {
                                if (didDrag) {
                                    let openTarget = cal.lapsDragY < lapsSheetClip.height * 0.72;
                                    cal.lapsDragActive = false;
                                    cal.lapsSheetOpen = openTarget;
                                } else {
                                    cal.lapsSheetOpen = !cal.lapsSheetOpen;
                                }
                            }
                            onCanceled: cal.lapsDragActive = false
                        }
                    }

                    Item { Layout.fillHeight: true }
                }

                // ── MODE: ALARM (zero horizontal lines, zero micro-hints) ──
                ColumnLayout {
                    anchors.fill: parent
                    opacity: cal.mode === "alarm" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    spacing: 10
                    Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.InOutCubic } }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 4

                        Text {
                            text: cal.pad2(cal.newAlarmHour12)
                            color: alHMa.containsMouse ? Theme.accent : Theme.fgPrimary
                            font.family: Theme.monoFont
                            font.weight: Font.DemiBold
                            font.pixelSize: Theme.textTitle
                            font.features: ({ "tnum": 1 })
                            MouseArea {
                                id: alHMa; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true
                                onClicked: cal.newAlarmHour12 = (cal.newAlarmHour12 % 12) + 1
                                onWheel: wheel => {
                                    let d = wheel.angleDelta.y > 0 ? 1 : -1;
                                    let n = cal.newAlarmHour12 + d;
                                    if (n > 12) n = 1;
                                    if (n < 1) n = 12;
                                    cal.newAlarmHour12 = n;
                                }
                            }
                        }

                        Text {
                            text: ":"
                            color: Theme.fgDim
                            font.family: Theme.monoFont
                            font.weight: Font.DemiBold
                            font.pixelSize: Theme.textTitle
                        }

                        Text {
                            text: cal.pad2(cal.newAlarmMin)
                            color: alMMa.containsMouse ? Theme.accent : Theme.fgPrimary
                            font.family: Theme.monoFont
                            font.weight: Font.DemiBold
                            font.pixelSize: Theme.textTitle
                            font.features: ({ "tnum": 1 })
                            MouseArea {
                                id: alMMa; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true
                                onClicked: cal.newAlarmMin = (cal.newAlarmMin + 5) % 60
                                onWheel: wheel => {
                                    let d = wheel.angleDelta.y > 0 ? 1 : -1;
                                    cal.newAlarmMin = (cal.newAlarmMin + d + 60) % 60;
                                }
                            }
                        }

                        Text {
                            text: cal.newAlarmPm ? "PM" : "AM"
                            color: alApMa.containsMouse ? Theme.accent : Theme.fgMuted
                            font.family: Theme.uiFont
                            font.weight: Font.Medium
                            font.pixelSize: Theme.textSm
                            MouseArea {
                                id: alApMa; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true
                                onClicked: cal.newAlarmPm = !cal.newAlarmPm
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "+"
                            color: Theme.accent
                            opacity: alAddMa.containsMouse ? 1.0 : 0.75
                            font.family: Theme.monoFont
                            font.weight: Font.DemiBold
                            font.pixelSize: Theme.textIconBtn
                            MouseArea {
                                id: alAddMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true
                                onClicked: {
                                    let h24 = cal.newAlarmHour12 % 12;
                                    if (cal.newAlarmPm) h24 += 12;
                                    cal.addAlarmRequested(h24, cal.newAlarmMin);
                                }
                            }
                        }
                    }

                    Item {
                        visible: cal.alarms.length === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }

                    ListView {
                        visible: cal.alarms.length > 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: cal.alarms
                        delegate: RowLayout {
                            required property var modelData
                            width: ListView.view.width
                            height: 22
                            spacing: 8

                            Rectangle {
                                width: 6; height: 6; radius: 3
                                color: modelData.enabled ? Theme.accent : Theme.fgDim
                            }

                            Text {
                                Layout.fillWidth: true
                                text: cal.fmtAlarm(modelData.hour, modelData.minute)
                                color: modelData.enabled ? Theme.fgPrimary : Theme.fgDim
                                font.family: Theme.monoFont
                                font.weight: Font.Medium
                                font.pixelSize: Theme.textSm
                                font.features: ({ "tnum": 1 })
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: cal.toggleAlarmRequested(modelData.id)
                                }
                            }

                            Item {
                                width: 16; height: 16
                                opacity: delMa.containsMouse ? 1.0 : 0.45
                                SvgIcon {
                                    anchors.centerIn: parent
                                    name: "x"
                                    size: 11
                                    color: Theme.fgPrimary
                                }
                                MouseArea {
                                    id: delMa; anchors.fill: parent; hoverEnabled: true
                                    onClicked: cal.deleteAlarmRequested(modelData.id)
                                }
                            }
                        }
                    }
                }

                // ── STOPWATCH LAPS DRAWER (scoped strictly to the left clock/stopwatch column) ──
                Item {
                    id: lapsSheetClip
                    anchors.fill: parent
                    clip: true
                    z: 10
                    visible: cal.lapsSheetOpen || cal.lapsDragActive || lapsSheet.y < height - 0.5

                    Rectangle {
                        id: lapsSheet
                        width: parent.width
                        height: parent.height
                        y: cal.lapsDragActive ? cal.lapsDragY : (cal.lapsSheetOpen ? 0 : parent.height)
                        color: Qt.darker(Theme.bgBase, 1.32)
                        border.width: 0
                        radius: Theme.radiusSm
                        clip: true

                        Behavior on y {
                            enabled: !cal.lapsDragActive
                            NumberAnimation {
                                duration: cal.lapsSheetOpen ? Theme.animEnter : Theme.animExit
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: cal.lapsSheetOpen ? Theme.curveEnter : Theme.curveExit
                            }
                        }

                        ListView {
                            id: lapsListView
                            anchors.fill: parent
                            anchors.topMargin: 0
                            anchors.bottomMargin: 4
                            clip: true
                            spacing: 2
                            interactive: false
                            boundsBehavior: Flickable.StopAtBounds
                            model: cal.swLaps

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: ListView.view.width
                                height: 22
                                radius: Theme.radiusSm
                                color: lapRowMa.containsMouse
                                    ? Qt.darker(Theme.bgBase, 1.48)
                                    : "transparent"
                                Behavior on color { ColorAnimation { duration: Theme.animHover } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 6

                                    Text {
                                        text: "#" + (cal.swLaps.length - index)
                                        color: Theme.fgDim
                                        font.family: Theme.monoFont
                                        font.pixelSize: Theme.textXs
                                        font.features: ({ "tnum": 1 })
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: modelData
                                        color: index === 0 ? Theme.fgPrimary : Theme.fgMuted
                                        font.family: Theme.monoFont
                                        font.pixelSize: Theme.textXs
                                        font.features: ({ "tnum": 1 })
                                    }
                                }

                                MouseArea {
                                    id: lapRowMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    property real pressY: 0
                                    property bool didDrag: false
                                    onPressed: mouse => {
                                        pressY = mapToItem(lapsSheetClip, 0, mouse.y).y;
                                        didDrag = false;
                                    }
                                    onPositionChanged: mouse => {
                                        if (!pressed) return;
                                        let curY = mapToItem(lapsSheetClip, 0, mouse.y).y;
                                        let delta = curY - pressY;
                                        if (!didDrag && Math.abs(delta) > 4) {
                                            didDrag = true;
                                            cal.lapsDragActive = true;
                                        }
                                        if (didDrag) {
                                            cal.lapsDragY = Math.max(0, Math.min(lapsSheetClip.height, delta));
                                        }
                                    }
                                    onReleased: {
                                        if (didDrag) {
                                            let openTarget = cal.lapsDragY < lapsSheetClip.height * 0.28;
                                            cal.lapsDragActive = false;
                                            cal.lapsSheetOpen = openTarget;
                                        } else {
                                            cal.lapsSheetOpen = false;
                                        }
                                    }
                                    onCanceled: cal.lapsDragActive = false
                                    onWheel: wheel => {
                                        if (lapsListView.contentHeight <= lapsListView.height) return;
                                        let maxContentY = Math.max(0, lapsListView.contentHeight - lapsListView.height);
                                        let step = wheel.angleDelta.y > 0 ? -24 : 24;
                                        lapsListView.contentY = Math.max(0, Math.min(maxContentY, lapsListView.contentY + step));
                                    }
                                }
                            }
                        }

                        // Background drag/click/wheel handler for empty space below laps
                        MouseArea {
                            anchors.fill: parent
                            z: -1
                            cursorShape: Qt.PointingHandCursor
                            property real pressY: 0
                            property bool didDrag: false
                            onPressed: mouse => {
                                pressY = mapToItem(lapsSheetClip, 0, mouse.y).y;
                                didDrag = false;
                            }
                            onPositionChanged: mouse => {
                                if (!pressed) return;
                                let curY = mapToItem(lapsSheetClip, 0, mouse.y).y;
                                let delta = curY - pressY;
                                if (!didDrag && Math.abs(delta) > 4) {
                                    didDrag = true;
                                    cal.lapsDragActive = true;
                                }
                                if (didDrag) {
                                    cal.lapsDragY = Math.max(0, Math.min(lapsSheetClip.height, delta));
                                }
                            }
                            onReleased: {
                                if (didDrag) {
                                    let openTarget = cal.lapsDragY < lapsSheetClip.height * 0.28;
                                    cal.lapsDragActive = false;
                                    cal.lapsSheetOpen = openTarget;
                                } else {
                                    cal.lapsSheetOpen = false;
                                }
                            }
                            onCanceled: cal.lapsDragActive = false
                            onWheel: wheel => {
                                if (lapsListView.contentHeight <= lapsListView.height) return;
                                let maxContentY = Math.max(0, lapsListView.contentHeight - lapsListView.height);
                                let step = wheel.angleDelta.y > 0 ? -24 : 24;
                                lapsListView.contentY = Math.max(0, Math.min(maxContentY, lapsListView.contentY + step));
                            }
                        }
                    }
                }
            }
        // RIGHT: Clean Minimal Monthly Calendar
        GridLayout {
            columns: 7
            Layout.fillWidth: true
            Layout.fillHeight: true
            rowSpacing: 2
            columnSpacing: 2

            Repeater {
                model: ["S", "M", "T", "W", "T", "F", "S"]
                Text {
                    text: modelData
                    color: index === 0 ? cal.sundayColor : Theme.fgDim
                    font.family: Theme.uiFont
                    font.weight: Font.Medium
                    font.pixelSize: Theme.textSm
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Repeater {
                model: 42
                Rectangle {
                    id: dayCell
                    property int dayOffset: index - cal.firstDayOffset() + 1
                    property int daysCur: cal.daysInMonth()
                    property bool isPrev: dayOffset < 1
                    property bool isNext: dayOffset > daysCur
                    property bool isOtherMonth: isPrev || isNext
                    property int displayDay: isPrev
                        ? (cal.prevMonthDays() + dayOffset)
                        : (isNext ? (dayOffset - daysCur) : dayOffset)
                    property bool isSunday: (index % 7) === 0
                    property bool isToday: !isOtherMonth && dayOffset === cal.now.getDate() && cal.viewMonth === cal.now.getMonth() && cal.viewYear === cal.now.getFullYear()
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24
                    radius: Theme.radiusSm
                    color: isToday ? Theme.accent : "transparent"
                    opacity: isOtherMonth ? (dayMa.containsMouse ? 0.58 : 0.30) : (isToday || dayMa.containsMouse ? 1.0 : 0.82)

                    Text {
                        anchors.centerIn: parent
                        text: dayCell.displayDay
                        color: dayCell.isToday
                            ? Theme.bgBase
                            : (dayCell.isOtherMonth ? Theme.fgDim : (dayCell.isSunday ? cal.sundayColor : Theme.fgPrimary))
                        font.family: Theme.uiFont
                        font.weight: dayCell.isToday ? Font.DemiBold : Font.Medium
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                    }

                    MouseArea {
                        id: dayMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (dayCell.isPrev) {
                                if (cal.viewMonth === 0) { cal.viewMonth = 11; cal.viewYear--; } else cal.viewMonth--;
                            } else if (dayCell.isNext) {
                                if (cal.viewMonth === 11) { cal.viewMonth = 0; cal.viewYear++; } else cal.viewMonth++;
                            }
                        }
                    }
                }
            }
        }
    }
}
}
