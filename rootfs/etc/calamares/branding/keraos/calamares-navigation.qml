/* SPDX-License-Identifier: GPL-3.0-only */
import QtQuick
import io.calamares.ui 1.0
import io.calamares.core 1.0
Rectangle { id: n; height: @BAR@; implicitHeight: @BAR@; color: "@BG@"
    component Key: Rectangle { id: k; property string label; property bool main: false; signal hit; width: t.implicitWidth + 72; height: @BAR@ < 80 ? 48 : 56; radius: m.pressed ? 16 : height / 2; color: main ? "@PRI@" : "@HI@"; opacity: enabled ? 1 : 0.4; scale: m.pressed ? 0.96 : 1; activeFocusOnTab: true; border.width: activeFocus ? 2 : 0; border.color: "@TX@"
        Accessible.role: Accessible.Button; Accessible.name: label; Keys.onReturnPressed: hit(); Keys.onSpacePressed: hit()
        Behavior on radius { NumberAnimation { duration: 160 } } Behavior on scale { NumberAnimation { duration: 160 } }
        Text { id: t; anchors.centerIn: parent; text: k.label.replace("&", ""); color: k.main ? "@INK@" : "@TX@"; font.family: "Google Sans Flex"; font.pixelSize: 17; font.weight: Font.DemiBold }
        MouseArea { id: m; anchors.fill: parent; onClicked: k.hit() } }
    Row { x: 356; y: @TOP@; spacing: 10
        Key { label: ViewManager.quitLabel; visible: ViewManager.quitVisible; enabled: ViewManager.quitEnabled; onHit: ViewManager.quit() } }
    Row { anchors.right: parent.right; anchors.rightMargin: 56; y: @TOP@; spacing: 10; visible: ViewManager.backAndNextVisible
        Key { label: ViewManager.backLabel; enabled: ViewManager.backEnabled; onHit: ViewManager.back() }
        Key { label: ViewManager.nextLabel; main: true; enabled: ViewManager.nextEnabled; onHit: ViewManager.next() } } }
