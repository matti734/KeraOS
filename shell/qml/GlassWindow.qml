import QtQuick
import QtQuick.Window
Window { id: w; color: "transparent"; flags: Qt.FramelessWindowHint; property string _last: ""
    // Opening animations wait until the first frames are really on screen, so building a panel never eats its own animation.
    // An animation that is interrupted carries on from where it is.
    property var _go: null; property int _n: 0
    function reveal(prep, anim) { if (visible && !_go) { anim.restart(); return } prep(); _n = 0; _go = anim; visible = true; late.restart(); requestUpdate() }
    function conceal(anim) { _go = null; if (visible) anim.restart() }
    function _start() { const g = _go; _go = null; if (g) g.restart() }
    Timer { id: late; interval: 300; onTriggered: w._start() }
    function collect(i, out) { for (const c of i.children) { if (!c.visible || c.opacity < 0.02) continue; if (c.isGlass) { const p = c.mapToItem(null, 0, 0), q = c.mapToItem(null, c.width, c.height); out.push([Math.round(p.x), Math.round(p.y), Math.round(q.x - p.x), Math.round(q.y - p.y), c.radius * (c.width > 0 ? (q.x - p.x) / c.width : 1), c.blurInset || 0]) } else collect(c, out) } return out }
    onAfterAnimating: { if (_go) { if (++_n < 3) requestUpdate(); else _start() } const r = collect(contentItem, []), k = JSON.stringify(r); if (k !== _last) { _last = k; Sys.blur(w, r) } }
    onVisibleChanged: { _last = ""; if (visible) again.restart(); else _go = null }
    Timer { id: again; property int n: 0; interval: 350; onTriggered: { w._last = ""; w.requestUpdate(); if (++n < 3) restart(); else n = 0 } } }
