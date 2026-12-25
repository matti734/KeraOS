import QtQuick
// Every app sits in a rounded square. KeraOS icons and square app icons are full-bleed, other shapes get a tile.
Item { id: r; property string icon; property real size: 48
    readonly property bool full: Apps.rev >= 0 && (Apps.ownIcon(icon) || Apps.fullBleed(icon))
    width: size; height: size
    Rectangle { anchors.fill: parent; visible: !r.full; radius: r.size * 0.26 * Theme.round; color: Theme.dark ? "#3a302a" : "#ffffff"; border.color: Theme.dark ? "#1affffff" : "#16000000" }
    Image { anchors.centerIn: parent; width: r.full ? r.size : r.size * 0.7; height: width; sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(width * 2)); source: r.icon ? Theme.iconUrl(r.icon) : ""; smooth: true }
}
