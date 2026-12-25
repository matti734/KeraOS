import QtQuick
// M3 expressive slider: thick track with a gap around a slim handle.
Item { id: s; property real value: 0; property string icon; property real thick: 40; property color track: Theme.highest; signal moved(real v); implicitHeight: thick + 8; implicitWidth: 240
    readonly property real shown: ma.pressed ? ma.v : value; readonly property real hx: 6 + shown * (width - 12); opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true; Keys.onLeftPressed: moved(Math.max(0, value - 0.05)); Keys.onRightPressed: moved(Math.min(1, value + 0.05))
    Rectangle { height: s.thick; anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, s.hx - 6); radius: Math.min(12, width / 2); color: Theme.primary }
    Rectangle { height: s.thick; anchors.verticalCenter: parent.verticalCenter; x: s.hx + 6; width: Math.max(0, parent.width - x); radius: Math.min(12, width / 2); color: s.track }
    Rectangle { x: s.hx - width / 2; anchors.verticalCenter: parent.verticalCenter; width: ma.pressed ? 2 : 4; height: s.thick + 8; radius: 2; color: s.activeFocus ? Theme.text : Theme.primary; Behavior on width { Anim { kind: "fast" } } }
    Sym { visible: s.icon; name: s.icon; fill: true; size: 22; x: 12; anchors.verticalCenter: parent.verticalCenter; color: s.hx > 42 ? Theme.inkPrimary : Theme.text }
    MouseArea { id: ma; anchors.fill: parent; preventStealing: true; property real v: 0
        function go(e) { v = Math.max(0, Math.min(1, (e.x - 6) / (width - 12))); s.moved(v) } onPressed: e => go(e); onPositionChanged: e => go(e)
        onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05)))) } }
