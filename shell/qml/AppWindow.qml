import QtQuick
import QtQuick.Window
// KeraOS app window: the frame rounds the top, this rounds the bottom.
Window { id: a; visible: true; color: "transparent"
    Rectangle { z: -10; anchors.fill: parent; color: Theme.surface; bottomLeftRadius: a.visibility === Window.Maximized || a.visibility === Window.FullScreen ? 0 : 16; bottomRightRadius: bottomLeftRadius; Behavior on color { ColorAnimation { duration: 300 } } } }
