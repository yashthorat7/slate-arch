import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "."
import "evalExpr.js" as EvalExpr

ApplicationWindow {
    id: win
    title: "Calculator"
    visible: true
    width: 460
    height: 560
    minimumWidth: 260
    minimumHeight: 280
    color: CalcTheme.bgBase

    // Mode: "std" | "sci" | "prog"
    property string mode: "std"
    property bool secondFn: false
    property bool useDegrees: true

    // Calculator state
    property string expr: ""
    property string lastExpr: ""
    property var lastAns: null
    property real memoryVal: 0
    property bool hasMemory: false
    property string errorText: ""
    property bool justEvaluated: false
    property bool historyDrawerOpen: false
    property bool copiedFlash: false

    // Responsive metrics
    readonly property bool compactY: height < 390
    readonly property bool compactX: width < 380
    readonly property bool wideLayout: width >= 640
    readonly property bool sideExtra: mode !== "std" && width >= 700 && height < 660
    readonly property bool topExtra: mode !== "std" && !sideExtra
    readonly property bool showHistoryPanel: wideLayout || historyDrawerOpen

    readonly property int topBarH: compactY ? 28 : 32
    readonly property int pad: Math.max(8, Math.min(14, Math.round(Math.min(width, height) * 0.02)))
    readonly property int keyGap: Math.max(4, Math.min(8, Math.round(Math.min(width, height) * 0.012)))
    readonly property int displayH: {
        var base = Math.round((height - topBarH) * (mode === "prog" ? 0.30 : 0.25));
        return Math.max(mode === "prog" ? 96 : 64, Math.min(mode === "prog" ? 190 : 156, base));
    }

    readonly property var liveEval: EvalExpr.evaluate(expr, lastAns, useDegrees)
    readonly property string livePreview: (!liveEval.empty && liveEval.ok) ? liveEval.formatted : ""
    readonly property var activeNum: (!liveEval.empty && liveEval.ok)
        ? liveEval.value
        : (lastAns !== null ? lastAns : 0)
    readonly property var baseInfo: EvalExpr.formatBases(activeNum)

    ListModel {
        id: historyModel
    }

    Timer {
        id: copyTimer
        interval: 1200
        onTriggered: win.copiedFlash = false
    }

    TextInput {
        id: clipboardHelper
        visible: false
    }

    function copyValue(text) {
        if (!text || text.length === 0) return;
        clipboardHelper.text = text;
        clipboardHelper.selectAll();
        clipboardHelper.copy();
        copiedFlash = true;
        copyTimer.restart();
    }

    function copyCurrentResult() {
        var target = livePreview !== "" ? livePreview : (expr !== "" ? expr : (lastAns !== null ? EvalExpr.formatNumber(lastAns) : ""));
        copyValue(target);
    }

    function pasteFromClipboard() {
        clipboardHelper.text = "";
        clipboardHelper.paste();
        var pasted = clipboardHelper.text;
        if (!pasted) return;
        pasted = pasted.trim().replace(/÷/g, "/");
        if (justEvaluated) {
            expr = pasted;
            justEvaluated = false;
        } else {
            expr += pasted;
        }
        errorText = "";
    }

    function appendToken(tok, isOperator) {
        errorText = "";
        if (justEvaluated) {
            if (isOperator) {
                expr = (lastAns !== null ? EvalExpr.formatNumber(lastAns) : "0") + tok;
            } else {
                expr = tok;
            }
            justEvaluated = false;
            return;
        }
        expr += tok;
    }

    function wrapReciprocal() {
        errorText = "";
        if (!expr.trim()) {
            expr = "1/(";
            justEvaluated = false;
            return;
        }
        expr = "1/(" + expr + ")";
        justEvaluated = false;
    }

    function toggleParen() {
        var openCount = (expr.match(/\(/g) || []).length;
        var closeCount = (expr.match(/\)/g) || []).length;
        var last = expr.length > 0 ? expr.charAt(expr.length - 1) : "";
        if (openCount > closeCount && last !== "" && "+−×/^(".indexOf(last) === -1) {
            appendToken(")", false);
        } else {
            appendToken("(", false);
        }
    }

    function backspace() {
        errorText = "";
        if (justEvaluated) justEvaluated = false;
        if (expr.length > 0) expr = expr.slice(0, expr.length - 1);
    }

    function clearAll() {
        if (expr === "" && errorText === "") lastExpr = "";
        expr = "";
        errorText = "";
        justEvaluated = false;
    }

    function memoryClear() {
        memoryVal = 0;
        hasMemory = false;
    }

    function memoryRecall() {
        if (!hasMemory) return;
        var v = EvalExpr.formatNumber(memoryVal);
        if (justEvaluated) {
            expr = v;
            justEvaluated = false;
        } else {
            expr += v;
        }
        errorText = "";
    }

    function memoryAdd(sign) {
        var v = (!liveEval.empty && liveEval.ok) ? liveEval.value : (lastAns !== null ? lastAns : 0);
        memoryVal = memoryVal + sign * v;
        hasMemory = true;
    }

    function commitEvaluate() {
        if (!expr.trim()) return;
        var res = EvalExpr.evaluate(expr, lastAns, useDegrees);
        if (!res.ok) {
            errorText = res.error || "Invalid";
            return;
        }
        if (res.empty) return;

        var rawExpr = expr;
        lastExpr = rawExpr;
        lastAns = res.value;
        historyModel.insert(0, {
            expression: rawExpr,
            result: res.formatted
        });
        if (historyModel.count > 100) {
            historyModel.remove(historyModel.count - 1);
        }
        expr = res.formatted;
        errorText = "";
        justEvaluated = true;
    }

    // Minimal flat pill button for top bar & memory strip (zero tinted washes / borders)
    component PillButton: Rectangle {
        id: pill
        property string label: ""
        property bool active: false
        property bool accentText: false
        property bool subtle: false
        signal clicked()

        implicitHeight: subtle ? 20 : (win.compactY ? 20 : 22)
        implicitWidth: Math.max(subtle ? 24 : 28, pillLabel.implicitWidth + (subtle ? 10 : 14))
        radius: CalcTheme.radiusInput
        color: pill.active
            ? CalcTheme.bgElevated
            : (pillMouse.containsMouse ? CalcTheme.bgElevated : "transparent")
        border.width: 0

        Behavior on color { ColorAnimation { duration: 95 } }

        Text {
            id: pillLabel
            anchors.centerIn: parent
            text: pill.label
            font.family: CalcTheme.uiFont
            font.pixelSize: pill.subtle ? 10 : (win.compactY ? 11 : 12)
            font.weight: pill.active ? Font.DemiBold : Font.Medium
            color: pill.accentText
                ? CalcTheme.accent
                : (pill.active || pillMouse.containsMouse
                    ? CalcTheme.fgPrimary
                    : (pill.subtle ? CalcTheme.fgDim : CalcTheme.fgMuted))
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    // Crisp Lucide-style copy / check icon button
    component CopyIconButton: Rectangle {
        id: copyBtn
        property bool checked: false
        property int iconPx: 14
        signal clicked()

        implicitWidth: win.compactY ? 22 : 24
        implicitHeight: win.compactY ? 20 : 22
        radius: CalcTheme.radiusInput
        color: copyMouse.containsMouse ? CalcTheme.bgElevated : "transparent"

        Behavior on color { ColorAnimation { duration: 95 } }

        Canvas {
            id: copyCanvas
            anchors.centerIn: parent
            width: copyBtn.iconPx
            height: copyBtn.iconPx
            property bool isCheck: copyBtn.checked
            property color strokeColor: copyBtn.checked
                ? CalcTheme.accent
                : (copyMouse.containsMouse ? CalcTheme.fgPrimary : CalcTheme.fgMuted)
            onIsCheckChanged: requestPaint()
            onStrokeColorChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                var s = width / 24.0;
                ctx.save();
                ctx.scale(s, s);
                ctx.strokeStyle = strokeColor.toString();
                ctx.lineWidth = 2.0;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                if (isCheck) {
                    ctx.beginPath();
                    ctx.moveTo(4, 13);
                    ctx.lineTo(9.5, 18.5);
                    ctx.lineTo(20, 6.5);
                    ctx.stroke();
                } else {
                    // Front rounded rectangle
                    var x = 9, y = 9, w = 13, h = 13, r = 2.5;
                    ctx.beginPath();
                    ctx.moveTo(x + r, y);
                    ctx.lineTo(x + w - r, y);
                    ctx.quadraticCurveTo(x + w, y, x + w, y + r);
                    ctx.lineTo(x + w, y + h - r);
                    ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
                    ctx.lineTo(x + r, y + h);
                    ctx.quadraticCurveTo(x, y + h, x, y + h - r);
                    ctx.lineTo(x, y + r);
                    ctx.quadraticCurveTo(x, y, x + r, y);
                    ctx.closePath();
                    ctx.stroke();
                    // Back L-frame
                    ctx.beginPath();
                    ctx.moveTo(5, 15);
                    ctx.lineTo(4, 15);
                    ctx.quadraticCurveTo(2, 15, 2, 13);
                    ctx.lineTo(2, 4);
                    ctx.quadraticCurveTo(2, 2, 4, 2);
                    ctx.lineTo(13, 2);
                    ctx.quadraticCurveTo(15, 2, 15, 4);
                    ctx.lineTo(15, 5);
                    ctx.stroke();
                }
                ctx.restore();
            }
        }

        MouseArea {
            id: copyMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: copyBtn.clicked()
        }
    }

    // Base readout row (Programmer mode — click to copy representation)
    component BaseRow: Rectangle {
        id: bRow
        property string tag: ""
        property string valueText: ""
        property bool highlighted: false
        signal clicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 18
        radius: CalcTheme.radiusSm
        color: bMouse.containsMouse ? CalcTheme.bgElevated : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: 8

            Text {
                Layout.preferredWidth: 30
                text: bRow.tag
                font.family: CalcTheme.uiFont
                font.pixelSize: CalcTheme.textBadge
                font.weight: Font.DemiBold
                color: bRow.highlighted ? CalcTheme.accent : CalcTheme.fgDim
            }

            Text {
                Layout.fillWidth: true
                text: bRow.valueText
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideLeft
                font.family: CalcTheme.monoFont
                font.pixelSize: CalcTheme.textXs
                color: bMouse.containsMouse || bRow.highlighted ? CalcTheme.fgPrimary : CalcTheme.fgMuted
            }
        }

        MouseArea {
            id: bMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bRow.clicked()
        }
    }

    // Flat matte keypad button — solid palette tokens only, zero tinted washes / hard borders
    component CalcKey: Rectangle {
        id: keyBtn
        property string label: ""
        property string kind: "num" // "num" | "op" | "fn" | "eq" | "sci" | "hex"
        property bool toggled: false
        signal triggered()

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: 26
        Layout.minimumHeight: 22
        radius: Math.max(4, Math.min(CalcTheme.radiusPopup, Math.round(Math.min(width, height) * 0.22)))

        readonly property color baseColor: {
            if (kind === "eq")  return CalcTheme.accent;
            if (toggled)        return CalcTheme.bgHover;
            if (kind === "op")  return CalcTheme.bgHover;
            if (kind === "fn")  return CalcTheme.bgBase;
            if (kind === "sci") return CalcTheme.bgBase;
            if (kind === "hex") return CalcTheme.bgElevated;
            return CalcTheme.bgElevated;
        }

        readonly property color hoverColor: {
            if (kind === "eq")  return Qt.lighter(CalcTheme.accent, 1.07);
            if (kind === "op")  return Qt.lighter(CalcTheme.bgHover, 1.12);
            if (kind === "fn")  return CalcTheme.bgElevated;
            if (kind === "sci") return CalcTheme.bgElevated;
            return CalcTheme.bgHover;
        }

        color: keyMouse.containsMouse ? hoverColor : baseColor
        border.width: 0

        scale: keyMouse.pressed ? 0.97 : 1.0
        Behavior on scale { NumberAnimation { duration: 70; easing.type: Easing.OutQuad } }
        Behavior on color { ColorAnimation { duration: 90 } }

        Text {
            visible: keyBtn.label !== "⌫"
            anchors.centerIn: parent
            text: keyBtn.label
            font.family: (keyBtn.kind === "num" || keyBtn.kind === "op" || keyBtn.kind === "eq" || keyBtn.kind === "hex")
                ? CalcTheme.monoFont
                : CalcTheme.uiFont
            font.pixelSize: {
                var base = Math.min(keyBtn.height * 0.42, keyBtn.width * 0.28);
                if (keyBtn.kind === "op" || keyBtn.kind === "eq") {
                    return Math.max(13, Math.min(25, Math.round(base * 1.12)));
                }
                if (keyBtn.kind === "sci") {
                    return Math.max(10, Math.min(15, Math.round(base * 0.72)));
                }
                if (keyBtn.kind === "hex") {
                    return Math.max(11, Math.min(18, Math.round(base * 0.85)));
                }
                if (keyBtn.kind === "fn") {
                    return Math.max(11, Math.min(18, Math.round(base * 0.88)));
                }
                return Math.max(12, Math.min(24, Math.round(base)));
            }
            font.weight: (keyBtn.kind === "eq" || keyBtn.kind === "op" || keyBtn.toggled) ? Font.DemiBold : Font.Medium
            color: {
                if (keyBtn.kind === "eq")  return CalcTheme.bgBase;
                if (keyBtn.kind === "fn" && keyBtn.label === "C" && keyMouse.containsMouse) return CalcTheme.statusErr;
                if (keyBtn.kind === "fn")  return keyMouse.containsMouse ? CalcTheme.fgPrimary : CalcTheme.fgMuted;
                if (keyBtn.kind === "sci") return keyBtn.toggled || keyMouse.containsMouse ? CalcTheme.fgPrimary : CalcTheme.fgMuted;
                return CalcTheme.fgPrimary;
            }
        }

        // Crisp vector backspace icon
        Canvas {
            visible: keyBtn.label === "⌫"
            anchors.centerIn: parent
            readonly property int iconSize: Math.max(16, Math.min(24, Math.round(Math.min(keyBtn.height * 0.38, keyBtn.width * 0.26))))
            width: iconSize
            height: iconSize
            property color strokeColor: keyMouse.containsMouse ? CalcTheme.fgPrimary : CalcTheme.fgMuted
            onStrokeColorChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                var s = width / 24.0;
                ctx.save();
                ctx.scale(s, s);
                ctx.strokeStyle = strokeColor.toString();
                ctx.lineWidth = 1.9;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.beginPath();
                ctx.moveTo(20, 5);
                ctx.lineTo(9, 5);
                ctx.lineTo(2, 12);
                ctx.lineTo(9, 19);
                ctx.lineTo(20, 19);
                ctx.quadraticCurveTo(22, 19, 22, 17);
                ctx.lineTo(22, 7);
                ctx.quadraticCurveTo(22, 5, 20, 5);
                ctx.closePath();
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(18, 9.5);
                ctx.lineTo(13, 14.5);
                ctx.moveTo(13, 9.5);
                ctx.lineTo(18, 14.5);
                ctx.stroke();
                ctx.restore();
            }
        }

        MouseArea {
            id: keyMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: keyBtn.triggered()
        }
    }

    FocusScope {
        id: rootFocus
        anchors.fill: parent
        focus: true

        Keys.onPressed: function(event) {
            var k = event.key;
            var ctrl = (event.modifiers & Qt.ControlModifier) !== 0;

            if (ctrl && k === Qt.Key_C) { win.copyCurrentResult(); event.accepted = true; return; }
            if (ctrl && k === Qt.Key_V) { win.pasteFromClipboard(); event.accepted = true; return; }
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Equal) {
                win.commitEvaluate(); event.accepted = true; return;
            }
            if (k === Qt.Key_Backspace) { win.backspace(); event.accepted = true; return; }
            if (k === Qt.Key_Escape || k === Qt.Key_Delete) { win.clearAll(); event.accepted = true; return; }
            if (k === Qt.Key_S && !ctrl) { win.mode = (win.mode === "sci" ? "std" : "sci"); event.accepted = true; return; }
            if (k === Qt.Key_P && !ctrl) { win.mode = (win.mode === "prog" ? "std" : "prog"); event.accepted = true; return; }
            if (k === Qt.Key_H && !ctrl) {
                if (!win.wideLayout) win.historyDrawerOpen = !win.historyDrawerOpen;
                event.accepted = true; return;
            }
            if (k === Qt.Key_D && !ctrl && win.mode === "sci") { win.useDegrees = !win.useDegrees; event.accepted = true; return; }

            var t = event.text;
            if (!t || t.length === 0) return;
            var ch = t.charAt(0);
            if ("0123456789.".indexOf(ch) !== -1) { win.appendToken(ch, false); event.accepted = true; }
            else if (win.mode === "prog" && "abcdefABCDEFxoXO".indexOf(ch) !== -1) { win.appendToken(ch, false); event.accepted = true; }
            else if (ch === "+") { win.appendToken("+", true); event.accepted = true; }
            else if (ch === "-") { win.appendToken("−", true); event.accepted = true; }
            else if (ch === "*") { win.appendToken("×", true); event.accepted = true; }
            else if (ch === "/") { win.appendToken("/", true); event.accepted = true; }
            else if (ch === "^") { win.appendToken("^", true); event.accepted = true; }
            else if (ch === "%") { win.appendToken("%", true); event.accepted = true; }
            else if ("()!,".indexOf(ch) !== -1) { win.appendToken(ch, false); event.accepted = true; }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Ultra-thin minimal top strip (no close button)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: win.topBarH
                color: CalcTheme.bgBase

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: win.pad
                    anchors.rightMargin: win.pad
                    spacing: 3

                    PillButton {
                        label: win.compactX ? "Std" : "Standard"
                        active: win.mode === "std"
                        onClicked: win.mode = "std"
                    }
                    PillButton {
                        label: win.compactX ? "Sci" : "Scientific"
                        active: win.mode === "sci"
                        onClicked: win.mode = "sci"
                    }
                    PillButton {
                        label: win.compactX ? "Prog" : "Programmer"
                        active: win.mode === "prog"
                        onClicked: win.mode = "prog"
                    }

                    PillButton {
                        visible: win.mode === "sci"
                        label: win.useDegrees ? "DEG" : "RAD"
                        active: true
                        onClicked: win.useDegrees = !win.useDegrees
                    }

                    Item { Layout.fillWidth: true }

                    CopyIconButton {
                        checked: win.copiedFlash
                        iconPx: 14
                        onClicked: win.copyCurrentResult()
                    }

                    PillButton {
                        visible: !win.wideLayout
                        label: win.compactX ? "Hist" : "History"
                        active: win.historyDrawerOpen
                        onClicked: win.historyDrawerOpen = !win.historyDrawerOpen
                    }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: CalcTheme.borderSubtle
                }
            }

            // Main Body — edge-to-edge responsive
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Calculator Pane
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0
                    visible: win.wideLayout || !win.historyDrawerOpen

                    // Un-containerized open display / answer area (sits directly on bgBase!)
                    Item {
                        id: displayArea
                        Layout.fillWidth: true
                        Layout.preferredHeight: win.displayH

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: win.pad + 4
                            anchors.rightMargin: win.pad + 4
                            anchors.topMargin: Math.max(6, Math.round(displayArea.height * 0.08))
                            anchors.bottomMargin: Math.max(6, Math.round(displayArea.height * 0.08))
                            spacing: 2

                            // Subtle top meta row: memory pills + previous expression
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                PillButton { subtle: true; label: "MC"; active: false; onClicked: win.memoryClear(); visible: win.hasMemory }
                                PillButton { subtle: true; label: "MR"; active: win.hasMemory; onClicked: win.memoryRecall() }
                                PillButton { subtle: true; label: "M+"; onClicked: win.memoryAdd(1) }
                                PillButton { subtle: true; label: "M−"; onClicked: win.memoryAdd(-1) }

                                Item { Layout.fillWidth: true }

                                Text {
                                    visible: displayArea.height >= 72 && win.lastExpr !== ""
                                    text: win.lastExpr + " ="
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                    font.family: CalcTheme.monoFont
                                    font.pixelSize: CalcTheme.textSm
                                    color: CalcTheme.fgDim
                                }
                            }

                            Item { Layout.fillHeight: true }

                            // Main expression / result
                            Text {
                                Layout.fillWidth: true
                                text: win.expr === "" ? "0" : win.expr
                                horizontalAlignment: Text.AlignRight
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideLeft
                                font.family: CalcTheme.monoFont
                                font.pixelSize: {
                                    var hMax = Math.max(20, Math.min(48, Math.round(displayArea.height * (win.mode === "prog" ? 0.24 : 0.36))));
                                    var l = text.length;
                                    if (l > 24) return Math.max(14, Math.round(hMax * 0.48));
                                    if (l > 16) return Math.max(16, Math.round(hMax * 0.66));
                                    if (l > 11) return Math.max(18, Math.round(hMax * 0.84));
                                    return hMax;
                                }
                                font.weight: Font.Medium
                                color: win.expr === "" ? CalcTheme.fgDim : CalcTheme.fgPrimary

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.copyCurrentResult()
                                }
                            }

                            // Live preview / error line
                            Text {
                                Layout.fillWidth: true
                                visible: text !== ""
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideLeft
                                font.family: CalcTheme.monoFont
                                font.pixelSize: Math.max(11, Math.min(15, Math.round(displayArea.height * 0.12)))
                                font.weight: Font.Medium
                                text: {
                                    if (win.errorText !== "") return win.errorText;
                                    if (win.justEvaluated || win.expr === "") return "";
                                    if (win.livePreview !== "" && win.livePreview !== win.expr) {
                                        return "= " + win.livePreview;
                                    }
                                    return "";
                                }
                                color: win.errorText !== "" ? CalcTheme.statusErr : CalcTheme.accent
                            }

                            // Programmer base conversion strip (clean, un-boxed, click to copy)
                            GridLayout {
                                visible: win.mode === "prog"
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                columns: win.width >= 560 ? 2 : 1
                                rowSpacing: 1
                                columnSpacing: 12

                                BaseRow { tag: "HEX"; valueText: win.baseInfo.hex; highlighted: win.expr.toLowerCase().indexOf("0x") === 0; onClicked: win.copyValue(win.baseInfo.hex) }
                                BaseRow { tag: "OCT"; valueText: win.baseInfo.oct; highlighted: win.expr.toLowerCase().indexOf("0o") === 0; onClicked: win.copyValue(win.baseInfo.oct) }
                                BaseRow { tag: "DEC"; valueText: win.baseInfo.dec; highlighted: true; onClicked: win.copyValue(win.baseInfo.dec) }
                                BaseRow { tag: "BIN"; valueText: win.baseInfo.bin; highlighted: win.expr.toLowerCase().indexOf("0b") === 0; onClicked: win.copyValue(win.baseInfo.bin.replace(/\s+/g, "")) }
                            }
                        }

                        // Quiet single hairline separating answer area from keypad (edge-to-edge)
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: CalcTheme.borderSubtle
                        }
                    }

                    // Keypad Section
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.margins: win.pad
                        spacing: win.keyGap

                        // Top Extra Strip (Scientific / Programmer on tall panes)
                        GridLayout {
                            visible: win.topExtra && win.mode === "sci"
                            Layout.fillWidth: true
                            Layout.preferredHeight: visible ? Math.max(76, Math.round((win.height - win.topBarH - win.displayH) * 0.34)) : 0
                            columns: 5
                            rowSpacing: win.keyGap
                            columnSpacing: win.keyGap

                            CalcKey { label: "2nd"; kind: "sci"; toggled: win.secondFn; onTriggered: win.secondFn = !win.secondFn }
                            CalcKey { label: win.secondFn ? "asin" : "sin"; kind: "sci"; onTriggered: win.appendToken((win.secondFn ? "asin(" : "sin("), false) }
                            CalcKey { label: win.secondFn ? "acos" : "cos"; kind: "sci"; onTriggered: win.appendToken((win.secondFn ? "acos(" : "cos("), false) }
                            CalcKey { label: win.secondFn ? "atan" : "tan"; kind: "sci"; onTriggered: win.appendToken((win.secondFn ? "atan(" : "tan("), false) }
                            CalcKey { label: "ans"; kind: "sci"; onTriggered: win.appendToken("ans", false) }

                            CalcKey { label: "ln";  kind: "sci"; onTriggered: win.appendToken("ln(", false) }
                            CalcKey { label: "log"; kind: "sci"; onTriggered: win.appendToken("log(", false) }
                            CalcKey { label: "√";   kind: "sci"; onTriggered: win.appendToken("sqrt(", false) }
                            CalcKey { label: "x²";  kind: "sci"; onTriggered: win.appendToken("^2", true) }
                            CalcKey { label: "xʸ";  kind: "sci"; onTriggered: win.appendToken("^", true) }

                            CalcKey { label: "1/x"; kind: "sci"; onTriggered: win.wrapReciprocal() }
                            CalcKey { label: "n!";  kind: "sci"; onTriggered: win.appendToken("!", true) }
                            CalcKey { label: "abs"; kind: "sci"; onTriggered: win.appendToken("abs(", false) }
                            CalcKey { label: "π";   kind: "sci"; onTriggered: win.appendToken("π", false) }
                            CalcKey { label: "e";   kind: "sci"; onTriggered: win.appendToken("e", false) }
                        }

                        GridLayout {
                            visible: win.topExtra && win.mode === "prog"
                            Layout.fillWidth: true
                            Layout.preferredHeight: visible ? Math.max(76, Math.round((win.height - win.topBarH - win.displayH) * 0.34)) : 0
                            columns: 5
                            rowSpacing: win.keyGap
                            columnSpacing: win.keyGap

                            CalcKey { label: "A";   kind: "hex"; onTriggered: win.appendToken("A", false) }
                            CalcKey { label: "B";   kind: "hex"; onTriggered: win.appendToken("B", false) }
                            CalcKey { label: "C";   kind: "hex"; onTriggered: win.appendToken("C", false) }
                            CalcKey { label: "D";   kind: "hex"; onTriggered: win.appendToken("D", false) }
                            CalcKey { label: "E";   kind: "hex"; onTriggered: win.appendToken("E", false) }

                            CalcKey { label: "F";   kind: "hex"; onTriggered: win.appendToken("F", false) }
                            CalcKey { label: "0x";  kind: "sci"; onTriggered: win.appendToken("0x", false) }
                            CalcKey { label: "0b";  kind: "sci"; onTriggered: win.appendToken("0b", false) }
                            CalcKey { label: "mod"; kind: "sci"; onTriggered: win.appendToken("mod(", false) }
                            CalcKey { label: ",";   kind: "sci"; onTriggered: win.appendToken(",", false) }

                            CalcKey { label: "AND"; kind: "sci"; onTriggered: win.appendToken("and(", false) }
                            CalcKey { label: "OR";  kind: "sci"; onTriggered: win.appendToken("or(", false) }
                            CalcKey { label: "XOR"; kind: "sci"; onTriggered: win.appendToken("xor(", false) }
                            CalcKey { label: "<<";  kind: "sci"; onTriggered: win.appendToken("shl(", false) }
                            CalcKey { label: ">>";  kind: "sci"; onTriggered: win.appendToken("shr(", false) }
                        }

                        // Side-by-side layout on wide landscape panes
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: win.keyGap

                            // Side Scientific Grid (3x5)
                            GridLayout {
                                visible: win.sideExtra && win.mode === "sci"
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                Layout.preferredWidth: 3
                                columns: 3
                                rows: 5
                                rowSpacing: win.keyGap
                                columnSpacing: win.keyGap

                                CalcKey { label: "2nd"; kind: "sci"; toggled: win.secondFn; onTriggered: win.secondFn = !win.secondFn }
                                CalcKey { label: win.secondFn ? "asin" : "sin"; kind: "sci"; onTriggered: win.appendToken((win.secondFn ? "asin(" : "sin("), false) }
                                CalcKey { label: win.secondFn ? "acos" : "cos"; kind: "sci"; onTriggered: win.appendToken((win.secondFn ? "acos(" : "cos("), false) }

                                CalcKey { label: win.secondFn ? "atan" : "tan"; kind: "sci"; onTriggered: win.appendToken((win.secondFn ? "atan(" : "tan("), false) }
                                CalcKey { label: "ln";  kind: "sci"; onTriggered: win.appendToken("ln(", false) }
                                CalcKey { label: "log"; kind: "sci"; onTriggered: win.appendToken("log(", false) }

                                CalcKey { label: "√";   kind: "sci"; onTriggered: win.appendToken("sqrt(", false) }
                                CalcKey { label: "x²";  kind: "sci"; onTriggered: win.appendToken("^2", true) }
                                CalcKey { label: "xʸ";  kind: "sci"; onTriggered: win.appendToken("^", true) }

                                CalcKey { label: "1/x"; kind: "sci"; onTriggered: win.wrapReciprocal() }
                                CalcKey { label: "n!";  kind: "sci"; onTriggered: win.appendToken("!", true) }
                                CalcKey { label: "abs"; kind: "sci"; onTriggered: win.appendToken("abs(", false) }

                                CalcKey { label: "π";   kind: "sci"; onTriggered: win.appendToken("π", false) }
                                CalcKey { label: "e";   kind: "sci"; onTriggered: win.appendToken("e", false) }
                                CalcKey { label: "ans"; kind: "sci"; onTriggered: win.appendToken("ans", false) }
                            }

                            // Side Programmer Grid (3x5)
                            GridLayout {
                                visible: win.sideExtra && win.mode === "prog"
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                Layout.preferredWidth: 3
                                columns: 3
                                rows: 5
                                rowSpacing: win.keyGap
                                columnSpacing: win.keyGap

                                CalcKey { label: "A";   kind: "hex"; onTriggered: win.appendToken("A", false) }
                                CalcKey { label: "B";   kind: "hex"; onTriggered: win.appendToken("B", false) }
                                CalcKey { label: "C";   kind: "hex"; onTriggered: win.appendToken("C", false) }

                                CalcKey { label: "D";   kind: "hex"; onTriggered: win.appendToken("D", false) }
                                CalcKey { label: "E";   kind: "hex"; onTriggered: win.appendToken("E", false) }
                                CalcKey { label: "F";   kind: "hex"; onTriggered: win.appendToken("F", false) }

                                CalcKey { label: "0x";  kind: "sci"; onTriggered: win.appendToken("0x", false) }
                                CalcKey { label: "0b";  kind: "sci"; onTriggered: win.appendToken("0b", false) }
                                CalcKey { label: ",";   kind: "sci"; onTriggered: win.appendToken(",", false) }

                                CalcKey { label: "AND"; kind: "sci"; onTriggered: win.appendToken("and(", false) }
                                CalcKey { label: "OR";  kind: "sci"; onTriggered: win.appendToken("or(", false) }
                                CalcKey { label: "XOR"; kind: "sci"; onTriggered: win.appendToken("xor(", false) }

                                CalcKey { label: "NOT"; kind: "sci"; onTriggered: win.appendToken("not(", false) }
                                CalcKey { label: "<<";  kind: "sci"; onTriggered: win.appendToken("shl(", false) }
                                CalcKey { label: ">>";  kind: "sci"; onTriggered: win.appendToken("shr(", false) }
                            }

                            // Standard 4x5 Keypad (uses "/" instead of "÷")
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 4
                                columns: 4
                                rows: 5
                                rowSpacing: win.keyGap
                                columnSpacing: win.keyGap

                                CalcKey { label: "C";   kind: "fn";  onTriggered: win.clearAll() }
                                CalcKey { label: "( )"; kind: "fn";  onTriggered: win.toggleParen() }
                                CalcKey { label: "%";   kind: "fn";  onTriggered: win.appendToken("%", true) }
                                CalcKey { label: "/";   kind: "op";  onTriggered: win.appendToken("/", true) }

                                CalcKey { label: "7";   kind: "num"; onTriggered: win.appendToken("7", false) }
                                CalcKey { label: "8";   kind: "num"; onTriggered: win.appendToken("8", false) }
                                CalcKey { label: "9";   kind: "num"; onTriggered: win.appendToken("9", false) }
                                CalcKey { label: "×";   kind: "op";  onTriggered: win.appendToken("×", true) }

                                CalcKey { label: "4";   kind: "num"; onTriggered: win.appendToken("4", false) }
                                CalcKey { label: "5";   kind: "num"; onTriggered: win.appendToken("5", false) }
                                CalcKey { label: "6";   kind: "num"; onTriggered: win.appendToken("6", false) }
                                CalcKey { label: "−";   kind: "op";  onTriggered: win.appendToken("−", true) }

                                CalcKey { label: "1";   kind: "num"; onTriggered: win.appendToken("1", false) }
                                CalcKey { label: "2";   kind: "num"; onTriggered: win.appendToken("2", false) }
                                CalcKey { label: "3";   kind: "num"; onTriggered: win.appendToken("3", false) }
                                CalcKey { label: "+";   kind: "op";  onTriggered: win.appendToken("+", true) }

                                CalcKey { label: "0";   kind: "num"; onTriggered: win.appendToken("0", false) }
                                CalcKey { label: ".";   kind: "num"; onTriggered: win.appendToken(".", false) }
                                CalcKey { label: "⌫";   kind: "fn";  onTriggered: win.backspace() }
                                CalcKey { label: "=";   kind: "eq";  onTriggered: win.commitEvaluate() }
                            }
                        }
                    }
                }

                // Hairline Divider
                Rectangle {
                    visible: win.wideLayout
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    color: CalcTheme.borderSubtle
                }

                // History Panel (flat solid bgBase — zero translucent tint)
                Rectangle {
                    visible: win.showHistoryPanel
                    Layout.fillHeight: true
                    Layout.fillWidth: !win.wideLayout
                    Layout.preferredWidth: win.wideLayout ? Math.min(290, Math.max(190, Math.round(win.width * 0.27))) : -1
                    color: CalcTheme.bgBase

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: win.pad
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "History"
                                font.family: CalcTheme.uiFont
                                font.pixelSize: CalcTheme.textSm
                                font.weight: Font.DemiBold
                                color: CalcTheme.fgMuted
                            }

                            Item { Layout.fillWidth: true }

                            PillButton {
                                visible: historyModel.count > 0
                                label: "Clear"
                                onClicked: historyModel.clear()
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.centerIn: parent
                                visible: historyModel.count === 0
                                text: "No history yet"
                                font.family: CalcTheme.uiFont
                                font.pixelSize: CalcTheme.textSm
                                color: CalcTheme.fgDim
                            }

                            ListView {
                                id: historyList
                                anchors.fill: parent
                                clip: true
                                spacing: 4
                                model: historyModel
                                visible: historyModel.count > 0

                                ScrollBar.vertical: ScrollBar {
                                    policy: ScrollBar.AsNeeded
                                }

                                delegate: Rectangle {
                                    id: histItem
                                    required property string expression
                                    required property string result
                                    width: ListView.view.width
                                    height: histCol.implicitHeight + 12
                                    radius: CalcTheme.radiusControl
                                    color: histHover.hovered ? CalcTheme.bgElevated : "transparent"
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 90 } }

                                    HoverHandler {
                                        id: histHover
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            win.expr = histItem.result;
                                            win.errorText = "";
                                            win.justEvaluated = false;
                                            if (!win.wideLayout) win.historyDrawerOpen = false;
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 8
                                        spacing: 4
                                        z: 1

                                        CopyIconButton {
                                            opacity: histHover.hovered ? 1.0 : 0.0
                                            enabled: histHover.hovered
                                            iconPx: 12
                                            onClicked: win.copyValue(histItem.result)
                                            Behavior on opacity { NumberAnimation { duration: 90 } }
                                        }

                                        ColumnLayout {
                                            id: histCol
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                text: histItem.expression + " ="
                                                horizontalAlignment: Text.AlignRight
                                                elide: Text.ElideLeft
                                                font.family: CalcTheme.monoFont
                                                font.pixelSize: CalcTheme.textXs
                                                color: CalcTheme.fgDim
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: histItem.result
                                                horizontalAlignment: Text.AlignRight
                                                elide: Text.ElideLeft
                                                font.family: CalcTheme.monoFont
                                                font.pixelSize: CalcTheme.textLg
                                                font.weight: Font.Medium
                                                color: CalcTheme.fgPrimary
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
