import QtQuick
NumberAnimation { property string kind: "spatial"; duration: Math.round((kind === "fast" ? 320 : kind === "slow" ? 620 : kind === "exit" ? 200 : kind === "smooth" ? 420 : 460) * Theme.speed)
    easing.type: Easing.BezierSpline; easing.bezierCurve: kind === "fast" ? Theme.fast : kind === "slow" ? Theme.slow : kind === "exit" ? Theme.exit : kind === "smooth" ? Theme.smooth : Theme.spatial }
