import QtQuick
// Put it inside a card that opens lower on a page: the page glides until the card is in view.
Item { id: r; property Item card: parent
    NumberAnimation { id: glide; property: "contentY"; duration: 420; easing.type: Easing.OutCubic }
    function go() { if (!card.visible) return; let f = card.parent; while (f && f.contentY === undefined) f = f.parent; if (!f) return; const y = card.mapToItem(f.contentItem, 0, 0).y; if (y + card.height > f.contentY + f.height || y < f.contentY) { glide.target = f; glide.to = Math.max(0, Math.min(y - 20, y + card.height + 24 - f.height)); glide.restart() } }
    Connections { target: r.card; function onVisibleChanged() { Qt.callLater(r.go) } function onHeightChanged() { Qt.callLater(r.go) } } }
