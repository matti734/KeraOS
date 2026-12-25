import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Dialogs
AppWindow { id: w; width: Math.min(900, Screen.width - 32); height: Math.min(620, Screen.height - 124); minimumWidth: 560; minimumHeight: 380
    title: (path ? path.split("/").pop() : "Untitled") + (dirty ? " •" : "") + " – Notepad"
    readonly property string dir: HomePath + "/Documents"
    property string path: ""; property bool dirty: false; property var files: []; property string msg: ""; property bool loading: false; property var pending: null
    property int size: Sys.prefs.noteSize || 15
    function scan() { files = Sys.list(dir, ["*.txt", "*.md"]) }
    function open(p) { loading = true; const t = Sys.read(p); ta.text = t; loading = false; path = p; dirty = false; msg = "" }
    function fresh() { loading = true; ta.text = ""; loading = false; path = ""; dirty = false; msg = ""; ta.forceActiveFocus() }
    function save() {
        let p = path
        if (!p) { const first = ta.text.split("\n")[0].replace(/[\/\\:*?"<>|.]/g, "").trim().slice(0, 40) || "Note"; p = dir + "/" + first + ".txt"; for (let n = 2; Sys.exists(p); n++) p = dir + "/" + first + " " + n + ".txt" }
        if (Sys.write(p, ta.text)) { path = p; dirty = false; msg = "Saved"; scan() } else msg = "Couldn’t save here"
    }
    // Ask before unsaved text is thrown away.
    function guard(f) { if (dirty) pending = f; else f() }
    onClosing: c => { if (dirty) { c.accepted = false; pending = () => { dirty = false; Qt.quit() } } }
    Component.onCompleted: { scan(); if (Arg) open(Arg); ta.forceActiveFocus() }
    FileDialog { id: fd; title: "Open a text file"; onAccepted: w.open(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }
    FileDialog { id: fs; title: "Save as"; fileMode: FileDialog.SaveFile; defaultSuffix: "txt"; onAccepted: { w.path = decodeURIComponent(selectedFile.toString().replace("file://", "")); w.save() } }
    Shortcut { sequence: StandardKey.Save; onActivated: w.save() }
    Shortcut { sequence: StandardKey.New; onActivated: w.guard(w.fresh) }
    Shortcut { sequence: StandardKey.Open; onActivated: w.guard(() => fd.open()) }
    Rectangle { id: side; width: 220; height: parent.height - 12; x: 12; radius: 24 * Theme.round; color: Theme.container
        Btn { x: 12; y: 12; width: parent.width - 24; icon: "edit_square"; text: "New note"; onClicked: w.guard(w.fresh) }
        ListView { x: 8; y: 64; width: parent.width - 16; height: parent.height - 72; clip: true; spacing: 2; model: w.files
            delegate: Rectangle { required property string modelData; readonly property bool on: w.path === modelData; width: ListView.view.width; height: 40; radius: 14; color: on ? Theme.primaryC : m.containsMouse ? Theme.hover : "transparent"
                Txt { x: 14; width: parent.width - 28; height: 40; text: modelData.split("/").pop(); color: parent.on ? Theme.inkPrimaryC : Theme.text }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: w.guard(() => w.open(modelData)) } } } }
    Row { x: 244; y: 2; spacing: 4
        IconBtn { icon: "save"; tip: "Save"; onClicked: w.save() }
        IconBtn { icon: "save_as"; tip: "Save as"; onClicked: fs.open() }
        IconBtn { icon: "folder_open"; tip: "Open"; onClicked: w.guard(() => fd.open()) }
        IconBtn { icon: "text_decrease"; tip: "Smaller text"; onClicked: Sys.setPref("noteSize", w.size = Math.max(11, w.size - 2)) }
        IconBtn { icon: "text_increase"; tip: "Larger text"; onClicked: Sys.setPref("noteSize", w.size = Math.min(31, w.size + 2)) } }
    Txt { anchors.right: parent.right; anchors.rightMargin: 20; y: 2; height: 40; text: w.msg || (ta.length + " characters"); color: Theme.dim; font.pixelSize: 13 }
    Rectangle { x: 244; y: 48; width: parent.width - 256; height: parent.height - 60; radius: 24 * Theme.round; color: Theme.container
        ScrollView { anchors.fill: parent; anchors.margins: 8
            TextArea { id: ta; wrapMode: TextArea.Wrap; color: Theme.text; font.family: Theme.font; font.pixelSize: w.size; selectByMouse: true; selectionColor: Theme.primary; selectedTextColor: Theme.inkPrimary; placeholderText: "Start writing…"; placeholderTextColor: Theme.dim; background: null; textFormat: TextEdit.PlainText
                onTextChanged: if (!w.loading) { w.dirty = true; w.msg = "" } } } }
    Rectangle { anchors.fill: parent; visible: !!w.pending; color: "#70000000"; MouseArea { anchors.fill: parent }
        Rectangle { anchors.centerIn: parent; width: 380; height: 140; radius: 28; color: Theme.high
            Txt { x: 24; y: 20; text: "Save your changes first?"; font.pixelSize: 18; font.weight: Font.Bold }
            Row { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 18; spacing: 6
                Btn { kind: "text"; text: "Cancel"; onClicked: w.pending = null }
                Btn { kind: "tonal"; text: "Don’t save"; onClicked: { const f = w.pending; w.pending = null; f() } }
                Btn { text: "Save"; onClicked: { const f = w.pending; w.save(); if (!w.dirty) { w.pending = null; f() } } } } } } }
