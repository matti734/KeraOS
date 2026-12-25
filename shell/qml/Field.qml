import QtQuick
import QtQuick.Controls.Basic
TextField { id: f; property string icon; property color bg: Theme.high; implicitHeight: 48; leftPadding: icon ? 48 : 18; rightPadding: 18; color: Theme.text; font.family: Theme.font; font.pixelSize: 15; placeholderTextColor: Theme.dim; selectionColor: Theme.primary; selectedTextColor: Theme.inkPrimary; selectByMouse: true
    background: Rectangle { radius: 24; color: f.bg; border.width: f.activeFocus ? 2 : 0; border.color: Theme.primary; Sym { visible: f.icon; name: f.icon; x: 16; anchors.verticalCenter: parent.verticalCenter; color: Theme.dim } } }
