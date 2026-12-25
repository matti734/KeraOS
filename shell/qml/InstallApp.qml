import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
AppWindow { id: w; width: Math.min(760, Screen.width - 32); height: Math.min(660, Screen.height - 124); minimumWidth: 560; minimumHeight: 440; title: "Install KeraOS"
    property bool agreed: false; property bool running: false; property string msg: ""
    readonly property var risks: [
        ["delete_forever", "It can erase your drive", "“Erase disk” removes Windows and every file on the drive you pick. There is no undo. Check the drive name and size before you continue."],
        ["splitscreen", "Installing next to Windows can still go wrong", "Shrinking the Windows partition can damage it, especially after a crash or with Fast Startup on. Turn Fast Startup off, shut Windows down fully and back up first."],
        ["key", "BitLocker", "If your drive is encrypted, Windows may ask for its recovery key after the install. Save that key (or turn BitLocker off) before you start."],
        ["memory", "Your drive may not show up", "Dell laptops such as the Latitude 5520 often ship in “RAID On” mode. If no drive appears, you’d have to switch to AHCI in the BIOS, and that can stop the existing Windows from starting."],
        ["rocket_launch", "Startup settings change", "KeraOS adds its boot loader and becomes the first thing that starts. It uses the EFI\\debian folder, so it would overwrite a real Debian installed on the same machine."],
        ["power_off", "Power loss", "Turning off or unplugging during the install can leave the computer unable to start. Plug in the charger."],
        ["lock_open", "No disk encryption", "Your files are not encrypted. Anyone with the drive can read them, and the lock screen does not protect against that."],
        ["bug_report", "This is a beta", "KeraOS 2 is built on Debian 14, which isn’t finished yet. The installer works in our tests on virtual PCs, but few real ones have tried it. Don’t install it on a computer you can’t afford to reset."],
        ["usb", "Before you start", "Back up your files to another drive, and make a Windows recovery USB if you want a way back."]]
    // on a low screen the dock makes room for the installer's buttons
    function room(on) { Sys.detach(["gdbus", "call", "--session", "--dest", "org.keraos.shell", "--object-path", "/Shell", "--method", "org.keraos.Shell.stepAside", on ? "true" : "false"]) }
    Component.onDestruction: if (running) room(false)
    function go() { running = true; room(true); msg = ""; Sys.run(["/usr/lib/keraos/kera-install", Theme.dark ? "dark" : "light", "" + Math.round(Screen.height)], (o, c) => { running = false; room(false); if (c) msg = "The installer closed without finishing. Nothing more is running." }) }
    Flickable { anchors { left: parent.left; right: parent.right; top: parent.top; bottom: foot.top; margins: 20; bottomMargin: 12 } contentHeight: col.height; clip: true; ScrollBar.vertical: ScrollBar {}
        Column { id: col; width: parent.width - 8; spacing: 12
            Row { spacing: 14; Logo { size: 48; forDark: Theme.dark; anchors.verticalCenter: parent.verticalCenter }
                Column { anchors.verticalCenter: parent.verticalCenter; Txt { text: "Install KeraOS to this computer"; font.pixelSize: 22; font.weight: Font.Bold } Txt { text: "Read the risks first."; color: Theme.dim } } }
            Group { Repeater { model: w.risks; ListRow { required property var modelData; icon: modelData[0]; title: modelData[1]; sub: modelData[2] } } } } }
    Column { id: foot; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 20 } spacing: 10
        Row { spacing: 12; Toggle { checked: w.agreed; onToggled: v => w.agreed = v; anchors.verticalCenter: parent.verticalCenter } Txt { anchors.verticalCenter: parent.verticalCenter; text: "I have a backup and I understand the risks"; font.weight: Font.DemiBold } }
        Btn { width: parent.width; height: 52; icon: "download"; text: Sys.installed ? "KeraOS is already installed" : w.running ? "Installer is open" : "Open the installer"; enabled: w.agreed && !w.running && !Sys.installed; onClicked: w.go() }
        Txt { visible: w.msg; text: w.msg; color: Theme.dim; font.pixelSize: 13 } } }
