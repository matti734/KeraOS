import QtQuick
// Nine dots to draw a pattern on. Passing over a dot takes it along, as on a phone.
Item { id: p; property color ink: Theme.text; property color line: Theme.vivid; property bool enabled_: true; property bool hide: false; signal drawn(var dots); property var dots: []; property bool bad: false; property point tip: Qt.point(0, 0); property bool down: false
    implicitWidth: 236; implicitHeight: 236; readonly property real cell: width / 3
    function at(i) { return Qt.point((i % 3 + 0.5) * cell, (Math.floor(i / 3) + 0.5) * cell) }
    function clear() { dots = []; bad = false; down = false }
    function wrong() { bad = true; shake.restart(); gone.restart() }
    function add(i) { if (dots.includes(i)) return; const l = dots.slice(); if (l.length) { const a = l[l.length - 1], m = (a + i) / 2; if (Math.floor(m) === m && (a % 3 + i % 3) % 2 === 0 && (Math.floor(a / 3) + Math.floor(i / 3)) % 2 === 0 && !l.includes(m)) l.push(m) } l.push(i); dots = l }
    function hit(x, y) { for (let i = 0; i < 9; i++) { const c = at(i); if (Math.hypot(c.x - x, c.y - y) < cell * 0.32) return i } return -1 }
    Timer { id: gone; interval: 700; onTriggered: p.clear() }
    transform: Translate { id: sh } SequentialAnimation { id: shake; NumberAnimation { target: sh; property: "x"; to: -16; duration: 60 } NumberAnimation { target: sh; property: "x"; to: 14; duration: 80 } NumberAnimation { target: sh; property: "x"; to: -9; duration: 70 } NumberAnimation { target: sh; property: "x"; to: 0; duration: 220; easing.type: Easing.OutBack } }
    readonly property color hot: bad ? "#ff5a4d" : line
    component Seg: Rectangle { property point a; property point b; readonly property real len: Math.hypot(b.x - a.x, b.y - a.y); x: a.x - 3.5; y: a.y - 3.5; width: len + 7; height: 7; radius: 3.5; color: p.hot; opacity: p.hide ? 0 : 0.85; transform: Rotation { origin.x: 3.5; origin.y: 3.5; angle: Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI } Behavior on color { ColorAnimation { duration: 140 } } }
    Repeater { model: Math.max(0, p.dots.length - 1); Seg { required property int index; a: p.at(p.dots[index]); b: p.at(p.dots[index + 1] ?? p.dots[index]) } }
    Seg { visible: p.down && p.dots.length > 0; a: p.dots.length ? p.at(p.dots[p.dots.length - 1]) : Qt.point(0, 0); b: p.tip }
    Repeater { model: 9; Item { id: d; required property int index; readonly property bool on: p.dots.includes(index) && !p.hide; x: p.at(index).x; y: p.at(index).y
        Rectangle { anchors.centerIn: parent; width: d.on ? 46 : 14; height: width; radius: width / 2; color: Qt.alpha(p.hot, 0.24); opacity: d.on ? 1 : 0; Behavior on width { Anim { kind: "fast" } } Behavior on opacity { NumberAnimation { duration: 140 } } }
        Rectangle { anchors.centerIn: parent; width: d.on ? 20 : 13; height: width; radius: width / 2; color: d.on ? p.hot : p.ink; opacity: d.on ? 1 : 0.75; Behavior on width { Anim { kind: "fast" } } Behavior on color { ColorAnimation { duration: 120 } } } } }
    MouseArea { anchors.fill: parent; anchors.margins: -14; enabled: p.enabled_; preventStealing: true; Accessible.name: "Unlock pattern"
        onPressed: e => { gone.stop(); p.clear(); const q = mapToItem(p, e.x, e.y); p.tip = q; p.down = true; const h = p.hit(q.x, q.y); if (h >= 0) p.add(h) }
        onPositionChanged: e => { if (!p.down) return; const q = mapToItem(p, e.x, e.y), n = Math.max(1, Math.ceil(Math.hypot(q.x - p.tip.x, q.y - p.tip.y) / 12)); for (let i = 1; i <= n; i++) { const h = p.hit(p.tip.x + (q.x - p.tip.x) * i / n, p.tip.y + (q.y - p.tip.y) * i / n); if (h >= 0) p.add(h) } p.tip = q }
        onReleased: { p.down = false; if (p.dots.length) p.drawn(p.dots.slice()) } onCanceled: p.clear() } }
