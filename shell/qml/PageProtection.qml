import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import QtQuick.Controls.Basic
// Virus checks, quarantine and firewall.
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    property var st: ({ quarantine: [], ports: [] }); property bool known: false; property int job: 0; property int n: 0; property int of: 0; property string file: ""; property string msg: ""; property bool bad: false; property var found: []; property bool getting: false; property string del: ""
    readonly property bool scanning: job > 0
    readonly property bool good: !!st.engine && !!st.lists && !!st.firewall && !old
    readonly property bool old: !!st.lists && Date.now() / 1000 - Math.max(st.date || 0, st.checked || 0) > 14 * 86400
    function load() { Sys.run(["/usr/lib/keraos/kera-protect", "status"], o => { try { st = JSON.parse(o); known = true } catch (e) {} }) }
    Component.onCompleted: { load(); const w = Window.window; if (w && w.extra) { const x = w.extra; w.extra = ""; scan([x]) } }
    Component.onDestruction: if (job) Sys.stopStream(job)
    Timer { interval: 4000; repeat: true; running: p.st.busy === true || p.getting; onTriggered: p.load() }
    function get() { getting = true; msg = ""; bad = false; Sys.run(["pkexec", "/usr/lib/keraos/kera-protect", "update"], (o, c) => { getting = false; load(); if (c) { bad = true; msg = "The virus list couldn’t be downloaded. Check your internet connection and try again." } }) }
    function scan(what) { if (job) return; n = 0; of = 0; file = ""; found = []; msg = ""; bad = false
        job = Sys.stream(["/usr/lib/keraos/kera-protect", "scan"].concat(what), l => { let m; try { m = JSON.parse(l) } catch (e) { return }
            if (m.threat) p.found = p.found.concat([m.threat]); if (m.of) { p.n = m.n; p.of = m.of; p.file = m.file }
            if (m.done) { const left = m.left ? " " + m.left + (m.left === 1 ? " very large file was" : " very large files were") + " left out." : ""; p.bad = m.threats.length > 0 || m.error === "engine" || m.error === "lists"
                p.msg = m.error === "stopped" ? "Check stopped after " + m.checked + " files." : m.error === "lists" ? "There is no virus list yet. Download it first." : m.error ? "The check didn’t work. Restart the PC and try again." : m.threats.length ? (m.threats.length === 1 ? "1 threat was moved to quarantine." : m.threats.length + " threats were moved to quarantine.") + left : "Nothing dangerous in " + m.checked + (m.checked === 1 ? " file." : " files.") + left } },
            c => { p.job = 0; p.load() }) }
    function fire(a) { Sys.run(["pkexec", "/usr/lib/keraos/kera-protect", "firewall"].concat(a), (o, c) => load()) }
    function when(t) { const d = new Date(t * 1000); return d.toLocaleDateString(Qt.locale(), "d MMMM") }
    Rectangle { width: parent.width; height: hc.height + 52; radius: 32 * Theme.round; color: !p.known ? Theme.container : p.good ? Theme.primaryC : Theme.errorC; readonly property color ink: !p.known ? Theme.text : p.good ? Theme.inkPrimaryC : Theme.inkErrorC; id: hero; Behavior on color { ColorAnimation { duration: 250 } }
        Sym { x: 26; y: 26; size: 46; fill: true; name: p.scanning ? "search_check" : p.good ? "verified_user" : "gpp_maybe"; color: hero.ink }
        Column { id: hc; x: 90; y: 26; width: parent.width - 116; spacing: 8
            Txt { width: parent.width; font.pixelSize: 26; font.weight: Font.Bold; color: hero.ink; text: p.scanning ? "Checking files" : !p.known ? "Protection" : p.st.busy || p.getting ? "Getting the virus list" : !p.st.engine ? "The virus check isn’t installed" : !p.st.lists ? "No virus list yet" : p.old ? "The virus list is old" : !p.st.firewall ? "The firewall is off" : "This PC is protected" }
            Txt { width: parent.width; wrapMode: Text.Wrap; color: hero.ink; font.pixelSize: 15; text: p.scanning ? (p.of ? p.n + " of " + p.of + "  " + p.file : "Getting ready. This takes a few seconds.") : p.st.busy || p.getting ? "About 115 MB the first time, much less after that. You can carry on working." : !p.st.engine ? "Install the updates in Settings, Updates." : !p.st.lists ? (Sys.installed ? "KeraOS downloads it by itself within a few minutes, or press the button." : "KeraOS downloads it after you install it on this PC.") : p.old ? "Connect to the internet and get the newest one." : !p.st.firewall ? "Other devices on your network can reach this PC." : "Virus list from " + p.when(p.st.date) + ", looked for a new one " + (p.st.checked ? p.when(p.st.checked) : "on that day") + "." }
            Rectangle { visible: p.scanning; width: parent.width; height: 8; radius: 4; color: Qt.alpha(hero.ink, 0.18); Rectangle { height: 8; radius: 4; color: hero.ink; width: Math.max(8, parent.width * (p.of ? p.n / p.of : 0)); Behavior on width { Anim { kind: "smooth" } } } }
            Flow { width: parent.width; spacing: 8; topPadding: 6
                Btn { visible: p.scanning; text: "Stop"; height: 46; kind: "tonal"; onClicked: Sys.stopStream(p.job) }
                Btn { visible: !p.scanning && !!p.st.lists; text: "Quick check"; height: 46; onClicked: p.scan(["quick"]) }
                Btn { visible: !p.scanning && !!p.st.lists; text: "Check everything of mine"; height: 46; kind: "tonal"; onClicked: p.scan(["home"]) }
                Btn { visible: !p.scanning && !!p.st.lists; text: "Folder"; icon: "folder_open"; height: 46; kind: "tonal"; onClicked: pick.open() }
                Btn { visible: !p.scanning && !!p.st.engine && (!p.st.lists || p.old); text: "Get the virus list"; height: 46; busy: p.getting || !!p.st.busy; onClicked: if (!busy) p.get() } } } }
    FolderDialog { id: pick; title: "Which folder?"; onAccepted: p.scan([decodeURIComponent(String(selectedFolder).replace(/^file:\/\//, ""))]) }
    Txt { visible: p.msg; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; text: p.msg; color: p.bad ? Theme.error : Theme.text; font.weight: Font.Medium }
    Group { title: "Check by itself"
        ListRow { icon: "download"; tint: "#0f8a7a"; title: "New downloads"; sub: "Looks at files as they arrive in Downloads"; toggle: true; checked: Sys.prefs.scanDownloads ?? !!p.st.auto; onToggled: v => Sys.setPref("scanDownloads", v) }
        ListRow { icon: "grid_view"; tint: "#0f8a7a"; title: "Windows apps"; sub: "Checks an .exe the first time you open it. That can take 10 to 20 seconds."; toggle: true; checked: Sys.prefs.scanExe ?? !!p.st.auto; onToggled: v => Sys.setPref("scanExe", v) } }
    Txt { x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "A check uses " + (p.st.light ? "up to 700 MB" : "up to 1 GB") + " of memory while it runs, and none afterwards. No antivirus finds everything, so stay careful with files from people you don’t know." }
    Group { title: "Firewall"
        ListRow { icon: "shield"; tint: "#2f7de1"; title: "Block incoming connections"; sub: "Other devices can’t reach this PC unless it asked first. Browsing, printing and games keep working."; toggle: true; checked: !!p.st.firewall; onToggled: v => p.fire([v ? "on" : "off"]) }
        Repeater { model: p.st.firewall ? p.st.ports : []; ListRow { required property string modelData; title: "Port " + modelData.replace("/", ", ").toUpperCase(); sub: "Open for other devices"; Btn { height: 38; kind: "text"; text: "Close"; onClicked: p.fire(["close", modelData]) } } }
        ListRow { visible: !!p.st.firewall; title: "Open a port"; sub: "For a game server or sharing. Only if an app asks for it."
            Field { id: port; width: 110; height: 40; placeholderText: "25565"; validator: IntValidator { bottom: 1; top: 65535 } onAccepted: { p.fire(["allow", text]); text = "" } } Btn { height: 40; kind: "tonal"; text: "Open"; enabled: port.acceptableInput; onClicked: { p.fire(["allow", port.text]); port.text = "" } } } }
    Group { visible: p.st.quarantine.length > 0; title: "Quarantine"
        Repeater { model: p.st.quarantine; ListRow { id: q; required property var modelData; icon: "coronavirus"; tint: "#c22a2a"; title: modelData.path.split("/").pop(); sub: modelData.name + ", " + p.when(modelData.time) + "\n" + modelData.path.replace(HomePath, "Home")
            Btn { height: 38; kind: "text"; text: "Put back"; onClicked: p.del = "restore " + q.modelData.id } Btn { height: 38; kind: "tonal"; text: "Delete"; onClicked: Sys.run(["/usr/lib/keraos/kera-protect", "delete", q.modelData.id], () => p.load()) } } } }
    Rectangle { visible: !!p.del; width: parent.width; height: ac.height + 44; radius: 28; color: Theme.errorC
        Column { id: ac; x: 24; y: 22; width: parent.width - 48; spacing: 12
            Txt { width: parent.width; text: "Put this file back?"; font.pixelSize: 18; font.weight: Font.Bold; color: Theme.inkErrorC }
            Txt { width: parent.width; wrapMode: Text.Wrap; color: Theme.inkErrorC; text: "Only do this if you’re sure that it’s safe. KeraOS won’t stop it again." }
            Row { spacing: 8; Btn { kind: "danger"; border.width: 1; border.color: Theme.inkErrorC; text: "Put it back"; onClicked: { const i = p.del.split(" ")[1]; p.del = ""; Sys.run(["/usr/lib/keraos/kera-protect", "restore", i], () => p.load()) } } Btn { kind: "text"; text: "Leave it in quarantine"; onClicked: p.del = "" } } } }
    Txt { x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Virus checks by ClamAV. Files are checked on this PC and never sent anywhere." } }
