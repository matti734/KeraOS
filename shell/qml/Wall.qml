import QtQuick
import QtQuick.Window
// Wallpaper; crossfades when it changes. With a live wallpaper set, this shows its still frame.
// Pictures are decoded at screen size and the hidden one is dropped, so only one stays in memory.
Item { id: r; property int view: 1 // 3D scenes: 1 is the desktop, 0 the close-up on the lock screen
    property url src: Theme.now ? Theme.nowFile(view) : Theme.scene ? "" : Theme.wallStill; property bool flip: false
    readonly property int px: Math.ceil(Math.max(Screen.width, Screen.height * 1.6) * Screen.devicePixelRatio)
    // The new picture fades in once it is loaded, so a slow disk never shows a black flash.
    onSrcChanged: { const n = flip ? a : b; n.source = src; check() }
    function check() { if (Theme.scene && !Theme.now) return; const n = flip ? a : b; if (n.source == src && n.status === Image.Ready && String(src)) { flip = !flip; drop.restart() } }
    Component.onCompleted: a.source = src
    Timer { id: drop; interval: 2500; onTriggered: { const n = r.flip ? a : b; if (n.source != r.src || (r.flip ? b : a).source == r.src) n.source = "" } }
    component Pic: Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignBottom; asynchronous: true; cache: false; sourceSize.width: r.px }
    // the ready-made scene stays underneath until its successor is on screen
    property string held: Theme.scene; Connections { target: Theme; function onSceneChanged() { if (Theme.scene) { letGo.stop(); r.held = Theme.scene } else letGo.start() } } Timer { id: letGo; interval: 2000; onTriggered: r.held = "" }
    // 3D scene, ready-made: this moment of the day with the next one fading in over it
    Pic { visible: !!r.held && !r.live; retainWhileLoading: true; source: r.held ? Theme.sceneFile(r.held, r.view, Theme.slot[0]) : "" }
    Pic { readonly property bool on: !!r.held && Theme.slot[2] > 0.02; visible: on && !r.live; opacity: Theme.slot[2]; retainWhileLoading: true; source: on ? Theme.sceneFile(r.held, r.view, Theme.slot[1]) : ""; Behavior on opacity { NumberAnimation { duration: 1500 } } }
    // everything else, and the 3D scene drawn just now
    property bool live: false; Timer { interval: 1500; running: !!Theme.now && r.flip; onTriggered: r.live = true } Connections { target: Theme; function onNowChanged() { if (!Theme.now) { r.live = false; r.flip = false; a.source = ""; b.source = "" } } }
    Pic { id: a; onStatusChanged: r.check() }
    Pic { id: b; onStatusChanged: r.check(); opacity: r.flip ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } } } }
