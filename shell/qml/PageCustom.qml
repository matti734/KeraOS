import QtQuick
// Colours, shapes, motion and pointer.
Column { width: parent ? parent.width : 0; spacing: 18
    Section { title: "Accent colour"
        Swatches { width: parent.width; value: Theme.accentId; model: Theme.accents.map(a => [a.id, a.c]); onPicked: v => Sys.setPref("accent", v) } }
    Section { title: "Corners"
        Chips { width: parent.width; value: Theme.round; model: [[0.15, "Square"], [0.6, "Soft"], [1, "Round"], [1.35, "Extra round"]]; onPicked: v => Sys.setPref("roundness", v) } }
    Section { title: "Animation speed"
        Chips { width: parent.width; value: Sys.prefs.reduceMotion ? 0 : (Sys.prefs.animSpeed || 1); model: [[0, "Off"], [1.6, "Snappy"], [1, "Normal"], [0.65, "Relaxed"], [0.4, "Slow motion"]]
            onPicked: v => { Sys.setPref("reduceMotion", v === 0); if (v) Sys.setPref("animSpeed", v); Sys.detach(["/usr/lib/keraos/window-effects", "speed", String(v ? 1 / v : 0)]) } } }
    Group { title: "Window effects"
        ListRow { icon: "waves"; title: "Wobbly windows"; sub: "Windows bend while you drag them"; toggle: true; checked: !!Sys.prefs.wobbly; onToggled: v => { Sys.setPref("wobbly", v); Sys.detach(["/usr/lib/keraos/window-effects", "wobbly", v ? "1" : "0"]) } }
        ListRow { icon: "airwave"; title: "Genie minimise"; sub: "Windows pour into the taskbar instead of shrinking"; toggle: true; checked: !!Sys.prefs.genie; onToggled: v => { Sys.setPref("genie", v); Sys.detach(["/usr/lib/keraos/window-effects", "genie", v ? "1" : "0"]) } } }
    Section { title: "Pointer"
        Chips { width: parent.width; value: Sys.prefs.cursor || "KeraCursor"; model: [["KeraCursor", "KeraOS black"], ["breeze_cursors", "Classic"]]; onPicked: v => { Sys.setPref("cursor", v); Sys.detach(["/usr/lib/keraos/window-effects", "cursor", v, String(Sys.prefs.cursorSize || 32)]) } }
        Chips { width: parent.width; value: Sys.prefs.cursorSize || 32; model: [[24, "Small"], [32, "Medium"], [48, "Large"], [64, "Huge"]]; onPicked: v => { Sys.setPref("cursorSize", v); Sys.detach(["/usr/lib/keraos/window-effects", "cursor", Sys.prefs.cursor || "KeraCursor", String(v)]) } }
        Txt { width: parent.width; wrapMode: Text.Wrap; text: "Apps that are already open pick up a new pointer after you reopen them."; color: Theme.dim; font.pixelSize: 12 } } }
