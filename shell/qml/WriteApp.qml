import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import QtQuick.Controls.Basic
// KeraWrite: puts an ISO or another image on a USB stick, checks it, and turns sticks back into ordinary ones.
AppWindow { id: w; width: Math.min(960, Screen.width - 32); height: Math.min(680, Screen.height - 124); minimumWidth: 700; minimumHeight: 520; title: "KeraWrite"
    readonly property string tool: "/usr/lib/keraos/kera-write"
    property var image: null          // what will be written: { file, size, ... } or { url, name, size, sha }
    property var sticks: []; property string dev: ""; readonly property var stick: sticks.find(s => s.dev === dev) || null
    property var found: []; property var online: []; property string netMsg: "Looking for KeraOS versions…"
    property int page: 0              // 0 choose, 1 working, 2 done, 3 failed
    property string step: ""; property real part: 0; property string note: ""; property string error: ""; property int job: 0; property bool stopping: false; property bool erased: false; property string ask: ""
    property real t0: 0; property real d0: 0
    readonly property var steps: erased ? [["format", "Set up"]] : [["download", "Download"], ["verify", "Check"], ["write", "Write"], ["check", "Check the stick"]].filter(s => image && image.url || s[0] === "write" || s[0] === "check")
    readonly property bool fits: !!stick && !!image && (!!image.packed || stick.size >= image.size)
    onClosing: e => { if (page === 1) { e.accepted = false; note = "Press Stop first." } }
    function gb(n) { return n >= 995e9 ? (n / 1e12).toFixed(1) + " TB" : n >= 2e10 ? Math.round(n / 1e9) + " GB" : n >= 1e9 ? (n / 1e9).toFixed(1) + " GB" : Math.max(1, Math.round(n / 1e6)) + " MB" }
    function look() { Sys.run([tool, "list"], o => { let l = []; try { l = JSON.parse(o) } catch (e) { } if (JSON.stringify(l) !== JSON.stringify(sticks)) { sticks = l; if (dev && !l.some(s => s.dev === dev)) { dev = ""; ask = "" } } }) }
    function use(f) { Sys.run([tool, "inspect", f], (o, c) => { if (c) { w.image = null; w.netMsg = "That file can’t be read."; return } w.image = JSON.parse(o) }) }
    Timer { interval: 1500; repeat: true; triggeredOnStart: true; running: w.page === 0; onTriggered: w.look() }
    Component.onCompleted: { found = Sys.list(HomePath + "/Downloads", ["*.iso", "*.img", "*.img.xz", "*.img.gz", "*.img.zst", "*.raw", "*.iso.xz"]); if (Arg) use(Arg)
        const x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState !== 4) return; let out = []; try { for (const r of JSON.parse(x.responseText)) for (const a of r.assets || []) { const m = a.name.match(/^KeraOS-([\d.]+)-(.+)-build(\d+)\.iso$/); if (!m || r.draft || out.some(q => q.name === a.name)) continue; const s = (r.tag_name + " " + r.name).toLowerCase(), ch = /\balpha\b/.test(s) ? " Alpha" : /\bbeta\b/.test(s) ? " Beta" : /\brc\b/.test(s) ? " RC" : r.prerelease ? " Pre-release" : ""; out.push({ title: "KeraOS " + m[1] + ch, sub: m[2] + ", build " + m[3], stable: !ch, build: +m[3], url: a.browser_download_url, name: a.name, size: a.size, sha: String(a.digest || "").replace("sha256:", "") }) } } catch (e) { }
            out.sort((a, b) => b.stable - a.stable || b.build - a.build); w.online = out; w.netMsg = out.length ? "" : "KeraOS versions need the internet" }
        x.open("GET", "https://api.github.com/repos/matti734/KeraOS/releases?per_page=30"); x.send() }
    function line(l) { const f = l.split(" "); if (f[0] === "E") error = l.slice(2) === "STOPPED" ? "" : l.slice(2)
        if (f[0] === "P") { const d = +f[2], n = +f[3]; if (step !== f[1]) { step = f[1]; t0 = Date.now(); d0 = d } part = d / n; const s = (Date.now() - t0) / 1000, left = s > 4 && d > d0 ? (n - d) / ((d - d0) / s) : 0
            if (!stopping) note = gb(d) + " of " + gb(n) + (left > 90 ? ", about " + Math.ceil(left / 60) + " minutes left" : left ? ", about a minute left" : "") } }
    function run(cmd, then) { error = "-"; job = Sys.stream(cmd, line, c => { job = 0; if (c === 0) return then(); const touched = step === "write" || step === "check"; if (c === 126 || c === 127) { error = "KeraWrite needs your permission to write to the stick. Nothing was changed."; page = 3 } else if (error === "" || stopping) { if (touched) { error = "You stopped before the stick was finished, so it can’t start a PC. Write it again, or erase it."; page = 3 } else page = 0 } else { if (error === "-") error = "Something went wrong. Try again."; page = 3 } }) }
    function start() { ask = ""; erased = false; stopping = false; page = 1; part = 0; note = "Getting ready"; step = image.url ? "download" : "write"
        const write = f => run(["pkexec", tool, "write", f, stick.dev, String(stick.size)], () => page = 2)
        if (image.url) { const f = HomePath + "/Downloads/" + image.name; run([tool, "fetch", image.url, f, String(image.size), image.sha || "-"], () => { step = "write"; part = 0; write(f) }) } else write(image.file) }
    function erase(kind) { ask = ""; erased = true; stopping = false; page = 1; part = 0; note = "This takes a few seconds"; step = "format"; run(["pkexec", tool, "format", stick.dev, String(stick.size), kind, "USB"], () => page = 2) }
    FileDialog { id: fd; title: "Choose an image"; nameFilters: ["Images (*.iso *.img *.raw *.xz *.gz *.bz2 *.zst)", "All files (*)"]; onAccepted: w.use(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }
    component Pick: Rectangle { id: pk; property string title; property string sub; property string side; property bool on; property bool off; property string icon; signal hit; width: parent ? parent.width : 0; height: 64; radius: 20 * Theme.round; opacity: off ? 0.5 : 1; color: on ? Theme.primaryC : pm.containsMouse && !off ? Theme.high : Theme.container; border.width: on ? 3 : 0; border.color: Theme.primary; Behavior on color { ColorAnimation { duration: 140 } } scale: pm.pressed && !off ? 0.98 : 1; Behavior on scale { Anim { kind: "fast" } }
        Accessible.role: Accessible.RadioButton; Accessible.name: title
        Sym { x: 18; anchors.verticalCenter: parent.verticalCenter; name: pk.icon; fill: true; color: pk.on ? Theme.inkPrimaryC : Theme.primary }
        Column { x: 56; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 56 - sd.width - 30; Txt { width: parent.width; text: pk.title; font.weight: Font.Bold; color: pk.on ? Theme.inkPrimaryC : Theme.text; elide: Text.ElideMiddle } Txt { width: parent.width; visible: text; text: pk.sub; font.pixelSize: 12; color: pk.on ? Theme.inkPrimaryC : Theme.dim } }
        Txt { id: sd; anchors.right: parent.right; anchors.rightMargin: 18; height: parent.height; text: pk.side; font.weight: Font.DemiBold; color: pk.on ? Theme.inkPrimaryC : Theme.dim }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; enabled: !pk.off; onClicked: pk.hit() } }
    component Label: Txt { x: 8; height: 26; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.primary }

    // choose
    Item { anchors.fill: parent; visible: opacity > 0; opacity: w.page === 0 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } }
        Row { x: 24; y: 8; width: parent.width - 48; height: parent.height - 108; spacing: 24
            Flickable { width: (parent.width - 24) / 2; height: parent.height; clip: true; contentHeight: li.height; ScrollBar.vertical: ScrollBar {}
                Column { id: li; width: parent.width; spacing: 6
                    Txt { height: 36; text: "Image"; font.pixelSize: 22; font.weight: Font.Bold }
                    Pick { visible: !!w.image && !!w.image.file && !w.found.includes(w.image.file); icon: "album"; on: true; title: w.image && w.image.file ? w.image.file.split("/").pop() : ""; sub: "The file you chose"; side: w.image ? w.gb(w.image.size) : "" }
                    Btn { width: parent.width; height: 50; kind: "tonal"; icon: "folder_open"; text: "Choose a file"; onClicked: fd.open() }
                    Label { visible: w.found.length > 0; text: "In Downloads" }
                    Repeater { model: w.found; Pick { required property string modelData; icon: "album"; title: modelData.split("/").pop(); on: !!w.image && w.image.file === modelData; onHit: w.use(modelData) } }
                    Label { text: "KeraOS" }
                    Repeater { model: w.online; Pick { required property var modelData; icon: "cloud_download"; title: modelData.title; sub: modelData.sub; side: w.gb(modelData.size); on: !!w.image && w.image.url === modelData.url; onHit: w.image = modelData } }
                    Txt { visible: !!w.netMsg; x: 8; text: w.netMsg; color: Theme.dim } } }
            Column { width: (parent.width - 24) / 2; spacing: 6
                Txt { height: 36; text: "USB stick"; font.pixelSize: 22; font.weight: Font.Bold }
                Rectangle { visible: !w.sticks.length; width: parent.width; height: 150; radius: 28 * Theme.round; color: Theme.container; Column { anchors.centerIn: parent; spacing: 6; Sym { anchors.horizontalCenter: parent.horizontalCenter; name: "usb"; size: 36; color: Theme.primary } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Plug in a USB stick"; font.pixelSize: 17; font.weight: Font.Bold } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "It shows up here by itself"; color: Theme.dim } } }
                Repeater { model: w.sticks; Pick { required property var modelData; icon: "usb"; title: modelData.name; sub: w.image && !w.image.packed && modelData.size < w.image.size ? "Too small for this image" : modelData.size > 26e10 ? "This looks like a hard drive" : modelData.open.length ? modelData.open.join(", ") : modelData.dev; side: w.gb(modelData.size); on: w.dev === modelData.dev; onHit: w.dev = modelData.dev } }
                Txt { visible: !!w.image && w.image.boots === false; topPadding: 10; width: parent.width; wrapMode: Text.Wrap; color: Theme.error; text: w.image && w.image.windows ? "This is a Windows ISO. Written like this, it won’t start a PC. Use Microsoft’s own tool on a Windows PC for it." : "This ISO isn’t made for USB sticks, so a PC won’t start from it." } } }
        Row { anchors.right: parent.right; anchors.rightMargin: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 22; spacing: 10
            Btn { height: 54; kind: "text"; text: "Erase only"; enabled: !!w.stick; onClicked: w.ask = "erase" }
            Btn { height: 54; implicitWidth: 170; text: "Write"; enabled: !!w.fits; onClicked: w.ask = "write" } }
        Txt { x: 32; anchors.bottom: parent.bottom; anchors.bottomMargin: 38; text: "Everything on the stick will be erased."; color: Theme.dim }
        DropArea { id: da; anchors.fill: parent; keys: ["text/uri-list"]; onDropped: d => { if (d.hasUrls) w.use(decodeURIComponent(d.urls[0].toString().replace("file://", ""))) }
            Rectangle { anchors.fill: parent; anchors.margins: 12; radius: 28; visible: da.containsDrag; color: Qt.alpha(Theme.primaryC, 0.92); Txt { anchors.centerIn: parent; text: "Drop the image here"; font.pixelSize: 28; font.weight: Font.Bold; color: Theme.inkPrimaryC } } } }

    // last question before anything is erased
    Rectangle { anchors.fill: parent; z: 5; color: "#99000000"; visible: opacity > 0; opacity: w.ask && w.stick ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } MouseArea { anchors.fill: parent; onClicked: w.ask = "" }
        Rectangle { anchors.centerIn: parent; width: Math.min(parent.width - 48, 500); height: qc.height + 60; radius: 34 * Theme.round; color: Theme.surface; scale: w.ask ? 1 : 0.9; Behavior on scale { Anim { kind: "fast" } } MouseArea { anchors.fill: parent }
            Column { id: qc; x: 30; y: 30; width: parent.width - 60; spacing: 12
                Txt { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; text: w.stick ? "Erase " + w.stick.name + "?" : ""; font.pixelSize: 25; font.weight: Font.Bold }
                Txt { width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 15; text: w.stick ? "All files on this " + w.gb(w.stick.size) + " drive (" + (w.stick.open.length ? w.stick.open.join(", ") + ", " : "") + w.stick.dev + ") will be gone for good." : "" }
                Txt { visible: !!w.stick && w.stick.size > 26e10; width: parent.width; wrapMode: Text.Wrap; color: Theme.error; font.weight: Font.DemiBold; text: "This looks like a hard drive, not a stick. Check that you don’t need what’s on it." }
                Item { width: 1; height: 4 }
                Row { visible: w.ask === "write"; anchors.right: parent.right; spacing: 10; Btn { height: 46; kind: "text"; text: "Cancel"; onClicked: w.ask = "" } Btn { height: 46; text: "Erase and write"; onClicked: w.start() } }
                Txt { visible: w.ask === "erase"; width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; text: "exFAT works with Windows, Mac and Linux. FAT32 suits older devices, with files up to 4 GB." }
                Row { visible: w.ask === "erase"; anchors.right: parent.right; spacing: 10; Btn { height: 46; kind: "text"; text: "Cancel"; onClicked: w.ask = "" } Btn { height: 46; kind: "tonal"; text: "FAT32"; onClicked: w.erase("fat32") } Btn { height: 46; text: "Erase as exFAT"; onClicked: w.erase("exfat") } } } } }

    // working
    Item { anchors.fill: parent; visible: opacity > 0; opacity: w.page === 1 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
        Row { x: 36; y: 14; spacing: 4; Repeater { model: w.steps; Rectangle { id: stp; required property var modelData; required property int index; readonly property int at: w.steps.findIndex(s => s[0] === w.step); readonly property bool on: at === index; width: sr.width + 32; height: 40; radius: 20; color: on ? Theme.primaryC : "transparent"; Behavior on color { ColorAnimation { duration: 200 } }
            Row { id: sr; anchors.centerIn: parent; spacing: 8; Sym { name: stp.at > index ? "check_circle" : stp.on ? "progress_activity" : "circle"; size: 18; color: stp.on ? Theme.inkPrimaryC : stp.at > index ? Theme.primary : Theme.dim; RotationAnimation on rotation { running: stp.on && w.page === 1; from: 0; to: 360; duration: 900; loops: Animation.Infinite } } Txt { text: stp.modelData[1]; font.weight: Font.DemiBold; color: stp.on ? Theme.inkPrimaryC : Theme.dim } } } } }
        Column { x: 52; width: parent.width - 104; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Txt { visible: w.step !== "format"; text: Math.floor(w.part * 100) + "%"; font.pixelSize: 118; font.weight: Font.Black; lineHeight: 0.9 }
            Txt { text: ({ download: "Downloading KeraOS", verify: "Checking the download", write: "Writing the stick", check: "Reading the stick back", format: "Setting up the stick" })[w.step] || ""; font.pixelSize: 26; font.weight: Font.Bold }
            Txt { text: w.note; color: Theme.dim; font.pixelSize: 16 }
            Item { width: 1; height: 12 }
            Rectangle { visible: w.step !== "format"; width: parent.width; height: 16; radius: 8; color: Theme.highest; Rectangle { width: Math.max(16, parent.width * w.part); height: 16; radius: 8; color: Theme.primary; Behavior on width { NumberAnimation { duration: 250 } } } } }
        Txt { x: 52; anchors.bottom: parent.bottom; anchors.bottomMargin: 38; color: Theme.dim; text: w.step === "download" || w.step === "verify" ? "The stick hasn’t been touched yet." : "Don’t take the stick out yet." }
        Btn { visible: w.step !== "format"; anchors.right: parent.right; anchors.rightMargin: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 22; height: 50; kind: "tonal"; text: w.stopping ? "Stopping" : "Stop"; busy: w.stopping; enabled: !w.stopping; onClicked: { w.stopping = true; w.note = "Stopping"; Sys.stopStream(w.job) } } }

    // done, or not
    Item { anchors.fill: parent; visible: opacity > 0; opacity: w.page > 1 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
        Column { x: 52; width: Math.min(parent.width - 104, 640); anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -20; spacing: 14
            Rectangle { width: 88; height: 88; radius: 30 * Theme.round; color: w.page === 2 ? Theme.primary : Theme.errorC; scale: w.page > 1 ? 1 : 0.4; Behavior on scale { Anim { kind: "slow" } } Sym { anchors.centerIn: parent; name: w.page === 2 ? "check" : "priority_high"; size: 52; color: w.page === 2 ? Theme.inkPrimary : Theme.inkErrorC } }
            Txt { width: parent.width; text: w.page === 2 ? "Your stick is ready" : "That didn’t work"; font.pixelSize: 40; font.weight: Font.Bold }
            Txt { width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 17; text: w.page === 3 ? w.error : w.erased ? "It’s empty and works for files again." : "Every byte was read back and matches. You can take it out now." }
            Txt { visible: w.page === 2 && !w.erased; width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 15; text: "To start a PC from it, press the startup menu key right after turning it on: usually F12, F9, F8 or Esc." } }
        Row { anchors.right: parent.right; anchors.rightMargin: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 22; spacing: 10; Btn { height: 50; kind: "tonal"; text: w.page === 2 ? "Another one" : "Back"; onClicked: w.page = 0 } Btn { height: 50; text: "Close"; onClicked: w.close() } } } }
