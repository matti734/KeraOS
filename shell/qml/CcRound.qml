import QtQuick
// Round switch with a label, as in the iOS control centre.
Item { id: r; property string icon; property string label; property bool on: false; property bool usable: true; signal tapped(); signal held()
    width: 76; height: 82; opacity: usable ? 1 : 0.45
    Rectangle { id: c; width: 54; height: 54; radius: ma.pressed ? 18 : 27; anchors.horizontalCenter: parent.horizontalCenter; color: r.on ? Theme.primary : Theme.glassFill; scale: ma.pressed ? 0.9 : 1
        Behavior on radius { Anim { kind: "fast" } } Behavior on scale { Anim { kind: "fast" } } Behavior on color { ColorAnimation { duration: 200 } }
        Sym { anchors.centerIn: parent; name: r.icon; fill: r.on; size: 24; color: r.on ? Theme.inkPrimary : Theme.text } }
    Txt { y: 60; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: r.label; font.pixelSize: 11 }
    MouseArea { id: ma; anchors.fill: parent; enabled: r.usable; onClicked: r.tapped(); onPressAndHold: r.held() } }
