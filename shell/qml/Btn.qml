import QtQuick
// M3 expressive button: the shape tightens when pressed.
Rectangle { id: b; property string text; property string icon; property string kind: "filled"; property bool busy: false; signal clicked
    readonly property color fg: !enabled ? Theme.dim : kind === "filled" ? Theme.inkPrimary : kind === "danger" ? Theme.inkErrorC : kind === "tonal" ? Theme.inkPrimaryC : Theme.primary
    implicitWidth: row.width + (text ? 40 : 22); implicitHeight: 42; radius: m.pressed ? 12 : height / 2
    color: !enabled ? Theme.highest : kind === "filled" ? Theme.primary : kind === "danger" ? Theme.errorC : kind === "tonal" ? Theme.primaryC : "transparent"
    opacity: enabled ? 1 : 0.55; scale: m.pressed ? 0.96 : 1; activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0; border.color: Theme.text
    Keys.onReturnPressed: clicked(); Keys.onSpacePressed: clicked()
    Behavior on radius { Anim { kind: "fast" } } Behavior on scale { Anim { kind: "fast" } } Behavior on color { ColorAnimation { duration: 200 } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: b.fg; opacity: m.containsMouse && b.enabled ? 0.09 : 0; Behavior on opacity { NumberAnimation { duration: 150 } } }
    Row { id: row; anchors.centerIn: parent; spacing: 8
        Sym { visible: b.icon || b.busy; name: b.busy ? "progress_activity" : b.icon; size: 20; color: b.fg; anchors.verticalCenter: parent.verticalCenter; RotationAnimation on rotation { running: b.busy; from: 0; to: 360; duration: 800; loops: Animation.Infinite; onRunningChanged: if (!running) parent.rotation = 0 } }
        Txt { visible: b.text; text: b.text; color: b.fg; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() } }
