// Windows glide to their new place when the tiling changes.
// Approach based on kwin4_effect_geometry_change by Peter Fajdiga (GPL-3.0).
"use strict";

let duration = 200;
let dragging = false;
const state = new Map(); // window -> { born, running, ids, start, from }

function loadConfig() {
    duration = animationTime(effect.readConfig("Duration", 200));
}

// Where the window appears right now: an unfinished glide continues from there
function visibleRect(s, old) {
    if (!s.from) {
        return old;
    }
    const left = Math.pow(1 - Math.min(1, (Date.now() - s.start) / duration), 3);
    const mix = (a, b) => b + (a - b) * left;
    return {
        x: mix(s.from.x, old.x), y: mix(s.from.y, old.y),
        width: mix(s.from.width, old.width), height: mix(s.from.height, old.height),
    };
}

function moved(window, oldGeometry) {
    const s = state.get(window);
    if (!s || dragging || duration <= 0 || !window.managed || !window.visible || window.minimized
        || !window.onCurrentDesktop || !window.normalWindow || Date.now() - s.born < 50
        || effects.hasActiveFullScreenEffect) {
        return;
    }
    const to = window.geometry;
    const old = { x: oldGeometry.x, y: oldGeometry.y, width: oldGeometry.width, height: oldGeometry.height };
    if (to.width <= 0 || to.height <= 0 || old.width <= 0 || old.height <= 0) {
        return;
    }
    const from = visibleRect(s, old);
    if (s.ids) {
        cancel(s.ids);
    }
    s.from = from;
    s.start = Date.now();
    window.setData(Effect.WindowForceBlurRole, true);
    s.ids = animate({
        window: window,
        duration: duration,
        curve: QEasingCurve.OutCubic,
        animations: [{
            type: Effect.Translation,
            from: {
                value1: from.x + from.width / 2 - to.x - to.width / 2,
                value2: from.y + from.height / 2 - to.y - to.height / 2,
            },
            to: { value1: 0, value2: 0 },
        }, {
            type: Effect.Scale,
            from: { value1: from.width / to.width, value2: from.height / to.height },
            to: { value1: 1, value2: 1 },
        }],
    });
}

function manage(window) {
    state.set(window, { born: Date.now(), ids: null, from: null, start: 0 });
    window.windowFrameGeometryChanged.connect(moved);
    window.windowStartUserMovedResized.connect(() => { dragging = true; });
    window.windowFinishUserMovedResized.connect(() => { dragging = false; });
}

effect.configChanged.connect(loadConfig);
effect.animationEnded.connect(window => {
    const s = state.get(window);
    if (s && s.from && Date.now() - s.start >= duration - 20) {
        s.ids = null;
        s.from = null;
        window.setData(Effect.WindowForceBlurRole, null);
    }
});
effects.windowAdded.connect(manage);
effects.windowDeleted.connect(window => state.delete(window));
loadConfig();
effects.stackingOrder.forEach(manage);
