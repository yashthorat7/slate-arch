import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.Notifications
import Quickshell.Io

ShellRoot {
    id: root

    // Live System Clock
    SystemClock { id: sysClock; precision: SystemClock.Seconds }

    // Native PipeWire Audio Tracking
    PwObjectTracker { objects: [ Pipewire.defaultAudioSink ] }
    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property real liveVol: (audioSink && audioSink.audio && !isNaN(audioSink.audio.volume)) ? audioSink.audio.volume : 0.5
    readonly property bool liveMuted: (audioSink && audioSink.audio) ? audioSink.audio.muted : false

    function volIconName(v, m) {
        if (m || v <= 0.001) return "volume-x";
        if (v <= 0.15) return "volume";
        if (v <= 0.55) return "volume-1";
        return "volume-2";
    }

    function setVolume(v) {
        let clamped = Math.max(0, Math.min(1, v));
        if (audioSink && audioSink.audio) {
            audioSink.audio.muted = false;
            audioSink.audio.volume = clamped;
        } else {
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"]);
            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", clamped.toFixed(2)]);
        }
    }

    function toggleMute() {
        let next = !root.liveMuted;
        if (audioSink && audioSink.audio) {
            audioSink.audio.muted = next;
        } else {
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", next ? "1" : "0"]);
        }
    }

    // Active Hyprland Submap + near-instant fullscreen refresh (never fight workspace switches or focus grabs)
    property string activeSubmap: ""
    Timer {
        id: wsRefreshTimer
        interval: 16
        repeat: false
        onTriggered: Hyprland.refreshToplevels()
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "submap") root.activeSubmap = event.data.trim();
            if (event.name === "fullscreen") {
                Hyprland.refreshToplevels();
            } else if (event.name === "workspacev2") {
                wsRefreshTimer.restart();
            }
        }
    }

    // Real-Time CPU Delta + RAM + Wi-Fi (safe \x1f delimiter, non-overlapping)
    property real prevIdle: 0
    property real prevTotal: 0
    property int cpuPct: 0
    property string ramStr: "0.0 / 24.0 GB"
    property string ramUsedNum: "0.0"
    property int ramPct: 0
    property string wifiSsid: "Offline"
    property string ipAddr: ""

    Process {
        id: statProc
        command: ["sh", "-c", "cpu=$(awk '/^cpu /{print $2+$3+$4+$7+$8, $5+$6}' /proc/stat); ram=$(free -m | awk '/Mem:/{printf \"%.1f / %.1f GB\\037%.1f\\037%d\", $3/1024, $2/1024, $3/1024, ($3*100)/$2}'); wifi=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1==\"yes\"{sub(/^yes:/,\"\"); print; exit}'); ip=$(ip -4 -o addr show scope global 2>/dev/null | awk '{print $4; exit}' | cut -d/ -f1); printf '%s\\037%s\\037%s\\037%s' \"$cpu\" \"$ram\" \"${wifi:-Offline}\" \"$ip\""]
        stdout: SplitParser {
            onRead: data => {
                let p = data.trim().split("\x1f");
                if (p.length >= 6) {
                    let c = p[0].split(" ");
                    let busy = parseFloat(c[0]) || 0;
                    let idle = parseFloat(c[1]) || 0;
                    let total = busy + idle;
                    if (root.prevTotal > 0 && total > root.prevTotal) {
                        let dTotal = total - root.prevTotal;
                        let dIdle = idle - root.prevIdle;
                        root.cpuPct = Math.max(0, Math.min(100, Math.round(((dTotal - dIdle) * 100) / dTotal)));
                    }
                    root.prevIdle = idle;
                    root.prevTotal = total;
                    root.ramStr = p[1];
                    root.ramUsedNum = p[2];
                    root.ramPct = parseInt(p[3]) || 0;
                    root.wifiSsid = p[4] || "Offline";
                    root.ipAddr = p[5] || "";
                }
            }
        }
    }
    Timer { interval: 2500; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!statProc.running) statProc.running = true }
    Timer { interval: 400; running: true; repeat: false; onTriggered: if (!statProc.running) statProc.running = true }
    Component.onCompleted: {
        statProc.running = true;
        netDevView.reload();
        alarmsFile.reload();
    }

    // Ultra-lightweight 1s Wi-Fi/Network Speed via direct kernel /proc/net/dev read (0 subprocesses)
    property real prevNetRx: -1
    property real prevNetTx: -1
    property real prevNetMs: 0
    property string netDownStr: "0 B/s"
    property string netUpStr: "0 B/s"
    property string netDownShort: "0K"
    property string netUpShort: "0K"

    function fmtRateLong(bps) {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s";
        if (bps >= 1024) return Math.round(bps / 1024) + " KB/s";
        return Math.round(bps) + " B/s";
    }
    function fmtRateShort(bps) {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + "M";
        if (bps >= 1024) return Math.round(bps / 1024) + "K";
        return "0K";
    }

    FileView {
        id: netDevView
        path: "/proc/net/dev"
        blockLoading: false
        onLoaded: {
            let txt = netDevView.text();
            let lines = txt.split("\n");
            let rx = 0, tx = 0;
            for (let i = 2; i < lines.length; i++) {
                let line = lines[i].trim();
                if (!line) continue;
                let colon = line.indexOf(":");
                if (colon === -1) continue;
                let iface = line.slice(0, colon).trim();
                if (iface === "lo") continue;
                let cols = line.slice(colon + 1).trim().split(/\s+/);
                if (cols.length >= 9) {
                    rx += parseFloat(cols[0]) || 0;
                    tx += parseFloat(cols[8]) || 0;
                }
            }
            let nowMs = Date.now();
            if (root.prevNetRx >= 0 && nowMs > root.prevNetMs) {
                let dt = (nowMs - root.prevNetMs) / 1000.0;
                let drx = Math.max(0, (rx - root.prevNetRx) / dt);
                let dtx = Math.max(0, (tx - root.prevNetTx) / dt);
                root.netDownStr = root.fmtRateLong(drx);
                root.netUpStr = root.fmtRateLong(dtx);
                root.netDownShort = root.fmtRateShort(drx);
                root.netUpShort = root.fmtRateShort(dtx);
            }
            root.prevNetRx = rx;
            root.prevNetTx = tx;
            root.prevNetMs = nowMs;
        }
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: netDevView.reload()
    }

    // Background Clock Tools: Countdown Timer, Stopwatch, Alarms (persistent across drawer toggles)
    property int timerDurationSec: 300   // default 5m
    property int timerRemainingSec: 300
    property bool timerRunning: false
    property bool timerDoneFlash: false

    function fmtCountdown(sec) {
        let s = Math.max(0, Math.floor(sec));
        let h = Math.floor(s / 3600);
        let m = Math.floor((s % 3600) / 60);
        let r = s % 60;
        let ms = (m < 10 ? "0" : "") + m;
        let rs = (r < 10 ? "0" : "") + r;
        if (h > 0) return h + ":" + ms + ":" + rs;
        return ms + ":" + rs;
    }

    function setTimerSeconds(sec) {
        let clamped = Math.max(10, Math.min(3600, Math.round(sec)));
        root.timerDurationSec = clamped;
        if (!root.timerRunning) root.timerRemainingSec = clamped;
        root.timerDoneFlash = false;
    }

    function toggleTimer() {
        root.timerDoneFlash = false;
        if (root.timerRunning) {
            root.timerRunning = false;
        } else {
            if (root.timerRemainingSec <= 0) root.timerRemainingSec = root.timerDurationSec;
            root.timerRunning = true;
        }
    }

    function resetTimer() {
        root.timerRunning = false;
        root.timerDoneFlash = false;
        root.timerRemainingSec = root.timerDurationSec;
    }

    function playChime() {
        Quickshell.execDetached(["sh", "-c", "command -v pw-play >/dev/null 2>&1 && pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga || true"]);
    }

    Timer {
        id: countdownTimer
        interval: 1000
        running: root.timerRunning
        repeat: true
        onTriggered: {
            if (root.timerRemainingSec > 1) {
                root.timerRemainingSec--;
            } else {
                root.timerRemainingSec = 0;
                root.timerRunning = false;
                root.timerDoneFlash = true;
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Clock", "Timer", "Time is up!"]);
                root.playChime();
            }
        }
    }

    // Stopwatch
    property bool swRunning: false
    property real swElapsedMs: 0
    property real swLastTickMs: 0
    property var swLaps: []

    function fmtStopwatch(ms) {
        let totalTenths = Math.floor(Math.max(0, ms) / 100);
        let t = totalTenths % 10;
        let totalSec = Math.floor(totalTenths / 10);
        let s = totalSec % 60;
        let m = Math.floor(totalSec / 60);
        let msStr = (m < 10 ? "0" : "") + m;
        let ssStr = (s < 10 ? "0" : "") + s;
        return msStr + ":" + ssStr + "." + t;
    }

    function toggleStopwatch() {
        if (root.swRunning) {
            root.swRunning = false;
        } else {
            root.swLastTickMs = Date.now();
            root.swRunning = true;
        }
    }

    function lapStopwatch() {
        if (root.swElapsedMs <= 0) return;
        let next = [root.fmtStopwatch(root.swElapsedMs)].concat(root.swLaps);
        root.swLaps = next;
    }

    function resetStopwatch() {
        root.swRunning = false;
        root.swElapsedMs = 0;
        root.swLaps = [];
    }

    Timer {
        id: swTimer
        interval: 100
        running: root.swRunning
        repeat: true
        onTriggered: {
            let nowMs = Date.now();
            root.swElapsedMs += Math.max(0, nowMs - root.swLastTickMs);
            root.swLastTickMs = nowMs;
        }
    }

    // Persistent Alarms
    property var alarms: []
    property string lastAlarmKey: ""

    FileView {
        id: alarmsFile
        path: Quickshell.env("HOME") + "/.local/state/quickshell/alarms.json"
        blockLoading: false
        printErrors: false
        onLoaded: {
            try {
                let parsed = JSON.parse(alarmsFile.text());
                if (Array.isArray(parsed)) root.alarms = parsed;
            } catch (e) {}
        }
    }

    function saveAlarms() {
        let dir = Quickshell.env("HOME") + "/.local/state/quickshell";
        let payload = JSON.stringify(root.alarms);
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && printf '%s' \"$2\" > \"$1/alarms.json\"", "sh", dir, payload]);
    }

    function addAlarm(hour24, minute) {
        let id = Date.now();
        let next = root.alarms.concat([{ id: id, hour: hour24, minute: minute, enabled: true }]);
        next.sort((a, b) => (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute));
        root.alarms = next;
        root.saveAlarms();
    }

    function toggleAlarm(id) {
        root.alarms = root.alarms.map(a => a.id === id ? { id: a.id, hour: a.hour, minute: a.minute, enabled: !a.enabled } : a);
        root.saveAlarms();
    }

    function deleteAlarm(id) {
        root.alarms = root.alarms.filter(a => a.id !== id);
        root.saveAlarms();
    }

    Connections {
        target: sysClock
        function onDateChanged() {
            let d = sysClock.date;
            if (d.getSeconds() !== 0) return;
            let key = d.getFullYear() + "-" + d.getMonth() + "-" + d.getDate() + " " + d.getHours() + ":" + d.getMinutes();
            if (key === root.lastAlarmKey) return;
            root.lastAlarmKey = key;
            for (let i = 0; i < root.alarms.length; i++) {
                let a = root.alarms[i];
                if (a.enabled && a.hour === d.getHours() && a.minute === d.getMinutes()) {
                    let h12 = a.hour % 12; if (h12 === 0) h12 = 12;
                    let ap = a.hour >= 12 ? "PM" : "AM";
                    let label = (h12 < 10 ? "0" : "") + h12 + ":" + (a.minute < 10 ? "0" : "") + a.minute + " " + ap;
                    Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Clock", "Alarm", "It's " + label]);
                    root.playChime();
                }
            }
        }
    }

    // Sectioned drawer state:
    //   Center section: calPopup
    //   Right section:  cpuPopup, audioPopup, wifiPopup, notifPopup, pwrPopup
    // Center & one right-section drawer may coexist; opening a right-section drawer
    // closes only other right-section drawers. Clicking outside or pressing Escape closes all.
    readonly property bool anyDrawerOpen: calPopup.open || cpuPopup.open || notifPopup.open || audioPopup.open || wifiPopup.open || pwrPopup.open
    property var activeDrawer: null

    function closeRightDrawers(except) {
        if (except !== cpuPopup) cpuPopup.open = false;
        if (except !== notifPopup) notifPopup.open = false;
        if (except !== audioPopup) audioPopup.open = false;
        if (except !== wifiPopup) wifiPopup.open = false;
        if (except !== pwrPopup) pwrPopup.open = false;
    }

    function syncActiveDrawer() {
        if (root.activeDrawer && root.activeDrawer.open) return;
        if (pwrPopup.open) root.activeDrawer = pwrPopup;
        else if (wifiPopup.open) root.activeDrawer = wifiPopup;
        else if (audioPopup.open) root.activeDrawer = audioPopup;
        else if (notifPopup.open) root.activeDrawer = notifPopup;
        else if (cpuPopup.open) root.activeDrawer = cpuPopup;
        else if (calPopup.open) root.activeDrawer = calPopup;
        else root.activeDrawer = null;
    }

    function toggleCenterDrawer(drawer) {
        notifToastModel.clear();
        launcherPopup.open = false;
        clipboardPopup.open = false;
        keybindsPopup.open = false;
        let opening = !drawer.open;
        drawer.open = opening;
        if (opening) root.activeDrawer = drawer;
        else root.syncActiveDrawer();
    }

    function toggleRightDrawer(drawer) {
        notifToastModel.clear();
        launcherPopup.open = false;
        clipboardPopup.open = false;
        keybindsPopup.open = false;
        let opening = !drawer.open;
        root.closeRightDrawers(drawer);
        drawer.open = opening;
        if (opening) root.activeDrawer = drawer;
        else root.syncActiveDrawer();
    }

    // Close all drawers & immediately fade away unseen notification toasts
    function closeAllDrawers(except) {
        notifToastModel.clear();
        if (except !== calPopup) calPopup.open = false;
        if (except !== cpuPopup) cpuPopup.open = false;
        if (except !== notifPopup) notifPopup.open = false;
        if (except !== audioPopup) audioPopup.open = false;
        if (except !== wifiPopup) wifiPopup.open = false;
        if (except !== pwrPopup) pwrPopup.open = false;
        if (except !== launcherPopup) launcherPopup.open = false;
        if (except !== clipboardPopup) clipboardPopup.open = false;
        if (except !== keybindsPopup) keybindsPopup.open = false;
        root.syncActiveDrawer();
    }

    // Single shared focus grab covering topBar + all currently open drawers:
    // - Clicking any other top-bar button switches menus in ONE click (never swallowed!)
    // - Clicking anywhere outside topBar & open drawers closes ALL open drawers (center + right)
    HyprlandFocusGrab {
        id: drawerGrab
        active: root.anyDrawerOpen
        windows: {
            let list = [ topBar ];
            if (calPopup.open) list.push(calPopup);
            if (cpuPopup.open) list.push(cpuPopup);
            if (notifPopup.open) list.push(notifPopup);
            if (audioPopup.open) list.push(audioPopup);
            if (wifiPopup.open) list.push(wifiPopup);
            if (pwrPopup.open) list.push(pwrPopup);
            return list;
        }
        onCleared: root.closeAllDrawers(null)
    }

    // IPC handler for crisp menu toggling & automated verification
    IpcHandler {
        target: "launcher"
        function toggle(): void {
            let next = !launcherPopup.open;
            root.closeAllDrawers(launcherPopup);
            launcherPopup.open = next;
        }
        function open(): void {
            root.closeAllDrawers(launcherPopup);
            launcherPopup.open = true;
        }
        function close(): void {
            launcherPopup.open = false;
        }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void {
            let next = !clipboardPopup.open;
            root.closeAllDrawers(clipboardPopup);
            clipboardPopup.open = next;
        }
        function open(): void {
            root.closeAllDrawers(clipboardPopup);
            clipboardPopup.open = true;
        }
        function close(): void {
            clipboardPopup.open = false;
        }
        function clear(): void {
            clipboardPopup.clearAll();
        }
    }

    IpcHandler {
        target: "keybinds"
        function toggle(): void {
            let next = !keybindsPopup.open;
            root.closeAllDrawers(keybindsPopup);
            keybindsPopup.open = next;
        }
        function open(): void {
            root.closeAllDrawers(keybindsPopup);
            keybindsPopup.open = true;
        }
        function close(): void {
            keybindsPopup.open = false;
        }
    }

    property bool barVisible: true
    // Only true fullscreen (Hyprland fullscreen >= 2) hides the top bar; maximized (fullscreen == 1) keeps it visible.
    // Scan workspace toplevels rather than activeToplevel so layer-shell focus grabs never leave this stale.
    readonly property bool activeWsFullscreen: {
        let ws = Hyprland.focusedWorkspace;
        if (!ws || !ws.hasFullscreen) return false;
        let toplevels = Hyprland.toplevels ? [...Hyprland.toplevels.values] : [];
        for (let i = 0; i < toplevels.length; i++) {
            let t = toplevels[i];
            if (t && t.workspace && t.workspace.id === ws.id && t.lastIpcObject) {
                if ((t.lastIpcObject.fullscreen || 0) >= 2) return true;
            }
        }
        return false;
    }
    readonly property bool barEffectiveVisible: (!topBar.waitingForUnlock) && (root.barVisible || notifToasts.visible)
    readonly property bool barShown: root.barEffectiveVisible && !root.activeWsFullscreen
    // Integer-snapped Y coordinate of the top bar's 1px bottom border (23 when shown, -1 when fully hidden/fullscreen)
    readonly property real barEdgeY: Math.round(topBar.barEntrance * Theme.barHeight) - Theme.borderWidth

    IpcHandler {
        target: "bar"
        // Disable manual bar toggling on true fullscreen workspaces; bar returns on exiting fullscreen or switching workspace.
        function toggle(): void {
            if (!root.activeWsFullscreen) root.barVisible = !root.barVisible;
        }
        function reveal(): void {
            if (!root.activeWsFullscreen) root.barVisible = true;
        }
        function hide(): void {
            if (!root.activeWsFullscreen) root.barVisible = false;
        }
        function togglePower(): void {
            let next = !pwrPopup.open;
            if (next) {
                pwrPopup.keyboardMode = true;
                launcherPopup.open = false;
                clipboardPopup.open = false;
                keybindsPopup.open = false;
                root.closeRightDrawers(pwrPopup);
                notifToastModel.clear();
                pwrPopup.open = true;
                root.activeDrawer = pwrPopup;
            } else {
                pwrPopup.open = false;
                root.syncActiveDrawer();
            }
        }
        function open(name: string): void {
            notifToastModel.clear();
            launcherPopup.open = false;
            clipboardPopup.open = false;
            keybindsPopup.open = false;
            if (name === "cal") {
                calPopup.open = true;
                root.activeDrawer = calPopup;
            } else {
                root.closeRightDrawers(null);
                if (name === "cpu") { cpuPopup.open = true; root.activeDrawer = cpuPopup; }
                else if (name === "notif") { notifPopup.open = true; root.activeDrawer = notifPopup; }
                else if (name === "audio") { audioPopup.open = true; root.activeDrawer = audioPopup; }
                else if (name === "wifi") { wifiPopup.open = true; root.activeDrawer = wifiPopup; }
                else if (name === "power") { pwrPopup.open = true; root.activeDrawer = pwrPopup; }
            }
        }
        function close(): void {
            root.closeAllDrawers(null);
        }
        function calMode(mode: string): void {
            notifToastModel.clear();
            launcherPopup.open = false;
            clipboardPopup.open = false;
            keybindsPopup.open = false;
            calPopup.mode = mode;
            calPopup.open = true;
            root.activeDrawer = calPopup;
        }
    }

    // Native Notification Server (smooth top-to-bottom toasts + full-body interactive history)
    property bool dndActive: false
    property int nextNotifId: 1
    property var notifRefs: ({})

    ListModel { id: notifHistoryModel }
    ListModel { id: notifToastModel }

    function dismissToastById(nid) {
        for (let i = notifToastModel.count - 1; i >= 0; i--) {
            if (notifToastModel.get(i).nid === nid) {
                notifToastModel.remove(i);
                break;
            }
        }
    }

    function dismissNotifById(nid) {
        dismissToastById(nid);
        for (let i = notifHistoryModel.count - 1; i >= 0; i--) {
            if (notifHistoryModel.get(i).nid === nid) {
                notifHistoryModel.remove(i);
                break;
            }
        }
        let ref = root.notifRefs[nid];
        if (ref) {
            try { ref.dismiss(); } catch (e) {}
            delete root.notifRefs[nid];
        }
    }

    function invokeNotifAction(nid, idx) {
        let ref = root.notifRefs[nid];
        if (ref && ref.actions && ref.actions.length > idx) {
            try { ref.actions[idx].invoke(); } catch (e) {}
        }
    }

    function clearAllNotifs() {
        notifToastModel.clear();
        notifHistoryModel.clear();
        for (let k in root.notifRefs) {
            try { root.notifRefs[k].dismiss(); } catch (e) {}
        }
        root.notifRefs = ({});
    }

    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: false
        persistenceSupported: false

        onNotification: n => {
            n.tracked = true;
            let nid = root.nextNotifId++;
            let isUrgent = n.urgency === NotificationUrgency.Critical;
            let acts = n.actions ? [...n.actions] : [];
            let a0 = acts.length > 0 ? (acts[0].text || "") : "";
            let a1 = acts.length > 1 ? (acts[1].text || "") : "";
            let tStr = Qt.formatDateTime(new Date(), "hh:mm AP");
            let tMs = isUrgent ? 0 : (n.expireTimeout > 0 ? Math.min(4600, Math.max(950, Math.round((n.expireTimeout * 1000) / 2.6))) : 1725);

            let entry = {
                nid: nid,
                app: n.appName || "System",
                summary: n.summary || "Notification",
                body: n.body || "",
                urgent: isUrgent,
                timeStr: tStr,
                timeoutMs: tMs,
                actionCount: acts.length,
                action0Label: a0,
                action1Label: a1
            };

            root.notifRefs[nid] = n;
            notifHistoryModel.insert(0, entry);
            while (notifHistoryModel.count > 25) {
                let old = notifHistoryModel.get(notifHistoryModel.count - 1);
                delete root.notifRefs[old.nid];
                notifHistoryModel.remove(notifHistoryModel.count - 1);
            }

            if (!root.dndActive && !notifPopup.open) {
                notifToastModel.insert(0, entry);
                while (notifToastModel.count > 3) {
                    notifToastModel.remove(notifToastModel.count - 1);
                }
            }
        }
    }

    // Floating solid Theme.bgSurface menus (all right menus aligned to rightOffset: 4)
    CalendarPopup {
        id: calPopup
        anchorItem: timeTxt
        barWidth: topBar.screen ? topBar.screen.width : 1920
        barEdgeY: root.barEdgeY
        holdsKeyboardFocus: root.activeDrawer === calPopup
        onEscapePressed: root.closeAllDrawers(null)
        onActivated: root.activeDrawer = calPopup
        now: sysClock.date
        timerDurationSec: root.timerDurationSec
        timerRemainingSec: root.timerRemainingSec
        timerRunning: root.timerRunning
        timerDoneFlash: root.timerDoneFlash
        swRunning: root.swRunning
        swElapsedMs: root.swElapsedMs
        swLaps: root.swLaps
        alarms: root.alarms
        onSetTimerSecondsRequested: sec => root.setTimerSeconds(sec)
        onToggleTimerRequested: root.toggleTimer()
        onResetTimerRequested: root.resetTimer()
        onToggleStopwatchRequested: root.toggleStopwatch()
        onLapStopwatchRequested: root.lapStopwatch()
        onResetStopwatchRequested: root.resetStopwatch()
        onAddAlarmRequested: (h, m) => root.addAlarm(h, m)
        onToggleAlarmRequested: id => root.toggleAlarm(id)
        onDeleteAlarmRequested: id => root.deleteAlarm(id)
    }
    CpuPopup {
        id: cpuPopup
        anchorItem: sysGroup
        barWidth: topBar.screen ? topBar.screen.width : 1920
        barEdgeY: root.barEdgeY
        holdsKeyboardFocus: root.activeDrawer === cpuPopup
        onEscapePressed: root.closeAllDrawers(null)
        onActivated: root.activeDrawer = cpuPopup
        cpuPercent: root.cpuPct
        ramText: root.ramStr
        ramPercent: root.ramPct
    }
    NotifPopup {
        id: notifPopup
        anchorItem: notifBtn
        barWidth: topBar.screen ? topBar.screen.width : 1920
        barEdgeY: root.barEdgeY
        holdsKeyboardFocus: root.activeDrawer === notifPopup
        onEscapePressed: root.closeAllDrawers(null)
        onActivated: root.activeDrawer = notifPopup
        dnd: root.dndActive
        model: notifHistoryModel
        onDndToggled: enabled => {
            root.dndActive = enabled;
            if (enabled) notifToastModel.clear();
        }
        onDismissOne: nid => root.dismissNotifById(nid)
        onInvokeAction: (nid, idx) => root.invokeNotifAction(nid, idx)
        onClearAll: root.clearAllNotifs()
        onOpenChanged: if (open) notifToastModel.clear()
    }
    NotifToasts {
        id: notifToasts
        model: notifToastModel
        barEdgeY: root.barEdgeY
        onDismissToast: nid => root.dismissToastById(nid)
        onInvokeToastAction: (nid, idx) => root.invokeNotifAction(nid, idx)
    }
    AudioPopup {
        id: audioPopup
        anchorItem: volGroup
        barWidth: topBar.screen ? topBar.screen.width : 1920
        barEdgeY: root.barEdgeY
        holdsKeyboardFocus: root.activeDrawer === audioPopup
        onEscapePressed: root.closeAllDrawers(null)
        onActivated: root.activeDrawer = audioPopup
        onSetVolumeRequested: v => root.setVolume(v)
        onToggleMuteRequested: root.toggleMute()
    }
    WifiPopup {
        id: wifiPopup
        anchorItem: wifiBtn
        barWidth: topBar.screen ? topBar.screen.width : 1920
        barEdgeY: root.barEdgeY
        holdsKeyboardFocus: root.activeDrawer === wifiPopup
        onEscapePressed: root.closeAllDrawers(null)
        onActivated: root.activeDrawer = wifiPopup
        wifiSsid: root.wifiSsid
        ipAddr: root.ipAddr
        onRefreshBarRequested: if (!statProc.running) statProc.running = true
    }
    PowerPopup {
        id: pwrPopup
        anchorItem: pwrBtn
        barWidth: topBar.screen ? topBar.screen.width : 1920
        barEdgeY: root.barEdgeY
        holdsKeyboardFocus: root.activeDrawer === pwrPopup
        onEscapePressed: root.closeAllDrawers(null)
        onActivated: root.activeDrawer = pwrPopup
    }
    LauncherPopup {
        id: launcherPopup
    }
    ClipboardPopup {
        id: clipboardPopup
    }
    KeybindsPopup {
        id: keybindsPopup
    }

    // Sticky volume tooltip (aligned directly under current % position on the slider)
    property bool volTipSticky: false
    property real volCursorX: Math.round(60 * Math.max(0, Math.min(1, root.liveMuted ? 0 : root.liveVol)))
    property bool volReady: false
    Timer {
        id: volReadyTimer
        interval: 600
        running: true
        repeat: false
        onTriggered: root.volReady = true
    }
    Timer {
        id: volTipTimer
        interval: 1100
        repeat: false
        onTriggered: root.volTipSticky = false
    }
    function nudgeVolumeTip() {
        root.volTipSticky = true;
        volTipTimer.restart();
    }
    onLiveVolChanged: {
        root.volCursorX = root.liveMuted ? 0 : Math.round(60 * Math.max(0, Math.min(1, root.liveVol)));
        if (root.volReady) root.nudgeVolumeTip();
    }
    onLiveMutedChanged: {
        root.volCursorX = root.liveMuted ? 0 : Math.round(60 * Math.max(0, Math.min(1, root.liveVol)));
        if (root.volReady) root.nudgeVolumeTip();
    }

    // Tooltips: volume % aligned directly under current level on slider
    Tooltip {
        id: volTip
        anchorItem: volTipTracker
        active: (volSliderMa.containsMouse || volSliderMa.pressed || root.volTipSticky) && !audioPopup.open
        immediate: volSliderMa.pressed || root.volTipSticky
        text: (root.liveMuted ? 0 : Math.round(root.liveVol * 100)) + "%"
    }
    Tooltip {
        id: sysTip
        anchorItem: sysGroup
        active: (cpuMa.containsMouse || ramMa.containsMouse) && !cpuPopup.open
        parts: ["CPU " + root.cpuPct + "%", "RAM " + root.ramStr]
    }
    Tooltip {
        id: clkTip
        anchorItem: timeTxt
        active: clkGroup.hovered && !calPopup.open && (root.timerRunning || root.swRunning)
        text: root.timerRunning
            ? "Timer " + root.fmtCountdown(root.timerRemainingSec)
            : "SW " + root.fmtStopwatch(root.swElapsedMs)
    }
    Tooltip {
        id: wifiTip
        anchorItem: wifiBtn
        active: wifiMa.containsMouse && !wifiPopup.open
        parts: root.wifiSsid === "Offline"
            ? ["Offline"]
            : [root.wifiSsid, "↓ " + root.netDownStr, "↑ " + root.netUpStr]
    }

    // Main 24px Solid Opaque Top Bar (exact same Theme.bgSurface as every popup)
    PanelWindow {
        id: topBar
        anchors { top: true; left: true; right: true }
        implicitHeight: Theme.barHeight
        color: "transparent"
        // Stay mapped after unlock so Hyprland never runs asymmetric layer_in/layer_out animations
        // or resets topBar.width to 0; input mask collapses to 0px when hidden for full click-through.
        visible: !topBar.waitingForUnlock
        // Keep layer & exclusiveZone fixed across fullscreen workspace switches so Hyprland never
        // re-parents or reconfigures topBar mid-slide (fullscreen: 2 already spans the full monitor).
        exclusiveZone: root.barVisible ? Theme.barHeight : 0
        WlrLayershell.namespace: "quickshell:topbar"
        WlrLayershell.layer: WlrLayer.Overlay

        mask: Region {
            item: topBarMask
        }
        Item {
            id: topBarMask
            x: 0
            y: 0
            width: topBar.width
            height: root.barShown ? topBar.height : 0
        }

        // Smooth top-edge slide entrance/exit.
        // At boot, if hyprlock is covering the screen, wait until unlock so the
        // user actually sees the first-appearance animation after entering their password.
        property bool bootDone: false
        property bool waitingForUnlock: false
        property real barEntrance: 0.0
        // Matched 1:1 to Hyprland's windowsMove (appearance.lua: speed = 2.8 -> 280ms, smoothMove bezier)
        // so the top bar bottom edge glides locked to the resizing window top edges on both show & hide.
        Behavior on barEntrance {
            enabled: topBar.bootDone
            NumberAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveBar
            }
        }

        Connections {
            target: root
            function onBarShownChanged() {
                if (topBar.bootDone) {
                    topBar.barEntrance = root.barShown ? 1.0 : 0.0;
                }
            }
        }

        NumberAnimation {
            id: barEntranceAnim
            target: topBar
            property: "barEntrance"
            from: 0.0
            to: 1.0
            duration: 500
            easing.type: Easing.InOutCubic
            onFinished: {
                topBar.bootDone = true;
                topBar.barEntrance = root.barShown ? 1.0 : 0.0;
            }
        }

        function playBarEntrance() {
            waitingForUnlock = false;
            lockWaitTimer.stop();
            barEntranceAnim.restart();
        }

        Process {
            id: lockCheckProc
            command: ["pgrep", "-x", "hyprlock"]
            onExited: (exitCode) => {
                if (exitCode === 0) {
                    topBar.waitingForUnlock = true;
                    topBar.barEntrance = 0.0;
                    if (!lockWaitTimer.running) lockWaitTimer.start();
                } else {
                    topBar.playBarEntrance();
                }
            }
        }

        Timer {
            id: lockWaitTimer
            interval: 200
            repeat: true
            running: false
            onTriggered: {
                if (!lockCheckProc.running) lockCheckProc.running = true;
            }
        }

        Component.onCompleted: {
            lockCheckProc.running = true;
        }

        // Animated surface background + inside 1px bottom border
        Rectangle {
            id: barSurface
            anchors.fill: parent
            color: Theme.bgSurface
            z: 0
            transform: Translate {
                y: Math.round(topBar.barEntrance * Theme.barHeight) - Theme.barHeight
            }

            Rectangle {
                id: barBottomBorder
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Theme.borderWidth
                color: Theme.borderBar
            }
        }

        // LEFT: Dynamic Workspaces with smooth debounced add/remove/reorder transitions (6px outer padding)
        RowLayout {
            anchors.left: parent.left; anchors.leftMargin: 6
            anchors.top: parent.top; anchors.bottom: parent.bottom
            spacing: 2
            z: 1
            transform: Translate {
                y: Math.round(topBar.barEntrance * Theme.barHeight) - Theme.barHeight
            }

            ListModel { id: wsModel }

            function syncWorkspaces() {
                let ids = [...Hyprland.workspaces.values]
                    .filter(w => w.id > 0)
                    .map(w => w.id)
                    .sort((a, b) => a - b);

                // Remove gone IDs
                for (let i = wsModel.count - 1; i >= 0; i--) {
                    if (ids.indexOf(wsModel.get(i).wsId) === -1) {
                        wsModel.remove(i);
                    }
                }
                // Insert / keep sorted IDs in place
                for (let j = 0; j < ids.length; j++) {
                    if (j >= wsModel.count || wsModel.get(j).wsId !== ids[j]) {
                        wsModel.insert(j, { wsId: ids[j] });
                    }
                }
            }

            Timer {
                id: wsSyncTimer
                interval: 40
                repeat: false
                onTriggered: wsRow.syncWorkspaces()
            }

            id: wsRow
            Component.onCompleted: syncWorkspaces()
            Connections {
                target: Hyprland.workspaces
                function onValuesChanged() { wsSyncTimer.restart(); }
            }

            ListView {
                id: wsList
                orientation: ListView.Horizontal
                interactive: false
                boundsBehavior: Flickable.StopAtBounds
                spacing: 4
                Layout.preferredWidth: contentWidth
                Layout.fillHeight: true
                model: wsModel

                add: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: Theme.animFade; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "scale"; from: 0.72; to: 1.0; duration: Theme.animFade; easing.type: Easing.OutCubic }
                    }
                }
                remove: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; to: 0.0; duration: Theme.animQuick; easing.type: Easing.InCubic }
                        NumberAnimation { property: "scale"; to: 0.72; duration: Theme.animQuick; easing.type: Easing.InCubic }
                    }
                }
                displaced: Transition {
                    NumberAnimation { property: "x"; duration: Theme.animBase; easing.type: Easing.OutCubic }
                }
                move: Transition {
                    NumberAnimation { property: "x"; duration: Theme.animBase; easing.type: Easing.OutCubic }
                }

                delegate: Item {
                    required property int wsId
                    readonly property bool isFocused: Hyprland.focusedMonitor?.activeWorkspace?.id === wsId
                    width: 18
                    height: wsList.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        radius: Theme.radiusBar
                        color: isFocused ? Theme.accent : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: wsId
                        color: isFocused ? Theme.bgBase : Theme.fgPrimary
                        opacity: (isFocused || wsMa.containsMouse) ? 1.0 : 0.7
                        Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                        font.family: Theme.monoFont
                        font.weight: Font.Medium
                        font.pixelSize: Theme.textSm
                        font.features: ({ "tnum": 1 })
                        Behavior on color { ColorAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        id: wsMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            notifToastModel.clear();
                            let target = [...Hyprland.workspaces.values].find(w => w.id === wsId);
                            if (target) target.activate();
                        }
                    }
                }
            }

            Text {
                visible: root.activeSubmap.length > 0
                Layout.leftMargin: 8
                text: "[" + root.activeSubmap + "]"
                color: Theme.fgPrimary
                font.family: Theme.monoFont
                font.weight: Font.Medium
                font.pixelSize: Theme.textSm
            }
        }

        // CENTER: Date | Dead-center Time | Full Weekday (shared group 70% -> 100% hover)
        Item {
            id: clkGroup
            anchors.fill: parent
            z: 1
            transform: Translate {
                y: Math.round(topBar.barEntrance * Theme.barHeight) - Theme.barHeight
            }
            readonly property bool hovered: dateMa.containsMouse || timeMa.containsMouse || dayMa.containsMouse || calPopup.open

            Text {
                id: dateTxt
                anchors.right: timeTxt.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(sysClock.date, "d MMM")
                color: Theme.fgPrimary
                opacity: clkGroup.hovered ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                font.family: Theme.uiFont
                font.weight: Font.Medium
                font.pixelSize: Theme.textSm
                font.features: ({ "tnum": 1 })

                MouseArea {
                    id: dateMa
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    onClicked: {
                        root.toggleCenterDrawer(calPopup);
                    }
                }
            }

            Text {
                id: timeTxt
                anchors.centerIn: parent
                text: Qt.formatDateTime(sysClock.date, "hh:mm AP")
                color: Theme.fgPrimary
                opacity: clkGroup.hovered ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                font.family: Theme.uiFont
                font.weight: Font.Medium
                font.pixelSize: Theme.textSm
                font.features: ({ "tnum": 1 })

                MouseArea {
                    id: timeMa
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    onClicked: {
                        root.toggleCenterDrawer(calPopup);
                    }
                }
            }

            Text {
                id: dayTxt
                anchors.left: timeTxt.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(sysClock.date, "dddd")
                color: Theme.fgPrimary
                opacity: clkGroup.hovered ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                font.family: Theme.uiFont
                font.weight: Font.Medium
                font.pixelSize: Theme.textSm
                font.features: ({ "tnum": 1 })

                MouseArea {
                    id: dayMa
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    onClicked: {
                        root.toggleCenterDrawer(calPopup);
                    }
                }
            }

            // Subtle indicator dot when timer or stopwatch is actively running
            Rectangle {
                visible: root.timerRunning || root.swRunning
                anchors.left: dayTxt.right
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 4
                height: 4
                radius: Theme.radiusBar
                color: Theme.accent
            }
        }

        // RIGHT: CPU%, RAM (used GB number only), Volume + Slider, Wi-Fi + SSID, Power (6px outer padding)
        RowLayout {
            anchors.right: parent.right; anchors.rightMargin: 6
            anchors.top: parent.top; anchors.bottom: parent.bottom
            spacing: 8
            z: 1
            transform: Translate {
                y: Math.round(topBar.barEntrance * Theme.barHeight) - Theme.barHeight
            }

            // Grouped CPU + RAM Telemetry (shared hover 70% -> 100%, feels like one clean unit)
            RowLayout {
                id: sysGroup
                spacing: 6
                Layout.fillHeight: true
                opacity: (cpuMa.containsMouse || ramMa.containsMouse || cpuPopup.open) ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }

                Item {
                    id: cpuBtn
                    Layout.preferredWidth: cpuRow.implicitWidth
                    Layout.fillHeight: true
                    RowLayout {
                        id: cpuRow
                        anchors.centerIn: parent
                        spacing: 4
                        SvgIcon { name: "cpu"; size: 14; color: Theme.fgPrimary }
                        Text {
                            textFormat: Text.RichText
                            readonly property string ultraDim: Qt.tint(Theme.bgSurface, Qt.rgba(Theme.fgPrimary.r, Theme.fgPrimary.g, Theme.fgPrimary.b, 0.18)).toString().slice(0, 7)
                            text: root.cpuPct + "%" + (root.cpuPct < 10
                                ? "<span style='color:" + ultraDim + "'>-</span>"
                                : "")
                            color: Theme.fgPrimary
                            font.family: Theme.monoFont
                            font.weight: Font.Medium
                            font.pixelSize: Theme.textSm
                            font.features: ({ "tnum": 1 })
                        }
                    }
                    MouseArea {
                        id: cpuMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            notifToastModel.clear();
                            if (mouse.button === Qt.RightButton) {
                                Quickshell.execDetached(["sh", "-c", "for t in btop htop btm top; do command -v \"$t\" >/dev/null 2>&1 && exec ghostty --title=\"$t\" -e \"$t\"; done"]);
                            } else {
                                root.toggleRightDrawer(cpuPopup);
                            }
                        }
                    }
                }

                Item {
                    id: ramBtn
                    Layout.preferredWidth: ramRow.implicitWidth
                    Layout.fillHeight: true
                    RowLayout {
                        id: ramRow
                        anchors.centerIn: parent
                        spacing: 4
                        SvgIcon { name: "memory-stick"; size: 14; color: Theme.fgPrimary }
                        Text {
                            textFormat: Text.RichText
                            readonly property string ultraDim: Qt.tint(Theme.bgSurface, Qt.rgba(Theme.fgPrimary.r, Theme.fgPrimary.g, Theme.fgPrimary.b, 0.18)).toString().slice(0, 7)
                            text: root.ramUsedNum + "GB" + (parseFloat(root.ramUsedNum) < 10
                                ? "<span style='color:" + ultraDim + "'>-</span>"
                                : "")
                            color: Theme.fgPrimary
                            font.family: Theme.monoFont
                            font.weight: Font.Medium
                            font.pixelSize: Theme.textSm
                            font.features: ({ "tnum": 1 })
                        }
                    }
                    MouseArea {
                        id: ramMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            notifToastModel.clear();
                            if (mouse.button === Qt.RightButton) {
                                Quickshell.execDetached(["sh", "-c", "for t in htop btop btm top; do command -v \"$t\" >/dev/null 2>&1 && exec ghostty --title=\"$t\" -e \"$t\"; done"]);
                            } else {
                                root.toggleRightDrawer(cpuPopup);
                            }
                        }
                    }
                }
            }

            // Speaker Icon (left-click -> mute/unmute, right-click -> AudioPopup) + Slider (drag -> volume, right-click -> AudioPopup)
            RowLayout {
                id: volGroup
                spacing: 6
                Layout.fillHeight: true
                opacity: (volIconMa.containsMouse || volSliderMa.containsMouse || volSliderMa.pressed || root.volTipSticky || audioPopup.open) ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }

                Item {
                    Layout.preferredWidth: 16
                    Layout.fillHeight: true
                    SvgIcon {
                        anchors.centerIn: parent
                        name: root.volIconName(root.liveVol, root.liveMuted)
                        size: 14
                        color: Theme.fgPrimary
                    }
                    MouseArea {
                        id: volIconMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            notifToastModel.clear();
                            if (mouse.button === Qt.RightButton) {
                                root.toggleRightDrawer(audioPopup);
                            } else {
                                root.toggleMute();
                                root.nudgeVolumeTip();
                            }
                        }
                        onWheel: wheel => {
                            root.setVolume(root.liveVol + (wheel.angleDelta.y > 0 ? 0.05 : -0.05));
                            root.volCursorX = Math.round(60 * Math.max(0, Math.min(1, root.liveVol)));
                            root.nudgeVolumeTip();
                        }
                    }
                }

                // Always-on minimal dotless 60px slider with cursor-tracking tooltip anchor
                Item {
                    id: volSlider
                    Layout.preferredWidth: 60
                    Layout.fillHeight: true

                    Item {
                        id: volTipTracker
                        x: Math.max(0, Math.min(volSlider.width, root.volCursorX))
                        y: 0
                        width: 1
                        height: volSlider.height
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 3
                        radius: Theme.radiusHair
                        color: Theme.fgDim
                        Rectangle {
                            width: root.liveMuted ? 0 : Math.round(parent.width * Math.max(0, Math.min(1, root.liveVol)))
                            height: parent.height
                            radius: Theme.radiusHair
                            color: Theme.fgPrimary
                        }
                    }

                    MouseArea {
                        id: volSliderMa
                        property real dragStartX: 0
                        property bool didDrag: false
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onPressed: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                root.toggleRightDrawer(audioPopup);
                                return;
                            }
                            dragStartX = mouse.x;
                            didDrag = false;
                            notifToastModel.clear();
                        }
                        onPositionChanged: mouse => {
                            if (pressed && (mouse.buttons & Qt.LeftButton)) {
                                if (!didDrag && Math.abs(mouse.x - dragStartX) > 3) {
                                    didDrag = true;
                                }
                                if (didDrag) {
                                    let clamped = Math.max(0, Math.min(width, mouse.x));
                                    root.setVolume(clamped / width);
                                    root.volCursorX = Math.round(clamped);
                                    root.nudgeVolumeTip();
                                }
                            }
                        }
                        onReleased: mouse => {
                            if (mouse.button === Qt.LeftButton && !didDrag) {
                                root.toggleRightDrawer(audioPopup);
                            }
                        }
                        onWheel: wheel => {
                            root.setVolume(root.liveVol + (wheel.angleDelta.y > 0 ? 0.05 : -0.05));
                            root.volCursorX = Math.round(width * Math.max(0, Math.min(1, root.liveVol)));
                            root.nudgeVolumeTip();
                        }
                    }
                }
            }

            // Wi-Fi Only (icon on bar; hover tooltip shows SSID | ↓ speed | ↑ speed, no IP)
            Item {
                id: wifiBtn
                Layout.preferredWidth: 18
                Layout.fillHeight: true
                opacity: (wifiMa.containsMouse || wifiPopup.open) ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                SvgIcon {
                    anchors.centerIn: parent
                    name: root.wifiSsid === "Offline" ? "wifi-off" : "wifi"
                    size: 14
                    color: Theme.fgPrimary
                }
                MouseArea {
                    id: wifiMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        root.toggleRightDrawer(wifiPopup);
                    }
                }
            }

            // Notifications Bell (left-click -> NotifPopup, right/middle-click -> toggle DND)
            Item {
                id: notifBtn
                Layout.preferredWidth: 18
                Layout.fillHeight: true
                opacity: (notifMa.containsMouse || notifPopup.open) ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                SvgIcon {
                    anchors.centerIn: parent
                    name: root.dndActive ? "bell-off" : "bell"
                    size: 14
                    color: Theme.fgPrimary
                }
                Rectangle {
                    visible: notifHistoryModel.count > 0 && !root.dndActive
                    width: 5
                    height: 5
                    radius: 2.5
                    color: Theme.accent
                    anchors.right: parent.right
                    anchors.rightMargin: 1
                    anchors.top: parent.top
                    anchors.topMargin: 4
                }
                MouseArea {
                    id: notifMa
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            root.toggleRightDrawer(notifPopup);
                        } else {
                            let next = !root.dndActive;
                            root.dndActive = next;
                            if (next) notifToastModel.clear();
                        }
                    }
                }
            }

            // Power / Session (zero shortcut tooltip)
            Item {
                id: pwrBtn
                Layout.preferredWidth: 18
                Layout.fillHeight: true
                opacity: (pwrMa.containsMouse || pwrPopup.open) ? 1.0 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.animFade; easing.type: Easing.OutCubic } }
                SvgIcon {
                    anchors.centerIn: parent
                    name: "power"
                    size: 14
                    color: Theme.fgPrimary
                }
                MouseArea {
                    id: pwrMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (!pwrPopup.open) pwrPopup.keyboardMode = false;
                        root.toggleRightDrawer(pwrPopup);
                    }
                }
            }
        }
    }
}
