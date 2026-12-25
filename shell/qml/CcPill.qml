import QtQuick
// Wide tile that squares off when on, as in Android quick settings.
Rectangle { id: r; property string icon; property string title; property string sub; property bool on: false; signal tapped()
    width: 170; height: 64; radius: ma.pressed ? 14 : on ? 20 : 32; color: on ? Theme.primary : Theme.glassFill; scale: ma.pressed ? 0.96 : 1
    readonly property color fg: on ? Theme.inkPrimary : Theme.text
    Behavior on radius { Anim { kind: "fast" } } Behavior on scale { Anim { kind: "fast" } } Behavior on color { ColorAnimation { duration: 200 } }
    Sym { x: 18; anchors.verticalCenter: parent.verticalCenter; name: r.icon; fill: r.on; color: r.fg; size: 22 }
    Column { x: 50; anchors.verticalCenter: parent.verticalCenter
        Txt { width: r.width - 60; text: r.title; font.weight: Font.DemiBold; font.pixelSize: 13; color: r.fg }
        Txt { width: r.width - 60; text: r.sub; font.pixelSize: 11; color: r.fg; opacity: 0.8 } }
    MouseArea { id: ma; anchors.fill: parent; onClicked: r.tapped() } }
