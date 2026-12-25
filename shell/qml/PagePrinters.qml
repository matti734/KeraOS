import QtQuick
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    property var list: []; property string def: ""; property var jobs: []; property bool looking: true; property string msg: ""
    function load() { Sys.run(["lpstat", "-e"], o => { list = o.split("\n").map(x => x.trim()).filter(x => x); looking = false }); Sys.run(["lpstat", "-d"], o => { const m = o.match(/: (\S+)/); def = m ? m[1] : "" }); Sys.run(["lpstat", "-o"], o => jobs = o.trim().split("\n").filter(x => x).map(x => x.split(/\s+/)[0])) }
    Component.onCompleted: load()
    Timer { interval: 4000; repeat: true; running: true; onTriggered: p.load() }
    Group { title: "Printers"
        Repeater { model: p.list; ListRow { id: r; required property string modelData; icon: "print"; tint: "#5d6b78"; title: modelData.replace(/_/g, " "); sub: modelData === p.def ? "Used unless you pick another" : ""
            Btn { visible: r.modelData !== p.def; height: 36; kind: "text"; text: "Use by default"; onClicked: Sys.run(["lpoptions", "-d", r.modelData], () => p.load()) }
            Btn { height: 36; kind: "tonal"; text: "Test page"; onClicked: Sys.run(["lp", "-d", r.modelData, "/usr/share/cups/data/default-testpage.pdf"], (o, c) => p.msg = c ? "The test page couldn’t be sent. Check that the printer is on." : "Test page sent.") } } }
        ListRow { visible: !p.list.length; icon: "print"; tint: "#5d6b78"; title: p.looking ? "Looking for printers" : "No printers found"; sub: "Turn the printer on and connect it by USB, or to the same Wi-Fi. Most printers from the last ten years appear by themselves." } }
    Txt { visible: p.msg; x: 8; text: p.msg; color: Theme.dim }
    Group { visible: p.jobs.length > 0; title: "Waiting to print"; Repeater { model: p.jobs; ListRow { required property string modelData; height: 56; title: modelData; Btn { height: 36; kind: "text"; text: "Cancel"; onClicked: Sys.run(["cancel", modelData], () => p.load()) } } } } }
