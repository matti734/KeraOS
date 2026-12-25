import QtQuick
import QtQml.Models
// Creates its component on demand. With "want" bound it unloads a while after want turns false;
// linger 0 keeps it once built.
Instantiator { id: r; property bool want: false; property int linger: 20000; property Component sourceComponent
    active: false; delegate: sourceComponent
    function get() { active = true; if (linger > 0 && !want) drop.restart(); return object }
    onWantChanged: if (want) { drop.stop(); active = true } else if (linger > 0) drop.restart()
    Component.onCompleted: if (want) active = true
    property Timer drop: Timer { interval: r.linger; onTriggered: if (!r.want) { r.active = false; tidy.restart() } }
    property Timer tidy: Timer { interval: 1500; onTriggered: { gc(); Surface.trim() } } }
