import QtQuick
import QtQuick.Shapes
// Filled line chart of the last 60 samples.
Item { id: g; property var values: []; property real max: 100; property color line: Theme.primary; clip: true
    readonly property var pts: values.map((v, i) => Qt.point(i / Math.max(1, values.length - 1) * width, height - 2 - Math.min(1, v / Math.max(1e-6, max)) * (height - 6)))
    Repeater { model: 3; Rectangle { required property int index; y: g.height * (index + 1) / 4; width: g.width; height: 1; color: Theme.outline; opacity: 0.4 } }
    Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: Qt.rgba(g.line.r, g.line.g, g.line.b, 0.2); PathPolyline { path: g.pts.length ? [Qt.point(0, g.height)].concat(g.pts, [Qt.point(g.width, g.height), Qt.point(0, g.height)]) : [] } }
        ShapePath { strokeWidth: 2.5; strokeColor: g.line; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; PathPolyline { path: g.pts } } } }
