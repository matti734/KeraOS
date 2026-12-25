import QtQuick
import QtQuick.Shapes
// The ring around a face or avatar: turns while the camera looks, fills while a face is learned, closes when it's you.
Item { id: r; property string state_: "off" /* off, look, ok, no */; property real done: -1; property color ink: Theme.vivid; opacity: state_ === "off" ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 220 } }
    property real sweep: state_ === "ok" ? 360 : done >= 0 ? Math.max(4, done * 360) : 82; Behavior on sweep { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
    readonly property color c: state_ === "no" ? "#ff5a4d" : state_ === "ok" ? "#4cc46a" : ink
    Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: "transparent"; strokeColor: Qt.alpha(r.c, 0.22); strokeWidth: 4; PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.width / 2 - 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
        ShapePath { fillColor: "transparent"; strokeColor: r.c; strokeWidth: 4; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.width / 2 - 2; radiusY: radiusX; startAngle: -90; sweepAngle: r.sweep } }
        RotationAnimation on rotation { running: r.state_ === "look" && r.done < 0; from: 0; to: 360; duration: 1100; loops: Animation.Infinite; onRunningChanged: if (!running) parent.rotation = 0 } } }
