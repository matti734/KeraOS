import QtQuick
// Segmented M3 expressive list group.
Column { id: g; property string title; property color titleColor: Theme.primary; default property alias rows: c.data; width: parent ? parent.width : 0; spacing: 8
    Txt { visible: g.title; text: g.title; x: 8; font.pixelSize: 13; font.weight: Font.Bold; color: g.titleColor }
    Column { id: c; width: parent.width; spacing: 3
        function fix() { const v = []; for (const i of children) if (i.isRow && i.visible) v.push(i); v.forEach((r, n) => { r.first = n === 0; r.last = n === v.length - 1 }) } onChildrenChanged: Qt.callLater(fix); onHeightChanged: Qt.callLater(fix) } }
