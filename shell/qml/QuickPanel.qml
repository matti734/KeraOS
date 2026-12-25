import QtQuick
import QtQuick.Window
import "netlib.js" as N
GlassWindow { id: w; property var shell; readonly property bool open: shell.quickOpen; property bool wifiPage: false; property var bt: ({}); property bool wifiOn: true; property bool airplane: false
    width: Screen.width; height: Screen.height - Theme.barH
    Component.onCompleted: { Surface.layer(w, "kera-quick", 2, 15, 0, 2); ready = true; if (open) openChanged() }
    property bool ready: false;
    // Grows out of its button in the taskbar. The glass is there all the way, only what is on it fades.
    property real g: 1; property real show: 1; function prep() { g = 0.04; show = 0 }
    ParallelAnimation { id: inn; NumberAnimation { target: w; property: "g"; to: 1; duration: Math.round(500 * Theme.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spatial } SequentialAnimation { PauseAnimation { duration: Math.round(60 * Theme.speed) } NumberAnimation { target: w; property: "show"; to: 1; duration: Math.round(280 * Theme.speed); easing.type: Easing.OutCubic } } }
    SequentialAnimation { id: out; ParallelAnimation { NumberAnimation { target: w; property: "show"; to: 0; duration: Math.round(120 * Theme.speed) } NumberAnimation { target: w; property: "g"; to: 0.04; duration: Math.round(250 * Theme.speed); easing.type: Easing.InOutCubic } } ScriptAction { script: w.visible = false } }
    property string profile: "balanced"
    function nightLight(on) { Sys.setPref("nightLight", on); Sys.run(["sh", "-c", "kwriteconfig6 --file kwinrc --group NightColor --key Mode Constant; kwriteconfig6 --file kwinrc --group NightColor --key NightTemperature 4300; kwriteconfig6 --file kwinrc --group NightColor --key Active " + (on ? "true" : "false") + "; gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure"]) }
    function cycleProfile() { const all = ["balanced", "performance", "power-saver"], next = all[(all.indexOf(profile) + 1) % 3]; Sys.run(["powerprofilesctl", "set", next], () => w.readProfile()) }
    function readProfile() { Sys.run(["powerprofilesctl", "get"], o => { if (o.trim()) profile = o.trim() }) }
    function poll() { readProfile(); Media.active = true; bt = Sys.btState(); Sys.run(["nmcli", "-t", "radio", "wifi"], o => wifiOn = o.trim() === "enabled"); Sys.refreshVolume(); Sys.refreshNet() }
    onOpenChanged: if (ready) { if (open) { wifiPage = false; poll(); out.stop(); reveal(prep, inn) } else { Media.active = false; inn.stop(); conceal(out) } }
    MouseArea { anchors.fill: parent; onClicked: w.shell.closeAll() }
    Glass { id: card; focus: true; transform: Scale { origin.x: (w.shell.quickX || w.width - 90) - card.x; origin.y: card.height + 24; xScale: w.g; yScale: w.g } Keys.onEscapePressed: w.shell.closeAll(); width: 380; height: (w.wifiPage ? Math.min(520, w.height - 20) : main.height) + 32; radius: 34; x: Theme.ember ? (parent.width - width) / 2 : parent.width - width - 10; y: parent.height - height - 6; transformOrigin: Item.BottomRight; Behavior on height { enabled: w.g === 1; Anim { kind: "smooth" } }
        MouseArea { anchors.fill: parent }
        Column { id: main; opacity: w.show; visible: !w.wifiPage; x: 16; y: 16; width: parent.width - 32; spacing: 8
            Row { spacing: 8
                Rectangle { width: 170; height: 180; radius: 30; color: Theme.glassFill
                    Grid { columns: 2; x: 9; y: 8; columnSpacing: 0; rowSpacing: 0
                        CcRound { icon: N.netIcon(Sys.net); label: Sys.net.type === "ethernet" ? "Ethernet" : "Wi-Fi"; on: Sys.net.type === "ethernet" || (w.wifiOn && !!Sys.net.wifi); usable: !!Sys.net.wifi || Sys.net.type === "ethernet"; onTapped: if (Sys.net.wifi) Sys.run(["nmcli", "radio", "wifi", w.wifiOn ? "off" : "on"], () => w.poll()); onHeld: w.wifiPage = true }
                        CcRound { icon: w.bt.on ? "bluetooth" : "bluetooth_disabled"; label: "Bluetooth"; on: !!w.bt.on; usable: !!w.bt.present; onTapped: { Sys.btPower(!w.bt.on); btT.restart() } }
                        CcRound { icon: "flight"; label: "Airplane"; on: w.airplane; onTapped: { const on = !w.airplane; w.airplane = on; Sys.run(["nmcli", "radio", "all", on ? "off" : "on"], () => w.poll()); if (w.bt.present) { Sys.btPower(!on); btT.restart() } } }
                        CcRound { icon: "wifi_find"; label: "Networks"; usable: !!Sys.net.wifi; onTapped: w.wifiPage = true } } }
                VSlid { height: 180; width: 83; visible: Sys.hasBacklight; icon: "brightness_6"; value: Sys.brightness; onMoved: v => Sys.brightness = Math.max(0.03, v) }
                VSlid { height: 180; width: Sys.hasBacklight ? 83 : 174; icon: N.volIcon(Sys.volume, Sys.muted); value: Sys.muted ? 0 : Sys.volume; onMoved: v => { Sys.muted = false; Sys.volume = v } } }
            Rectangle { id: np; width: parent.width; height: visible ? 76 : 0; radius: 26; color: Theme.glassFill; visible: !!Media.now.title
                Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 52; radius: 16; color: Theme.primaryC; Sym { anchors.centerIn: parent; name: "music_note"; fill: true; size: 26; color: Theme.inkPrimaryC }
                    Image { anchors.fill: parent; source: Media.now.art || ""; sourceSize.width: 104; fillMode: Image.PreserveAspectCrop; asynchronous: true } }
                Column { x: 76; width: parent.width - 76 - 126; anchors.verticalCenter: parent.verticalCenter; Txt { width: parent.width; text: Media.now.title || ""; font.weight: Font.DemiBold } Txt { width: parent.width; text: Media.now.artist || ""; font.pixelSize: 12; color: Theme.dim } }
                Row { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    IconBtn { icon: "skip_previous"; tip: "Previous"; onClicked: Media.call("Previous") } IconBtn { icon: Media.now.playing ? "pause" : "play_arrow"; tip: "Play or pause"; onClicked: Media.call("PlayPause") } IconBtn { icon: "skip_next"; tip: "Next"; onClicked: Media.call("Next") } } }
            Grid { columns: 2; spacing: 8; transform: Translate { y: (1 - w.show) * 26 }
                CcPill { icon: "dark_mode"; title: "Dark mode"; sub: on ? "On" : "Off"; on: Theme.dark; onTapped: Sys.dark = !Sys.dark }
                CcPill { icon: "do_not_disturb_on"; title: "Do not disturb"; sub: on ? "On" : "Off"; on: w.shell.dnd; onTapped: Sys.setPref("dnd", !w.shell.dnd) }
                CcPill { icon: "nightlight"; title: "Night light"; sub: on ? "Warmer colours" : "Off"; on: !!Sys.prefs.nightLight; onTapped: w.nightLight(!on) }
                CcPill { readonly property var names: ({ "power-saver": "Battery saver", "balanced": "Balanced", "performance": "Performance" }); icon: w.profile === "performance" ? "bolt" : w.profile === "power-saver" ? "eco" : "speed"; title: "Power"; sub: names[w.profile] || "Balanced"; on: w.profile !== "balanced"; onTapped: w.cycleProfile() } }
            Item { width: parent.width; height: 40; transform: Translate { y: (1 - w.show) * 44 }
                Row { spacing: 6; anchors.verticalCenter: parent.verticalCenter; visible: Sys.hasBattery; BatteryIcon { ink: Theme.text; anchors.verticalCenter: parent.verticalCenter } Txt { height: 20; text: Sys.battery + "%" + (Sys.batterySeconds > 0 ? " · " + N.dur(Sys.batterySeconds) + (Sys.charging ? " to full" : " left") : Sys.plugged ? (!Sys.charging && Sys.battery >= 98 ? " · Fully charged" : " · Plugged in") : ""); font.pixelSize: 13 } }
                Row { anchors.right: parent.right; IconBtn { icon: "lock"; tip: "Lock"; onClicked: w.shell.lock() } IconBtn { icon: "settings"; tip: "Settings"; onClicked: w.shell.settings("") } } } }
        Column { opacity: w.show; visible: w.wifiPage; x: 16; y: 16; width: parent.width - 32; spacing: 10
            Row { spacing: 6; IconBtn { icon: "arrow_back"; tip: "Back"; onClicked: w.wifiPage = false } Txt { height: 40; text: "Wi-Fi"; font.pixelSize: 18; font.weight: Font.Bold } }
            Flickable { width: parent.width; height: card.height - 86; clip: true; contentHeight: wl.item ? wl.item.height : 0; Loader { id: wl; width: parent.width; active: w.wifiPage; sourceComponent: WifiList { rowColor: Theme.glassFill } } } } }
    Timer { id: btT; interval: 900; onTriggered: w.bt = Sys.btState() } }
