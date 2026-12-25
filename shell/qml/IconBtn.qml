import QtQuick
Rectangle { id: b; property string icon; property bool fill: false; property real size: 40; property color fg: Theme.text; property color hoverColor: Theme.hover; property string tip; signal clicked
    width: size; height: size; radius: m.pressed ? size * 0.28 : size / 2; color: m.containsMouse && enabled ? hoverColor : "transparent"; opacity: enabled ? 1 : 0.35
    activeFocusOnTab: true; border.width: activeFocus ? 2 : 0; border.color: Theme.primary; Keys.onReturnPressed: clicked(); Keys.onSpacePressed: clicked()
    Accessible.role: Accessible.Button; Accessible.name: tip
    Behavior on radius { Anim { kind: "fast" } } Behavior on color { ColorAnimation { duration: 140 } }
    Sym { anchors.centerIn: parent; name: b.icon; fill: b.fill; size: b.size * 0.54; color: b.fg; scale: m.pressed ? 0.85 : 1; Behavior on scale { Anim { kind: "fast" } } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() } }
