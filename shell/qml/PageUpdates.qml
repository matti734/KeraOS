import QtQuick
// Updates from GitHub and Debian, and going back when one goes wrong.
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    property var st: ({}); property string busy: ""; property string msg: ""; property bool bad: false; property string step: ""; property var points: []; property bool canUndo: false; property var ask: null
    readonly property int count: (st.debian || 0) + (st.build ? 1 : 0)
    function read() { try { st = JSON.parse(Sys.read("/run/keraos/update.json") || "{}") } catch (e) { st = {} } }
    function loadPoints() { Sys.run(["pkexec", "/usr/lib/keraos/kera-undo", "list"], (o, c) => { try { const d = JSON.parse(o); points = d.points; canUndo = d.supported } catch (e) { points = []; canUndo = false } }) }
    Component.onCompleted: { read(); if (Sys.installed) loadPoints() }
    function check() { busy = "check"; msg = ""; bad = false; Sys.run(["pkexec", "/usr/lib/keraos/kera-check"], (o, c) => { busy = ""; read(); if (c) { bad = true; msg = "Couldn’t look for updates. Check your internet connection and try again." } else if (!count) msg = "You have the newest version." }) }
    function install() { busy = "install"; msg = ""; bad = false; step = "Getting ready"; Sys.run(["pkexec", "/usr/lib/keraos/kera-update"], (o, c) => { busy = ""; read(); loadPoints(); bad = c > 0; msg = c === 126 || c === 127 ? "Update cancelled. Nothing changed." : o.trim().split("\n").pop() || "The update didn’t finish. Nothing changed." }) }
    Timer { interval: 700; repeat: true; running: p.busy === "install"; onTriggered: { const s = Sys.read("/run/keraos/progress").trim(); if (s) p.step = s } }
    Rectangle { width: parent.width; height: uc.height + 52; radius: 32 * Theme.round; color: p.count ? Theme.primaryC : Theme.container; Behavior on color { ColorAnimation { duration: 250 } }
        Column { id: uc; x: 28; y: 26; width: parent.width - 56; spacing: 10
            Txt { width: parent.width; font.pixelSize: 26; font.weight: Font.Bold; color: p.count ? Theme.inkPrimaryC : Theme.text; text: p.busy === "install" ? p.step : !Sys.installed ? "Updates start after you install KeraOS" : p.st.build ? "KeraOS " + p.st.version + " is ready" : p.st.debian ? "Updates are ready" : "KeraOS is up to date" }
            Txt { width: parent.width; wrapMode: Text.Wrap; color: p.count ? Theme.inkPrimaryC : Theme.dim; font.pixelSize: 15; text: p.busy === "install" ? "Keep the PC on. You can carry on working." : p.count ? [p.st.build ? "Build " + p.st.build : "", p.st.debian ? p.st.debian + (p.st.debian === 1 ? " system part" : " system parts") : ""].filter(x => x).join(" and ") + (p.canUndo ? ". KeraOS saves a copy of the system first, so you can go back." : ".") : "KeraOS " + Theme.build.version + ", build " + Theme.build.build }
            Txt { visible: !!p.st.notes && p.busy !== "install"; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 12; color: Theme.inkPrimaryC; text: p.st.notes || "" }
            Row { spacing: 8; topPadding: 6
                Btn { visible: p.count > 0 || p.busy === "install"; height: 46; busy: p.busy === "install"; enabled: !p.busy && Sys.installed; text: p.busy === "install" ? "Installing" : "Install now"; onClicked: p.install() }
                Btn { visible: p.busy !== "install"; height: 46; kind: p.count ? "text" : "tonal"; busy: p.busy === "check"; enabled: !p.busy && Sys.installed; text: p.busy === "check" ? "Looking" : "Check for updates"; onClicked: p.check() } } } }
    Txt { visible: p.msg; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; text: p.msg; color: p.bad ? Theme.error : Theme.text; font.weight: Font.Medium }
    Btn { visible: !p.bad && p.msg.includes("Restart"); text: "Restart now"; onClicked: Sys.detach(["systemctl", "reboot"]) }
    Group { visible: p.canUndo; title: "Go back to"
        Repeater { model: p.points; ListRow { id: pr; required property var modelData; icon: "history"; tint: "#2f9e5b"; title: new Date(modelData.time * 1000).toLocaleString(Qt.locale(), "dddd d MMMM, HH:mm"); sub: modelData.label
            Btn { height: 38; kind: "tonal"; text: "Undo"; enabled: !p.busy; onClicked: p.ask = pr.modelData } } }
        ListRow { visible: !p.points.length; title: "Nothing saved yet"; sub: "KeraOS saves a copy of the system before each update and keeps the last three." } }
    Rectangle { visible: !!p.ask; width: parent.width; height: ac.height + 44; radius: 28; color: Theme.errorC
        Column { id: ac; x: 24; y: 22; width: parent.width - 48; spacing: 12
            Txt { width: parent.width; text: "Go back to this copy?"; font.pixelSize: 18; font.weight: Font.Bold; color: Theme.inkErrorC }
            Txt { width: parent.width; wrapMode: Text.Wrap; color: Theme.inkErrorC; text: "Your files stay. System changes and Debian programs installed since then are removed, and the PC restarts." }
            Row { spacing: 8; Btn { kind: "danger"; border.width: 1; border.color: Theme.inkErrorC; text: "Go back and restart"; onClicked: { const id = p.ask.id; p.ask = null; p.busy = "undo"; Sys.run(["pkexec", "/usr/lib/keraos/kera-undo", "restore", id], (o, c) => { p.busy = ""; if (c) { p.bad = true; p.msg = "Couldn’t go back. Nothing changed." } else Sys.detach(["systemctl", "reboot"]) }) } } Btn { kind: "text"; text: "Keep this version"; onClicked: p.ask = null } } } }
    Txt { visible: Sys.installed && !p.canUndo; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Undo needs KeraOS on a Btrfs drive. This one uses another format, so updates can’t be undone here." }
    Txt { visible: p.canUndo; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "If KeraOS won’t start, choose “Go back to an earlier KeraOS” in the menu shown when the PC starts." } }
