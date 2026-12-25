import QtQuick
import QtQuick.Window
// KeraOS shell root: owns state and creates every shell surface.
QtObject {
    id: root
    property bool startOpen: false
    property bool quickOpen: false
    property bool calOpen: false
    property bool clipOpen: false
    property bool snapOpen: false
    property bool shotOpen: false
    property real pillW: 520
    property real startX: 0; property real quickX: 0; property real calX: 0 // the buttons that panels grow out of
    property bool startShown: false // Ember: the menu has taken the place of the pill
    property bool locked: !!Sys.installed // from the very first moment, so the dock never shows before the lock screen
    property bool setup: !Sys.installed && !Sys.prefs.setupDone
    property bool deskIn: !setup
    property bool aside: false
    property var notes: []
    property var stableInfo: null; property bool stableAsked: false
    readonly property bool dnd: !!Sys.prefs.dnd
    readonly property var primary: Qt.application.screens[0]
    function closeAll() { startOpen = quickOpen = calOpen = clipOpen = snapOpen = false }
    function toggle(n) { const v = !root[n]; closeAll(); if (!locked && !setup) root[n] = v }
    function lock() { closeAll(); if (!setup) locked = true }
    function launch(id, files) { if (locked) return; closeAll(); if (id.startsWith("settings:")) return settings(id.slice(9)); Apps.launch(id, files || []) }
    function settings(p) { closeAll(); Sys.detach(["kera-app", "settings", p || ""]) }
    function dropNote(id) { notes = notes.filter(n => n.id !== id) }
    onLockedChanged: if (!locked) { deskIn = false; Qt.callLater(() => deskIn = true) }
    property Connections c1: Connections { target: Surface
        function onStartRequested() { root.toggle("startOpen") }
        function onQuickRequested() { root.toggle("quickOpen") }
        function onAsideRequested(on) { root.aside = on }
        function onLockRequested() { root.lock() }
        function onClipRequested() { root.toggle("clipOpen") }
        function onSnapRequested() { if (!root.snapOpen) root.toggle("snapOpen") }
        function onShotRequested() { if (root.locked || root.setup || root.shotOpen) return; root.closeAll(); shotT.start() }
        function onMediaKey(k) {
            if (root.setup) return
            if (k === "files" || k === "settings" || k === "tasks") { if (!root.locked) root.launch("kera-" + k); return }
            if (k === "volup") Sys.volume = Math.min(1, Sys.volume + 0.05); if (k === "voldown") Sys.volume = Math.max(0, Sys.volume - 0.05); if (k === "mute") Sys.muted = !Sys.muted
            if (k === "brup") Sys.brightness = Math.min(1, Sys.brightness + 0.05); if (k === "brdown") Sys.brightness = Math.max(0.05, Sys.brightness - 0.05)
            osdw.get().show(k.startsWith("br") ? "bright" : "vol") } }
    // give open panels a moment to disappear before the picture is taken
    property Timer shotT: Timer { interval: 260; onTriggered: Shot.take() }
    property Connections c4: Connections { target: Shot
        function onReady() { root.shotOpen = true }
        function onFailed() { toastw.get().push({ id: 0, app: "KeraOS", icon: "kera-photos", title: "The screenshot didn’t work", body: "Try again. If it keeps happening, report it in Settings > About.", actions: [] }) } }
    property Connections c2: Connections { target: Notify
        function onPosted(n) { n.time = new Date(); root.notes = [n].concat(root.notes.filter(x => x.id !== n.id)).slice(0, 30); if (!root.dnd && !root.locked && !root.setup) toastw.get().push(n) }
        function onCloseRequested(id) { root.dropNote(id) } }
    property bool warned: false
    property Connections c3: Connections { target: Sys
        function onBatteryChanged() { if (!Sys.hasBattery) return; if (Sys.plugged || Sys.battery > 15) root.warned = false; else if (!root.warned) { root.warned = true; toastw.get().push({ id: 0, app: "KeraOS", icon: "kera-settings", title: "Battery is at " + Sys.battery + "%", body: "Plug in your PC to keep it running.", actions: [] }) } } }
    property Instantiator walls: Instantiator { model: Qt.application.screens; delegate: Desktop { required property var modelData; screen: modelData; shell: root } }
    property Instantiator bars: Instantiator { model: Qt.application.screens; delegate: Taskbar { required property var modelData; screen: modelData; shell: root } }
    // Surfaces are built when first needed and dropped again once closed, to keep idle memory low.
    property Lazy start: Lazy { want: root.startOpen; sourceComponent: StartMenu { shell: root } }
    property Lazy quick: Lazy { want: root.quickOpen; sourceComponent: QuickPanel { shell: root } }
    property Lazy cal: Lazy { want: root.calOpen; sourceComponent: CalPanel { shell: root } }
    property Lazy clip: Lazy { want: root.clipOpen; sourceComponent: ClipPanel { shell: root } }
    property Lazy snap: Lazy { want: root.snapOpen; linger: 5000; sourceComponent: SnapPanel { shell: root } }
    property Lazy shot: Lazy { want: root.shotOpen; linger: 3000; sourceComponent: ShotPanel { shell: root } }
    property Lazy lockw: Lazy { want: root.locked; linger: 1500; sourceComponent: LockScreen { shell: root } }
    property Lazy osdw: Lazy { linger: 4000; sourceComponent: Osd {} }
    property Lazy toastw: Lazy { linger: 0; sourceComponent: Toasts { shell: root } }
    property Instantiator setupw: Instantiator { active: false; delegate: Setup { shell: root } Component.onCompleted: active = root.setup }
    onSetupChanged: if (!setup) setupDrop.start()
    property Timer setupDrop: Timer { interval: 8000; onTriggered: { setupw.active = false; setupTidy.start() } }
    property Timer setupTidy: Timer { interval: 2000; onTriggered: { gc(); Surface.trim() } }
    property SkyClock sky: SkyClock { }
    property Timer settle: Timer { interval: 12000; running: true; onTriggered: { gc(); Surface.trim() } }
    property Instantiator auth: Instantiator { active: Polkit.active; delegate: AuthDialog { } }
    // Test versions: once per start, after signing in, say that a stable KeraOS is out.
    property Timer stableT: Timer { interval: 5000; running: !root.locked && !root.setup && Sys.installed && !root.stableAsked && Theme.build.channel !== "release"; onTriggered: { root.stableAsked = true; if (Sys.prefs.stableManual) return; try { const i = JSON.parse(Sys.read("/var/lib/keraos/stable.json") || "null"); if (i && i.build > Theme.build.build) root.stableInfo = i } catch (e) {} } }
    property Instantiator stablew: Instantiator { active: !!root.stableInfo && !root.locked; delegate: StableNotice { shell: root; info: root.stableInfo } }
    property Timer newsT: Timer { interval: 1500; repeat: true; onTriggered: if (!root.locked) { stop(); Sys.detach(["kera-app", "news"]) } }
    property Timer volT: Timer { interval: root.quickOpen ? 2000 : 15000; running: !root.locked; repeat: true; onTriggered: Sys.refreshVolume() }
    Component.onCompleted: { if (Sys.installed) locked = true; if (Sys.installed && Theme.build.build && Sys.prefs.lastBuild !== Theme.build.build) { if (Sys.prefs.lastBuild) newsT.start(); Sys.setPref("lastBuild", Theme.build.build) } Sys.detach(["/usr/lib/keraos/session-ready"]) }
}
