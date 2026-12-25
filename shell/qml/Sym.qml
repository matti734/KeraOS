import QtQuick
Text { property string name; property bool fill: false; property real size: 22
    text: name; color: Theme.text; font.family: fill ? "KeraSymbolsFill" : "KeraSymbols"; font.pixelSize: size; width: size; height: size; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; textFormat: Text.PlainText; renderType: Text.QtRendering }
