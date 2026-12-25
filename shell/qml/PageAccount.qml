import QtQuick
import QtQuick.Controls.Basic
Column { id: p; width: parent ? parent.width : 0; spacing: 14
    property string msg: ""; property bool busy: false
    function change() {
        if (p1.text.length < 4) { msg = "Use at least 4 characters."; return }
        if (p1.text !== p2.text) { msg = "The new passwords don't match."; return }
        busy = true; msg = ""
        const done = (o, c) => { busy = false; if (c) { msg = "That didn't work. Check your current password, or pick a longer one."; return } msg = "Password changed."; Sys.setPref("hasPassword", true); old.text = ""; p1.text = ""; p2.text = "" }
        if (Sys.installed) Sys.run(["passwd"], done, old.text + "\n" + p1.text + "\n" + p1.text + "\n")
        else Sys.run(["sudo", "-n", "/usr/lib/keraos/set-user", Sys.userName], done, p1.text)
    }
    Group { ListRow { icon: "person"; title: Sys.userName; sub: "User name: " + Sys.loginName } }
    Txt { x: 8; text: "Change password"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.primary }
    Field { id: old; visible: Sys.installed; width: parent.width; icon: "lock"; echoMode: TextInput.Password; placeholderText: "Current password" }
    Field { id: p1; width: parent.width; icon: "key"; echoMode: TextInput.Password; placeholderText: "New password" }
    Field { id: p2; width: parent.width; icon: "key"; echoMode: TextInput.Password; placeholderText: "Repeat new password"; onAccepted: p.change() }
    Btn { text: "Change password"; busy: p.busy; enabled: !p.busy && p1.text.length > 0; onClicked: p.change() }
    Txt { visible: p.msg; width: parent.width; wrapMode: Text.Wrap; text: p.msg; color: Theme.dim }
    Loader { width: parent.width; active: Sys.installed || !!Sys.prefs.hasPassword; visible: active; sourceComponent: UnlockWays { } }
    Txt { visible: !Sys.installed && !Sys.prefs.hasPassword; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Set a password first. Then you can add a pattern, or your face if this PC has an infrared camera." } }
