import QtQuick
import QtQuick.Window
import QtMultimedia
// Photos and videos: opens one, and steps through the rest of its folder.
AppWindow { id: w; width: Math.min(1100, Screen.width - 32); height: Math.min(720, Screen.height - 124); minimumWidth: 480; minimumHeight: 360; title: file ? file.split("/").pop() : "Photos"
    property string file: ""; property var all: []; property bool grid: !file; property real rot: 0; property bool chrome: true; property string msg: ""
    readonly property var isVid: f => /\.(mp4|webm|mkv|mov|avi|m4v|ogv)$/i.test(f); readonly property bool video: isVid(file)
    readonly property var kinds: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.bmp", "*.svg", "*.avif", "*.heic", "*.tif", "*.tiff", "*.mp4", "*.webm", "*.mkv", "*.mov", "*.avi", "*.m4v", "*.ogv"]
    readonly property int at: all.indexOf(file)
    function url(f) { return "file://" + f.split("/").map(encodeURIComponent).join("/") }
    function scan(d) { const l = Sys.list(d, kinds).map(x => x.startsWith("/") ? x : d + "/" + x); return l }
    function library() { let l = []; for (const d of ["Pictures", "Pictures/Screenshots", "Videos", "Downloads"]) l = l.concat(scan(HomePath + "/" + d)); return l }
    function open(f) { file = f; grid = false; rot = 0; pic.fit(); keys.forceActiveFocus() }
    function step(n) { if (all.length) open(all[(at + n + all.length) % all.length]) }
    function toGrid() { mp.stop(); all = library(); grid = true }
    Component.onCompleted: { if (Arg) { all = scan(Arg.replace(/\/[^/]*$/, "")); open(Arg) } else all = library() }
    // library
    GridView { id: gv; visible: w.grid; anchors.fill: parent; anchors.margins: 14; clip: true; cellWidth: Math.floor(width / Math.max(2, Math.floor(width / 190))); cellHeight: cellWidth * 0.75; model: w.grid ? w.all : []
        delegate: Item { required property string modelData; width: gv.cellWidth; height: gv.cellHeight; readonly property bool vid: w.isVid(modelData)
            Rectangle { anchors.fill: parent; anchors.margins: 5; radius: 20; color: ga.containsMouse ? Theme.highest : Theme.container
                Image { id: th; anchors.fill: parent; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(400, 300); source: parent.parent.vid ? "" : w.url(modelData) } Rounded { anchors.fill: parent; src: th; r: 20; visible: th.status === Image.Ready }
                Column { visible: parent.parent.vid; anchors.centerIn: parent; width: parent.width - 20; spacing: 6; Sym { anchors.horizontalCenter: parent.horizontalCenter; name: "movie"; size: 36; color: Theme.primary } Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.split("/").pop(); font.pixelSize: 12 } } }
            MouseArea { id: ga; anchors.fill: parent; hoverEnabled: true; onClicked: w.open(modelData) } } }
    Column { visible: w.grid && !w.all.length; anchors.centerIn: parent; spacing: 10; Sym { anchors.horizontalCenter: parent.horizontalCenter; name: "image"; size: 56; color: Theme.dim } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "No photos or videos yet"; font.pixelSize: 18; font.weight: Font.Bold } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Pictures, Videos and Downloads show up here."; color: Theme.dim } }
    // viewer
    Item { id: keys; visible: !w.grid; anchors.fill: parent; focus: true; clip: true
        Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Left) w.video ? mp.position = Math.max(0, mp.position - 5000) : w.step(-1); else if (e.key === Qt.Key_Right) w.video ? mp.position = Math.min(mp.duration, mp.position + 5000) : w.step(1); else if (e.key === Qt.Key_PageUp) w.step(-1); else if (e.key === Qt.Key_PageDown) w.step(1); else if (e.key === Qt.Key_Space && w.video) mp.playing ? mp.pause() : mp.play(); else if (e.key === Qt.Key_F || e.key === Qt.Key_F11) w.visibility = w.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen; else if (e.key === Qt.Key_Escape) w.visibility === Window.FullScreen ? w.visibility = Window.Windowed : w.toGrid(); else if (e.key === Qt.Key_Plus) pic.zoom(1.25); else if (e.key === Qt.Key_Minus) pic.zoom(0.8); else if (e.key === Qt.Key_Delete) w.del(); else e.accepted = false }
        Rectangle { anchors.fill: parent; visible: w.visibility === Window.FullScreen; color: "black" }
        Flickable { id: fl; visible: !w.video; anchors.fill: parent; contentWidth: Math.max(width, pic.width * pic.z0); contentHeight: Math.max(height, pic.height * pic.z0); boundsBehavior: Flickable.StopAtBounds
            Item { width: fl.contentWidth; height: fl.contentHeight
                AnimatedImage { id: pic; property real z0: 1; function fit() { z0 = 1; fl.contentX = fl.contentY = 0 } function zoom(k) { z0 = Math.max(1, Math.min(12, z0 * k)) }
                    readonly property bool turned: w.rot % 180 !== 0; anchors.centerIn: parent; width: fl.width; height: fl.height; scale: z0 * (turned ? Math.min(1, fl.height / fl.width) : 1); rotation: w.rot; fillMode: sourceSize.width > 0 && sourceSize.width < fl.width && sourceSize.height < fl.height ? Image.Pad : Image.PreserveAspectFit; asynchronous: true; cache: false; autoTransform: true; source: w.file && !w.video && !w.grid ? w.url(w.file) : ""; Behavior on rotation { Anim { kind: "fast" } } Behavior on scale { NumberAnimation { duration: 120 } } } }
            MouseArea { anchors.fill: parent; onDoubleClicked: pic.z0 > 1 ? pic.fit() : pic.zoom(2.5); onWheel: e => pic.zoom(e.angleDelta.y > 0 ? 1.15 : 1 / 1.15); onClicked: w.chrome = !w.chrome } }
        MediaPlayer { id: mp; source: w.file && w.video && !w.grid ? w.url(w.file) : ""; videoOutput: vo; audioOutput: AudioOutput { volume: vv.value } onSourceChanged: if (source != "") play(); onErrorOccurred: w.msg = "This video can’t be played." }
        VideoOutput { id: vo; visible: w.video; anchors.fill: parent; MouseArea { anchors.fill: parent; onClicked: mp.playing ? mp.pause() : mp.play(); onDoubleClicked: w.visibility = w.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen } }
        Txt { visible: pic.status === Image.Error || (w.video && w.msg); anchors.centerIn: parent; text: w.video ? w.msg : "This picture can’t be shown."; color: Theme.dim }
        HoverHandler { id: hv; onPointChanged: { w.chrome = true; hide.restart() } } Timer { id: hide; interval: 2600; running: w.video && mp.playing; onTriggered: if (w.video && mp.playing) w.chrome = false }
        component Bar: Rectangle { radius: height / 2; color: Theme.dark ? "#e6251d18" : "#f2fbece2"; opacity: w.chrome ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
        Bar { x: 14; y: 12; width: 48; height: 48; IconBtn { anchors.centerIn: parent; icon: "grid_view"; tip: "All photos"; onClicked: w.toGrid() } }
        Bar { anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter; width: 48; height: 48; visible: opacity > 0 && w.all.length > 1; IconBtn { anchors.centerIn: parent; icon: "chevron_left"; tip: "Previous"; onClicked: w.step(-1) } }
        Bar { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; width: 48; height: 48; visible: opacity > 0 && w.all.length > 1; IconBtn { anchors.centerIn: parent; icon: "chevron_right"; tip: "Next"; onClicked: w.step(1) } }
        Bar { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 72; width: w.video ? Math.min(parent.width - 28, 640) : pr.width + 16; height: 56
            Row { id: pr; visible: !w.video; anchors.centerIn: parent; spacing: 2; IconBtn { icon: "zoom_out"; tip: "Zoom out"; onClicked: pic.zoom(0.8) } IconBtn { icon: "zoom_in"; tip: "Zoom in"; onClicked: pic.zoom(1.25) } IconBtn { icon: "rotate_right"; tip: "Rotate"; onClicked: w.rot += 90 } IconBtn { icon: "wallpaper"; tip: "Set as wallpaper"; onClicked: { Sys.setPref("live", null); Sys.setPref("wallpaper", w.file) } } IconBtn { icon: "print"; tip: "Print"; onClicked: Sys.run(["lp", w.file], (o, c) => Sys.detach(["/usr/lib/keraos/notify", "Photos", "kera-photos", c ? "Couldn’t print" : "Sent to the printer", c ? "Check your printer in Settings." : ""])) } IconBtn { icon: "delete"; tip: "Move to Trash"; onClicked: w.del() } }
            Row { visible: w.video; x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; spacing: 8
                IconBtn { icon: mp.playing ? "pause" : "play_arrow"; fill: true; tip: mp.playing ? "Pause" : "Play"; onClicked: mp.playing ? mp.pause() : mp.play() }
                Txt { height: 40; width: 46; horizontalAlignment: Text.AlignRight; text: w.clock(mp.position); font.pixelSize: 13 }
                Slid { width: parent.width - 330; thick: 14; anchors.verticalCenter: parent.verticalCenter; value: mp.duration > 0 ? mp.position / mp.duration : 0; onMoved: v => mp.position = v * mp.duration }
                Txt { height: 40; width: 46; text: w.clock(mp.duration); font.pixelSize: 13 }
                Slid { id: vv; width: 90; thick: 14; anchors.verticalCenter: parent.verticalCenter; value: 1; onMoved: v => value = v }
                IconBtn { icon: "fullscreen"; tip: "Full screen"; onClicked: w.visibility = w.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen } } } }
    function clock(ms) { const s = Math.floor(ms / 1000); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    function del() { const f = file, i = at; mp.stop(); FileOps.trash([f]); all = all.filter(x => x !== f); if (all.length) open(all[Math.min(i, all.length - 1)]); else { file = ""; toGrid() } } }
