import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
// Fills in a GitHub issue. Nothing is sent until the user submits it on GitHub.
AppWindow { id: w; width: Math.min(720, Screen.width - 32); height: Math.min(700, Screen.height - 124); minimumWidth: 480; minimumHeight: 480; title: "Report a problem"
    property string info: ""
    Component.onCompleted: { Sys.run(["/usr/lib/keraos/report-info"], o => info = o.trim()); ti.forceActiveFocus() }
    component Box: Rectangle { property alias text: ta.text; property string hint; property bool mono: false; property bool ro: false; width: parent.width; radius: 20; color: Theme.container; clip: true
        Flickable { anchors.fill: parent; anchors.margins: 14; contentHeight: ta.height; clip: true; ScrollBar.vertical: ScrollBar {}
            TextArea { id: ta; width: parent.width; readOnly: ro; padding: 0; wrapMode: TextArea.Wrap; color: Theme.text; font.family: mono ? Theme.mono : Theme.font; font.pixelSize: mono ? 12 : 15; placeholderText: hint; placeholderTextColor: Theme.dim; selectionColor: Theme.primary; background: null } } }
    Column { anchors.fill: parent; anchors.margins: 22; spacing: 12
        Field { id: ti; width: parent.width; icon: "bug_report"; placeholderText: "What went wrong, in a few words"; maximumLength: 120 }
        Box { id: what; height: (parent.height - 48 - 24 - 60 - 60) * 0.5; hint: "What were you doing, and what did you expect to happen?" }
        Txt { text: "Sent along with it (you can edit this)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.primary }
        Box { id: inf; height: (parent.height - 48 - 24 - 60 - 60) * 0.5; mono: true; Binding on text { value: w.info; when: !!w.info; restoreMode: Binding.RestoreNone } }
        Txt { width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "This opens GitHub in Firefox with everything filled in. It’s only sent when you press the button there, and the report is public." }
        Btn { height: 48; text: "Open on GitHub"; enabled: ti.text.trim().length > 3; onClicked: { const b = what.text.trim() + "\n\n### This PC\n```\n" + inf.text.trim().slice(0, 3500) + "\n```"; Sys.detach(["firefox", "https://github.com/matti734/KeraOS/issues/new?title=" + encodeURIComponent(ti.text.trim()) + "&body=" + encodeURIComponent(b)]); Qt.quit() } } } }
