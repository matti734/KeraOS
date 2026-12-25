import QtQuick
// Sparks drifting up from the horizon over the dynamic wallpaper.
Item { id: r
    Repeater { model: 18
        Rectangle { id: p; required property int index; readonly property real seed: (index * 0.618) % 1
            width: 3 + index % 3 * 2; height: width; radius: width / 2; color: "#ffb066"; opacity: 0
            SequentialAnimation { running: r.visible; loops: Animation.Infinite
                PauseAnimation { duration: p.index * 520 }
                ParallelAnimation {
                    NumberAnimation { target: p; property: "y"; from: r.height * 0.92; to: r.height * (0.25 + p.seed * 0.3); duration: 9000 + p.seed * 6000 }
                    NumberAnimation { target: p; property: "x"; from: r.width * p.seed; to: r.width * p.seed + (p.index % 2 ? 90 : -90); duration: 9000 + p.seed * 6000; easing.type: Easing.InOutSine }
                    SequentialAnimation { NumberAnimation { target: p; property: "opacity"; from: 0; to: 0.85; duration: 1800 } PauseAnimation { duration: 3600 } NumberAnimation { target: p; property: "opacity"; to: 0; duration: 3600 } } } } } } }
