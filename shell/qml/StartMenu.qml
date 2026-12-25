import QtQuick
import QtQuick.Window
import QtQuick.Effects
import QtQuick.Controls.Basic
import "pages.js" as P
GlassWindow { id: w; property var shell; readonly property bool open: shell.startOpen; property bool all: false; property bool power: false; property string q: ""
    width: Screen.width; height: Screen.height - (Theme.ember ? 0 : Theme.barH)
    function place() { Surface.layer(w, "kera-start", Theme.ember ? 3 : 2, 15, Theme.ember ? -1 : 0, 1) }
    Connections { target: Theme; function onStyleChanged() { w.place() } }
    Component.onCompleted: { place(); ready = true; if (open) openChanged() }
    property bool ready: false
    // Icons fly in when the menu opens, not on every letter typed or while scrolling.
    property bool entering: false; property int wave: 0; function enter() { entering = true; enterT.restart() }
    Timer { id: enterT; interval: 900; onTriggered: w.entering = false }
    // The menu grows out of the K, or out of Ember's pill. Its glass is there from the first frame to the last: only what is
    // on it fades. Width runs ahead of height, so it opens like something soft.
    property real gx: 1; property real gy: 1; property real show: 1; property string upd: ""
    function prep() { gx = 0; gy = 0; show = 0 }
    ParallelAnimation { id: inn; NumberAnimation { target: w; property: "gx"; to: 1; duration: Math.round(440 * Theme.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spatial } NumberAnimation { target: w; property: "gy"; to: 1; duration: Math.round(540 * Theme.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spatial }
        SequentialAnimation { PauseAnimation { duration: Math.round(70 * Theme.speed) } NumberAnimation { target: w; property: "show"; to: 1; duration: Math.round(260 * Theme.speed); easing.type: Easing.OutCubic } } }
    SequentialAnimation { id: out; ParallelAnimation { NumberAnimation { target: w; property: "show"; to: 0; duration: Math.round(130 * Theme.speed) } NumberAnimation { target: w; property: "gy"; to: 0; duration: Math.round(250 * Theme.speed); easing.type: Easing.InOutCubic } NumberAnimation { target: w; property: "gx"; to: 0; duration: Math.round(290 * Theme.speed); easing.type: Easing.InOutCubic } } ScriptAction { script: { w.shell.startShown = false; hide.restart() } } }
    Timer { id: hide; interval: Theme.ember ? 50 : 1; onTriggered: if (!w.open) w.visible = false }
    Timer { id: cover; interval: 50; onTriggered: if (w.open) w.shell.startShown = true }
    onOpenChanged: if (ready) { if (open) { all = false; power = false; search.text = ""; upd = Sys.read("/run/keraos/update").trim(); hide.stop(); out.stop(); enter(); wave++; reveal(prep, inn); cover.restart(); search.forceActiveFocus() } else { cover.stop(); inn.stop(); conceal(out) } }
    readonly property real gw: Math.min(Theme.ember ? 780 : 640, width - 24); readonly property real gh: Math.min(600, height - (Theme.ember ? 24 : 12))
    readonly property real w0: Theme.ember ? shell.pillW : 52; readonly property real h0: Theme.ember ? 60 : 44
    readonly property var pins: ["kera-files", "firefox", "kera-store", "kera-settings", "kera-tasks", "org.kde.konsole", "kera-notes", "kera-photos", "kera-calc", "kera-devices", "kera-write", "kera-install"].map(i => Apps.list.find(a => a.id === i)).filter(a => a)
    readonly property var shown: { const s = q.trim().toLowerCase(); if (s) return Apps.list.filter(a => (a.name + " " + a.keywords + " " + a.comment).toLowerCase().includes(s)).sort((a, b) => b.name.toLowerCase().startsWith(s) - a.name.toLowerCase().startsWith(s)).concat(s.length > 1 ? P.pages.filter(p => (p.t + " " + p.k).toLowerCase().includes(s)).slice(0, 6).map(p => ({ id: "settings:" + p.id, name: p.t, icon: "kera-settings" })) : []); return all ? Apps.list : pins }
    MouseArea { anchors.fill: parent; onClicked: w.shell.closeAll() }
    RectangularShadow { visible: Theme.ember; anchors.fill: card; radius: card.radius; blur: 60; color: Theme.stock ? "#59ff7a1e" : Qt.alpha(Theme.vivid, 0.35) }
    Glass { id: card; clip: true; width: w.w0 + (w.gw - w.w0) * w.gx; height: w.h0 + (w.gh - w.h0) * w.gy
        radius: Math.min(height / 2, Theme.ember ? 30 + 12 * Math.min(1, w.gx) : 18 + 18 * Math.min(1, w.gx)); border.color: Theme.ember ? Qt.alpha(Theme.vivid, 0.45) : Theme.glassEdge
        readonly property real home: Theme.isle ? 12 + w.gw / 2 : parent.width / 2; readonly property real k: Math.min(1, w.gx)
        x: (Theme.ember ? parent.width / 2 : (w.shell.startX || home) + (home - (w.shell.startX || home)) * w.gx) - width / 2; y: parent.height - height - (Theme.ember ? 12 : 6 - 56 * (1 - Math.min(1, w.gy)))
        // Laid out once at its final size, then uncovered as the card grows.
        Item { id: inside; width: w.gw; height: w.gh; x: (card.width - width) / 2; y: card.height - height + (1 - w.show) * 34; opacity: w.show; scale: 0.94 + 0.06 * w.show; transformOrigin: Item.Bottom
        MouseArea { anchors.fill: parent; onClicked: w.power = false }
        Field { id: search; x: 24; y: 24; width: parent.width - 48; height: 52; icon: "search"; bg: Theme.glassFill; placeholderText: "Search apps and settings"; onTextChanged: w.q = text; onAccepted: if (w.q && w.shown.length) w.shell.launch(w.shown[0].id)
            Keys.onEscapePressed: w.shell.closeAll() }
        Txt { x: 32; y: 94; height: 32; text: w.q ? "Results" : w.all ? "All apps" : "Pinned"; font.pixelSize: 16; font.weight: Font.Bold }
        Btn { visible: !w.q; anchors.right: parent.right; anchors.rightMargin: 24; y: 92; height: 36; kind: "tonal"; text: w.all ? "Pinned" : "All apps"; onClicked: { w.enter(); w.all = !w.all } }
        GridView { id: grid; x: 20; y: 138; width: parent.width - 40; height: parent.height - 138 - 88 - (Theme.ember ? 84 : 0); clip: true; cellWidth: width / 6; cellHeight: 108; model: w.shown; boundsBehavior: Flickable.DragAndOvershootBounds; ScrollBar.vertical: ScrollBar {}
            delegate: Item { id: d; required property var modelData; required property int index; width: grid.cellWidth; height: 108
                Rectangle { anchors.fill: parent; anchors.margins: 4; radius: 20; color: am.containsMouse || (w.q && d.index === 0) ? Theme.glassFill : "transparent"; Behavior on color { ColorAnimation { duration: 120 } } }
                AppIcon { id: ai; anchors.horizontalCenter: parent.horizontalCenter; y: 14; size: 52; icon: d.modelData.icon; scale: am.pressed ? 0.82 : 1; Behavior on scale { Anim { kind: "fast" } } }
                Txt { x: 6; y: 72; width: parent.width - 12; text: d.modelData.name; font.pixelSize: 12; font.weight: Font.Medium; horizontalAlignment: Text.AlignHCenter }
                property real k: 1; opacity: Math.min(1, k); transform: Translate { y: (1 - d.k) * 46 }
                Component.onCompleted: if (w.entering && index < 24) { k = 0; ent.start() }
                Connections { target: w; function onWaveChanged() { if (d.index < 24) { d.k = 0; ent.restart() } } }
                SequentialAnimation { id: ent; PauseAnimation { duration: 40 + d.index * 18 } Anim { target: d; property: "k"; to: 1 } }
                MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: w.shell.launch(d.modelData.id) } } }
        Txt { visible: w.q && !w.shown.length; anchors.centerIn: parent; text: "Nothing matches “" + w.q + "”"; color: Theme.dim }
        Row { visible: Theme.ember; x: 16; y: parent.height - 164; width: parent.width - 32; height: 76; spacing: 8
            Rectangle { width: (parent.width - 8) / 2; height: 76; radius: 24 * Theme.round; color: w.upd ? Theme.primary : Theme.glassFill
                Column { x: 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 140; Txt { width: parent.width; text: w.upd ? "Update ready" : "KeraOS is up to date"; font.weight: Font.Bold; font.pixelSize: 15; color: w.upd ? Theme.inkPrimary : Theme.text } Txt { width: parent.width; text: w.upd ? "You can undo it" : "Build " + Theme.build.build; font.pixelSize: 13; color: w.upd ? Theme.inkPrimary : Theme.dim } }
                Btn { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; kind: "tonal"; text: w.upd ? "Install" : "Updates"; onClicked: w.shell.settings("updates") } }
            Rectangle { width: (parent.width - 8) / 2; height: 76; radius: 24 * Theme.round; color: Theme.glassFill
                Slid { x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; track: Theme.glassFill; icon: "volume_up"; value: Sys.muted ? 0 : Sys.volume; onMoved: v => { Sys.muted = false; Sys.volume = v } } } }
        Rectangle { x: 16; width: parent.width - 32; height: 64; y: parent.height - 80; radius: 24; color: Theme.glassFill
            Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 20; color: Theme.primary; Txt { anchors.centerIn: parent; text: Sys.userName.charAt(0).toUpperCase(); color: Theme.inkPrimary; font.pixelSize: 18; font.weight: Font.Bold } }
            Txt { x: 64; height: parent.height; width: 260; text: Sys.userName; font.weight: Font.DemiBold; font.pixelSize: 15 }
            IconBtn { anchors.right: pw.left; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; icon: "settings"; tip: "Settings"; onClicked: w.shell.settings("") }
            IconBtn { id: pw; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; icon: "power_settings_new"; tip: "Power"; onClicked: w.power = !w.power } }
        Rectangle { id: pm; visible: opacity > 0.02; opacity: w.power ? 1 : 0; scale: w.power ? 1 : 0.6; transformOrigin: Item.BottomRight; Behavior on scale { Anim { kind: "fast" } } Behavior on opacity { NumberAnimation { duration: 120 } }
            width: 220; height: pc.height + 16; radius: 22; color: Theme.high; border.color: Theme.glassEdge; anchors.right: parent.right; anchors.rightMargin: 24; y: parent.height - height - 88
            Column { id: pc; x: 8; y: 8; width: parent.width - 16
                Repeater { model: [["lock", "Lock", 0], ["bedtime", "Sleep", 1], ["restart_alt", "Restart", 2], ["power_settings_new", "Shut down", 3]]
                    Rectangle { required property var modelData; width: pc.width; height: 44; radius: 14; color: pma.containsMouse ? Theme.hover : "transparent"; Sym { x: 12; name: modelData[0]; size: 20; anchors.verticalCenter: parent.verticalCenter } Txt { x: 44; height: parent.height; text: modelData[1] }
                        MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: { w.shell.closeAll(); if (modelData[2] === 0) w.shell.lock(); else if (modelData[2] === 1) { w.shell.lock(); Sys.detach(["systemctl", "suspend"]) } else Sys.detach(["systemctl", modelData[2] === 2 ? "reboot" : "poweroff"]) } } } } } } } } }
