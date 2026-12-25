import QtQuick
import QtQuick.Window
// The dock's frosted glass. With compositor blur the tint is thin so the blur does the work. Without it,
// the glass is drawn from the wallpaper, so the dock is never a plain dark slab.
Rectangle { id: g; readonly property bool isGlass: true; readonly property real blurInset: 1; property Item win // the window's content item
    color: Sys.canBlur ? Qt.alpha(Theme.dark ? "#241812" : "#fff8f2", Theme.liquid ? 0.16 : Theme.dark ? 0.32 : 0.4) : "transparent"
    Behavior on color { ColorAnimation { duration: 300 } }
    Loader { anchors.fill: parent; active: !Sys.canBlur && g.visible
        sourceComponent: Frost { radius: g.radius; tint: Theme.dark ? "#66241812" : "#80fff8f2"; edge: "transparent"; backdrop: screenBox; originX: g.x; originY: Screen.height - g.win.height + g.y
            Item { id: screenBox; width: Screen.width; height: Screen.height; visible: false } } }
    Rectangle { anchors.fill: parent; radius: g.radius; opacity: Theme.dark ? 0.16 : 0.5
        gradient: Gradient { GradientStop { position: 0; color: "#80ffffff" } GradientStop { position: 0.5; color: "#00ffffff" } } } }
