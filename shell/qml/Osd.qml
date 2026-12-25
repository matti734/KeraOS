import QtQuick
import QtQuick.Window
import "netlib.js" as N
GlassWindow { id: w; property string kind: "vol"; readonly property real v: kind === "vol" ? (Sys.muted ? 0 : Sys.volume) : Sys.brightness; width: 340; height: 110
    Component.onCompleted: Surface.layer(w, "kera-osd", 3, 1, 0, 0)
    function show(k) { kind = k; if (!visible || !t.running) { out.stop(); reveal(() => { c.y = -60; c.scale = 0.6 }, inn) } t.restart() }
    Timer { id: t; interval: 1500; onTriggered: { inn.stop(); conceal(out) } }
    ParallelAnimation { id: inn; Anim { target: c; property: "y"; to: 18 } Anim { target: c; property: "scale"; to: 1; kind: "slow" } }
    onVChanged: if (visible) tick.restart(); Connections { target: Sys; function onVolumeChanged() { if (w.visible && w.kind === "vol") tick.restart() } }
    SequentialAnimation { id: tick; NumberAnimation { target: sy; property: "scale"; to: 1.18; duration: Math.round(70 * Theme.speed) } Anim { target: sy; property: "scale"; to: 1; kind: "fast" } }
    SequentialAnimation { id: out; ParallelAnimation { Anim { target: c; property: "y"; to: -70; kind: "exit" } Anim { target: c; property: "scale"; to: 0.7; kind: "exit" } } ScriptAction { script: w.visible = false } }
    Glass { id: c; width: 280; height: 56; radius: 28; anchors.horizontalCenter: parent.horizontalCenter
        Sym { id: sy; x: 18; anchors.verticalCenter: parent.verticalCenter; fill: true; size: 24; name: w.kind === "vol" ? N.volIcon(Sys.volume, Sys.muted) : "brightness_6" }
        Rectangle { x: 56; width: 160; height: 10; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: Theme.glassFill; Rectangle { width: Math.max(10, parent.width * w.v); height: 10; radius: 5; color: Theme.primary; visible: w.v > 0; Behavior on width { Anim { kind: "fast" } } } }
        Txt { x: 226; width: 42; height: parent.height; text: Math.round(w.v * 100); font.weight: Font.DemiBold } } }
