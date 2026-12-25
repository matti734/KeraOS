import QtQuick
Rectangle { id: t; property bool checked: false; signal toggled(bool on); width: 52; height: 32; radius: 16; color: checked ? Theme.primary : Theme.highest; border.width: checked ? 0 : 2; border.color: activeFocus ? Theme.primary : Theme.dim; opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true; Keys.onSpacePressed: toggled(!checked); Behavior on color { ColorAnimation { duration: 200 } }
    Accessible.role: Accessible.CheckBox; Accessible.checked: checked
    Rectangle { property real s: ma.pressed ? 28 : t.checked ? 24 : 16; width: s; height: s; radius: s / 2; color: t.checked ? Theme.inkPrimary : Theme.dim; anchors.verticalCenter: parent.verticalCenter; x: t.checked ? 52 - s - (32 - s) / 2 : (32 - s) / 2
        Behavior on x { Anim { kind: "fast" } } Behavior on s { Anim { kind: "fast" } }
        Sym { anchors.centerIn: parent; name: "check"; size: 16; color: Theme.primary; opacity: t.checked ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 150 } } } }
    MouseArea { id: ma; anchors.fill: parent; anchors.margins: -6; onClicked: t.toggled(!t.checked) } }
