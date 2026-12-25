import QtQuick
Image { property real size: 40; property bool forDark: Theme.dark; width: size; height: size; sourceSize: Qt.size(Math.ceil(size * 2), Math.ceil(size * 2)); source: "file:///usr/share/keraos/art/k-" + (forDark ? "dark" : "light") + ".svg" }
