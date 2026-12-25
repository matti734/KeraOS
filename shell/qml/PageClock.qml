import QtQuick
Column { id: p; width: parent ? parent.width : 0; spacing: 18
    readonly property var cfg: Sys.prefs.clock || ({})
    function set(k, v) { const c = Object.assign({}, cfg); c[k] = v; Sys.setPref("clock", c) }
    property date now: new Date()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: p.now = new Date() }
    Item { id: stage; width: parent.width; height: 330
        Item { id: scene; anchors.fill: parent; layer.enabled: true; visible: false; Wall { anchors.fill: parent } }
        Rounded { anchors.fill: parent; src: scene; r: 32 * Theme.round }
        ClockFace { id: face; x: (parent.width - width) / 2; y: (parent.height - height) / 2; now: p.now; size: p.cfg.shape === "stacked" ? 130 : p.cfg.shape === "stretched" ? 135 : 150; maxWidth: stage.width - 80; backdrop: stage; originX: x; originY: y; k: 1 } }
    Section { title: "Shape"; Chips { width: parent.width; value: p.cfg.shape || "bold"; model: [["bold", "Bold"], ["thin", "Thin"], ["wide", "Wide"], ["stretched", "Stretched"], ["stacked", "Stacked"]]; onPicked: v => { const c = Object.assign({}, p.cfg); c.shape = v; delete c.weight; Sys.setPref("clock", c) } } }
    readonly property string shape: cfg.shape || "bold"
    component Tune: Item { id: tn; property string label; property real from; property real to; property real now; property string key; width: parent.width; height: 48
        Txt { width: 90; height: parent.height; text: tn.label; font.weight: Font.Medium }
        Slid { x: 98; thick: 24; width: parent.width - 98; anchors.verticalCenter: parent.verticalCenter; value: (tn.now - tn.from) / (tn.to - tn.from); onMoved: v => p.set(tn.key, Math.round(tn.from + v * (tn.to - tn.from))) } }
    Section { title: "Fine tuning"; visible: p.shape !== "thin"
        Tune { label: "Thickness"; from: 200; to: 900; key: "weight"; now: face.weight }
        Tune { visible: p.shape === "wide"; label: "Width"; from: 105; to: 151; key: "width"; now: face.wide }
        Tune { visible: p.shape === "stretched"; label: "Height"; from: 110; to: 300; key: "height"; now: face.tallness } }
    Section { title: "Material"; Chips { width: parent.width; value: p.cfg.material || "solid"; model: [["solid", "Solid"], ["frosted", "Frosted glass"], ["liquid", "Liquid glass"]]; onPicked: v => p.set("material", v) } }
    Section { title: "Colour"; Swatches { width: parent.width; value: p.cfg.color || "auto"; model: [["auto", "#ffe2cc"], ["#ffffff", "#ffffff"], ["#111111", "#111111"], ["#ff8a3c", "#ff8a3c"], ["#ffd166", "#ffd166"], ["#ff6b81", "#ff6b81"], ["#b794ff", "#b794ff"], ["#6ab7ff", "#6ab7ff"], ["#63e6be", "#63e6be"]]; onPicked: v => p.set("color", v) } }
    Section { title: "Size on the lock screen"; Chips { width: parent.width; value: p.cfg.scale || 1; model: [[0.7, "Small"], [1, "Normal"], [1.2, "Large"]]; onPicked: v => p.set("scale", v) } }
    Group { ListRow { icon: "rounded_corner"; title: "Round ends"; toggle: true; checked: p.cfg.round !== false; onToggled: v => p.set("round", v) }
        ListRow { icon: "calendar_today"; title: "Show the date"; toggle: true; checked: p.cfg.date !== false; onToggled: v => p.set("date", v) }
        ListRow { icon: "schedule"; title: "12-hour clock"; toggle: true; checked: !!p.cfg.h12; onToggled: v => p.set("h12", v) }
        ListRow { icon: "crop_square"; title: "Card behind the desktop clock"; toggle: true; checked: p.cfg.card !== false; onToggled: v => p.set("card", v) } } }
