.pragma library

// Safe recursive-descent math & programmer expression evaluator (no eval / Function)
function evaluate(rawExpr, lastAns, useDegrees) {
    if (!rawExpr || !rawExpr.trim()) {
        return { ok: true, empty: true, value: null, formatted: "" };
    }

    var s = rawExpr
        .replace(/×/g, "*")
        .replace(/÷/g, "/")
        .replace(/−/g, "-")
        .replace(/π/g, "pi")
        .replace(/√/g, "sqrt")
        .replace(/\s+/g, "");

    var pos = 0;
    var len = s.length;

    function peek() {
        return pos < len ? s.charAt(pos) : "";
    }

    function consume() {
        return s.charAt(pos++);
    }

    function isDigit(ch) {
        return ch >= "0" && ch <= "9";
    }

    function isHexDigit(ch) {
        return isDigit(ch) || (ch >= "a" && ch <= "f") || (ch >= "A" && ch <= "F");
    }

    function isAlpha(ch) {
        return (ch >= "a" && ch <= "z") || (ch >= "A" && ch <= "Z") || ch === "_";
    }

    function toRad(x) {
        return useDegrees ? (x * Math.PI / 180) : x;
    }

    function fromRad(x) {
        return useDegrees ? (x * 180 / Math.PI) : x;
    }

    function factorial(n) {
        if (n < 0 || !isFinite(n)) throw new Error("Domain error");
        if (Math.floor(n) !== n) throw new Error("Integer required");
        if (n > 170) throw new Error("Overflow");
        var res = 1;
        for (var i = 2; i <= n; i++) res *= i;
        return res;
    }

    function parseExpression() {
        var left = parseTerm();
        while (pos < len) {
            var ch = peek();
            if (ch === "+") {
                consume();
                left = left + parseTerm();
            } else if (ch === "-") {
                consume();
                left = left - parseTerm();
            } else {
                break;
            }
        }
        return left;
    }

    function parseTerm() {
        var left = parseUnary();
        while (pos < len) {
            var ch = peek();
            if (ch === "*") {
                consume();
                left = left * parseUnary();
            } else if (ch === "/") {
                consume();
                var denom = parseUnary();
                if (denom === 0) throw new Error("Division by zero");
                left = left / denom;
            } else if (ch === "(" || isAlpha(ch)) {
                left = left * parseUnary();
            } else {
                break;
            }
        }
        return left;
    }

    function parseUnary() {
        var ch = peek();
        if (ch === "+") {
            consume();
            return parseUnary();
        }
        if (ch === "-") {
            consume();
            return -parseUnary();
        }
        return parsePower();
    }

    function parsePower() {
        var base = parsePostfix();
        if (peek() === "^") {
            consume();
            var exp = parseUnary();
            base = Math.pow(base, exp);
        }
        return base;
    }

    function parsePostfix() {
        var val = parsePrimary();
        while (pos < len) {
            var ch = peek();
            if (ch === "%") {
                consume();
                val = val / 100;
            } else if (ch === "!") {
                consume();
                val = factorial(val);
            } else {
                break;
            }
        }
        return val;
    }

    function parsePrimary() {
        if (pos >= len) throw new Error("Incomplete");

        var ch = peek();

        if (ch === "(") {
            consume();
            var inner = parseExpression();
            if (peek() === ")") {
                consume();
            } else {
                throw new Error("Missing ')'");
            }
            return inner;
        }

        // Base-prefixed integer literals: 0x..., 0b..., 0o...
        if (ch === "0" && pos + 1 < len) {
            var next = s.charAt(pos + 1).toLowerCase();
            if (next === "x") {
                pos += 2;
                var hStart = pos;
                while (pos < len && isHexDigit(peek())) consume();
                if (pos === hStart) throw new Error("Invalid hex");
                return parseInt(s.slice(hStart, pos), 16);
            }
            if (next === "b") {
                pos += 2;
                var bStart = pos;
                while (pos < len && (peek() === "0" || peek() === "1")) consume();
                if (pos === bStart) throw new Error("Invalid binary");
                return parseInt(s.slice(bStart, pos), 2);
            }
            if (next === "o") {
                pos += 2;
                var oStart = pos;
                while (pos < len && peek() >= "0" && peek() <= "7") consume();
                if (pos === oStart) throw new Error("Invalid octal");
                return parseInt(s.slice(oStart, pos), 8);
            }
        }

        if (isDigit(ch) || ch === ".") {
            var start = pos;
            var dotSeen = false;
            while (pos < len) {
                var c = peek();
                if (isDigit(c)) {
                    consume();
                } else if (c === "." && !dotSeen) {
                    dotSeen = true;
                    consume();
                } else {
                    break;
                }
            }
            if (pos < len && (peek() === "e" || peek() === "E")) {
                var savePos = pos;
                consume();
                if (peek() === "+" || peek() === "-") consume();
                if (isDigit(peek())) {
                    while (isDigit(peek())) consume();
                } else {
                    pos = savePos;
                }
            }
            var numStr = s.slice(start, pos);
            var num = Number(numStr);
            if (isNaN(num)) throw new Error("Invalid number");
            return num;
        }

        if (isAlpha(ch)) {
            var idStart = pos;
            while (pos < len && isAlpha(peek())) consume();
            var name = s.slice(idStart, pos).toLowerCase();

            if (name === "pi") return Math.PI;
            if (name === "e") return Math.E;
            if (name === "ans") {
                return (lastAns !== null && lastAns !== undefined) ? lastAns : 0;
            }

            if (peek() !== "(") throw new Error("Expected '('");
            consume();
            var args = [parseExpression()];
            while (peek() === ",") {
                consume();
                args.push(parseExpression());
            }
            if (peek() === ")") {
                consume();
            } else {
                throw new Error("Missing ')'");
            }

            var a = args[0];
            var b = args.length > 1 ? args[1] : 0;
            switch (name) {
            case "sqrt":
                if (a < 0) throw new Error("Domain error");
                return Math.sqrt(a);
            case "cbrt":  return Math.cbrt(a);
            case "abs":   return Math.abs(a);
            case "sin":   return Math.sin(toRad(a));
            case "cos":   return Math.cos(toRad(a));
            case "tan":   return Math.tan(toRad(a));
            case "asin":
                if (a < -1 || a > 1) throw new Error("Domain error");
                return fromRad(Math.asin(a));
            case "acos":
                if (a < -1 || a > 1) throw new Error("Domain error");
                return fromRad(Math.acos(a));
            case "atan":  return fromRad(Math.atan(a));
            case "ln":
                if (a <= 0) throw new Error("Domain error");
                return Math.log(a);
            case "log":
                if (a <= 0) throw new Error("Domain error");
                return Math.log10(a);
            case "exp":   return Math.exp(a);
            case "floor": return Math.floor(a);
            case "ceil":  return Math.ceil(a);
            case "round": return Math.round(a);
            case "mod":
                if (args.length < 2 || b === 0) throw new Error("Invalid mod");
                return a % b;
            case "and":
                if (args.length < 2) throw new Error("Need 2 args");
                return (Math.trunc(a) & Math.trunc(b)) >>> 0;
            case "or":
                if (args.length < 2) throw new Error("Need 2 args");
                return (Math.trunc(a) | Math.trunc(b)) >>> 0;
            case "xor":
                if (args.length < 2) throw new Error("Need 2 args");
                return (Math.trunc(a) ^ Math.trunc(b)) >>> 0;
            case "not":
                return (~Math.trunc(a)) >>> 0;
            case "shl":
                if (args.length < 2) throw new Error("Need 2 args");
                return (Math.trunc(a) << Math.trunc(b)) >>> 0;
            case "shr":
                if (args.length < 2) throw new Error("Need 2 args");
                return (Math.trunc(a) >>> Math.trunc(b));
            default:
                throw new Error("Unknown: " + name);
            }
        }

        throw new Error("Unexpected '" + ch + "'");
    }

    try {
        var result = parseExpression();
        if (pos < len) {
            throw new Error("Unexpected '" + peek() + "'");
        }
        if (typeof result !== "number" || !isFinite(result)) {
            return { ok: false, error: "Math error", value: null, formatted: "" };
        }
        return {
            ok: true,
            empty: false,
            value: result,
            formatted: formatNumber(result)
        };
    } catch (err) {
        return {
            ok: false,
            error: err && err.message ? err.message : "Error",
            value: null,
            formatted: ""
        };
    }
}

function formatNumber(val) {
    if (Math.abs(val) < 1e-12 && val !== 0) {
        return val.toExponential(6).replace(/\.?0+e/, "e");
    }
    if (Math.abs(val) >= 1e12 || (Math.abs(val) > 0 && Math.abs(val) < 1e-6)) {
        return val.toPrecision(10).replace(/\.?0+(e|$)/, "$1");
    }
    var rounded = Number(val.toPrecision(12));
    return String(rounded);
}

function formatBases(val) {
    if (val === null || val === undefined || !isFinite(val)) {
        return { hex: "0", dec: "0", oct: "0", bin: "0" };
    }
    var n = Math.trunc(val);
    var u = n >>> 0;
    var binRaw = u.toString(2);
    // Pad to multiple of 4 for clean nibble grouping
    var padLen = (4 - (binRaw.length % 4)) % 4;
    var binPadded = "0".repeat(padLen) + binRaw;
    var binGrouped = binPadded.replace(/(.{4})(?=.)/g, "$1 ");
    return {
        hex: "0x" + u.toString(16).toUpperCase(),
        dec: String(n),
        oct: "0o" + u.toString(8),
        bin: binGrouped
    };
}
