import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "netlib.js" as N
Window { id: w; property var shell; color: "transparent"; flags: Qt.FramelessWindowHint; width: Screen.width; height: Screen.height
    readonly property bool on: shell.locked; property bool ask: false; property bool wrong: false; property bool checking: false; property date now: new Date()
    readonly property bool hasPw: Sys.installed || !!Sys.prefs.hasPassword
    property bool ready: false
    // Pattern and face are extras: the password works at any time, and is the only way in after five wrong tries.
    property var info: ({}); property bool dots: false; property string face: "off"; property int faceId: 0; property string hint: ""
    readonly property bool padOn: ask && dots
    function askInfo() { info = {}; if (hasPw) Sys.auth({ op: "status" }, m => { if (m.ok) w.info = m }) }
    function look() { if (!info.face || !(info.left > 0) || faceId) return; face = "look"; faceId = Sys.auth({ op: "face" }, m => { if (m.state) return; w.faceId = 0; if (m.ok) { w.face = "ok"; pass.start(); return } w.info = Object.assign({}, w.info, { left: m.left ?? w.info.left }); w.face = m.why === "other" ? "no" : "off"; w.hint = m.why === "other" ? "That didn’t look like you" : m.why === "nobody" ? "No face in view" : ""; faceOff.restart(); w.spent() }) }
    function stopFace() { if (faceId) { Sys.authStop(faceId); faceId = 0 } if (face === "look") face = "off" }
    function spent() { if (info.left === 0 && ask) { dots = false; hint = "Enter your password to use " + (info.pattern && info.face ? "pattern and face" : info.pattern ? "your pattern" : "your face") + " again"; pw.forceActiveFocus() } }
    function usePassword() { dots = false; pw.forceActiveFocus() }
    Timer { id: faceOff; interval: 900; onTriggered: if (w.face === "no") w.face = "off" }
    Timer { id: pass; interval: 260; onTriggered: { w.stopFace(); w.shell.locked = false } }
    Component.onCompleted: { Surface.layer(w, "kera-lock", 3, 15, -1, 1); ready = true; if (on) Qt.callLater(w.engage) }
    property bool leaving: false
    function engage() { leaving = false; flyer.active = false; prep.restart(); ask = false; wrong = false; dots = false; face = "off"; hint = ""; pad.clear(); askInfo(); pw.text = ""; now = new Date(); out.stop(); visible = true; stage.y = 0; stage.opacity = 1; stage.forceActiveFocus(); inn.restart() }
    onOnChanged: if (ready) { if (on) engage(); else { stopFace(); inn.stop(); if (flyer.item && flyer.item.ready) { stage.focus = false; leaving = true; flyer.item.start() } else out.restart() } }
    ParallelAnimation { id: inn; Anim { target: clock; property: "scale"; from: 0.8; to: 1; kind: "slow" } NumberAnimation { target: stage; property: "opacity"; from: 0; to: 1; duration: 260 } }
    SequentialAnimation { id: out; ParallelAnimation { NumberAnimation { target: stage; property: "y"; to: -w.height; duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.5, 0, 0.1, 1, 1, 1] } NumberAnimation { target: stage; property: "opacity"; to: 0; duration: 480; easing.type: Easing.InQuart } } ScriptAction { script: w.visible = false } }
    function reveal() { if (!hasPw) { shell.locked = false; return } ask = true; dots = !!info.pattern && info.left > 0; if (dots) stage.forceActiveFocus(); else pw.forceActiveFocus(); if (info.left === 0 && (info.pattern || info.face)) spent(); else look() }
    function tryIt() { if (!pw.text || checking) return; checking = true; const t = pw.text; Sys.checkPassword(t, ok => { checking = false; pw.text = ""; if (ok) { if (w.info.left < 5) Sys.auth({ op: "password", password: t }, () => {}); w.shell.locked = false } else { wrong = true; shake.restart() } }) }
    // 3D wallpapers: the camera flies back to the desktop. Weak graphics, battery saver and reduced motion keep the plain slide.
    readonly property bool canFly: !!Theme.scene && !Sys.prefs.flat3d && !Sys.prefs.reduceMotion && !(Sys.hasBattery && !Sys.plugged && Sys.battery <= 20)
    Timer { id: prep; interval: 900; onTriggered: if (w.canFly && !Surface.softwareGraphics()) flyer.active = true }
    SequentialAnimation { id: land; NumberAnimation { target: arrive; property: "opacity"; from: 0; to: 1; duration: 220 } NumberAnimation { target: stage; property: "opacity"; to: 0; duration: 260 } ScriptAction { script: { w.visible = false; w.leaving = false; arrive.opacity = 0; flyer.active = false } } }
    Timer { interval: 1000; repeat: true; running: w.visible; onTriggered: w.now = new Date() }
    Item { id: stage; width: parent.width; height: parent.height; focus: true
        Keys.onPressed: e => { if (w.padOn) { if (e.key === Qt.Key_Escape) { w.ask = false; w.stopFace() } else if (e.text && e.text.trim()) { w.usePassword(); pw.text = e.text } e.accepted = true; return } if (!w.ask && w.on) { w.reveal(); if (e.text && e.text.trim() && w.hasPw) { w.usePassword(); pw.text = e.text } e.accepted = true } }
        // Solid, and the sharp wallpaper on top of it: with some graphics the blur lets a little through, and nothing behind the lock may show.
        Rectangle { anchors.fill: parent; color: "#2a1d17" }
        Item { id: scene; anchors.fill: parent; layer.enabled: !Surface.softwareGraphics()
            Wall { anchors.fill: parent; view: 0 } }
        Loader { id: flyer; z: w.leaving ? 5 : -1; anchors.fill: parent; active: false; asynchronous: true; source: "Flight.qml"
            Connections { target: flyer.item; function onDone() { land.start() } function onTooSlow() { Sys.setPref("flat3d", true); land.start() } } }
        Wall { id: arrive; z: 6; anchors.fill: parent; opacity: 0; visible: opacity > 0 }
        MultiEffect { visible: !Surface.softwareGraphics(); anchors.fill: parent; source: Surface.softwareGraphics() ? null : scene; // it resizes what it blurs, so it stays off that when it isn't shown
            blurEnabled: blur > 0; blurMax: 64; blur: w.ask ? 1 : 0; brightness: w.ask ? (Theme.wall.tone === "dark" ? -0.12 : 0.04) : 0; scale: w.ask ? 1.08 : 1; Behavior on blur { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } } Behavior on brightness { NumberAnimation { duration: 420 } } Behavior on scale { Anim { kind: "slow" } } }
        // Depth effect: the clock sits behind the wallpaper's foreground.
        ClockFace { id: clock; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.075; now: w.now; backdrop: stage
            size: w.ask ? w.height * 0.14 : w.height * 0.27; maxWidth: w.width * 0.8; Behavior on size { Anim { kind: "slow" } } }
        Image { anchors.fill: parent; source: Theme.wallFg; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignBottom; asynchronous: true; opacity: w.ask || clock.shape === "stretched" || clock.stacked || clock.k > 1.1 ? 0 : 1; visible: status === Image.Ready; Behavior on opacity { NumberAnimation { duration: 220 } } }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 58; text: w.hasPw ? "Swipe up or press any key to unlock" : "Swipe up or press any key"; color: Theme.wallInk; font.weight: Font.Medium; opacity: w.ask ? 0 : 0.85; Behavior on opacity { NumberAnimation { duration: 200 } } }
        Row { x: 24; y: parent.height - 50; spacing: 14; Sym { name: N.netIcon(Sys.net); fill: true; color: Theme.wallInk } Row { visible: Sys.hasBattery; spacing: 4; BatteryIcon { anchors.verticalCenter: parent.verticalCenter } Txt { height: 22; text: Sys.battery + "%"; color: Theme.wallInk; font.weight: Font.DemiBold } } }
        MouseArea { anchors.fill: parent; enabled: !w.ask; property real sy; onPressed: e => sy = e.y; onPositionChanged: e => { if (!w.hasPw) stage.y = Math.min(0, e.y - sy) }
            onReleased: e => { if (e.y - sy < -60 || Math.abs(e.y - sy) < 8) w.reveal(); else back.start() } }
        Anim { id: back; target: stage; property: "y"; to: 0 }
        MouseArea { anchors.fill: parent; enabled: w.ask; property point from; onPressed: e => from = Qt.point(e.x, e.y); onClicked: e => { if (w.checking || Math.hypot(e.x - from.x, e.y - from.y) > 12) return; w.ask = false; w.stopFace(); stage.forceActiveFocus() } }
        Column { id: login; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * (!w.ask ? 0.6 : w.dots ? 0.31 : 0.46); opacity: w.ask ? 1 : 0; visible: opacity > 0.01; scale: w.ask ? 1 : 0.8; spacing: 14; Behavior on y { Anim { kind: "slow" } } Behavior on opacity { NumberAnimation { duration: 240 } } Behavior on scale { Anim { kind: "slow" } }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: w.dots ? 68 : 92; height: width; radius: width / 2; color: Theme.primary; Behavior on width { Anim {} } FaceRing { anchors.centerIn: parent; width: parent.width + 18; height: width; state_: w.face; ink: Theme.wall.tone === "dark" ? "#ffb066" : Theme.primary } Txt { anchors.centerIn: parent; visible: w.face !== "ok"; text: Sys.userName.charAt(0).toUpperCase(); font.pixelSize: parent.width * 0.46; font.weight: Font.Bold; color: Theme.inkPrimary } Sym { anchors.centerIn: parent; name: "lock_open"; fill: true; size: parent.width * 0.44; color: Theme.inkPrimary; visible: scale > 0.02; scale: w.face === "ok" ? 1 : 0; Behavior on scale { Anim { kind: "fast" } } } }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.userName; color: Theme.wallInk; font.pixelSize: 22; font.weight: Font.Bold }
            PatternPad { id: pad; visible: w.dots; enabled_: w.padOn && !w.checking; anchors.horizontalCenter: parent.horizontalCenter; ink: Theme.wallInk; hide: !!Sys.prefs.hidePattern
                onDrawn: l => { w.checking = true; w.hint = ""; Sys.auth({ op: "pattern", pattern: l }, m => { w.checking = false; if (m.ok) { w.shell.locked = false; pad.clear(); return } pad.wrong(); w.info = Object.assign({}, w.info, { left: m.left ?? (m.why === "service" ? w.info.left : 0) }); w.hint = m.why === "service" ? "Use your password this time" : m.left === 1 ? "One try left" : "Wrong pattern"; if (m.why === "service") w.usePassword(); else w.spent() }) } }
            Item { visible: !w.dots; width: 330; height: 54; transform: Translate { id: st } anchors.horizontalCenter: parent.horizontalCenter
                Field { id: pw; anchors.fill: parent; implicitHeight: 54; echoMode: TextInput.Password; placeholderText: "Password"; bg: Theme.dark ? "#d9302721" : "#e6fff8f5"; rightPadding: 60; onAccepted: w.tryIt(); onTextEdited: w.wrong = false; Keys.onEscapePressed: { w.ask = false; w.stopFace(); stage.forceActiveFocus() } }
                Btn { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; width: 42; icon: "arrow_forward"; busy: w.checking; onClicked: w.tryIt() } }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; opacity: w.wrong || w.hint ? 1 : 0; text: w.wrong ? "Wrong password. Try again." : w.hint || " "; color: Theme.wallInk; font.weight: Font.Medium; Behavior on opacity { NumberAnimation { duration: 150 } } }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                component Alt: Btn { kind: "text"; height: 38; border.width: 0; color: Qt.alpha(Theme.wallInk, 0.14) }
                Alt { visible: w.dots; text: "Use password"; onClicked: w.usePassword() }
                Alt { visible: !w.dots && !!w.info.pattern && w.info.left > 0; text: "Use pattern"; onClicked: { w.dots = true; w.wrong = false; stage.forceActiveFocus() } }
                Alt { visible: !!w.info.face && w.info.left > 0 && w.face === "off"; text: "Scan face"; onClicked: { w.hint = ""; w.look() } } } }
        SequentialAnimation { id: shake; loops: 1; NumberAnimation { target: st; property: "x"; to: -18; duration: 60 } NumberAnimation { target: st; property: "x"; to: 16; duration: 80 } NumberAnimation { target: st; property: "x"; to: -10; duration: 70 } NumberAnimation { target: st; property: "x"; to: 0; duration: 220; easing.type: Easing.OutBack } } } }
