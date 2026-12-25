.pragma library
// A small arithmetic parser for the calculator (no eval).
function evaluate(src) {
    const s = src.replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/\s+/g, "")
    let i = 0, ok = true
    function peek() { return s[i] }
    function number() {
        const m = /^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?/.exec(s.slice(i))
        if (!m) { ok = false; return 0 }
        i += m[0].length; return parseFloat(m[0])
    }
    function primary() {
        if (peek() === "-") { i++; return -primary() }
        if (peek() === "+") { i++; return primary() }
        if (peek() === "(") { i++; const v = sum(); if (peek() === ")") i++; else if (i < s.length) ok = false; return postfix(v) }
        return postfix(number())
    }
    function postfix(v) { while (peek() === "%") { i++; v /= 100 } return v }
    function term() {
        let v = primary()
        while (ok) {
            const c = peek()
            if (c === "*") { i++; v *= primary() }
            else if (c === "/") { i++; v /= primary() }
            else if (c === "(") v *= primary()
            else break
        }
        return v
    }
    function sum() {
        let v = term()
        while (ok) {
            const c = peek()
            if (c === "+" || c === "-") {
                i++
                const start = i, r = term()
                // "200 + 10%" adds ten percent of 200
                const pct = /^(\d+\.?\d*|\.\d+)%$/.test(s.slice(start, i))
                const d = pct ? v * r : r
                v = c === "+" ? v + d : v - d
            } else break
        }
        return v
    }
    if (!s) return null
    const v = sum()
    return ok && i === s.length && isFinite(v) ? v : null
}
function show(v) {
    const r = String(Number(v.toPrecision(12)))
    return r.replace(/-/g, "−")
}
