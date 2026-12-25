"use strict";
// Windows grow out of the taskbar, and fall back into their icon when minimised or closed.
class KeraMotion {
    constructor() {
        effects.windowAdded.connect(w => this.added(w));
        effects.windowClosed.connect(w => this.closed(w));
        effect.animationEnded.connect(w => { if (w && w.keraAnim) { delete w.keraAnim; delete w.keraDir; } });
        for (const w of effects.stackingOrder) this.watch(w);
    }
    ok(w) { return w && w.managed && !w.popupWindow && !w.lockScreen && !w.outline && (w.normalWindow || w.dialog) && !effects.hasActiveFullScreenEffect; }
    genie() { return effects.isEffectLoaded("magiclamp"); } // it draws minimising itself
    watch(w) { w.minimizedChanged.connect(() => w.minimized ? this.min(w) : this.unmin(w)); }
    roles(w, on) { w.setData(Effect.WindowForceBlurRole, on ? true : null); w.setData(Effect.WindowForceBackgroundContrastRole, on ? true : null); }
    stop(w) { if (w.keraAnim) { cancel(w.keraAnim); delete w.keraAnim; delete w.keraDir; } }
    target(w) {
        const g = w.geometry, i = w.iconGeometry, s = effects.virtualScreenGeometry;
        if (i && i.width > 0) return { x: i.x + i.width / 2 - (g.x + g.width / 2), y: i.y + i.height / 2 - (g.y + g.height / 2), k: Math.max(0.04, i.width / g.width) };
        return { x: 0, y: Math.max(80, s.height - (g.y + g.height / 2)) * 0.55, k: 0.35 };
    }
    added(w) {
        this.watch(w);
        if (!this.ok(w) || !w.visible) return;
        const t = w.dialog ? { x: 0, y: 30, k: 0.8 } : this.target(w);
        this.stop(w);
        w.keraAnim = animate({ window: w, duration: animationTime(380), curve: QEasingCurve.OutQuint, animations: [
            { type: Effect.Scale, from: w.dialog ? 0.88 : 0.72, to: 1 }, { type: Effect.Translation, from: { value1: t.x * 0.35, value2: t.y * 0.35 }, to: { value1: 0, value2: 0 } },
            { type: Effect.Opacity, from: 0, to: 1, duration: animationTime(180), curve: QEasingCurve.OutQuad } ] });
    }
    closed(w) {
        if (!this.ok(w) || !w.visible || w.skipsCloseAnimation) return;
        this.stop(w);
        w.keraAnim = animate({ window: w, duration: animationTime(230), curve: QEasingCurve.InCubic, animations: [ { type: Effect.Scale, to: 0.82 }, { type: Effect.Translation, to: { value1: 0, value2: 26 } }, { type: Effect.Opacity, to: 0 } ] });
    }
    // Pressing minimise and restore quickly turns the running animation around instead of starting over.
    turn(w, dir) { if (!w.keraAnim || !w.keraDir) return false; return redirect(w.keraAnim, w.keraDir === dir ? Effect.Forward : Effect.Backward); }
    min(w) {
        if (!this.ok(w) || this.genie()) return; if (this.turn(w, "min")) return; const t = this.target(w); this.stop(w);
        w.keraDir = "min";
        w.keraAnim = animate({ window: w, duration: animationTime(340), curve: QEasingCurve.InOutCubic, animations: [ { type: Effect.Scale, from: 1, to: t.k }, { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: { value1: t.x, value2: t.y } }, { type: Effect.Opacity, from: 1, to: 0, curve: QEasingCurve.InQuint } ] });
    }
    unmin(w) {
        if (!this.ok(w) || this.genie()) return; if (this.turn(w, "unmin")) return; const t = this.target(w); this.stop(w);
        w.keraDir = "unmin";
        w.keraAnim = animate({ window: w, duration: animationTime(400), curve: QEasingCurve.OutQuint, animations: [ { type: Effect.Scale, from: t.k, to: 1 }, { type: Effect.Translation, from: { value1: t.x, value2: t.y }, to: { value1: 0, value2: 0 } }, { type: Effect.Opacity, from: 0, to: 1 } ] });
    }
}
new KeraMotion();
