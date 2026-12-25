import QtQuick
import QtQuick.Controls.Basic
// Everything Flathub knows about one app.
Item { id: p; property var win; property var app: ({}); signal back
    property var info: null; property var sum: null; property var stats: null; property string err: ""; property bool more: false; property int shot: -1
    readonly property string id_: app.id || ""
    onId_Changed: load()
    Component.onCompleted: if (id_) load()
    function get(path, done) { const want = id_, x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState !== 4 || want !== p.id_) return; try { done(x.status === 200 ? JSON.parse(x.responseText) : null) } catch (e) { done(null) } } ; x.open("GET", "https://flathub.org/api/v2/" + path); x.send() }
    function load() { info = sum = stats = null; err = ""; more = false; shot = -1; flick.contentY = 0; if (!id_) return
        get("appstream/" + id_, d => { if (d && !d.detail) info = d; else err = "Couldn’t load the details. Check your internet connection." }); get("summary/" + id_, d => sum = d); get("stats/" + id_, d => stats = d); slide.y = 40; body.opacity = 0; ap.restart() }
    ParallelAnimation { id: ap; Anim { target: slide; property: "y"; to: 0 } NumberAnimation { target: body; property: "opacity"; to: 1; duration: 220 } }
    function size(b) { return !b ? "" : b >= 1e9 ? (b / 1e9).toFixed(1) + " GB" : Math.max(1, Math.round(b / 1e6)) + " MB" }
    function count(n) { return !n ? "" : n >= 1e6 ? (n / 1e6).toFixed(1) + " million" : n >= 1e4 ? Math.round(n / 1000) + " thousand" : n.toLocaleString(Qt.locale(), "f", 0) }
    function day(t) { return t ? new Date(t * 1000).toLocaleDateString(Qt.locale(), "d MMMM yyyy") : "" }
    // only plain formatting from the developer's text: no pictures, links or styles
    function clean(h) { return String(h || "").replace(/<(?!\/?(p|ul|ol|li|em|code|b|i|strong|br)\b)[^>]*>/gi, "").replace(/<(\w+)\s[^>]*>/g, "<$1>").replace(/\s+/g, " ").trim() }
    function pic(s, w) { const z = (s.sizes || []).slice().sort((a, b) => a.width - b.width); const f = z.find(x => +x.width >= w) || z[z.length - 1]; return f ? f.src : "" }
    readonly property bool verified: !!(info && info.metadata && (info.metadata["flathub::verification::verified"] === true || info.metadata["flathub::verification::verified"] === "true"))
    readonly property var rating: { const c = info && info.content_rating_details; return c ? c.en_US || c[Object.keys(c)[0]] : null }
    readonly property var latest: info && info.releases && info.releases[0]
    readonly property bool have: !!win.installed[id_]; readonly property string job: win.jobs[id_] || ""
    readonly property var facts: [[count(stats && stats.installs_last_month), "Installs this month", "download"], [size(sum && sum.download_size), "Download", "cloud_download"], [rating ? (rating.minimumAge ? rating.minimumAge + "+" : "Everyone") : "", "Age", "person"], [info ? (info.is_free_license ? "Open source" : "Proprietary") : "", "Licence", info && info.is_free_license ? "lock_open" : "lock"], [latest ? latest.version : "", "Version", "update"]].filter(f => f[0])
    readonly property var access: { const m = sum && sum.metadata && sum.metadata.permissions; if (!m) return []; const h = (k, v) => (m[k] || []).some(x => String(x).split(":")[0] === v), fs = m.filesystems || [], o = []
        if (h("shared", "network")) o.push(["public", "Internet", "Can connect to the internet"])
        if (fs.some(f => /^(host|home)(:|$)/.test(f))) o.push(["folder_open", "All your files", fs.every(f => !/^(host|home)(:|$)/.test(f) || f.endsWith(":ro")) ? "Can read your whole Home folder" : "Can read and change your whole Home folder"])
        else if (fs.some(f => /^xdg-(?!run|config|data|cache)/.test(f))) o.push(["folder", "Some of your folders", fs.filter(f => /^xdg-(?!run|config|data|cache)/.test(f)).map(f => f.replace(/^xdg-/, "").replace(/[:/].*/, "")).filter((x, i, a) => a.indexOf(x) === i).map(x => x.charAt(0).toUpperCase() + x.slice(1)).join(", ")])
        if (h("sockets", "pulseaudio")) o.push(["mic", "Sound and microphone", "Can play sound and record it"])
        if (h("devices", "all")) o.push(["videocam", "Camera, controllers and other devices", "Can use everything plugged into your PC"]); else if (h("devices", "input")) o.push(["sports_esports", "Game controllers", ""])
        if (h("sockets", "x11") && !h("sockets", "wayland") && !h("sockets", "fallback-x11")) o.push(["visibility", "Older window system", "Can see what you type in other older apps"])
        return o.length ? o : [["verified_user", "Nothing of yours", "Runs in its own space"]] }
    IconBtn { z: 3; x: 16; y: 8; size: 42; icon: "arrow_back"; tip: "Back"; onClicked: p.back() }
    Flickable { id: flick; anchors.fill: parent; contentHeight: body.height + 60; clip: true; ScrollBar.vertical: ScrollBar {}
        Column { id: body; x: Math.max(24, (flick.width - width) / 2); y: 58; width: Math.min(840, flick.width - 48); spacing: 22; transform: Translate { id: slide }
            Item { width: parent.width; height: Math.max(116, hd.height)
                Rectangle { width: 116; height: 116; radius: 28 * Theme.round; color: Theme.highest; visible: ic.status !== Image.Ready; Sym { anchors.centerIn: parent; name: "apps"; size: 52 } }
                Image { id: ic; width: 116; height: 116; visible: false; source: p.info && p.info.icons ? (p.info.icons.find(i => i.scale === 2) || p.info.icons[0] || {}).url || p.app.icon : p.app.icon || ""; sourceSize: Qt.size(256, 256); asynchronous: true }
                Rounded { width: 116; height: 116; r: 28 * Theme.round; src: ic; visible: ic.status === Image.Ready }
                Column { id: hd; x: 140; width: parent.width - 140 - act.width - 16; spacing: 3; anchors.verticalCenter: parent.verticalCenter
                    Txt { width: parent.width; text: p.app.name || ""; font.pixelSize: 32; font.weight: Font.Bold; wrapMode: Text.Wrap; maximumLineCount: 2 }
                    Row { spacing: 6; Txt { height: 22; text: (p.info && p.info.developer_name) || p.app.by || ""; color: Theme.primary; font.weight: Font.DemiBold } Sym { visible: p.verified; name: "verified"; fill: true; size: 18; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter } Txt { visible: p.verified; height: 22; text: "Checked developer"; color: Theme.dim; font.pixelSize: 12 } }
                    Txt { width: parent.width; text: (p.info && p.info.summary) || p.app.sub || ""; color: Theme.dim; font.pixelSize: 15; wrapMode: Text.Wrap; maximumLineCount: 3 } }
                Column { id: act; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Btn { width: 132; height: 48; busy: !!p.job; enabled: !p.job; text: p.job || (p.have ? "Open" : "Get"); onClicked: p.have ? Sys.detach(["flatpak", "run", p.id_]) : p.win.install(p.app) }
                    Btn { width: 132; height: 40; visible: p.have && !p.job; kind: "tonal"; text: "Remove"; onClicked: p.win.remove(p.app) } } }
            Txt { visible: !!p.win.fail; width: parent.width; wrapMode: Text.Wrap; color: Theme.error; text: p.win.fail }
            Flow { width: parent.width; spacing: 8; visible: p.facts.length > 0; Repeater { model: p.facts
                Rectangle { required property var modelData; width: Math.max(120, (body.width - 8 * (p.facts.length - 1)) / p.facts.length); height: 84; radius: 24 * Theme.round; color: Theme.container
                    Column { anchors.centerIn: parent; width: parent.width - 16; spacing: 3; Sym { anchors.horizontalCenter: parent.horizontalCenter; name: modelData[2]; size: 18; color: Theme.primary } Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[0]; font.pixelSize: 16; font.weight: Font.Bold } Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData[1]; font.pixelSize: 12; color: Theme.dim } } } } }
            ListView { id: shots; visible: count > 0; width: parent.width; height: Math.min(340, width * 0.5); orientation: ListView.Horizontal; spacing: 12; clip: true; model: (p.info && p.info.screenshots) || []; snapMode: ListView.SnapToItem
                delegate: Item { id: sd; required property var modelData; required property int index; height: shots.height; width: si.status === Image.Ready ? Math.min(shots.width, height * si.implicitWidth / Math.max(1, si.implicitHeight)) : height * 1.6
                    Rectangle { anchors.fill: parent; radius: 24 * Theme.round; color: Theme.container; Sym { anchors.centerIn: parent; name: "image"; size: 40; color: Theme.dim } }
                    Image { id: si; anchors.fill: parent; visible: false; asynchronous: true; source: p.pic(sd.modelData, 700); fillMode: Image.PreserveAspectCrop }
                    Rounded { anchors.fill: parent; r: 24 * Theme.round; src: si; visible: si.status === Image.Ready; scale: sm.pressed ? 0.98 : 1; Behavior on scale { Anim { kind: "fast" } } }
                    MouseArea { id: sm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: p.shot = sd.index } }
                WheelHandler { acceptedModifiers: Qt.ShiftModifier; onWheel: e => shots.flick(e.angleDelta.y * 12, 0) } }
            Txt { visible: !p.info; text: p.err || "Loading…"; color: Theme.dim }
            Column { visible: !!p.info; width: parent.width; spacing: 8
                Txt { text: "About"; font.pixelSize: 20; font.weight: Font.Bold }
                Item { width: parent.width; clip: true; height: p.more ? about.height : Math.min(about.height, 170); Behavior on height { Anim { kind: "smooth" } }
                    Text { id: about; width: parent.width; wrapMode: Text.Wrap; textFormat: Text.RichText; color: Theme.text; font.family: Theme.font; font.pixelSize: 15; lineHeight: 1.25; text: p.info ? p.clean(p.info.description) : "" }
                    Rectangle { visible: !p.more && about.height > 170; width: parent.width; height: 60; anchors.bottom: parent.bottom; gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.surface, 0) } GradientStop { position: 1; color: Theme.surface } } } }
                Btn { visible: about.height > 170; height: 38; kind: "text"; text: p.more ? "Show less" : "Show more"; onClicked: p.more = !p.more } }
            Column { visible: !!p.latest; width: parent.width; spacing: 8
                Txt { text: "What’s new"; font.pixelSize: 20; font.weight: Font.Bold }
                Repeater { model: ((p.info && p.info.releases) || []).slice(0, 3)
                    Rectangle { required property var modelData; width: body.width; height: rc.height + 32; radius: 24 * Theme.round; color: Theme.container
                        Column { id: rc; x: 20; y: 16; width: parent.width - 40; spacing: 4
                            Row { spacing: 10; Txt { text: "Version " + modelData.version; font.weight: Font.Bold } Txt { text: p.day(modelData.timestamp); color: Theme.dim } }
                            Text { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.RichText; color: Theme.dim; font.family: Theme.font; font.pixelSize: 14; text: p.clean(modelData.description) || "The developer didn’t say what changed." } } } } }
            Group { visible: p.access.length > 0; title: "What it can use"; Repeater { model: p.access; ListRow { required property var modelData; icon: modelData[0]; tint: "#5d6b78"; title: modelData[1]; sub: modelData[2] } } }
            Group { visible: !!p.info; title: "Details"
                ListRow { height: 52; title: "Developer"; value: (p.info && p.info.developer_name) || "Unknown" }
                ListRow { height: 52; visible: !!value; title: "Updated"; value: p.day(p.latest && p.latest.timestamp) }
                ListRow { height: 52; visible: !!value; title: "Space on your drive"; value: p.size(p.sum && p.sum.installed_size) }
                ListRow { height: 52; visible: !!value; title: "Installs in total"; value: p.count(p.stats && p.stats.installs_total) }
                ListRow { height: 52; visible: !!value; title: "Category"; value: p.info && p.info.categories ? p.info.categories.map(c => c.replace(/([a-z])([A-Z])/g, "$1 $2")).join(", ") : "" }
                ListRow { height: 52; visible: !!value; title: "Licence"; value: p.info ? String(p.info.project_license || "").replace(/^LicenseRef-proprietary.*/, "Proprietary") : "" }
                ListRow { height: 52; title: "App ID"; value: p.id_ } }
            Flow { visible: !!p.info; width: parent.width; spacing: 8; Repeater { model: { const u = (p.info && p.info.urls) || {}; return [["homepage", "Website", "public"], ["help", "Help", "help"], ["bugtracker", "Report a problem", "bug_report"], ["donation", "Donate", "favorite"], ["vcs_browser", "Source code", "code"]].filter(x => /^https?:\/\//.test(u[x[0]] || "")).map(x => [u[x[0]], x[1], x[2]]) }
                Btn { required property var modelData; height: 42; kind: "tonal"; icon: modelData[2]; text: modelData[1]; onClicked: Sys.detach(["xdg-open", modelData[0]]) } } } } }
    // one screenshot, large
    Rectangle { anchors.fill: parent; z: 9; color: "#e6000000"; visible: opacity > 0; opacity: p.shot >= 0 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 180 } }
        focus: p.shot >= 0; Keys.onEscapePressed: p.shot = -1; Keys.onLeftPressed: step(-1); Keys.onRightPressed: step(1)
        function step(d) { const n = shots.count; if (n) p.shot = (p.shot + d + n) % n }
        MouseArea { anchors.fill: parent; onClicked: p.shot = -1; onWheel: e => e.accepted = true }
        Image { anchors.fill: parent; anchors.margins: 34; fillMode: Image.PreserveAspectFit; asynchronous: true; source: p.shot >= 0 && shots.model[p.shot] ? p.pic(shots.model[p.shot], 1600) : "" }
        IconBtn { visible: shots.count > 1; x: 12; anchors.verticalCenter: parent.verticalCenter; size: 46; icon: "chevron_left"; tip: "Previous"; onClicked: parent.step(-1) }
        IconBtn { visible: shots.count > 1; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; size: 46; icon: "chevron_right"; tip: "Next"; onClicked: parent.step(1) } } }
