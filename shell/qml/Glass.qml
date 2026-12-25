import QtQuick
// Frosted panel. GlassWindow asks the compositor to blur what is behind it.
Rectangle { readonly property bool isGlass: true; color: Theme.glass; radius: 28 * Theme.round; border.width: 1; border.color: Theme.glassEdge; Behavior on color { ColorAnimation { duration: 300 } } }
