import QtQuick
import QtQuick.Shapes
// Slowly drifting orange light. Only animates while it is visible.
Rectangle { id: b; clip: true
    gradient: Gradient { GradientStop { position: 0; color: "#ff8a2a" } GradientStop { position: 1; color: "#a8300a" } }
    Repeater { model: [{ c: "#ffd27a", d: 620, ax: 0.0, ay: 0.0, bx: 0.7, by: 0.3, t: 9000 }, { c: "#ff4d1f", d: 700, ax: 0.8, ay: 0.7, bx: 0.1, by: 0.5, t: 12000 },
                       { c: "#ffab40", d: 520, ax: 0.2, ay: 0.9, bx: 0.8, by: 0.1, t: 10500 }, { c: "#e0246a", d: 460, ax: 0.9, ay: 0.1, bx: 0.3, by: 0.95, t: 14000 }]
        Shape { id: s; required property var modelData; width: modelData.d; height: width; property real k: 0
            x: (modelData.ax + (modelData.bx - modelData.ax) * k) * b.width - width / 2
            y: (modelData.ay + (modelData.by - modelData.ay) * k) * b.height - height / 2
            SequentialAnimation on k { running: b.visible; loops: Animation.Infinite
                NumberAnimation { from: 0; to: 1; duration: s.modelData.t; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1; to: 0; duration: s.modelData.t; easing.type: Easing.InOutSine } }
            ShapePath { strokeWidth: -1
                fillGradient: RadialGradient { centerX: s.width / 2; centerY: s.width / 2; focalX: centerX; focalY: centerY; centerRadius: s.width / 2
                    GradientStop { position: 0; color: Qt.alpha(s.modelData.c, 0.95) } GradientStop { position: 1; color: Qt.alpha(s.modelData.c, 0) } }
                PathAngleArc { centerX: s.width / 2; centerY: s.width / 2; radiusX: s.width / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } } } } }
