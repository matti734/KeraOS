import QtQuick
import QtQuick.Window
GlassWindow { id: w; property var shell; width: 400; height: 460
    Component.onCompleted: Surface.layer(w, "kera-toasts", 3, 1 | 8, 0, 0)
    ListModel { id: m }
    function push(n) { for (let i = 0; i < m.count; i++) if (m.get(i).nid === n.id && n.id) m.remove(i--); m.insert(0, { nid: n.id, title: String(n.title), body: String(n.body || "").replace(/<[^>]*>/g, ""), icon: n.icon || "application-x-executable", acts: JSON.stringify(n.actions || []), ms: n.timeout > 0 ? Math.max(3000, n.timeout) : 6000 }); if (m.count > 3) m.remove(3, m.count - 3); visible = true }
    function gone() { if (!m.count) visible = false }
    onAfterAnimating: { let b = 1; for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (it) b = Math.max(b, it.y + it.height) } if (b !== _b) { _b = b; Surface.mask(w, [0, 0, 400, b + 14]) } }
    property real _b: 0
    Column { x: 12; y: 12; width: 376; spacing: 8; move: Transition { Anim { property: "y" } }
        Repeater { id: rep; model: m
            Glass { id: c; required property int index; required property var model; readonly property var acts: JSON.parse(model.acts); width: 376; height: bc.height + 28; radius: 26; property real tx: 420; property real k: 0.72; scale: k; transformOrigin: Item.Right; transform: Translate { x: c.tx }
                Component.onCompleted: { xin.start() }
                ParallelAnimation { id: xin; Anim { target: c; property: "tx"; to: 0 } Anim { target: c; property: "k"; to: 1; kind: "slow" } }
                function leave() { xo.start() }
                SequentialAnimation { id: xo; ParallelAnimation { Anim { target: c; property: "tx"; to: 420; kind: "exit" } Anim { target: c; property: "k"; to: 0.86; kind: "exit" } } ScriptAction { script: { const ww = w; m.remove(c.index); ww.gone() } } }
                Timer { interval: c.model.ms; running: !hh.hovered; onTriggered: c.leave() } HoverHandler { id: hh }
                DragHandler { xAxis.minimum: 0; yAxis.enabled: false; target: null; onTranslationChanged: if (active) { c.tx = Math.max(0, translation.x); c.k = 1 - Math.min(0.06, c.tx / 3000) } onActiveChanged: if (!active) { if (c.tx > 90) c.leave(); else xin.start() } }
                TapHandler { onTapped: { if (c.acts.indexOf("default") >= 0) Notify.invoke(c.model.nid, "default"); c.leave() } }
                AppIcon { x: 14; y: 14; size: 40; icon: c.model.icon; SequentialAnimation on scale { PauseAnimation { duration: Math.round(120 * Theme.speed) } Anim { from: 0.4; to: 1; kind: "slow" } } }
                Column { id: bc; x: 66; y: 13; width: parent.width - 82; spacing: 2; Txt { width: parent.width; text: c.model.title; font.weight: Font.DemiBold } Txt { width: parent.width; visible: text; text: c.model.body; wrapMode: Text.Wrap; maximumLineCount: 3; font.pixelSize: 13; color: Theme.dim }
                    Row { spacing: 6; visible: ar.count > 0; topPadding: 6; Repeater { id: ar; model: { const o = []; for (let i = 0; i + 1 < c.acts.length; i += 2) if (c.acts[i] !== "default" && c.acts[i + 1]) o.push([c.acts[i], c.acts[i + 1]]); return o } Btn { required property var modelData; height: 34; kind: "tonal"; text: modelData[1]; onClicked: { Notify.invoke(c.model.nid, modelData[0]); c.leave() } } } } } } } } }
