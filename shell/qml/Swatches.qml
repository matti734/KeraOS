import QtQuick
// Colour dots; "auto" shows a half-and-half dot.
Flow { id: s; property var model: []; property var value; signal picked(var v); spacing: 12
    Repeater { model: s.model
        Rectangle { required property var modelData; readonly property bool on: s.value === modelData[0]; width: 44; height: 44; radius: 22; color: "transparent"; border.width: on ? 3 : 0; border.color: Theme.text
            Rectangle { anchors.centerIn: parent; width: parent.on ? 32 : 38; height: width; radius: width / 2; color: modelData[1]; border.width: 1; border.color: Theme.outline; Behavior on width { Anim { kind: "fast" } } }
            Txt { visible: modelData[0] === "auto"; anchors.centerIn: parent; text: "A"; font.weight: Font.Bold; color: "#3a1c0b" }
            MouseArea { anchors.fill: parent; onClicked: s.picked(modelData[0]) } } } }
