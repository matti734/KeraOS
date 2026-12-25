import QtQuick
import QtQuick.Effects
// The KeraOS clock: five shapes, three materials, any colour. Wide and stretched digits are drawn that way by the clock
// fonts (assets/make_clock_font.py), so lines keep their thickness at any size.
Item { id: c
    property date now: new Date()
    property var cfg: Sys.prefs.clock || ({})
    property real size: 200               // height of an ordinary line of text; the digits are 0.716 of it
    property real maxWidth: 1e6           // the clock shrinks to fit this
    property Item backdrop: null          // the screen-sized item behind the clock, used for glass
    property real originX: x              // position of this face inside the backdrop
    property real originY: y
    property color ink: cfg.color && cfg.color !== "auto" ? cfg.color : Theme.wallInk
    readonly property string shape: cfg.shape || "bold"
    readonly property string material: cfg.material || "solid"
    readonly property bool glass: material !== "solid"
    property real k: (cfg.scale || 1)
    readonly property bool tall: shape === "stretched"
    readonly property bool stacked: shape === "stacked"
    readonly property bool showDate: cfg.date !== false
    // what each shape starts with; Settings can change weight, width and height
    readonly property int weight: shape === "thin" ? 170 : cfg.weight || ({ bold: 800, wide: 700, stretched: 700, stacked: 850 })[shape] || 800
    readonly property real wide: cfg.width || 135
    readonly property real tallness: tall ? (cfg.height || 190) : 100
    readonly property real ends: cfg.round === false ? 0 : 100
    readonly property var axes: tall ? { "wght": Math.min(900, Math.max(200, weight)), "HGHT": tallness, "ROND": ends } : { "wght": weight, "wdth": shape === "wide" ? wide : 100, "ROND": ends }
    readonly property var lines: { const t = Qt.formatTime(now, cfg.h12 ? "h:mm" : "HH:mm"); return stacked ? t.split(":") : [t] }
    readonly property real px0: size * k * (shape === "wide" ? 0.82 : tall ? 1.02 : stacked ? 0.92 : 1)
    readonly property real px: Math.max(8, Math.round(px0 * Math.min(1, maxWidth / Math.max(1, measure.implicitWidth / 100 * px0))))
    readonly property real capH: px * 0.716 * tallness / 100
    readonly property real gap: px * 0.12
    implicitWidth: Math.max(face.width, showDate ? day.implicitWidth : 0); implicitHeight: (showDate ? day.height + dayGap : 0) + face.height
    width: implicitWidth; height: implicitHeight
    readonly property real dayGap: Math.max(6, size * k * 0.045)
    Text { id: day; visible: c.showDate; anchors.horizontalCenter: parent.horizontalCenter; text: c.now.toLocaleDateString(Qt.locale(), "dddd d MMMM"); color: c.ink; font.family: Theme.font; font.pixelSize: Math.max(13, c.size * c.k * 0.1); font.weight: Font.DemiBold }
    component Line: Text { font.family: c.tall ? "Kera Clock Tall" : "Kera Clock"; font.pixelSize: c.px; font.variableAxes: c.axes; renderType: Text.CurveRendering }
    Line { id: measure; visible: false; font.pixelSize: 100; text: c.lines.reduce((a, b) => b.length > a.length ? b : a, "") }
    // The digits in a box that fits them exactly, so nothing around them has to guess.
    component Digits: Item { id: ds; property color color: "black"; implicitWidth: dc.width; implicitHeight: dc.height; width: implicitWidth; height: implicitHeight
        Column { id: dc; spacing: c.gap; Repeater { model: c.lines; Item { required property string modelData; width: ln.implicitWidth; height: c.capH; anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined; Line { id: ln; text: parent.modelData; color: ds.color; y: c.capH - baselineOffset } } } } }
    readonly property int pad: Math.ceil(px * 0.04) // round digits reach a little past the line
    Item { id: face; anchors.horizontalCenter: parent.horizontalCenter; y: c.showDate ? day.height + c.dayGap : 0; width: solid.width; height: solid.height
        Digits { id: solid; opacity: c.glass ? 0 : 1; color: c.ink }
        Loader { active: c.glass; x: -c.pad; y: -c.pad; width: parent.width + 2 * c.pad; height: parent.height + 2 * c.pad
            sourceComponent: Item { id: g
                readonly property bool liquid: c.material === "liquid"; readonly property real rim: Math.max(1, c.px / 150)
                // a soft shadow lifts the glass off the wallpaper
                Item { id: sh; x: -40; y: -40; width: parent.width + 80; height: parent.height + 80; visible: false; layer.enabled: true; Digits { x: c.pad + 40; y: c.pad + 40; color: "#000000" } }
                MultiEffect { source: sh; x: -40; y: g.rim * 3 - 40; width: sh.width; height: sh.height; autoPaddingEnabled: false; blurEnabled: true; blurMax: 32; blur: 0.9; opacity: g.liquid ? 0.3 : 0.16 }
                // light catches the upper left edge
                Digits { x: c.pad - g.rim * 0.7; y: c.pad - g.rim * 0.7; color: g.liquid ? "#e6ffffff" : "#80ffffff" }
                Digits { x: c.pad + g.rim * 0.7; y: c.pad + g.rim * 0.7; color: g.liquid ? "#80ffffff" : "#26ffffff" }
                // the wallpaper seen through the digits
                Item { id: mk; anchors.fill: parent; visible: false; layer.enabled: true; Digits { x: c.pad; y: c.pad } }
                Item { id: behind; anchors.fill: parent; visible: false; clip: true; layer.enabled: true
                    Image { source: Theme.wallStill; asynchronous: true; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignBottom; sourceSize.width: 1280
                        width: c.backdrop ? c.backdrop.width : g.width; height: c.backdrop ? c.backdrop.height : g.height
                        x: c.backdrop ? c.pad - (c.originX + face.x) : 0; y: c.backdrop ? c.pad - (c.originY + face.y) : 0; scale: g.liquid ? 1.09 : 1 } }
                MultiEffect { anchors.fill: parent; source: behind; maskEnabled: true; maskSource: mk; maskThresholdMin: 0.5; maskSpreadAtMin: 1; autoPaddingEnabled: false
                    blurEnabled: true; blurMax: 48; blur: g.liquid ? 0.2 : 1; brightness: g.liquid ? 0.14 : 0.26; saturation: g.liquid ? 0.4 : -0.05 }
                Digits { x: c.pad; y: c.pad; color: Qt.alpha(c.ink, g.liquid ? 0.1 : 0.34) } } } } }
