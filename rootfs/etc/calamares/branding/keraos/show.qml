/* SPDX-License-Identifier: GPL-3.0-only */
import QtQuick
import calamares.slideshow 1.0
Presentation { id: p
    function onActivate() {}
    function onLeave() {}
    Rectangle { anchors.fill: parent; color: "@BG@" }
    Image { id: im; anchors.fill: parent; anchors.margins: 16; fillMode: Image.PreserveAspectCrop; asynchronous: true; source: "file:///usr/share/keraos/wallpapers/scenes/desert-1-@SCENE@.webp"
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0.45; color: "#00000000" } GradientStop { position: 1; color: "#b3140a06" } } }
        Column { x: 44; y: parent.height - height - 40; width: parent.width - 88; spacing: 8
            Text { text: "Installing KeraOS"; color: "#fff4e8"; font.family: "Google Sans Flex"; font.pixelSize: 44; font.weight: Font.Bold }
            Text { id: tip; property int i: 0; width: parent.width; wrapMode: Text.Wrap; color: "#ffe0c8"; font.family: "Google Sans Flex"; font.pixelSize: 19
                readonly property var tips: ["Keep the PC plugged in and don\u2019t turn it off.", "Press Super + V to see everything you copied.", "Rest the pointer on the green button to place a window.", "Print Screen lets you pick what to keep.", "Every .exe runs in its own space, away from your files.", "An update went wrong? Undo it in Settings."]
                text: tips[i]; SequentialAnimation on opacity { loops: Animation.Infinite; NumberAnimation { to: 1; duration: 400 } PauseAnimation { duration: 7000 } NumberAnimation { to: 0; duration: 400 } ScriptAction { script: tip.i = (tip.i + 1) % tip.tips.length } } } } } }
