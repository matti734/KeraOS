import QtQuick
// Updates from GitHub and Debian, moving to a newer KeraOS, and going back when one goes wrong.
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    property var st: ({}); property string busy: ""; property string msg: ""; property bool bad: false; property string step: ""; property var points: []; property bool canUndo: false; property var ask: null; property bool sure: false
    readonly property int count: (st.debian || 0) + (st.build ? 1 : 0); readonly property var up: st.upgrade || null
    readonly property string me: "KeraOS " + Theme.build.version + (({ alpha: " Alpha", beta: " Beta", rc: " Release Candidate" })[Theme.build.channel] || "") + (Theme.build.stage ? " " + Theme.build.stage : "")
    function read() { try { st = JSON.parse(Sys.read("/run/keraos/update.json") || "{}") } catch (e) { st = {} } }
    function loadPoints() { Sys.run(["pkexec", "/usr/lib/keraos/kera-undo", "list"], (o, c) => { try { const d = JSON.parse(o); points = d.points; canUndo = d.supported } catch (e) { points = []; canUndo = false } }) }
    Component.onCompleted: { read(); if (Sys.installed) loadPoints() }
    function check() { busy = "check"; msg = ""; bad = false; Sys.run(["pkexec", "/usr/lib/keraos/kera-check"], (o, c) => { busy = ""; read(); if (c) { bad = true; msg = "Couldn’t look for updates. Check your internet connection and try again." } else if (!count) msg = up ? "" : "You have the newest version." }) }
    function install(kind) { busy = kind || "install"; msg = ""; bad = false; sure = false; step = "Getting ready"; Sys.run(["pkexec", "/usr/lib/keraos/kera-update"].concat(kind ? [kind] : []), (o, c) => { busy = ""; read(); loadPoints(); bad = c > 0; msg = c === 126 || c === 127 ? "Update cancelled. Nothing changed." : o.trim().split("\n").pop() || "The update didn’t finish. Nothing changed." }) }
    readonly property bool working: busy === "install" || busy === "upgrade"
    readonly property real part: { const m = step.match(/(\d+)%/); return m ? m[1] / 100 : -1 }
    function mb(n) { return n > 1e9 ? (n / 1e9).toFixed(1) + " GB" : Math.max(1, Math.round(n / 1e6)) + " MB" }
    Timer { interval: 700; repeat: true; running: p.working; onTriggered: { const s = Sys.read("/run/keraos/progress").trim(); if (s) p.step = s } }
    component Bar: Rectangle { property color ink; width: parent.width; height: 8; radius: 4; clip: true; color: Qt.alpha(ink, 0.18)
        Rectangle { id: fillr; height: 8; radius: 4; color: parent.ink; width: p.part >= 0 ? Math.max(8, parent.width * p.part) : parent.width * 0.3; Behavior on width { enabled: p.part >= 0; Anim { kind: "smooth" } } NumberAnimation on x { running: p.working && p.part < 0; from: -160; to: 700; duration: 1500; loops: Animation.Infinite; onRunningChanged: if (!running) fillr.x = 0 } } }
    Rectangle { width: parent.width; height: uc.height + 52; radius: 32 * Theme.round; color: p.count ? Theme.primaryC : Theme.container; Behavior on color { ColorAnimation { duration: 250 } }
        Column { id: uc; x: 28; y: 26; width: parent.width - 56; spacing: 10; readonly property color ink: p.count ? Theme.inkPrimaryC : Theme.text
            Txt { width: parent.width; font.pixelSize: 26; font.weight: Font.Bold; color: uc.ink; text: p.busy === "install" ? p.step : !p.bad && p.msg.includes("Restart to finish") ? "One restart to go" : !Sys.installed ? "Updates start after you install KeraOS" : p.st.build ? "An update for your KeraOS is ready" : p.st.debian ? "Updates are ready" : p.busy === "check" ? "Looking for updates" : p.me + " is up to date" }
            Txt { width: parent.width; wrapMode: Text.Wrap; color: p.count ? Theme.inkPrimaryC : Theme.dim; font.pixelSize: 15; text: p.busy === "install" ? "Keep the PC on. You can carry on working." : p.count ? [p.st.build ? "Build " + p.st.build + (p.st.size ? ", " + p.mb(p.st.size) : "") : "", p.st.debian ? p.st.debian + (p.st.debian === 1 ? " system part" : " system parts") : ""].filter(x => x).join(" and ") + (p.canUndo ? ". KeraOS saves a copy of the system first, so you can go back." : ".") : p.me + ", build " + Theme.build.build }
            Bar { visible: p.busy === "install"; ink: uc.ink }
            Txt { visible: !!p.st.notes && !p.working; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 14; color: Theme.inkPrimaryC; text: p.st.notes || "" }
            Row { spacing: 8; topPadding: 6
                Btn { visible: p.count > 0 && !p.working; height: 46; text: "Install"; enabled: !p.busy; onClicked: p.install("") }
                Btn { visible: !p.working; height: 46; kind: p.count ? "text" : "tonal"; busy: p.busy === "check"; enabled: !p.busy && Sys.installed; text: p.busy === "check" ? "Looking" : "Check for updates"; onClicked: p.check() } } } }
    Txt { visible: p.msg; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; text: p.msg; color: p.bad ? Theme.error : Theme.text; font.weight: Font.Medium }
    Btn { visible: p.msg.includes("Restart"); text: "Restart now"; onClicked: Sys.detach(["systemctl", "reboot"]) }
    // a newer KeraOS: offered, never pushed
    Rectangle { visible: !!p.up || p.busy === "upgrade"; width: parent.width; height: nc.height + 52; radius: 32 * Theme.round; color: Theme.container; border.width: 2; border.color: Theme.primary
        Column { id: nc; x: 28; y: 26; width: parent.width - 56; spacing: 10
            Txt { width: parent.width; font.pixelSize: 24; font.weight: Font.Bold; text: p.busy === "upgrade" ? p.step : p.up ? p.up.label + " is out" : "" }
            Txt { width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 15; text: p.busy === "upgrade" ? "Keep the PC on and plugged in. You can carry on working." : p.up ? "Build " + p.up.build + (p.up.size ? ", " + p.mb(p.up.size) : "") + ". You can move to it whenever you like, or stay on " + p.me + "." : "" }
            Bar { visible: p.busy === "upgrade"; ink: Theme.primary }
            Txt { visible: !!p.up && !!p.up.notes && !p.working; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 22; text: p.up ? p.up.notes || "" : "" }
            Txt { visible: p.sure; width: parent.width; wrapMode: Text.Wrap; font.weight: Font.Medium; text: p.canUndo ? "KeraOS saves a copy of the system first. If the new version doesn’t start, it goes back by itself, and you can also go back here. Your files stay." : "This drive can’t save a copy of the system, so you couldn’t go back. Back up your files first." }
            Row { visible: !p.working; spacing: 8; topPadding: 6
                Btn { height: 46; text: p.sure ? "Start now" : p.up ? "Move to " + p.up.label.replace(/^KeraOS \S+ /, "") : ""; enabled: !p.busy; onClicked: if (p.sure) p.install("upgrade"); else p.sure = true }
                Btn { visible: p.sure; height: 46; kind: "text"; text: "Not now"; onClicked: p.sure = false } } } }
    ListRow { visible: !!p.st.stable && !p.up; first: true; last: true; icon: "rocket_launch"; tint: "#2f9e5b"; title: p.st.stable ? p.st.stable.label + " is finished" : ""; sub: "This one needs a new install. You’ll find it on GitHub."; Btn { height: 38; kind: "tonal"; text: "Open"; onClicked: Sys.detach(["xdg-open", p.st.stable.url]) } }
    ListRow { visible: !!Sys.prefs.stableManual; first: true; last: true; title: "Tell me at startup when a stable version is out"; toggle: true; checked: false; onToggled: v => Sys.setPref("stableManual", !v) }
    Group { visible: p.canUndo; title: "Go back to"
        Repeater { model: p.points; ListRow { id: pr; required property var modelData; icon: "history"; tint: "#2f9e5b"; title: new Date(modelData.time * 1000).toLocaleString(Qt.locale(), "dddd d MMMM, HH:mm"); sub: modelData.label
            Btn { height: 38; kind: "tonal"; text: "Undo"; enabled: !p.busy; onClicked: p.ask = pr.modelData } } }
        ListRow { visible: !p.points.length; title: "Nothing saved yet"; sub: "KeraOS saves a copy of the system before each update and keeps the last three." } }
    Rectangle { visible: !!p.ask; width: parent.width; height: ac.height + 44; radius: 28; color: Theme.errorC
        Reveal {}
        Column { id: ac; x: 24; y: 22; width: parent.width - 48; spacing: 12
            Txt { width: parent.width; text: "Go back to this copy?"; font.pixelSize: 18; font.weight: Font.Bold; color: Theme.inkErrorC }
            Txt { width: parent.width; wrapMode: Text.Wrap; color: Theme.inkErrorC; text: "Your files stay. System changes and Debian programs installed since then are removed, and the PC restarts." }
            Row { spacing: 8; Btn { kind: "danger"; border.width: 1; border.color: Theme.inkErrorC; text: "Go back and restart"; onClicked: { const id = p.ask.id; p.ask = null; p.busy = "undo"; Sys.run(["pkexec", "/usr/lib/keraos/kera-undo", "restore", id], (o, c) => { p.busy = ""; if (c) { p.bad = true; p.msg = "Couldn’t go back. Nothing changed." } else Sys.detach(["systemctl", "reboot"]) }) } } Btn { kind: "text"; text: "Keep this version"; onClicked: p.ask = null } } } }
    Txt { visible: Sys.installed && !p.canUndo; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Undo needs KeraOS on a Btrfs drive. This one uses another format, so updates can’t be undone here." }
    Txt { visible: p.canUndo; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "If KeraOS won’t start, choose “Go back to an earlier KeraOS” in the menu shown when the PC starts." } }
