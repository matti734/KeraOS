import QtQuick
import QtQuick.Window
import QtQuick.Effects
import QtQuick.Controls.Basic
// First-run setup.
Window { id: w; property var shell; color: "transparent"; flags: Qt.FramelessWindowHint; width: Screen.width; height: Screen.height
    property int step: 0; property int dir: 1; property string kb: "it"; property bool busy: false; property string err: ""
    readonly property var titles: ["", "Choose your keyboard", "Connect to the internet", "Pick your look", "Choose your desktop", "Create your account", "You’re almost there"]
    Component.onCompleted: { Surface.layer(w, "kera-setup", 3, 15, -1, 1); if (shell.setup) { visible = true; hello.start() } }
    function go(n) { dir = n > step ? 1 : -1; err = ""; step = n; if (n === 5) nm.forceActiveFocus(); else root.forceActiveFocus() }
    function setKb(k) { kb = k; Sys.detach(["/usr/lib/keraos/set-keyboard", k]) }
    property bool thenInstall: false
    function finish() { leave.start() }
    function account() {
        if (!nm.text.trim()) { err = "Enter your name to continue."; return }
        if (p1.text !== p2.text) { err = "The passwords don’t match."; return }
        busy = true
        Sys.run(["sudo", "-n", "/usr/lib/keraos/set-user", nm.text.trim()], (o, c, e) => { busy = false; if (c) { err = "Your account couldn’t be saved. Try again."; return } Sys.setPref("hasPassword", p1.text.length > 0); Sys.refreshUser(); go(6) }, p1.text)
    }
    SequentialAnimation { id: leave; ParallelAnimation { NumberAnimation { target: card; property: "opacity"; to: 0; duration: 260 } Anim { target: card; property: "scale"; to: 1.15; kind: "exit"; duration: 300 } }
        ScriptAction { script: { bye.visible = true; byeIn.start() } } PauseAnimation { duration: 1700 }
        ScriptAction { script: { Sys.setPref("setupDone", true); w.shell.setup = false } }
        ParallelAnimation { NumberAnimation { target: root; property: "opacity"; to: 0; duration: 600; easing.type: Easing.InOutQuad } Anim { target: root; property: "scale"; to: 1.2; kind: "smooth"; duration: 700 } } ScriptAction { script: { if (w.thenInstall) Sys.detach(["kera-app", "install"]); w.visible = false } } }
    Item { id: root; anchors.fill: parent; focus: true
        Rectangle { anchors.fill: parent; color: Theme.surface }
        Item { id: src; anchors.fill: parent; layer.enabled: !Surface.softwareGraphics(); Wall { anchors.fill: parent } }
        MultiEffect { visible: !Surface.softwareGraphics(); anchors.fill: parent; source: Surface.softwareGraphics() ? null : src; // it resizes what it blurs, so it stays off that when it isn't shown
            blurEnabled: true; blurMax: 64; blur: w.step === 0 ? 0.55 : 1; Behavior on blur { NumberAnimation { duration: 600 } } scale: 1.1 + w.step * 0.03; Behavior on scale { Anim { kind: "slow"; duration: 900 } } }
        Rectangle { anchors.fill: parent; color: Theme.dark ? "#59140c07" : "#40fff3ea" }
        Rectangle { id: card; readonly property bool big: w.step > 0; anchors.centerIn: parent; width: Math.min(parent.width - 32, big ? 760 : 560); height: Math.min(parent.height - 32, big ? 620 : 520); radius: 44; color: big ? Theme.surface : "transparent"; clip: true
            Behavior on width { Anim { kind: "slow" } } Behavior on height { Anim { kind: "slow" } } Behavior on color { ColorAnimation { duration: 350 } }
            // progress
            Row { visible: card.big; anchors.horizontalCenter: parent.horizontalCenter; y: 26; spacing: 6; Repeater { model: 6; Rectangle { required property int index; height: 6; radius: 3; width: w.step === index + 1 ? 34 : 12; color: index < w.step ? Theme.primary : Theme.highest; Behavior on width { Anim {} } Behavior on color { ColorAnimation { duration: 250 } } } } }
            Txt { visible: card.big; x: 48; y: 56; text: w.titles[w.step]; font.pixelSize: 32; font.weight: Font.Bold }
            component Page: Item { property int n; readonly property bool cur: w.step === n; width: card.width; height: card.height - 200; y: 108; x: cur ? 0 : (n < w.step ? -160 : 160); opacity: cur ? 1 : 0; visible: opacity > 0.01; enabled: cur; Behavior on x { Anim { kind: "slow" } } Behavior on opacity { NumberAnimation { duration: 220 } } }
            Page { n: 0; y: 0; height: card.height
                Column { anchors.centerIn: parent; spacing: 22
                    Logo { id: heroK; anchors.horizontalCenter: parent.horizontalCenter; size: 180; opacity: 0; forDark: Theme.dark }
                    Item { width: 500; height: 74; anchors.horizontalCenter: parent.horizontalCenter
                        Txt { id: hi; property int i: 0; readonly property var words: ["Hello", "Ciao", "Hola", "Bonjour", "Hallo", "Olá"]; anchors.centerIn: parent; text: words[i]; color: (Theme.dark ? "#fff4e8" : "#3a1c0b"); font.pixelSize: 62; font.weight: Font.Bold; opacity: 0
                            SequentialAnimation { id: cyc; loops: Animation.Infinite; PauseAnimation { duration: 1900 } ParallelAnimation { NumberAnimation { target: hi; property: "opacity"; to: 0; duration: 260 } NumberAnimation { target: hi; property: "anchors.verticalCenterOffset"; to: -22; duration: 260; easing.type: Easing.InQuad } } ScriptAction { script: { hi.i = (hi.i + 1) % hi.words.length; hi.anchors.verticalCenterOffset = 30 } } ParallelAnimation { NumberAnimation { target: hi; property: "opacity"; to: 1; duration: 260 } Anim { target: hi; property: "anchors.verticalCenterOffset"; to: 0 } } } } }
                    Btn { id: start; anchors.horizontalCenter: parent.horizontalCenter; text: "Get started"; height: 54; implicitWidth: 190; opacity: 0; onClicked: w.go(1) } }
                SequentialAnimation { id: hello; PauseAnimation { duration: 500 } ParallelAnimation { NumberAnimation { target: heroK; property: "opacity"; to: 1; duration: 350 } Anim { target: heroK; property: "scale"; from: 0.3; to: 1; kind: "slow"; duration: 900 } Anim { target: heroK; property: "rotation"; from: -30; to: 0; kind: "slow"; duration: 900 } } ParallelAnimation { NumberAnimation { target: hi; property: "opacity"; to: 1; duration: 350 } Anim { target: hi; property: "anchors.verticalCenterOffset"; from: 40; to: 0 } } NumberAnimation { target: start; property: "opacity"; to: 1; duration: 350 } ScriptAction { script: { cyc.start(); start.forceActiveFocus() } } } }
            Page { n: 1
                Grid { x: 48; y: 8; columns: 2; spacing: 6; Repeater { model: [["it", "Italiano"], ["us", "English (US)"], ["gb", "English (UK)"], ["de", "Deutsch"], ["fr", "Français"], ["es", "Español"], ["pt", "Português"], ["ch", "Schweiz / Svizzera"]]
                    Rectangle { required property var modelData; readonly property bool on: w.kb === modelData[0]; width: (card.width - 102) / 2; height: 56; radius: on ? 28 : 14; color: on ? Theme.primaryC : Theme.container; Behavior on radius { Anim {} } Behavior on color { ColorAnimation { duration: 200 } }
                        Txt { x: 22; height: parent.height; text: modelData[1]; font.weight: Font.Medium; color: parent.on ? Theme.inkPrimaryC : Theme.text } Sym { visible: parent.on; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; name: "check_circle"; fill: true; color: Theme.inkPrimaryC } MouseArea { anchors.fill: parent; onClicked: w.setKb(modelData[0]) } } } }
                Field { x: 48; y: 268; width: card.width - 96; icon: "keyboard"; bg: Theme.container; placeholderText: "Try typing here: @ € è ò" } }
            Page { n: 2
                Rectangle { visible: Sys.net.type === "ethernet"; x: 48; width: card.width - 96; height: 72; radius: 24; color: Theme.primaryC; Sym { x: 22; anchors.verticalCenter: parent.verticalCenter; name: "lan"; color: Theme.inkPrimaryC } Txt { x: 60; height: parent.height; text: "You’re connected by cable"; font.weight: Font.DemiBold; color: Theme.inkPrimaryC } }
                Flickable { x: 48; y: Sys.net.type === "ethernet" ? 84 : 0; width: card.width - 96; height: parent.height - y; clip: true; contentHeight: wf.item ? wf.item.height : 0; ScrollBar.vertical: ScrollBar {} Loader { id: wf; width: parent.width; active: w.step === 2; sourceComponent: WifiList {} } } }
            Page { n: 3
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 20; Repeater { model: [[false, "Light", "dunes-light"], [true, "Dark", "dunes-dark"]]
                    Item { required property var modelData; readonly property bool on: Theme.dark === modelData[0]; width: 310; height: 258; scale: la.pressed ? 0.96 : 1; Behavior on scale { Anim { kind: "fast" } }
                        Rectangle { width: 310; height: 204; radius: 28; color: "transparent"; border.width: parent.on ? 4 : 0; border.color: Theme.primary
                            Item { anchors.fill: parent; anchors.margins: 8; layer.enabled: true; layer.effect: MultiEffect { maskEnabled: true; maskSource: ms; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                                Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: "file:///usr/share/keraos/wallpapers/" + modelData[2] + ".jpg"; sourceSize.width: 620 }
                                Rectangle { x: 40; y: 32; width: 150; height: 100; radius: 12; color: modelData[0] ? "#251d18" : "#fff8f5"; Row { x: 10; y: 9; spacing: 4; Repeater { model: ["#FF5F52", "#FFB62E", "#37C558"]; Rectangle { required property string modelData; width: 7; height: 7; radius: 4; color: modelData } } } Rectangle { x: 12; y: 30; width: 80; height: 8; radius: 4; color: "#f26b1d" } Rectangle { x: 12; y: 46; width: 124; height: 8; radius: 4; color: modelData[0] ? "#54433a" : "#efdccf" } Rectangle { x: 12; y: 62; width: 104; height: 8; radius: 4; color: modelData[0] ? "#54433a" : "#efdccf" } }
                                Row { anchors.horizontalCenter: parent.horizontalCenter; y: 164; spacing: 6; Logo { size: 16; forDark: modelData[0] } Repeater { model: ["kera-files", "kera-settings", "kera-tasks"]; AppIcon { required property string modelData; size: 16; icon: modelData } } } }
                            Item { id: ms; anchors.fill: parent; anchors.margins: 8; visible: false; layer.enabled: true; Rectangle { anchors.fill: parent; radius: 21 } } }
                        Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 214; height: 36; text: modelData[1]; font.pixelSize: 17; font.weight: parent.on ? Font.Bold : Font.Medium }
                        MouseArea { id: la; anchors.fill: parent; onClicked: Sys.dark = modelData[0] } } } }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 276; text: "You can change this any time in Settings."; color: Theme.dim } }
            Page { n: 4
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 14; Repeater { model: [["original", "Original", "The classic taskbar"], ["islands", "Islands", "Floating glass pieces"], ["ember", "Ember", "One bar that opens up"]]
                    Item { id: so; required property var modelData; readonly property bool on: Theme.style === modelData[0]; width: 216; height: 230; scale: soa.pressed ? 0.96 : 1; Behavior on scale { Anim { kind: "fast" } }
                        Rectangle { width: 216; height: 144; radius: 26; color: Theme.container; border.width: so.on ? 4 : 0; border.color: Theme.primary; StylePreview { x: 8; y: 9; width: 200; look: so.modelData[0] } }
                        Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 154; text: so.modelData[1]; font.pixelSize: 17; font.weight: so.on ? Font.Bold : Font.Medium } Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 180; text: so.modelData[2]; font.pixelSize: 13; color: Theme.dim }
                        MouseArea { id: soa; anchors.fill: parent; onClicked: Sys.setPref("style", so.modelData[0]) } } } }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 262; text: "Switch any time in Settings > Desktop style."; color: Theme.dim } }
            Page { n: 5
                Column { x: 48; width: card.width - 96; spacing: 12
                    Field { id: nm; width: parent.width; height: 54; icon: "person"; bg: Theme.container; placeholderText: "Your name"; maximumLength: 40; validator: RegularExpressionValidator { regularExpression: /[^:,=\n]*/ } onAccepted: p1.forceActiveFocus(); onTextChanged: w.err = "" }
                    Field { id: p1; width: parent.width; height: 54; icon: "lock"; bg: Theme.container; echoMode: TextInput.Password; placeholderText: "Password (optional)"; onAccepted: p2.forceActiveFocus(); onTextChanged: w.err = "" }
                    Field { id: p2; width: parent.width; height: 54; icon: "lock"; bg: Theme.container; echoMode: TextInput.Password; placeholderText: "Repeat password"; enabled: p1.text; opacity: enabled ? 1 : 0.5; onAccepted: w.account(); onTextChanged: w.err = "" }
                    Txt { text: w.err || "KeraOS is running live, so your account and files are cleared when you shut down."; color: w.err ? Theme.error : Theme.dim; width: parent.width; wrapMode: Text.Wrap } } }
            Page { n: 6
                Column { x: 48; width: card.width - 96; spacing: 8
                    Rectangle { width: parent.width; height: 116; radius: 28; color: tryM.containsMouse ? Theme.primaryC : Theme.container; Behavior on color { ColorAnimation { duration: 200 } } Tile { x: 24; anchors.verticalCenter: parent.verticalCenter; size: 60; name: "play_arrow" } Column { x: 104; anchors.verticalCenter: parent.verticalCenter; spacing: 3; Txt { text: "Try KeraOS"; font.pixelSize: 19; font.weight: Font.Bold } Txt { text: "Runs from your USB stick and leaves this PC untouched."; color: Theme.dim } } MouseArea { id: tryM; anchors.fill: parent; hoverEnabled: true; onClicked: w.finish() } }
                    Rectangle { width: parent.width; height: 116; radius: 28; color: insM.containsMouse ? Theme.primaryC : Theme.container; Behavior on color { ColorAnimation { duration: 200 } } Tile { x: 24; anchors.verticalCenter: parent.verticalCenter; size: 60; name: "install_desktop"; tint: "#c2410c" } Column { x: 104; anchors.verticalCenter: parent.verticalCenter; spacing: 3; Txt { text: "Install KeraOS"; font.pixelSize: 19; font.weight: Font.Bold } Txt { text: "Puts KeraOS on this PC. You’ll see the risks first."; color: Theme.dim } } MouseArea { id: insM; anchors.fill: parent; hoverEnabled: true; onClicked: { w.thenInstall = true; w.finish() } } } } }
            Item { visible: card.big; x: 48; width: card.width - 96; height: 48; y: card.height - 80
                Btn { kind: "text"; height: 48; text: "Back"; onClicked: w.go(w.step - 1) }
                Btn { anchors.right: parent.right; height: 48; implicitWidth: 130; busy: w.busy; text: w.step === 2 && Sys.net.type === "none" ? "Skip" : w.step === 6 ? "Start" : "Continue"; onClicked: w.busy ? 0 : w.step === 5 ? w.account() : w.step === 6 ? w.finish() : w.go(w.step + 1) } } }
        Column { id: bye; visible: false; anchors.centerIn: parent; spacing: 20; Logo { id: bl; anchors.horizontalCenter: parent.horizontalCenter; size: 150; forDark: Theme.dark } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Welcome, " + Sys.userName; color: (Theme.dark ? "#fff4e8" : "#3a1c0b"); font.pixelSize: 44; font.weight: Font.Bold }
            ParallelAnimation { id: byeIn; Anim { target: bye; property: "scale"; from: 0.6; to: 1; kind: "slow" } NumberAnimation { target: bye; property: "opacity"; from: 0; to: 1; duration: 300 } } } } }
