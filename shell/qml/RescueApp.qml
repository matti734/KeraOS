import QtQuick
import QtQuick.Window
// Shown when the desktop keeps stopping.
Window { id: w; visible: true; visibility: Window.FullScreen; color: "#19120e"; title: "KeraOS"
    property string msg: ""; property bool busy: false; property var last: null
    Component.onCompleted: if (Sys.installed) Sys.run(["pkexec", "/usr/lib/keraos/kera-undo", "list"], o => { try { const d = JSON.parse(o); last = d.points[0] || null } catch (e) {} })
    Column { anchors.centerIn: parent; width: Math.min(640, w.width - 40); spacing: 12
        Logo { size: 84; forDark: true }
        Txt { width: parent.width; text: "The desktop keeps stopping"; color: "#fff4e8"; font.pixelSize: 36; font.weight: Font.Bold }
        Txt { width: parent.width; wrapMode: Text.Wrap; color: "#d3bdb0"; font.pixelSize: 16; text: w.msg || "Your files are safe. Start with the first option; if that doesn’t help, go back to before the last update." ; bottomPadding: 12 }
        component Way: Rectangle { id: y; property string icon; property string head; property string sub; signal go; width: parent.width; height: 84; radius: 26; color: ya.containsMouse ? "#6b2f00" : "#302721"; opacity: enabled ? 1 : 0.4; Sym { x: 24; anchors.verticalCenter: parent.verticalCenter; name: y.icon; size: 30; color: "#ff9d57" } Column { x: 74; anchors.verticalCenter: parent.verticalCenter; spacing: 3; Txt { text: y.head; color: "#fff4e8"; font.pixelSize: 18; font.weight: Font.DemiBold } Txt { text: y.sub; color: "#d3bdb0" } } MouseArea { id: ya; anchors.fill: parent; hoverEnabled: true; onClicked: y.go() } }
        Way { enabled: !w.busy; icon: "restart_alt"; head: "Start with the Original style"; sub: "Turns off extras and tries again"; onGo: { for (const k of ["style", "taskbar", "live", "widgets", "wallpaper", "clock"]) Sys.setPref(k, null); Sys.setPref("flat3d", true); Qt.quit() } }
        Way { visible: !!w.last; enabled: !w.busy; icon: "history"; head: "Go back to before the last update"; sub: w.last ? new Date(w.last.time * 1000).toLocaleString(Qt.locale(), "d MMMM, HH:mm") + ". Restarts the PC." : ""; onGo: { w.busy = true; w.msg = "Going back. The PC restarts by itself."; Sys.run(["pkexec", "/usr/lib/keraos/kera-undo", "restore", w.last.id], (o, c) => { if (c) { w.busy = false; w.msg = "That didn’t work. Restart and choose “Go back to an earlier KeraOS” in the start menu of the PC." } else Sys.detach(["systemctl", "reboot"]) }) } }
        Way { enabled: !w.busy; icon: "terminal"; head: "Open the Terminal"; sub: "If you know what to fix"; onGo: Sys.detach(["konsole"]) }
        Way { enabled: !w.busy; icon: "power_settings_new"; head: "Restart"; sub: "Sometimes that’s all it takes"; onGo: Sys.detach(["systemctl", "reboot"]) } } }
