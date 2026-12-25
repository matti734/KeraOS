/* SPDX-License-Identifier: GPL-3.0-only */
import QtQuick
import io.calamares.ui 1.0
import io.calamares.core 1.0
Rectangle { id: s; width: 316; implicitWidth: 316; height: 600; color: "@BG@"
    Image { x: 42; y: 44; width: 58; height: 58; sourceSize: Qt.size(116, 116); source: "logo.svg" }
    Column { x: 26; y: 146; width: parent.width - 40; spacing: 6
        Repeater { model: ViewManager
            Rectangle { readonly property bool on: index === ViewManager.currentStepIndex; readonly property bool past: index < ViewManager.currentStepIndex
                width: parent.width; height: 52; radius: 26; color: on ? "@PC@" : "transparent"; Behavior on color { ColorAnimation { duration: 220 } }
                Text { x: 18; width: 22; height: 52; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: parent.past ? "\u2713" : index + 1; color: parent.past ? "@PRI@" : parent.on ? "@IPC@" : "@DIM@"; font.family: "Google Sans Flex"; font.pixelSize: 17; font.weight: Font.DemiBold }
                Text { x: 54; width: parent.width - 66; height: 52; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter; text: display; color: parent.on ? "@IPC@" : "@DIM@"; font.family: "Google Sans Flex"; font.pixelSize: 17; font.weight: parent.on ? Font.Bold : Font.Medium } } } } }
