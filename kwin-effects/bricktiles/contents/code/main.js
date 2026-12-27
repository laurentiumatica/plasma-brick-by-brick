// Windows fade in softly at their new place when the tiling changes.
// Nothing is moved or stretched, so nothing can be drawn outside the window or on another screen.
"use strict";

let duration = 160;
let strength = 0.45;
let dragging = false;
const state = new Map(); // window -> { born, until }

function loadConfig() {
    duration = animationTime(effect.readConfig("Duration", 160));
    strength = Math.min(1, Math.max(0, effect.readConfig("Strength", 45) / 100));
}

function changed(window, old) {
    const s = state.get(window);
    const now = Date.now();
    if (!s || dragging || duration <= 0 || !window.managed || !window.visible || window.minimized
        || !window.onCurrentDesktop || !window.normalWindow || window.fullScreen
        || now - s.born < 300 || now < s.until || effects.hasActiveFullScreenEffect) {
        return;
    }
    const to = window.geometry;
    if (Math.abs(to.x - old.x) < 2 && Math.abs(to.y - old.y) < 2
        && Math.abs(to.width - old.width) < 2 && Math.abs(to.height - old.height) < 2) {
        return;
    }
    // One tiling step can change a window several times: let the running fade finish instead of flickering
    s.until = now + duration;
    animate({
        window: window,
        duration: duration,
        curve: QEasingCurve.OutCubic,
        animations: [{ type: Effect.Opacity, from: 1 - strength, to: 1 }],
    });
}

function manage(window) {
    state.set(window, { born: Date.now(), until: 0 });
    window.windowFrameGeometryChanged.connect(changed);
    window.windowStartUserMovedResized.connect(() => { dragging = true; });
    window.windowFinishUserMovedResized.connect(() => { dragging = false; });
}

effect.configChanged.connect(loadConfig);
effects.windowAdded.connect(manage);
effects.windowDeleted.connect(window => state.delete(window));
loadConfig();
effects.stackingOrder.forEach(manage);
