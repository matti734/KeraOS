import QtQuick
import QtQuick.Effects
// A frosted card drawn from the wallpaper itself (for things that sit on the desktop).
Item { id: f; property Item backdrop; property real originX; property real originY; property real radius: 30 * Theme.round; property color tint: Theme.dark ? "#8c1c1511" : "#a6fff6f0"; property color edge: Theme.glassEdge
    Item { id: src; anchors.fill: parent; visible: false; clip: true; layer.enabled: true
        Image { source: Theme.wallStill; asynchronous: true; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignBottom; sourceSize.width: 960
            width: f.backdrop ? f.backdrop.width : f.width; height: f.backdrop ? f.backdrop.height : f.height; x: -f.originX; y: -f.originY } }
    Item { id: mk; anchors.fill: parent; visible: false; layer.enabled: true; Rectangle { anchors.fill: parent; radius: f.radius } }
    MultiEffect { anchors.fill: parent; source: src; blurEnabled: true; blur: 1; blurMax: 48; maskEnabled: true; maskSource: mk; maskThresholdMin: 0.5; maskSpreadAtMin: 1; autoPaddingEnabled: false }
    Rectangle { anchors.fill: parent; radius: f.radius; color: f.tint; border.width: 1; border.color: f.edge } }
