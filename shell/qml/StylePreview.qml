import QtQuick
import QtQuick.Effects
// A small live picture of a desktop style, in the current colours and wallpaper.
Item { id: p; property string look; property real u: width / 320 // drawn on a 320 x 200 grid
    height: width * 0.625
    Item { id: art; anchors.fill: parent; visible: false; layer.enabled: true
        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 640; source: Theme.thumb(Theme.customWall ? Theme.defaultWall : Theme.wallId) }
        Rectangle { x: 60 * p.u; y: 26 * p.u; width: 150 * p.u; height: 92 * p.u; radius: 9 * p.u; color: Theme.surface; Row { x: 8 * p.u; y: 7 * p.u; spacing: 3 * p.u; Repeater { model: ["#FF5F52", "#FFB62E", "#37C558"]; Rectangle { required property string modelData; width: 5 * p.u; height: width; radius: width; color: modelData } } } Rectangle { x: 10 * p.u; y: 24 * p.u; width: 62 * p.u; height: 7 * p.u; radius: 4; color: Theme.primary } Rectangle { x: 10 * p.u; y: 38 * p.u; width: 110 * p.u; height: 6 * p.u; radius: 3; color: Theme.highest } Rectangle { x: 10 * p.u; y: 50 * p.u; width: 90 * p.u; height: 6 * p.u; radius: 3; color: Theme.highest } }
        component Dots: Row { property int n: 5; spacing: 5 * p.u; Repeater { model: parent.n; Rectangle { required property int index; width: 13 * p.u; height: width; radius: 4 * p.u; color: ["#f26b1d", "#d43f75", "#7a6a60", "#ffb62e", "#2f7de1"][index % 5] } } }
        component Bit: Rectangle { color: Theme.dark ? "#d91c1511" : "#e6fff6f0"; border.color: Theme.glassEdge }
        readonly property color ink: Theme.text
        Item { visible: p.look === "original"; width: parent.width; height: 22 * p.u; anchors.bottom: parent.bottom
            Row { anchors.centerIn: parent; spacing: 6 * p.u; Logo { size: 14 * p.u; forDark: Theme.wall.tone === "dark" } Dots {} } Rectangle { anchors.right: parent.right; anchors.rightMargin: 10 * p.u; anchors.verticalCenter: parent.verticalCenter; width: 22 * p.u; height: 5 * p.u; radius: 3; color: Theme.wallInk } }
        Item { visible: p.look === "islands"; width: parent.width; height: 26 * p.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 7 * p.u
            Bit { x: 8 * p.u; width: 26 * p.u; height: width; radius: 9 * p.u; Logo { anchors.centerIn: parent; size: 14 * p.u } }
            Bit { anchors.horizontalCenter: parent.horizontalCenter; width: 104 * p.u; height: 26 * p.u; radius: 9 * p.u; Dots { anchors.centerIn: parent } }
            Bit { anchors.right: parent.right; anchors.rightMargin: 8 * p.u; width: 46 * p.u; height: 26 * p.u; radius: 9 * p.u; Rectangle { anchors.centerIn: parent; width: 26 * p.u; height: 6 * p.u; radius: 3; color: art.ink } } }
        Item { visible: p.look === "ember"; width: parent.width; height: 26 * p.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 8 * p.u
            RectangularShadow { anchors.fill: em; radius: em.radius; blur: 16 * p.u; color: "#99ff7a1e" }
            Bit { id: em; anchors.horizontalCenter: parent.horizontalCenter; width: 168 * p.u; height: 26 * p.u; radius: 13 * p.u; border.color: "#99ff8a3c"; Row { anchors.centerIn: parent; spacing: 7 * p.u; Logo { size: 14 * p.u } Dots { n: 4 } Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 28 * p.u; height: 6 * p.u; radius: 3; color: art.ink } } } } }
    Item { id: mk; anchors.fill: parent; visible: false; layer.enabled: true; Rectangle { anchors.fill: parent; radius: 18 } }
    MultiEffect { anchors.fill: parent; source: art; maskEnabled: true; maskSource: mk; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
