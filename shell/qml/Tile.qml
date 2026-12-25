import QtQuick
// Rounded-square symbol tile, used inside Settings and Files.
Rectangle { id: r; property string name; property real size: 38; property color tint: "#f26b1d"; width: size; height: size; radius: size * 0.28; color: tint
    Sym { anchors.centerIn: parent; name: r.name; fill: true; size: r.size * 0.56; color: "white" } }
