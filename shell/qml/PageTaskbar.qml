import QtQuick
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    Grid { columns: 3; spacing: 12; width: parent.width
        Repeater { model: [["original", "Original", "The KeraOS taskbar, your way"], ["islands", "Islands", "Three floating pieces of glass"], ["ember", "Ember", "One glowing bar that opens up"]]
            Item { id: st; required property var modelData; readonly property bool on: Theme.style === modelData[0]; width: (parent.width - 24) / 3; height: sp.height + 74; scale: sm.pressed ? 0.96 : 1; Behavior on scale { Anim { kind: "fast" } }
                Rectangle { width: parent.width; height: sp.height + 14; radius: 24 * Theme.round; color: Theme.container; border.width: st.on ? 4 : 0; border.color: Theme.primary; StylePreview { id: sp; x: 7; y: 7; width: parent.width - 14; look: st.modelData[0] } }
                Txt { y: sp.height + 20; x: 8; text: st.modelData[1]; font.weight: st.on ? Font.Bold : Font.Medium } Txt { y: sp.height + 40; x: 8; width: parent.width - 12; height: 32; verticalAlignment: Text.AlignTop; wrapMode: Text.Wrap; maximumLineCount: 2; text: st.modelData[2]; font.pixelSize: 12; color: Theme.dim }
                MouseArea { id: sm; anchors.fill: parent; onClicked: { Sys.setPref("style", st.modelData[0]); Sys.setPref("barIcon", 0) } } } } }
    Txt { visible: !Theme.floating; x: 8; text: "Taskbar in the Original style"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.primary }
    Grid { visible: !Theme.floating; columns: 2; spacing: 12; width: parent.width
        Repeater { model: [["clear", "Clear bar", "No background"], ["frosted", "Frosted bar", "Glass across the screen"], ["dock", "Dock", "Floating glass, icons only"], ["dock-clear", "Clear dock", "Icons only, no background"]]
            Item { id: o; required property var modelData; readonly property bool on: Theme.bar === modelData[0]; readonly property bool dock: modelData[0].startsWith("dock"); width: (parent.width - 12) / 2; height: width * 0.55 + 52; scale: ma.pressed ? 0.96 : 1; Behavior on scale { Anim { kind: "fast" } }
                Rectangle { id: fr; width: parent.width; height: parent.width * 0.55; radius: 24 * Theme.round; color: Theme.container; border.width: o.on ? 4 : 0; border.color: Theme.primary
                    Item { anchors.fill: parent; anchors.margins: 7; clip: true
                        Rectangle { anchors.fill: parent; radius: 18; gradient: Gradient { GradientStop { position: 0; color: "#ffb36b" } GradientStop { position: 1; color: "#a8300a" } } }
                        Rectangle { visible: o.modelData[0] === "frosted"; anchors.bottom: parent.bottom; width: parent.width; height: 24; color: "#99fff6f0" }
                        Rectangle { visible: o.modelData[0] === "dock"; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 5; width: 118; height: 26; radius: 10; color: "#99fff6f0" }
                        Row { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: o.dock ? 10 : 5; spacing: 6; Repeater { model: 5; Rectangle { required property int index; width: 15; height: 15; radius: 5; color: ["#ffffff", "#f26b1d", "#2f7de1", "#7a6a60", "#2b211c"][index] } } }
                        Row { visible: !o.dock; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 8; spacing: 3; Rectangle { width: 6; height: 6; radius: 3; color: "#ffffff" } Rectangle { width: 18; height: 6; radius: 3; color: "#ffffff" } } } }
                Txt { y: fr.height + 6; x: 8; text: o.modelData[1]; font.weight: o.on ? Font.Bold : Font.Medium }
                Txt { y: fr.height + 26; x: 8; width: parent.width - 16; text: o.modelData[2]; font.pixelSize: 12; color: Theme.dim }
                MouseArea { id: ma; anchors.fill: parent; onClicked: { Sys.setPref("taskbar", o.modelData[0]); Sys.setPref("barIcon", 0) } } } } }
    Section { title: "Icon size"; Chips { width: parent.width; value: Sys.prefs.barIcon || 0; model: Theme.isDock ? [[38, "Small"], [0, "Normal"], [56, "Large"]] : [[30, "Small"], [0, "Normal"], [42, "Large"]]; onPicked: v => Sys.setPref("barIcon", v) } }
    Txt { visible: Theme.isDock; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "The dock styles have no system tray or clock. Open quick settings with Meta + A, or right-click the desktop." } }
