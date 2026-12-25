import QtQuick
import QtQuick.Effects
Item { id: r; property Item src; property real r: 16; MultiEffect { anchors.fill: parent; source: r.src; maskEnabled: true; maskSource: m; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } Item { id: m; anchors.fill: parent; visible: false; layer.enabled: true; Rectangle { anchors.fill: parent; radius: r.r } } }
