import QtQuick
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    property var mounts: []; property var folders: []
    Component.onCompleted: {
        Sys.run(["df", "-h", "--output=target,size,used,avail,pcent", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "efivarfs"], o => mounts = o.trim().split("\n").slice(1).map(l => l.trim().split(/\s+/)))
        Sys.run(["sh", "-c", "cd \"$HOME\" && for d in Documents Downloads Pictures Videos Music .local/share/Trash .local/share/flatpak; do [ -d $d ] && du -sh $d; done; true"], o => folders = o.trim().split("\n").filter(x => x).map(l => l.split("\t"))) }
    Group { title: "Drives"; Repeater { model: p.mounts; ListRow { required property var modelData; icon: "hard_drive"; title: modelData[0] === "/" ? "System" : modelData[0]; sub: modelData[2] + " used of " + modelData[1] + " (" + modelData[4] + ")"; value: modelData[3] + " free" } } }
    Txt { visible: !Sys.installed; x: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 13; text: "KeraOS is running live: the system drive is held in memory and is cleared at shutdown." }
    Group { title: "Your folders"; Repeater { model: p.folders; ListRow { required property var modelData; height: 56; title: modelData[1].replace(".local/share/Trash", "Trash").replace(".local/share/flatpak", "Store apps"); value: modelData[0] } } } }
