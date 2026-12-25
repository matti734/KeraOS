import QtQuick
import QtQuick.Window
import "looks.js" as L
// The live 3D view: flies from the lock screen's close-up back to the desktop, then hands over to the still picture.
Item { id: f; clip: true; signal done; signal tooSlow
    property string scene: Theme.scene; property real k: 0; property bool flying: false; readonly property bool ready: hm.status === Image.Ready
    readonly property var looks: L.looks[scene] || L.looks.desert
    readonly property var a: looks[Math.min(Theme.slot[0], looks.length - 1)]
    readonly property var b: looks[Math.min(Theme.slot[1], looks.length - 1)]
    readonly property var cam: L.fly[scene] || L.fly.desert
    readonly property var nw: Theme.now ? Theme.now.look : null // the light of the real sky, when the pictures use it too
    function v4(n) { const p = nw ? nw[n] : a[n]; return Qt.vector4d(p[0], p[1], p[2], p[3]) }
    function mix(x, y, t) { return x + (y - x) * t }
    function v3(n) { const t = nw ? 0 : Theme.slot[2], p = nw ? nw[n] : a[n], q = b[n]; return Qt.vector3d(mix(p[0], q[0], t), mix(p[1], q[1], t), mix(p[2], q[2], t)) }
    function cv(p, q, up) { return Qt.vector3d(mix(p[0], q[0], k), mix(p[1], q[1], k) + up * Math.sin(Math.PI * k), mix(p[2], q[2], k)) }
    function start() { flying = true; slow = 0; frames = 0; go.start() }
    property int slow: 0; property int frames: 0
    FrameAnimation { running: f.flying; onTriggered: { f.frames++; if (f.frames > 2 && f.frames < 14 && frameTime > 0.07) f.slow++; if (f.slow > 5) { f.flying = false; go.stop(); f.tooSlow() } } }
    NumberAnimation { id: go; target: f; property: "k"; from: 0; to: 1; duration: 1700 * Theme.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.5, 0.02, 0.12, 1, 1, 1]; onFinished: { f.flying = false; f.done() } }
    Image { id: hm; visible: false; asynchronous: true; cache: false; source: f.scene ? "image://terrain/" + f.scene : "" }
    // same framing as the stills: 16:10, filling the screen, cut at the top
    ShaderEffect { visible: f.ready; width: Math.max(f.width, f.height * 1.6); height: width / 1.6; x: (f.width - width) / 2; y: f.height - height
        layer.enabled: true; layer.smooth: true; layer.textureSize: f.flying || f.k === 1 ? Qt.size(Math.min(1440, Math.round(width * Screen.devicePixelRatio * 0.7)), Math.min(900, Math.round(height * Screen.devicePixelRatio * 0.7))) : Qt.size(16, 10) // tiny until it starts, so the shader is ready
        property var hmap: hm
        property real kind: L.kinds[f.scene] || 0
        property real fov: f.mix(f.cam.fa, f.cam.fb, f.k); property real aspect: 1.6; property real snow: (f.nw || f.a).snow
        property vector3d sun: { const v = f.v3("sun"); return v.length() > 0.2 ? v.normalized() : Qt.vector3d(f.a.sun[0], f.a.sun[1], f.a.sun[2]) }
        property vector3d sunc: f.v3("sunc"); property vector3d zen: f.v3("zen"); property vector3d hor: f.v3("hor"); property vector3d amb: f.v3("amb"); property vector3d fog: f.v3("fog")
        property vector3d ro: f.cv(f.cam.a, f.cam.b, f.cam.up); property vector3d ta: f.cv(f.cam.ta, f.cam.tb, 0)
        property vector4d sund: f.v4("sund"); property vector4d moonv: f.v4("moonv")
        property vector4d m: { if (f.nw) return f.v4("m"); const t = Theme.slot[2], p = f.a.m, q = f.b.m; return Qt.vector4d(f.mix(p[0], q[0], t), f.mix(p[1], q[1], t), f.mix(p[2], q[2], t), f.mix(p[3], q[3], t)) }
        fragmentShader: "qrc:/kera/terrain.frag.qsb" } }
