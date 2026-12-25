import QtQuick
import QtQuick.Window
import "calc.js" as C
AppWindow { id: w; width: 340; height: 520; minimumWidth: 300; minimumHeight: 460; title: "Calculator"
    property string expr: ""; property string done: ""; property var history: []
    readonly property var live: C.evaluate(expr)
    function press(k) {
        if (k === "C") { expr = ""; done = "" }
        else if (k === "⌫") { expr = expr.slice(0, -1); done = "" }
        else if (k === "=") { if (live === null) { done = expr ? "Can’t work that out" : ""; return } const r = C.show(live); history = [expr + " = " + r].concat(history).slice(0, 20); done = expr; expr = r; pop.restart() }
        else { if (done && "+−×÷%".indexOf(k) < 0) expr = ""; done = ""; if (expr.length < 60) expr += k } }
    Item { anchors.fill: parent; focus: true
        Keys.onPressed: e => { const map = { "*": "×", "x": "×", "/": "÷", "-": "−", ",": "." }; const t = map[e.text] || e.text
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.text === "=") w.press("=")
            else if (e.key === Qt.Key_Backspace) w.press("⌫"); else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Delete) w.press("C")
            else if (t && "0123456789.+−×÷%()".indexOf(t) >= 0) w.press(t); else return
            e.accepted = true }
        Column { x: 20; width: parent.width - 40; y: 8; spacing: 2
            Txt { width: parent.width; height: 22; horizontalAlignment: Text.AlignRight; text: w.done || (w.history[0] || ""); color: Theme.dim; elide: Text.ElideLeft }
            Txt { id: big; width: parent.width; height: 70; horizontalAlignment: Text.AlignRight; text: w.expr || "0"; font.pixelSize: 52; font.weight: Font.Bold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 22; elide: Text.ElideLeft; transformOrigin: Item.Right }
            Txt { width: parent.width; height: 24; horizontalAlignment: Text.AlignRight; text: w.live !== null && /[+−×÷%(]/.test(w.expr.slice(1)) ? "= " + C.show(w.live) : ""; color: Theme.primary; font.pixelSize: 17; font.weight: Font.DemiBold } }
        Anim { id: pop; target: big; property: "scale"; from: 1.18; to: 1; kind: "fast" }
        Grid { id: g; x: 14; y: 140; width: parent.width - 28; height: parent.height - 154; columns: 4; spacing: 8
            Repeater { model: ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "%", "0", ".", "="]
                Rectangle { id: b; required property string modelData; readonly property bool op: "÷×−+".indexOf(modelData) >= 0; readonly property bool aux: "C()".indexOf(modelData) >= 0
                    width: (g.width - 24) / 4; height: (g.height - 32) / 5; radius: m.pressed ? 14 * Theme.round : Math.min(width, height) / 2 * Theme.round
                    color: modelData === "=" ? Theme.primary : op ? Theme.primaryC : aux ? Theme.highest : Theme.container; scale: m.pressed ? 0.93 : 1
                    Behavior on radius { Anim { kind: "fast" } } Behavior on scale { Anim { kind: "fast" } }
                    Txt { anchors.centerIn: parent; text: b.modelData; font.pixelSize: 24; font.weight: Font.DemiBold; color: b.modelData === "=" ? Theme.inkPrimary : b.op ? Theme.inkPrimaryC : Theme.text }
                    MouseArea { id: m; anchors.fill: parent; onClicked: w.press(b.modelData) } } } } } }
