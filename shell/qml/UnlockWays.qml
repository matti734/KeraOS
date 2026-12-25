import QtQuick
import QtQuick.Controls.Basic
// Settings, Account: pattern and face unlock. Every change asks for the password.
Column { id: u; width: parent ? parent.width : 0; spacing: 14
    property var st: ({}); property bool looked: false; property string job: ""; property string msg: ""; property bool bad: false; property var first: null; property string secret: ""; property int faceId: 0; property string say: ""; property real done: 0; property string faceState: "off"
    Component.onCompleted: load(); Component.onDestruction: if (faceId) Sys.authStop(faceId)
    function load() { Sys.auth({ op: "status", camera: true }, m => { u.st = m.ok ? m : ({}); u.looked = true }) }
    function begin(j) { stop(); job = j; msg = ""; bad = false; first = null; secret = ""; ask.text = ""; if (j) ask.forceActiveFocus() }
    function stop() { if (faceId) { Sys.authStop(faceId); faceId = 0 } faceState = "off"; job = ""; secret = "" }
    function end(m, good) { bad = !m.ok; msg = m.ok ? good : m.why === "password" ? "That password isn’t right." : m.why === "camera" ? "The camera stopped answering. Close other apps that use it and try again." : m.why === "face" ? "KeraOS couldn’t see your face well enough. Face the camera in even light and try again." : m.why === "service" ? "The unlock service didn’t answer. Restart the PC and try again." : "That didn’t work. Try again."; if (m.ok || m.why !== "password") stop(); else { secret = ""; first = null; ask.text = ""; ask.forceActiveFocus() } load() }
    function go() { if (!ask.text) return; const w = ask.text
        if (job === "pattern-off") Sys.auth({ op: "pattern-clear", password: w }, m => u.end(m, "Pattern removed."))
        else if (job === "face-off") Sys.auth({ op: "face-clear", password: w }, m => u.end(m, "Your face was forgotten."))
        else Sys.auth({ op: "password", password: w }, m => { if (!m.ok) return u.end(m.why ? m : { ok: false, why: "password" }, ""); u.secret = w; u.msg = ""; if (u.job === "face") u.learn() }) }
    function learn() { faceState = "look"; done = 0; say = "Look at the camera"; faceId = Sys.auth({ op: "face-enroll", password: secret }, m => {
        if (m.state) { if (m.done !== undefined) u.done = m.done / 9; u.say = ({ look: "Look straight at the camera", left: "Turn your head a little to one side", right: "Now a little to the other side", closer: "Come a bit closer", nobody: "KeraOS can’t see a face yet", done: "Got it" })[m.state] || u.say; return }
        u.faceId = 0; u.faceState = m.ok ? "ok" : "no"; u.end(m, "Face unlock is on. Lock with Super + L to try it.") }) }
    function drew(l) { if (l.length < 4) { msg = "Connect at least 4 dots."; bad = true; pad.wrong(); return } if (!first) { first = l; msg = ""; pad.clear(); return } if (JSON.stringify(first) !== JSON.stringify(l)) { first = null; msg = "The two patterns were different. Draw a new one."; bad = true; pad.wrong(); return } Sys.auth({ op: "pattern-set", password: secret, pattern: l }, m => { pad.clear(); u.end(m, "Pattern unlock is on. Lock with Super + L to try it.") }) }
    Group { title: "Unlock with"
        ListRow { icon: "pattern"; tint: "#c2410c"; title: "Pattern"; sub: u.st.pattern ? "On" : "Connect dots instead of typing your password"
            Btn { height: 38; visible: !!u.st.pattern; kind: "text"; text: "Remove"; onClicked: u.begin("pattern-off") } Btn { height: 38; kind: "tonal"; enabled: u.looked; text: u.st.pattern ? "Change" : "Set up"; onClicked: u.begin("pattern") } }
        ListRow { visible: !!u.st.pattern; title: "Hide the pattern while I draw it"; toggle: true; checked: !!Sys.prefs.hidePattern; onToggled: v => Sys.setPref("hidePattern", v) }
        ListRow { icon: "familiar_face_and_zone"; tint: "#0fa3a3"; title: "Face"; sub: !u.looked ? "Looking for an infrared camera" : u.st.face ? "On" : u.st.camera ? u.st.camera : "This PC has no infrared camera that KeraOS can use. An ordinary webcam isn’t safe enough: a photo could fool it."
            Btn { height: 38; visible: !!u.st.face; kind: "text"; text: "Remove"; onClicked: u.begin("face-off") } Btn { height: 38; visible: !!u.st.camera; kind: "tonal"; text: u.st.face ? "Learn again" : "Set up"; onClicked: u.begin("face") } } }
    Rectangle { visible: !!u.job; width: parent.width; height: jc.height + 48; radius: 28 * Theme.round; color: Theme.container
        Reveal {}
        Column { id: jc; x: 24; y: 24; width: parent.width - 48; spacing: 14
            Txt { width: parent.width; font.pixelSize: 19; font.weight: Font.Bold; text: !u.secret ? "Enter your password first" : u.job === "face" ? u.say : u.first ? "Draw it once more" : "Draw your pattern" }
            Field { id: ask; visible: !u.secret; width: parent.width; icon: "lock"; bg: Theme.high; echoMode: TextInput.Password; placeholderText: "Password"; onAccepted: u.go(); Keys.onEscapePressed: u.stop() }
            PatternPad { id: pad; visible: !!u.secret && u.job === "pattern"; anchors.horizontalCenter: parent.horizontalCenter; onDrawn: l => u.drew(l) }
            Item { visible: !!u.secret && u.job === "face"; width: 150; height: 150; anchors.horizontalCenter: parent.horizontalCenter; FaceRing { anchors.fill: parent; state_: u.faceState; done: u.done } Sym { anchors.centerIn: parent; name: "familiar_face_and_zone"; size: 76; color: Theme.text } }
            Txt { visible: u.job === "face"; width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Face unlock is quick, but less safe than your password: someone who looks a lot like you might get in. No picture is kept, only numbers that stay on this PC." }
            Row { spacing: 8; Btn { visible: !u.secret; text: u.job.endsWith("-off") ? "Remove" : "Continue"; enabled: ask.text.length > 0; onClicked: u.go() } Btn { kind: "text"; text: "Cancel"; onClicked: u.stop() } } } }
    Txt { visible: u.msg; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; text: u.msg; color: u.bad ? Theme.error : Theme.text; font.weight: Font.Medium }
    Txt { x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Your password always works too. After five wrong tries only the password does, and permission questions never take anything else." } }
