import QtQuick
import QtQuick.Window
import "netlib.js" as N
// Keeps the 3D wallpaper in step with the real sun and moon. Lives in the shell only.
QtObject { id: r
    readonly property bool on: !!Theme.scene && Theme.scene !== "aurora" && Sys.prefs.realSky !== false && !failed
    property bool failed: false; property bool busy: false
    property bool paused: false // nobody is looking: a full-screen app, or the screen is off
    readonly property bool battery: Sys.hasBattery && !Sys.plugged
    function draw() {
        if (!on || busy) return
        busy = true; const w = Math.min(2560, Math.ceil(Math.max(Screen.width, Screen.height * 1.6) * Screen.devicePixelRatio / 8) * 8), p = N.place(Sys)
        Sys.run(["nice", "-n", "15", "/usr/bin/kera-scene", Theme.scene, Sys.runtime + "/keraos-sky", String(w), String(Math.round(w / 1.6)), String(p.lat), String(p.lon)], (o, c) => { busy = false; if (c === 0) Theme.readNow(); else if (c === 3 || c === 4) failed = true; if (again) { again = false; draw() } }) }
    property bool again: false
    property Connections c: Connections { target: Theme; function onSceneChanged() { if (r.busy) r.again = true; else r.draw() } }
    onOnChanged: if (on) draw()
    onBatteryChanged: if (!battery) draw()
    property Timer t: Timer { interval: r.battery ? 600000 : 180000; repeat: true; running: r.on && !r.paused; onTriggered: r.draw() }
    // after sleep the clock has jumped: draw at once
    property real last: Date.now(); property Timer wake: Timer { interval: 20000; repeat: true; running: r.on; onTriggered: { const n = Date.now(); if (n - r.last > 90000) r.draw(); r.last = n } }
    Component.onCompleted: { Theme.readNow(); first.start() }
    property Timer first: Timer { interval: 2500; onTriggered: r.draw() } }
