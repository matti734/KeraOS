import QtQuick
import "netlib.js" as N
// Wi-Fi picker shared by setup, quick settings and Settings.
Column { id: r; property var nets: []; property string open: ""; property string busy: ""; property string msg: ""; property bool scanning: false; property int max: 50; spacing: 3; property color rowColor: Theme.container
    function scan(re) { scanning = true; Sys.run(["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", re ? "yes" : "auto"], (o, c) => { scanning = false; nets = N.parseWifi(o).slice(0, max) }) }
    function join(n, pw) { busy = n.ssid; msg = ""
        const c = ["nmcli", "--wait", "30", "device", "wifi", "connect", n.ssid]; if (pw) c.push("password", pw)
        Sys.run(c, (o, code, e) => { busy = ""; if (code) { msg = n.secure && (pw || /secret|password/i.test(e)) ? (pw ? "That password didn’t work. Check it and try again." : "") : "Couldn’t connect to " + n.ssid + "."; open = n.ssid; if (pw) Sys.run(["nmcli", "connection", "delete", "id", n.ssid]) } else { open = ""; Sys.refreshNet(); scan(false) } }) }
    Component.onCompleted: scan(false)
    Timer { interval: 12000; repeat: true; running: r.visible && !r.open; onTriggered: r.scan(false) }
    Repeater { model: r.nets
        Rectangle { id: row; required property var modelData; required property int index; readonly property bool op: r.open === modelData.ssid; width: r.width; clip: true; height: op ? 120 + (r.msg ? 22 : 0) : 56; color: modelData.active ? Theme.primaryC : r.rowColor; radius: 8
            topLeftRadius: index === 0 ? 20 : 6; topRightRadius: topLeftRadius; bottomLeftRadius: index === r.nets.length - 1 ? 20 : 6; bottomRightRadius: bottomLeftRadius
            Behavior on height { Anim {} }
            Rectangle { anchors.fill: parent; color: Theme.hover; visible: ma.containsMouse; radius: 8 }
            MouseArea { id: ma; width: parent.width; height: 56; hoverEnabled: true; onClicked: { r.msg = ""; if (row.modelData.active) Sys.run(["nmcli", "connection", "down", "id", row.modelData.ssid], () => { Sys.refreshNet(); r.scan(false) }); else if (row.op) r.open = ""; else r.join(row.modelData, "") } }
            Sym { x: 16; y: 17; name: N.wifiIcon(row.modelData.signal); color: row.modelData.active ? Theme.inkPrimaryC : Theme.text }
            Txt { x: 52; height: 56; width: parent.width - 150; text: row.modelData.ssid; font.weight: Font.Medium; color: row.modelData.active ? Theme.inkPrimaryC : Theme.text }
            Txt { anchors.right: parent.right; anchors.rightMargin: 16; height: 56; visible: row.modelData.active || r.busy === row.modelData.ssid; text: r.busy === row.modelData.ssid ? "Connecting…" : "Connected"; color: row.modelData.active ? Theme.inkPrimaryC : Theme.dim; font.pixelSize: 12 }
            Sym { anchors.right: parent.right; anchors.rightMargin: 16; y: 19; size: 18; name: "lock"; visible: row.modelData.secure && !row.modelData.active && r.busy !== row.modelData.ssid; color: Theme.dim }
            Row { visible: row.op; x: 12; y: 60; spacing: 8
                Field { id: pw; width: row.width - 140; echoMode: TextInput.Password; placeholderText: "Password"; bg: Theme.highest; onAccepted: go.clicked(); onVisibleChanged: if (visible) forceActiveFocus() }
                Btn { id: go; text: "Connect"; height: 48; enabled: pw.text.length > 7; busy: r.busy !== ""; onClicked: if (enabled) r.join(row.modelData, pw.text) } }
            Txt { visible: row.op && r.msg; x: 28; y: 112; text: r.msg; color: Theme.error; font.pixelSize: 12 } } }
    Txt { visible: r.nets.length === 0; width: r.width; height: 70; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: r.scanning ? "Looking for networks…" : Sys.net.wifi ? "No networks found nearby" : "No Wi-Fi adapter found on this PC" } }
