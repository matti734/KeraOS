import QtQuick
// A row of expressive choice chips that wraps.
Flow { id: c; property var model: []; property var value; signal picked(var v); spacing: 8
    Repeater { model: c.model
        Rectangle { required property var modelData; readonly property bool on: c.value === modelData[0]; width: t.implicitWidth + 36; height: 42; radius: on ? 21 : 12; color: on ? Theme.primary : Theme.highest; scale: m.pressed ? 0.94 : 1
            Behavior on radius { Anim {} } Behavior on color { ColorAnimation { duration: 180 } } Behavior on scale { Anim { kind: "fast" } }
            Txt { id: t; anchors.centerIn: parent; text: modelData[1]; font.weight: Font.DemiBold; font.pixelSize: 13; color: parent.on ? Theme.inkPrimary : Theme.text }
            MouseArea { id: m; anchors.fill: parent; onClicked: c.picked(modelData[0]) } } } }
