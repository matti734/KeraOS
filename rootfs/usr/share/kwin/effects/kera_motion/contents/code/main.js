"use strict";
// Windows grow out of the taskbar, and fall back into their icon when minimised or closed. Width and height don't move in
// step: one leads and the other follows, which reads as something soft instead of a picture being resized.
class KeraMotion {
    constructor() {
        effects.windowAdded.connect(w => this.added(w));
        effects.windowClosed.connect(w => this.closed(w));
        effect.animationEnded.connect(w => { if (w && w.keraAnim) { delete w.keraAnim; delete w.keraDir; } });
        for (const w of effects.stackingOrder) this.watch(w);
    }
    ok(w) { return w && w.managed && !w.popupWindow && !w.lockScreen && !w.outline && (w.normalWindow || w.dialog) && !effects.hasActiveFullScreenEffect; }
    popup(w) { return w && w.popupWindow && !w.lockScreen && !w.outline && !w.specialWindow && !w.tooltip && w.width > 24 && w.height > 24 && !effects.hasActiveFullScreenEffect; }
    genie() { return effects.isEffectLoaded("magiclamp"); } // it draws minimising itself
    watch(w) { w.minimizedChanged.connect(() => w.minimized ? this.min(w) : this.unmin(w)); }
    stop(w) { if (w.keraAnim) { cancel(w.keraAnim); delete w.keraAnim; delete w.keraDir; } }
    target(w) {
        const g = w.geometry, i = w.iconGeometry, s = effects.virtualScreenGeometry;
        if (i && i.width > 0) return { x: i.x + i.width / 2 - (g.x + g.width / 2), y: i.y + i.height / 2 - (g.y + g.height / 2), kx: Math.max(0.03, i.width / g.width), ky: Math.max(0.03, i.height / g.height) };
        return { x: 0, y: Math.max(80, s.height - (g.y + g.height / 2)) * 0.55, kx: 0.3, ky: 0.3 };
    }
    added(w) {
        if (this.popup(w)) {
            if (!w.visible) return;
            animate({ window: w, duration: animationTime(210), curve: QEasingCurve.OutQuint, animations: [
                { type: Effect.Scale, from: { value1: 0.94, value2: 0.86 }, to: { value1: 1, value2: 1 } }, { type: Effect.Translation, from: { value1: 0, value2: -Math.min(16, w.height * 0.07) }, to: { value1: 0, value2: 0 } },
                { type: Effect.Opacity, from: 0, to: 1, duration: animationTime(110), curve: QEasingCurve.OutQuad } ] });
            return;
        }
        this.watch(w);
        if (!this.ok(w) || !w.visible) return;
        this.stop(w);
        if (w.dialog) {
            w.keraAnim = animate({ window: w, duration: animationTime(360), curve: QEasingCurve.OutQuint, animations: [
                { type: Effect.Scale, from: { value1: 0.90, value2: 0.80 }, to: { value1: 1, value2: 1 } }, { type: Effect.Translation, from: { value1: 0, value2: -34 }, to: { value1: 0, value2: 0 } }, { type: Effect.Opacity, from: 0, to: 1, duration: animationTime(150), curve: QEasingCurve.OutQuad } ] });
            return;
        }
        const t = this.target(w);
        w.keraAnim = animate({ window: w, duration: animationTime(460), curve: QEasingCurve.OutExpo, animations: [
            { type: Effect.Scale, from: { value1: 0.62, value2: 0.44 }, to: { value1: 1, value2: 1 } }, { type: Effect.Translation, from: { value1: t.x * 0.42, value2: t.y * 0.50 }, to: { value1: 0, value2: 0 } },
            { type: Effect.Opacity, from: 0, to: 1, duration: animationTime(170), curve: QEasingCurve.OutQuad } ] });
    }
    closed(w) {
        if (this.popup(w) && w.visible) { animate({ window: w, duration: animationTime(110), curve: QEasingCurve.OutQuad, animations: [ { type: Effect.Opacity, to: 0 }, { type: Effect.Scale, to: { value1: 0.98, value2: 0.95 } } ] }); return; }
        if (!this.ok(w) || !w.visible || w.skipsCloseAnimation) return;
        this.stop(w);
        w.keraAnim = animate({ window: w, duration: animationTime(250), curve: QEasingCurve.InOutCubic, animations: [ { type: Effect.Scale, to: { value1: 0.86, value2: 0.74 } }, { type: Effect.Translation, to: { value1: 0, value2: 30 } }, { type: Effect.Opacity, to: 0, duration: animationTime(210), curve: QEasingCurve.InQuad } ] });
    }
    // Pressing minimise and restore quickly turns the running animation around instead of starting over.
    turn(w, dir) { if (!w.keraAnim || !w.keraDir) return false; return redirect(w.keraAnim, w.keraDir === dir ? Effect.Forward : Effect.Backward); }
    min(w) {
        if (!this.ok(w) || this.genie()) return; if (this.turn(w, "min")) return; const t = this.target(w); this.stop(w);
        w.keraDir = "min";
        w.keraAnim = animate({ window: w, duration: animationTime(400), curve: QEasingCurve.InOutQuart, animations: [ { type: Effect.Scale, from: { value1: 1, value2: 1 }, to: { value1: t.kx, value2: t.ky } }, { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: { value1: t.x, value2: t.y }, curve: QEasingCurve.InOutCubic }, { type: Effect.Opacity, from: 1, to: 0, curve: QEasingCurve.InExpo } ] });
    }
    unmin(w) {
        if (!this.ok(w) || this.genie()) return; if (this.turn(w, "unmin")) return; const t = this.target(w); this.stop(w);
        w.keraDir = "unmin";
        w.keraAnim = animate({ window: w, duration: animationTime(460), curve: QEasingCurve.OutExpo, animations: [ { type: Effect.Scale, from: { value1: t.kx, value2: t.ky }, to: { value1: 1, value2: 1 } }, { type: Effect.Translation, from: { value1: t.x, value2: t.y }, to: { value1: 0, value2: 0 } }, { type: Effect.Opacity, from: 0, to: 1, duration: animationTime(160), curve: QEasingCurve.OutQuad } ] });
    }
}
new KeraMotion();
