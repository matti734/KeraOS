import QtQuick
// A titled card for free-form controls.
Column { id: g; property string title; default property alias body: c.data; width: parent ? parent.width : 0; spacing: 8
    Txt { visible: g.title; text: g.title; x: 8; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.primary }
    Rectangle { width: parent.width; height: c.height + 36; radius: 24 * Theme.round; color: Theme.container
        Column { id: c; x: 18; y: 18; width: parent.width - 36; spacing: 14 } } }
