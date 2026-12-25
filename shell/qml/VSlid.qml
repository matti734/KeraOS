import QtQuick
// Tall iOS-style slider: the whole capsule fills.
Item { id: s; property real value: 0; property string icon; signal moved(real v); width: 82; height: 168
    readonly property real shown: ma.pressed ? ma.v : value
    scale: ma.pressed ? 1.05 : 1; Behavior on scale { Anim { kind: "fast" } }
    Rectangle { anchors.fill: parent; radius: 30; color: Theme.glassFill }
    Item { width: parent.width; height: parent.height * s.shown; anchors.bottom: parent.bottom; clip: true; Behavior on height { enabled: !ma.pressed; Anim { kind: "fast" } }
        Rectangle { width: s.width; height: s.height; radius: 30; anchors.bottom: parent.bottom; color: Theme.primary } }
    Sym { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 44; name: s.icon; fill: true; size: 28; color: s.shown > 0.2 ? Theme.inkPrimary : Theme.text }
    Txt { width: parent.width; y: 14; horizontalAlignment: Text.AlignHCenter; text: Math.round(s.shown * 100); font.weight: Font.Bold; color: s.shown > 0.88 ? Theme.inkPrimary : Theme.text }
    MouseArea { id: ma; anchors.fill: parent; preventStealing: true; property real v: 0
        function go(e) { v = Math.max(0, Math.min(1, 1 - e.y / height)); s.moved(v) } onPressed: e => go(e); onPositionChanged: e => go(e)
        onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05)))) } }
