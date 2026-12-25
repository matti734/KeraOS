import QtQuick
import QtQuick.Dialogs
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    readonly property var live: Sys.prefs.live || ({})
    property string src: Sys.prefs.liveSrc || live.src || ""
    property int quality: live.quality || 1080
    property int fps: live.fps || 30
    property real speed: live.speed || 1
    property bool busy: false
    property string msg: ""
    property var videos: []
    function scan() { videos = Sys.list(Sys.home + "/Videos", ["*.mp4", "*.mov", "*.webm", "*.mkv"]) }
    Component.onCompleted: scan()
    function apply() {
        if (!src || busy) return
        busy = true; msg = "Preparing your video. A long one can take a few minutes."
        Sys.run(["/usr/lib/keraos/live-wallpaper", src, String(quality), String(fps)], (o, c, e) => { busy = false
            if (c) { msg = "That video couldn't be used. Try another MP4 file."; return }
            const f = o.trim().split("\n"); msg = ""
            Sys.setPref("liveSrc", ""); Sys.setPref("live", { src: src, file: f[0], poster: f[1], quality: quality, fps: fps, speed: speed, batteryPause: p.live.batteryPause !== false }) })
    }
    function set(k, v) { if (!p.live.file) return; const c = Object.assign({}, p.live); c[k] = v; Sys.setPref("live", c) }
    Group { title: "Current"
        ListRow { icon: "movie"; title: p.live.file ? p.live.src.split("/").pop() : "No live wallpaper"; sub: p.live.file ? "Playing on the desktop" : "Your normal wallpaper is showing"; Btn { visible: !!p.live.file; height: 36; kind: "tonal"; text: "Turn off"; onClicked: Sys.setPref("live", null) } } }
    Group { title: "Choose a video"
        Repeater { model: p.videos; ListRow { required property string modelData; height: 56; title: modelData.split("/").pop(); onClicked: p.src = modelData; Sym { visible: p.src === modelData; name: "check_circle"; fill: true; color: Theme.primary } } }
        ListRow { icon: "folder_open"; title: "Browse for a video…"; sub: p.src && p.videos.indexOf(p.src) < 0 ? p.src : "Videos in your Videos folder are listed above"; link: true; onClicked: fd.open() } }
    FileDialog { id: fd; title: "Choose a video"; nameFilters: ["Videos (*.mp4 *.mov *.webm *.mkv)"]; onAccepted: p.src = decodeURIComponent(selectedFile.toString().replace("file://", "")) }
    Section { title: "Quality"; Chips { width: parent.width; value: p.quality; model: [[720, "720p"], [1080, "1080p"], [1440, "2K"], [2160, "4K"]]; onPicked: v => p.quality = v } }
    Section { title: "Frames per second"; Chips { width: parent.width; value: p.fps; model: [[15, "15"], [24, "24"], [30, "30"], [60, "60"]]; onPicked: v => p.fps = v } }
    Section { title: "Speed"; Chips { width: parent.width; value: p.speed; model: [[0.25, "0.25×"], [0.5, "0.5×"], [1, "1×"], [1.5, "1.5×"], [2, "2×"]]; onPicked: v => { p.speed = v; p.set("speed", v) } } }
    Group { ListRow { icon: "battery_saver"; title: "Pause on battery"; toggle: true; checked: p.live.batteryPause !== false; enabled: !!p.live.file; onToggled: v => p.set("batteryPause", v) } }
    Btn { width: parent.width; height: 52; text: p.busy ? "Preparing…" : "Use this video"; busy: p.busy; enabled: !!p.src && !p.busy; onClicked: p.apply() }
    Txt { visible: p.msg; width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; text: p.msg }
    Txt { x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "Higher quality and frame rates use more processor and battery. Change quality or FPS, then press Use this video again." } }
