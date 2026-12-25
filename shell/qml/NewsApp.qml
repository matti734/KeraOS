import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
AppWindow { id: w; width: Math.min(720, Screen.width - 32); height: Math.min(640, Screen.height - 124); minimumWidth: 460; minimumHeight: 420; title: "What’s new"
    readonly property var news: { try { return JSON.parse(Sys.read("/usr/share/keraos/news.json")) } catch (e) { return { items: [] } } }
    Flickable { anchors.fill: parent; anchors.margins: 22; contentHeight: c.height + 10; clip: true; ScrollBar.vertical: ScrollBar {}
        Column { id: c; width: parent.width - 8; spacing: 18
            Item { width: parent.width; height: 210; Image { id: im; anchors.fill: parent; visible: false; fillMode: Image.PreserveAspectCrop; source: "file:///usr/share/keraos/art/version-" + (Theme.dark ? "dark" : "light") + ".jpg" } Rounded { anchors.fill: parent; src: im; r: 30 } }
            Txt { width: parent.width; text: "KeraOS " + Theme.build.version + " “" + Theme.build.codename + "”"; font.pixelSize: 30; font.weight: Font.Bold }
            Txt { width: parent.width; text: (({ alpha: "Alpha", beta: "Beta", rc: "Release Candidate" })[Theme.build.channel] || "") + (Theme.build.stage ? " " + Theme.build.stage : "") + (Theme.build.channel !== "release" ? ", build " : "Build ") + Theme.build.build; color: Theme.dim }
            Group { Repeater { model: w.news.items; ListRow { required property var modelData; icon: modelData[0]; title: modelData[1]; sub: modelData[2] } } }
            Btn { text: "Close"; onClicked: Qt.quit() } } } }
