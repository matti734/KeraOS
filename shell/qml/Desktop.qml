import QtQuick
import QtQuick.Window
Window { id: w; property var shell; color: "black"; flags: Qt.FramelessWindowHint; width: screen.width; height: screen.height
    Component.onCompleted: { Surface.layer(w, "kera-desktop", 0, 15, -1, 0); visible = true }
    readonly property var widgets: Sys.prefs.widgets || [{ id: "trash", type: "trash", x: 0.015, y: 0.025 }]
    readonly property string widgetKey: widgets.map(x => x.id).join(",")
    function save(list) { Sys.setPref("widgets", list) }
    function move(id, fx, fy) { save(widgets.map(x => x.id === id ? { id: x.id, type: x.type, x: fx, y: fy } : x)) }
    function add(type, mx, my) { save(widgets.concat([{ id: type + Date.now(), type: type, x: mx / width, y: my / height }])) }
    Item { id: stage; anchors.fill: parent; property var shellRef: w.shell
        Wall { anchors.fill: parent; scale: w.shell.setup || w.shell.locked ? 1.12 : 1; Behavior on scale { Anim { kind: "smooth"; duration: 900 } } }
        Loader { anchors.fill: parent; active: !!Theme.live && !w.shell.setup
            source: "LiveWall.qml"
            onLoaded: item.playing = Qt.binding(() => !w.shell.locked && !(Theme.live && Theme.live.batteryPause && Sys.hasBattery && !Sys.plugged)) }
        Loader { anchors.fill: parent; active: Theme.wallId === "dynamic" && !Theme.live && Sys.prefs.motion !== false && !w.shell.setup && !w.shell.locked && !(Sys.hasBattery && !Sys.plugged) && !Tasks.activeTask.valid
            source: "Embers.qml" }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onPressAndHold: e => { if (e.source === Qt.MouseEventNotSynthesized) { e.accepted = false; return } menu.show(e.x, e.y, "") }
            onClicked: e => { w.shell.closeAll(); menu.visible = false; if (e.button === Qt.RightButton) menu.show(e.x, e.y, "") } }
        Item { anchors.fill: parent; opacity: w.shell.deskIn && !w.shell.locked && !w.shell.setup ? 1 : 0; visible: opacity > 0.01; Behavior on opacity { NumberAnimation { duration: 300 } }
            Repeater { model: w.widgetKey ? w.widgetKey.split(",") : []
                DeskWidget { required property string modelData; desk: stage; spec: w.widgets.find(x => x.id === modelData) || ({ type: "trash", x: 0, y: 0 })
                    onMoved: (fx, fy) => w.move(modelData, fx, fy); onMenu: (mx, my) => menu.show(mx, my, modelData) } } }
    }
    Glass { id: menu; property string target: ""; property real mx; property real my; visible: false; width: 250; height: col.height + 16; radius: 20; color: Theme.container; transformOrigin: Item.TopLeft
        x: Math.min(mx, w.width - width - 8); y: Math.max(8, Math.min(my, w.height - height - Theme.barH - 8))
        function show(px, py, t) { visible = false; target = t; mx = px; my = py; visible = true }
        onVisibleChanged: if (visible) pop.restart()
        ParallelAnimation { id: pop; Anim { target: menu; property: "scale"; from: 0.7; to: 1; kind: "fast" } NumberAnimation { target: menu; property: "opacity"; from: 0; to: 1; duration: 120 } }
        readonly property var items: {
            const t = w.widgets.find(x => x.id === target)
            if (t) return (t.type === "trash" ? [["delete_forever", "Empty Trash", () => Sys.run(["sh", "-c", "rm -rf -- \"$HOME\"/.local/share/Trash/files/* \"$HOME\"/.local/share/Trash/files/.[!.]* \"$HOME\"/.local/share/Trash/info/*"])]] : [["tune", "Customise", () => w.shell.settings(t.type === "clock" ? "clock" : "widgets")]]).concat([["close", "Remove from desktop", () => w.save(w.widgets.filter(x => x.id !== t.id))]])
            const base = [["wallpaper", "Change wallpaper", () => w.shell.settings("look")], ["widgets", "Add widgets", () => w.shell.settings("widgets")], ["dock_to_bottom", "Taskbar style", () => w.shell.settings("taskbar")], [Theme.dark ? "light_mode" : "dark_mode", Theme.dark ? "Light mode" : "Dark mode", () => Sys.dark = !Sys.dark]]
            return base.concat(Theme.isDock ? [["tune", "Quick settings", () => w.shell.toggle("quickOpen")], ["notifications", "Notifications and calendar", () => w.shell.toggle("calOpen")]] : [], [["terminal", "Terminal", () => Apps.launch("org.kde.konsole")], ["settings", "Settings", () => w.shell.settings("")]]) }
        Column { id: col; x: 8; y: 8; width: parent.width - 16
            Repeater { model: menu.items
                Rectangle { required property var modelData; width: col.width; height: 42; radius: 13; color: ma.containsMouse ? Theme.hover : "transparent"
                    Sym { x: 12; name: modelData[0]; size: 20; anchors.verticalCenter: parent.verticalCenter } Txt { x: 44; text: modelData[1]; height: parent.height }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { const f = modelData[2]; menu.visible = false; f() } } } } } } }
