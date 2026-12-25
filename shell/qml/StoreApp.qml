import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
AppWindow { id: w; width: Math.min(940, Screen.width - 32); height: Math.min(660, Screen.height - 124); minimumWidth: 620; minimumHeight: 460; title: "Store"
    property var apps: []; property var installed: ({}); property var jobs: ({}); property string status: "Loading…"; property string query: ""; property string tab: "popular"; property int seq: 0; property string fail: ""; property var open: null
    function parse(hits) { return (hits || []).filter(h => h.app_id).map(h => ({ id: h.app_id, name: h.name, sub: h.summary || "", icon: h.icon || "", by: h.developer_name || "" })) }
    function fetch() {
        const my = ++seq; status = "Loading…"; apps = []
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => { if (x.readyState !== 4 || my !== w.seq) return
            if (x.status !== 200) { w.status = "Can’t reach Flathub. Check your internet connection."; return }
            w.apps = w.parse(JSON.parse(x.responseText).hits); w.status = w.apps.length ? "" : "Nothing found" }
        if (query) { x.open("POST", "https://flathub.org/api/v2/search"); x.setRequestHeader("Content-Type", "application/json"); x.send(JSON.stringify({ query: query, filters: [] })) }
        else { x.open("GET", "https://flathub.org/api/v2/collection/" + tab + "?page=1&per_page=40"); x.send() } }
    function refresh(done) { Sys.run(["flatpak", "list", "--user", "--app", "--columns=application"], o => { const m = {}; for (const l of o.split("\n")) if (l) m[l.trim()] = true; installed = m; if (done) done() }) }
    function job(id, v) { const j = Object.assign({}, jobs); if (v === null) delete j[id]; else j[id] = v; jobs = j }
    function install(a) {
        job(a.id, "Installing"); fail = ""
        Sys.run(["/usr/lib/keraos/store-install", a.id], (o, c, e) => { if (c) { job(a.id, null); fail = "Couldn’t install " + a.name + ". " + (e.trim().split("\n").pop() || "").slice(0, 160) } refresh(() => { job(a.id, null); apps = apps.slice() }) }) }
    function remove(a) { job(a.id, "Removing"); fail = ""; Sys.run(["flatpak", "uninstall", "--user", "-y", "--noninteractive", a.id], () => refresh(() => { job(a.id, null); Sys.run(["kbuildsycoca6"]) })) }
    Component.onCompleted: { refresh(); fetch(); if (/^[\w.-]+$/.test(Arg || "")) open = { id: Arg, name: Arg.split(".").pop(), sub: "", icon: "", by: "" } }
    Item { id: home; anchors.fill: parent; opacity: w.open ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 160 } }
    Field { id: f; x: 20; y: 6; width: parent.width - 40; icon: "search"; placeholderText: "Search thousands of apps on Flathub"; onTextChanged: deb.restart(); onAccepted: { deb.stop(); w.query = text.trim(); w.fetch() } }
    Timer { id: deb; interval: 500; onTriggered: if (f.text.trim() !== w.query) { w.query = f.text.trim(); w.fetch() } }
    Chips { x: 20; y: 64; width: parent.width - 40; visible: !w.query; value: w.tab; model: [["popular", "Popular"], ["trending", "Trending"], ["recently-updated", "Updated"], ["recently-added", "New"]]; onPicked: v => { w.tab = v; w.fetch() } }
    Txt { x: 24; y: w.query ? 62 : 112; width: parent.width - 48; height: 22; text: w.fail || w.status; color: w.fail ? Theme.error : Theme.dim }
    GridView { id: gv; x: 14; y: w.query ? 90 : 138; width: parent.width - 28; height: parent.height - y - 8; clip: true; model: w.apps; cellWidth: width / Math.max(2, Math.floor(width / 290)); cellHeight: 108; ScrollBar.vertical: ScrollBar {}
        delegate: Item { id: d; required property var modelData; required property int index; width: gv.cellWidth; height: 108
            Rectangle { anchors.fill: parent; anchors.margins: 6; radius: 24 * Theme.round; color: da.containsMouse ? Theme.high : Theme.container; scale: da.pressed ? 0.97 : 1; Behavior on scale { Anim { kind: "fast" } } Behavior on color { ColorAnimation { duration: 140 } }
                MouseArea { id: da; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.open = d.modelData }
                Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 15 * Theme.round; color: Theme.highest; visible: ic.status !== Image.Ready; Sym { anchors.centerIn: parent; name: "apps"; size: 28 } }
                Image { id: ic; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; visible: false; source: d.modelData.icon; sourceSize: Qt.size(128, 128); asynchronous: true }
                Rounded { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; r: 15 * Theme.round; src: ic; visible: ic.status === Image.Ready }
                Column { x: 82; y: 12; width: parent.width - 94; spacing: 1
                    Txt { width: parent.width; text: d.modelData.name; font.weight: Font.Bold }
                    Txt { width: parent.width; text: d.modelData.sub; color: Theme.dim; font.pixelSize: 12 } }
                Btn { anchors.right: parent.right; anchors.rightMargin: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; height: 34
                    readonly property bool have: !!w.installed[d.modelData.id]; readonly property string j: w.jobs[d.modelData.id] || ""
                    text: j || (have ? "Remove" : "Get"); kind: have ? "tonal" : "filled"; busy: !!j; enabled: !j; onClicked: have ? w.remove(d.modelData) : w.install(d.modelData) }
                IconBtn { visible: !!w.installed[d.modelData.id] && !w.jobs[d.modelData.id]; x: 82; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; size: 34; icon: "play_arrow"; tip: "Open"; onClicked: Sys.detach(["flatpak", "run", d.modelData.id]) } } } }
    }
    Loader { anchors.fill: parent; active: !!w.open; sourceComponent: StorePage { win: w; app: w.open || ({}); onBack: w.open = null } }
    Shortcut { sequences: ["Escape", "Alt+Left"]; enabled: !!w.open; onActivated: w.open = null }
    Txt { visible: !Sys.installed && Object.keys(w.jobs).length > 0; x: 24; anchors.bottom: parent.bottom; height: 24; text: "Running live: installed apps use memory and are gone after shutdown."; font.pixelSize: 12; color: Theme.dim } }
