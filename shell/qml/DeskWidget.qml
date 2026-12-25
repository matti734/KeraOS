import QtQuick
// One widget on the desktop: drag to move, right-click or hold to remove.
Item { id: d
    property var spec; property Item desk; signal moved(real fx, real fy); signal menu(real mx, real my)
    readonly property string type: spec.type
    readonly property size dim: type === "weather" ? Qt.size(330, 190) : type === "music" ? Qt.size(340, 128) : type === "system" ? Qt.size(260, 150) : type === "calendar" ? Qt.size(260, 250) : type === "trash" ? Qt.size(96, 108) : Qt.size(Math.max(200, clockFace.width + 56), clockFace.height + 44)
    width: dim.width; height: dim.height
    x: Math.max(0, Math.min(desk.width - width, spec.x * desk.width)); y: Math.max(0, Math.min(desk.height - height - Theme.barH, spec.y * desk.height))
    scale: ma.drag.active ? 1.05 : ma.pressed ? 0.98 : 1; z: ma.drag.active ? 5 : 0
    Behavior on scale { Anim { kind: "fast" } }
    property real k: 0; opacity: k; transform: Translate { y: (1 - d.k) * 40 }
    Component.onCompleted: ent.start()
    SequentialAnimation { id: ent; PauseAnimation { duration: 120 + Math.round(d.spec.x * 500) } Anim { target: d; property: "k"; from: 0; to: 1; kind: "slow" } }
    property date now: new Date()
    Timer { interval: 1000; repeat: true; running: d.type === "clock" || d.type === "calendar"; onTriggered: d.now = new Date() }
    Frost { anchors.fill: parent; visible: d.type !== "trash" && !(d.type === "clock" && (Sys.prefs.clock || {}).card === false); backdrop: d.desk; originX: d.x; originY: d.y }
    MouseArea { id: ma; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; drag.target: d; drag.threshold: 8; hoverEnabled: true
        onClicked: e => { if (e.button === Qt.RightButton) { const p = mapToItem(d.desk, e.x, e.y); d.menu(p.x, p.y) } else if (d.type === "trash") Sys.detach(["kera-app", "files", "trash:"]); else if (d.type === "calendar") d.desk.shellRef.toggle("calOpen") }
        onPressAndHold: e => { if (e.source !== Qt.MouseEventNotSynthesized && !drag.active) { const p = mapToItem(d.desk, e.x, e.y); d.menu(p.x, p.y) } }
        onReleased: if (drag.active) d.moved(d.x / d.desk.width, d.y / d.desk.height) }
    // clock
    ClockFace { id: clockFace; k: 1; visible: d.type === "clock"; x: (d.width - width) / 2; y: 20; now: d.now; backdrop: d.desk; originX: d.x + x; originY: d.y + y; size: 104; maxWidth: 420; ink: cfg.color && cfg.color !== "auto" ? cfg.color : (cfg.card === false ? Theme.wallInk : Theme.text) }
    // weather
    Loader { anchors.fill: parent; active: d.type === "weather"; sourceComponent: Item {
        Weather { id: wx }
        readonly property var cur: wx.data ? wx.data.current : null
        Txt { x: 22; y: 16; width: 180; text: wx.place.name; font.pixelSize: 15; font.weight: Font.Bold }
        Txt { x: 22; y: 38; text: parent.cur ? Math.round(parent.cur.temperature_2m) + "°" : "–"; font.pixelSize: 52; font.weight: Font.Bold }
        Txt { x: 22; y: 100; width: 190; text: parent.cur ? wx.words(parent.cur.weather_code) : (wx.error || "Loading…"); color: Theme.dim }
        Sym { anchors.right: parent.right; anchors.rightMargin: 26; y: 30; size: 66; fill: true; color: Theme.vivid; name: parent.cur ? wx.icon(parent.cur.weather_code, parent.cur.is_day) : "cloud_off" }
        Row { x: 22; y: 132; spacing: 30; Repeater { model: wx.data ? [1, 2, 3] : []
            Row { required property int modelData; spacing: 7
                Sym { size: 24; fill: true; name: wx.icon(wx.data.daily.weather_code[modelData], 1); color: Theme.vivid }
                Column { Txt { text: new Date(wx.data.daily.time[modelData]).toLocaleDateString(Qt.locale(), "ddd"); font.pixelSize: 12; color: Theme.dim } Txt { text: Math.round(wx.data.daily.temperature_2m_max[modelData]) + "° " + Math.round(wx.data.daily.temperature_2m_min[modelData]) + "°"; font.pixelSize: 12; font.weight: Font.DemiBold } } } } } } }
    // music
    Loader { anchors.fill: parent; active: d.type === "music"; sourceComponent: Item {
        Component.onCompleted: Media.active = true
        readonly property var m: Media.now
        Rectangle { x: 16; y: 16; width: 96; height: 96; radius: 22 * Theme.round; color: Theme.primaryC; Sym { anchors.centerIn: parent; name: "music_note"; size: 46; fill: true; color: Theme.inkPrimaryC }
            Rounded { anchors.fill: parent; r: parent.radius; src: art; visible: art.status === Image.Ready } Image { id: art; anchors.fill: parent; visible: false; source: m.art || ""; fillMode: Image.PreserveAspectCrop; sourceSize.width: 200; asynchronous: true } }
        Txt { x: 128; y: 20; width: parent.width - 144; text: m.title || "Nothing playing"; font.pixelSize: 15; font.weight: Font.Bold }
        Txt { x: 128; y: 42; width: parent.width - 144; text: m.artist || (m.title ? "" : "Play something in Firefox or an app"); font.pixelSize: 12; color: Theme.dim }
        Row { x: 128; y: 70; spacing: 8; IconBtn { icon: "skip_previous"; tip: "Previous"; onClicked: Media.call("Previous") } IconBtn { icon: m.playing ? "pause" : "play_arrow"; tip: "Play or pause"; onClicked: Media.call("PlayPause") } IconBtn { icon: "skip_next"; tip: "Next"; onClicked: Media.call("Next") } } } }
    // system monitor
    Loader { anchors.fill: parent; active: d.type === "system"; sourceComponent: Item { id: sy
        property var last: [0, 0]; property real cpu: 0; property real mem: 0; property real disk: 0
        function read() { const a = Sys.read("/proc/stat").split("\n")[0].trim().split(/\s+/).slice(1).map(Number); const tot = a.reduce((x, y) => x + y, 0), idle = a[3] + a[4]; if (last[0]) cpu = 1 - (idle - last[1]) / Math.max(1, tot - last[0]); last = [tot, idle]
            const m = Sys.read("/proc/meminfo"); mem = 1 - Number(m.match(/MemAvailable:\s+(\d+)/)[1]) / Number(m.match(/MemTotal:\s+(\d+)/)[1]) }
        Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: sy.read() }
        Component.onCompleted: Sys.run(["df", "--output=pcent", Sys.home], o => disk = parseInt(o.split("\n")[1]) / 100)
        Column { x: 20; y: 16; width: parent.width - 40; spacing: 12
            Repeater { model: [["Processor", sy.cpu], ["Memory", sy.mem], ["Storage", sy.disk]]
                Column { required property var modelData; width: parent.width; spacing: 5
                    Item { width: parent.width; height: 16; Txt { text: modelData[0]; font.pixelSize: 13; font.weight: Font.DemiBold } Txt { anchors.right: parent.right; text: Math.round(modelData[1] * 100) + "%"; font.pixelSize: 13; color: Theme.dim } }
                    Rectangle { width: parent.width; height: 8; radius: 4; color: Theme.highest; Rectangle { height: 8; radius: 4; width: Math.max(8, parent.width * modelData[1]); color: Theme.vivid; Behavior on width { Anim { kind: "slow" } } } } } } } } }
    // calendar
    Loader { anchors.fill: parent; active: d.type === "calendar"; sourceComponent: Item { id: cal
        readonly property int y0: d.now.getFullYear(); readonly property int m0: d.now.getMonth(); readonly property int today: d.now.getDate()
        readonly property int lead: (new Date(y0, m0, 1).getDay() + 6) % 7; readonly property int days: new Date(y0, m0 + 1, 0).getDate()
        Txt { x: 20; y: 12; text: d.now.toLocaleDateString(Qt.locale(), "MMMM yyyy"); font.pixelSize: 15; font.weight: Font.Bold }
        Grid { x: 18; y: 44; columns: 7; Repeater { model: 42; Item { required property int index; readonly property int n: index - cal.lead + 1; width: 32; height: 32
            Rectangle { anchors.centerIn: parent; width: 28; height: 28; radius: 14; visible: parent.n === cal.today; color: Theme.primary }
            Txt { anchors.centerIn: parent; visible: parent.n > 0 && parent.n <= cal.days; text: parent.n; font.pixelSize: 13; color: parent.n === cal.today ? Theme.inkPrimary : Theme.text } } } } } }
    // trash can
    Loader { anchors.fill: parent; active: d.type === "trash"; sourceComponent: Item { id: tr
        property bool full: false
        function check() { full = Sys.list(Sys.home + "/.local/share/Trash/files").length > 0 }
        Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: tr.check() }
        Rectangle { anchors.fill: parent; radius: 22 * Theme.round; color: ma.containsMouse ? Theme.wallHover : "transparent" }
        Image { anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 64; height: 64; sourceSize: Qt.size(128, 128); source: Theme.iconUrl(tr.full ? "kera-trash-full" : "kera-trash") }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 78; text: "Trash"; color: Theme.wallInk; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold; style: Text.Raised; styleColor: Theme.wall.tone === "dark" ? "#90000000" : "#90ffffff" } } } }
