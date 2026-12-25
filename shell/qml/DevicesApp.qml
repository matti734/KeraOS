import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
AppWindow { id: w; width: Math.min(820, Screen.width - 32); height: Math.min(640, Screen.height - 124); minimumWidth: 560; minimumHeight: 420; title: "Device Manager"
    property var groups: []; property bool busy: true
    function load() { busy = true; Sys.run(["/usr/lib/keraos/devices"], (o, c) => { busy = false; try { groups = JSON.parse(o) } catch (e) { groups = [] } }) }
    Component.onCompleted: load()
    Flickable { anchors.fill: parent; anchors.margins: 16; contentHeight: col.height; clip: true; ScrollBar.vertical: ScrollBar {}
        Column { id: col; width: parent.width - 8; spacing: 18
            Item { width: parent.width; height: 44
                Txt { x: 8; height: 44; text: w.busy ? "Looking for hardware…" : w.groups.reduce((n, g) => n + g.items.length, 0) + " devices"; color: Theme.dim }
                Btn { anchors.right: parent.right; kind: "tonal"; icon: "refresh"; text: "Scan again"; onClicked: w.load() } }
            Repeater { model: w.groups
                Group { required property var modelData; title: modelData.title
                    Repeater { model: modelData.items
                        ListRow { required property var modelData; icon: modelData.icon; title: modelData.name; sub: modelData.sub; value: modelData.state || "" } } } } } } }
