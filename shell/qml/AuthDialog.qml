import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
// Password prompt for actions that need permission.
GlassWindow { id: w; width: Screen.width; height: Screen.height
    Component.onCompleted: { Surface.layer(w, "kera-auth", 3, 15, -1, 1); visible = true; pw.forceActiveFocus() }
    function send() { if (pw.text) { Polkit.respond(pw.text); pw.text = "" } }
    Rectangle { anchors.fill: parent; color: "#80000000"; MouseArea { anchors.fill: parent } }
    Glass { id: card; anchors.centerIn: parent; width: 420; height: col.height + 48; radius: 34
        NumberAnimation on scale { from: 0.85; to: 1; duration: 260; easing.type: Easing.OutBack }
        Column { id: col; x: 28; y: 24; width: parent.width - 56; spacing: 14
            Sym { anchors.horizontalCenter: parent.horizontalCenter; name: "lock"; fill: true; size: 34; color: Theme.primary }
            Txt { width: parent.width; text: "Permission needed"; font.pixelSize: 20; font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter }
            Txt { width: parent.width; text: Polkit.message; wrapMode: Text.Wrap; maximumLineCount: 4; color: Theme.dim; horizontalAlignment: Text.AlignHCenter }
            Field { id: pw; width: parent.width; height: 50; icon: "key"; bg: Theme.glassFill; echoMode: TextInput.Password; placeholderText: "Password"; onAccepted: w.send(); Keys.onEscapePressed: Polkit.cancel() }
            Txt { width: parent.width; visible: text !== ""; text: Polkit.error; color: "#ff6b5e"; horizontalAlignment: Text.AlignHCenter }
            Row { anchors.right: parent.right; spacing: 8
                Btn { kind: "text"; height: 44; text: "Cancel"; onClicked: Polkit.cancel() }
                Btn { height: 44; implicitWidth: 120; text: "Allow"; busy: Polkit.busy; onClicked: w.send() } } } } }
