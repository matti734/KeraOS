import QtQuick
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    property var flat: []; property var win: []; property string busy: ""
    function load() { Sys.run(["flatpak", "list", "--user", "--app", "--columns=application,name,version,size"], o => flat = o.trim().split("\n").filter(x => x).map(l => l.split("\t"))) }
    function loadWin() { Sys.run(["/usr/lib/keraos/run-windows", "--list"], o => { try { win = JSON.parse(o) } catch (e) { win = [] } }) }
    Component.onCompleted: { load(); loadWin() }
    Btn { width: parent.width; height: 52; icon: "storefront"; text: "Get more apps in the Store"; onClicked: Sys.detach(["kera-app", "store"]) }
    Group { title: "From the Store"
        Repeater { model: p.flat; ListRow { required property var modelData; title: modelData[1]; sub: [modelData[2], modelData[3]].filter(x => x).join(" · ")
            Btn { height: 36; kind: "tonal"; text: p.busy === modelData[0] ? "Removing…" : "Remove"; enabled: !p.busy; onClicked: { p.busy = modelData[0]; Sys.run(["flatpak", "uninstall", "--user", "-y", "--noninteractive", modelData[0]], () => { p.busy = ""; p.load(); Sys.run(["kbuildsycoca6"], () => Apps.reload()) }) } } } }
        ListRow { visible: !p.flat.length; title: "Nothing installed from the Store yet" } }
    Group { title: "Windows apps"
        Repeater { model: p.win; ListRow { id: wr; required property var modelData; title: modelData.name; sub: (modelData.engine === "proton" ? "Proton" : "Wine") + " \u00b7 " + modelData.size + (modelData.offline ? " \u00b7 no internet" : "")
            Btn { height: 36; kind: "text"; text: wr.modelData.engine === "proton" ? "Use Wine" : "Use Proton"; onClicked: Sys.run(["/usr/lib/keraos/run-windows", "--engine", wr.modelData.id, wr.modelData.engine === "proton" ? "wine" : "proton"], () => p.loadWin()) }
            Btn { height: 36; kind: "text"; text: wr.modelData.offline ? "Allow internet" : "Block internet"; onClicked: Sys.run(["/usr/lib/keraos/run-windows", "--internet", wr.modelData.id, wr.modelData.offline ? "on" : "off"], () => p.loadWin()) }
            Btn { height: 36; kind: "tonal"; text: "Remove"; enabled: !p.busy; onClicked: { p.busy = wr.modelData.id; Sys.run(["/usr/lib/keraos/run-windows", "--remove", wr.modelData.id], () => { p.busy = ""; p.loadWin(); Sys.run(["kbuildsycoca6"], () => Apps.reload()) }) } } } }
        ListRow { visible: !p.win.length; title: "No Windows apps yet"; sub: "Double-click an .exe in Files. Games run with Proton, everything else with Wine. Each one runs in its own space and only sees the \u201cWindows Files\u201d folder in your Home." } }
    Group { title: "All apps"; Repeater { model: Apps.list; ListRow { required property var modelData; height: 56; title: modelData.name; sub: modelData.comment; link: true; onClicked: Apps.launch(modelData.id) } } } }
