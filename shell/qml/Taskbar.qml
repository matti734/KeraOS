import QtQuick
import QtQuick.Window
import QtQuick.Effects
import "netlib.js" as N
GlassWindow { id: w; property var shell; width: screen.width; height: Theme.isDock ? Math.round(Theme.barIcon * 1.7) + 40 : Theme.barH
    Component.onCompleted: { setup(); visible = true }
    function setup() { Surface.layer(w, "kera-taskbar", 2, 2 | 4 | 8, away ? 0 : Theme.barH, 0); Qt.callLater(region) }
    // In the dock styles only the dock itself takes clicks; the rest of the strip belongs to the windows behind it.
    readonly property bool away: w.shell.aside && Screen.height < 760; onAwayChanged: setup()
    function region() { if (away) { Surface.mask(w, [0, w.height - 1, 1, 1]); w.requestUpdate(); return } const y = w.height - 74; Surface.mask(w, Theme.isle ? [0, y, 84, 74, Math.round(mid.x) - 14, y, Math.round(mid.width) + 28, 74, Math.round(tail.x) - 12, y, w.width, 74] : Theme.ember ? [Math.round(pill.x) - 4, y, Math.round(pill.width) + 8, 74] : Theme.isDock ? [Math.round(mid.x) - 14, w.height - Theme.barH, Math.round(mid.width) + 28, Theme.barH] : []); w.requestUpdate() }
    readonly property real edge: Theme.floating ? 12 : 0 // gap under the floating pieces
    Connections { target: Theme; function onBarChanged() { w.setup() } function onBarIconChanged() { w.setup() } }
    readonly property bool onWall: Theme.bar === "clear" || Theme.bar === "dock-clear"
    readonly property color ink: onWall ? Theme.wallInk : Theme.text
    readonly property color hov: onWall ? Theme.wallHover : Theme.hover
    property real hoverX: -1000
    property bool settled: false; Timer { interval: 2500; running: true; onTriggered: w.settled = true } // no entrance animations while the bar itself is arriving
    function zoom(item) { if (!Theme.isDock || hoverX < 0) return 1; const c = item.mapToItem(bar, item.width / 2, 0).x; const d = Math.abs(c - hoverX); return 1 + 0.5 * Math.max(0, 1 - Math.pow(d / (Theme.barIcon * 2.4), 2)) }
    DragHandler { target: null; acceptedDevices: PointerDevice.TouchScreen; yAxis.enabled: true; xAxis.enabled: false; onActiveChanged: if (!active && activeTranslation.y < -30) w.shell.toggle("startOpen") }
    Item { id: bar; anchors.fill: parent; y: 0; opacity: Theme.ember && w.shell.startShown ? 0 : 1; visible: opacity > 0 && y0.y < w.height - 1
        transform: Translate { id: y0; y: w.shell.deskIn && !w.shell.locked && !w.away ? 0 : w.height; Behavior on y { Anim { kind: "slow"; duration: 800 } } }
        HoverHandler { onPointChanged: w.hoverX = point.position.x; onHoveredChanged: if (!hovered) w.hoverX = -1000 }
        Glass { visible: Theme.bar === "frosted"; anchors.bottom: parent.bottom; width: parent.width; height: 60; radius: 0; border.width: 0; Rectangle { width: parent.width; height: 1; color: Theme.glassEdge } }
        DockGlass { win: bar; visible: Theme.bar === "dock"; x: mid.x + (mid.width - width) / 2; width: mid.width + 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 7; height: Theme.barH - 12; radius: 26 * Theme.round; Behavior on width { Anim { kind: "fast" } } }
        // Islands: three pieces of glass. Ember: one glowing pill around everything.
        Glass { visible: Theme.isle; x: 12; width: 60; height: 60; radius: 24 * Theme.round; anchors.bottom: parent.bottom; anchors.bottomMargin: w.edge; Loader { active: Theme.isle; anchors.centerIn: parent; sourceComponent: startKey } }
        Glass { visible: Theme.isle; x: mid.x + (mid.width - width) / 2; width: mid.width + 16; height: 60; radius: 24 * Theme.round; anchors.bottom: parent.bottom; anchors.bottomMargin: w.edge; Behavior on width { Anim { kind: "fast" } } }
        Glass { visible: Theme.isle; x: tail.x - 6; width: tail.width + 12; height: 60; radius: 24 * Theme.round; anchors.bottom: parent.bottom; anchors.bottomMargin: w.edge }
        RectangularShadow { visible: Theme.ember; anchors.fill: pill; radius: pill.radius; blur: 22; spread: 1; color: Theme.stock ? "#66ff7a1e" : Qt.alpha(Theme.vivid, 0.4) }
        Glass { id: pill; visible: Theme.ember; x: mid.x - 10; width: mid.width + tail.width + 24; height: 60; radius: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: w.edge; border.color: Qt.alpha(Theme.vivid, 0.45); onWidthChanged: { w.region(); w.shell.pillW = width } onXChanged: w.region() }
        Row { id: mid; x: (parent.width - width - (Theme.ember ? tail.width + 4 : 0)) / 2; Behavior on x { enabled: w.settled; Anim { kind: "smooth" } } anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.isDock ? 6 : w.edge; height: Theme.isDock ? Theme.barH - 12 : 60; spacing: Theme.isDock ? 10 : 4; onWidthChanged: w.region(); onXChanged: w.region()
            Loader { active: !Theme.isle; visible: active; sourceComponent: startKey }
            Row { id: tasks; height: mid.height; spacing: mid.spacing
                move: Transition { Anim { property: "x" } }
                
                Repeater { model: Tasks
                    Item { id: t; required property int index; required property var model; readonly property bool named: Theme.floating && act; width: Theme.barIcon + 14 + (named ? nm.width + 10 : 0); height: mid.height; Behavior on width { Anim { kind: "fast" } }
                        readonly property bool run: model.IsWindow === true || model.IsGroupParent === true; readonly property bool act: model.IsActive === true; readonly property var mi: Tasks.index(index, 0)
                        readonly property var app: Apps.get(String(model.AppId || "").replace(/\.desktop$/, "")); readonly property string icon: { const d = model.decoration, r = Apps.rev, id = String(model.AppId || ""); return app.icon && Apps.iconKnown(app.icon) ? app.icon : Apps.iconKnown(id) ? id : (run ? Surface.windowIcon(mi) : "") || id || model.display || "?" }
                        function geo() { const p = mapToItem(null, 7, 0); if (run) Tasks.requestPublishDelegateGeometry(mi, Qt.rect(w.screen.virtualX + p.x, w.screen.virtualY + w.screen.height - (Theme.floating ? 42 + Theme.barIcon / 2 : (Theme.barH + Theme.barIcon) / 2), Theme.barIcon, Theme.barIcon), t) }
                        onRunChanged: { Qt.callLater(geo); if (run && hop.running) { hop.stop(); rest.start() } } onXChanged: Qt.callLater(geo); Component.onCompleted: { Qt.callLater(geo); if (w.settled) { born = 0; bornA.start() } }
                        property real born: 1; scale: born; opacity: Math.min(1, born * 1.6); Anim { id: bornA; target: t; property: "born"; to: 1; kind: "slow" }
                        Connections { target: mid; function onXChanged() { Qt.callLater(t.geo) } }
                        Rectangle { anchors.centerIn: parent; width: t.width - 2; height: Theme.barIcon + 12; radius: 14 * Theme.round; visible: !Theme.isDock; color: t.named ? Qt.alpha(Theme.vivid, 0.26) : tm.containsMouse || t.act ? w.hov : "transparent"; Behavior on color { ColorAnimation { duration: 140 } } }
                        Txt { id: nm; x: Theme.barIcon + 15; height: parent.height; width: Math.min(implicitWidth, 130); opacity: t.named ? 1 : 0; visible: opacity > 0; text: t.app.name || t.model.AppName || ""; color: w.ink; font.weight: Font.DemiBold; Behavior on opacity { NumberAnimation { duration: 160 } } }
                        AppIcon { id: ic; x: 7; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: t.run && !t.named ? -2 : 0; size: Theme.barIcon; icon: t.icon; property real z0: w.zoom(t); Behavior on z0 { NumberAnimation { duration: 90 } } transform: Scale { origin.x: ic.width / 2; origin.y: ic.height; xScale: ic.z0; yScale: ic.z0 } scale: tm.pressed ? 0.78 : tm.containsMouse && !Theme.isDock ? 1.1 : 1; Behavior on scale { Anim { kind: "fast" } } Behavior on anchors.verticalCenterOffset { Anim { kind: "fast" } } }
                        property real jump: 0
                        SequentialAnimation { id: hop; loops: 3; NumberAnimation { target: t; property: "jump"; to: -14; duration: 220 * Theme.speed; easing.type: Easing.OutQuad } NumberAnimation { target: t; property: "jump"; to: 0; duration: 260 * Theme.speed; easing.type: Easing.OutBounce } }
                        NumberAnimation { id: rest; target: t; property: "jump"; to: 0; duration: 180; easing.type: Easing.OutQuad }
                        transform: Translate { y: t.jump }
                        Rectangle { visible: !t.named; anchors.horizontalCenter: ic.horizontalCenter; y: parent.height - (Theme.isDock ? 4 : 9); height: 3.5; radius: 2; width: t.act ? 20 : t.run ? 6 : 0; color: t.act ? Theme.vivid : w.onWall ? Theme.wallInkDim : Theme.dim; Behavior on width { Anim { kind: "fast" } } }
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onEntered: tip.show(t); onExited: tip.hide()
                            onPressAndHold: e => { if (e.source === Qt.MouseEventNotSynthesized) e.accepted = false; else menu.show(t) }
                            onClicked: e => { tip.hide(); w.shell.closeAll(); if (e.button === Qt.RightButton) return menu.show(t); if (e.button === Qt.MiddleButton) return Tasks.requestNewInstance(t.mi)
                                if (!t.run) { hop.restart(); const id = String(t.model.AppId || "").replace(/\.desktop$/, ""); if (Apps.get(id).id) Apps.launch(id); else Tasks.requestActivate(t.mi) }
                                else if (t.model.IsGroupParent) menu.show(t)
                                else if (t.act) Tasks.requestToggleMinimized(t.mi); else Tasks.requestActivate(t.mi) } } } } }
            Item { id: tb; visible: Theme.isDock; width: visible ? Theme.barIcon + 14 : 0; height: mid.height
                Image { id: tbi; anchors.centerIn: parent; width: Theme.barIcon; height: width; sourceSize: Qt.size(width * 2, height * 2); source: Theme.iconUrl("kera-trash"); property real z0: w.zoom(tb); Behavior on z0 { NumberAnimation { duration: 90 } } transform: Scale { origin.x: tbi.width / 2; origin.y: tbi.height; xScale: tbi.z0; yScale: tbi.z0 } }
                MouseArea { anchors.fill: parent; onClicked: Sys.detach(["kera-app", "files", "trash:"]) } } }
        Row { id: tail; visible: !Theme.isDock; x: Theme.ember ? mid.x + mid.width + 4 : parent.width - width - (Theme.isle ? 18 : 10); anchors { bottom: parent.bottom; bottomMargin: w.edge } height: 60; spacing: 4; onXChanged: w.region()
            Rectangle { id: tray; function at() { if (w.screen === w.shell.primary) w.shell.quickX = tray.mapToItem(null, tray.width / 2, 0).x } Connections { target: w.shell; function onQuickOpenChanged() { if (w.shell.quickOpen) tray.at() } } width: tr.width + 24; height: 44; radius: 14; anchors.verticalCenter: parent.verticalCenter; color: qm.containsMouse || w.shell.quickOpen ? w.hov : "transparent"; Behavior on color { ColorAnimation { duration: 140 } }
                Row { id: tr; anchors.centerIn: parent; spacing: 11
                    Sym { name: N.netIcon(Sys.net); fill: true; size: 20; color: w.ink; anchors.verticalCenter: parent.verticalCenter }
                    Sym { name: N.volIcon(Sys.volume, Sys.muted); fill: true; size: 20; color: w.ink; anchors.verticalCenter: parent.verticalCenter }
                    Row { visible: Sys.hasBattery; spacing: 5; anchors.verticalCenter: parent.verticalCenter
                        BatteryIcon { ink: w.ink; anchors.verticalCenter: parent.verticalCenter } Txt { text: Sys.battery + "%"; color: w.ink; font.pixelSize: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } } }
                MouseArea { id: qm; anchors.fill: parent; hoverEnabled: true; onClicked: w.shell.toggle("quickOpen"); onWheel: e => { Sys.volume = Math.max(0, Math.min(1, Sys.volume + (e.angleDelta.y > 0 ? 0.03 : -0.03))) } } }
            Rectangle { id: cbox; Connections { target: w.shell; function onCalOpenChanged() { if (w.shell.calOpen && w.screen === w.shell.primary) w.shell.calX = cbox.mapToItem(null, cbox.width / 2, 0).x } } width: ck.width + 24; height: 44; radius: 14; anchors.verticalCenter: parent.verticalCenter; color: cm.containsMouse || w.shell.calOpen ? w.hov : "transparent"; Behavior on color { ColorAnimation { duration: 140 } }
                Column { id: ck; anchors.centerIn: parent
                    Txt { anchors.right: parent.right; text: Qt.formatTime(clock.now, "HH:mm"); color: w.ink; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Txt { anchors.right: parent.right; text: Qt.formatDate(clock.now, "dd/MM/yyyy"); color: w.ink; font.pixelSize: 12 } }
                Rectangle { visible: w.shell.notes.length > 0; width: 8; height: 8; radius: 4; color: "#ff8a3c"; x: parent.width - 11; y: 5 }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: w.shell.toggle("calOpen") } } } }
    Component { id: startKey
            Item { id: kb; Connections { target: w.shell; function onStartOpenChanged() { if (w.shell.startOpen && w.screen === w.shell.primary) w.shell.startX = kb.mapToItem(null, kb.width / 2, 0).x } } width: Theme.barIcon + 14; height: Theme.isDock ? Theme.barH - 12 : 60
                Rectangle { anchors.centerIn: parent; width: Theme.barIcon + 12; height: width; radius: 14 * Theme.round; visible: !Theme.isDock; color: km.containsMouse || w.shell.startOpen ? w.hov : "transparent"; Behavior on color { ColorAnimation { duration: 140 } } }
                Logo { id: k; anchors.centerIn: parent; size: Theme.barIcon; forDark: w.onWall ? Theme.wall.tone === "dark" : Theme.dark; transform: Scale { origin.x: k.width / 2; origin.y: k.height; xScale: k.z0; yScale: k.z0 } property real z0: w.zoom(kb); Behavior on z0 { NumberAnimation { duration: 90 } } scale: km.pressed ? 0.8 : 1; rotation: w.shell.startOpen ? -8 : 0; Behavior on scale { Anim { kind: "fast" } } Behavior on rotation { Anim {} } }
                MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; onClicked: w.shell.toggle("startOpen"); Accessible.role: Accessible.Button; Accessible.name: "Start" } } }
    Timer { id: clock; property date now: new Date(); interval: 1000; repeat: true; running: true; onTriggered: { const n = new Date(); if (n.getMinutes() !== now.getMinutes() || n.getDate() !== now.getDate() || n.getTimezoneOffset() !== now.getTimezoneOffset()) now = n } }
    // hover label
    GlassWindow { id: tip; property string text; property real cx; width: 260; height: 44; screen: w.screen
        Component.onCompleted: { Surface.layer(tip, "kera-tip", 3, 2 | 4, 0, 0) }
        function show(t) { if (menu.visible) return; text = t.app.name || t.model.AppName || t.model.display || ""; cx = t.mapToItem(null, 25, 0).x; Surface.margins(tip, cx - 130, 0, 0, 4); tipT.restart() } function hide() { tipT.stop(); visible = false }
        Glass { id: tg; anchors.centerIn: parent; Anim { target: tg; property: "scale"; running: tip.visible; from: 0.5; to: 1; kind: "fast" } width: tl.width + 26; height: 34; radius: 12; Txt { id: tl; anchors.centerIn: parent; text: tip.text; font.pixelSize: 13; font.weight: Font.Medium } } }
    Timer { id: tipT; interval: 450; onTriggered: { tip.visible = true; tipOff.restart() } }
    Timer { id: tipOff; interval: 2500; onTriggered: tip.hide() } // in case the pointer leaves without telling us
    Connections { target: Tasks; function onActiveTaskChanged() { tip.hide() } }
    // task menu
    GlassWindow { id: menu; property var t: null; property var wins: []; screen: w.screen; width: w.width; height: w.screen.height - Theme.barH
        Component.onCompleted: Surface.layer(menu, "kera-menu", 3, 15, 0, 2)
        function show(tt) { t = tt; const a = []; if (tt.model.IsGroupParent) for (let i = 0; i < Tasks.rowCount(tt.mi); i++) { const ix = Tasks.index(i, 0, tt.mi); a.push([ix, Tasks.data(ix, 0)]) } wins = a; visible = true; pop.restart() }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: menu.visible = false }
        Glass { id: mc; width: 250; height: mcol.height + 16; radius: 20; y: parent.height - height - 6; x: menu.t ? Math.max(8, Math.min(menu.width - 258, menu.t.mapToItem(null, 25, 0).x - 125)) : 0; transformOrigin: Item.Bottom
            ParallelAnimation { id: pop; Anim { target: mc; property: "scale"; from: 0.08; to: 1 } NumberAnimation { target: mcol; property: "opacity"; from: 0; to: 1; duration: 200 } }
            Column { id: mcol; x: 8; y: 8; width: parent.width - 16
                Repeater { model: menu.t ? menu.wins.map(v => ["web_asset", v[1], () => Tasks.requestActivate(v[0])]).concat([["open_in_new", menu.t.run ? "New window" : "Open", () => Apps.launch(String(menu.t.model.AppId).replace(/\.desktop$/, ""))]], menu.t.run ? [["close", menu.t.model.IsGroupParent ? "Close all windows" : "Close", () => Tasks.requestClose(menu.t.mi)]] : []) : []
                    Rectangle { required property var modelData; width: mcol.width; height: 42; radius: 13; color: mm.containsMouse ? Theme.hover : "transparent"
                        Sym { x: 12; name: modelData[0]; size: 20; anchors.verticalCenter: parent.verticalCenter } Txt { x: 44; width: parent.width - 52; text: modelData[1]; height: parent.height }
                        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; onClicked: { const f = modelData[2]; menu.visible = false; f() } } } } } } } }
