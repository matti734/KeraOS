import QtQuick
// KeraOS battery: a rounded capsule that fills with the charge, with a bolt while charging.
Item { id: r; property color ink: Theme.wallInk; property real level: Sys.battery / 100; property bool charging: Sys.charging
    width: 29; height: 15
    readonly property color fillColor: charging ? "#4cd964" : level <= 0.15 ? "#ff5f57" : level <= 0.3 ? "#ffb340" : ink
    Rectangle { id: body; width: 26; height: 15; radius: 5; color: "transparent"; border.width: 1.5; border.color: Qt.alpha(r.ink, 0.6)
        Rectangle { x: 3; y: 3; height: 9; radius: 2.5; width: Math.max(3, 20 * Math.min(1, r.level)); color: r.fillColor
            Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 250 } } } }
    Rectangle { x: 27; y: 4.5; width: 2; height: 6; radius: 1; color: Qt.alpha(r.ink, 0.6) }
    Sym { visible: r.charging; anchors.centerIn: body; name: "bolt"; fill: true; size: 17; color: r.ink; style: Text.Outline; styleColor: "#99000000"
        SequentialAnimation on scale { running: r.charging && r.visible; loops: 3; NumberAnimation { to: 1.2; duration: 220 } NumberAnimation { to: 1; duration: 320; easing.type: Easing.OutBack } } } }
