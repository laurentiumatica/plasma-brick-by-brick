// 1. Maximised windows, and windows snapped to a screen edge or corner, keep a gap to the panels and screen edges, the same as between tiles
// With automatic tiling it also helps with the windows the tiling script leaves alone:
//  2. a maximised window goes back to being a tile when another window needs a place next to it
//  3. an app whose tile is too small for it floats in the middle of its own screen,
//     instead of sticking out onto the next one
const gap = Number(readConfig("Gap", 4));
// Without automatic tiling only the gaps are wanted: 2 and 3 would un-maximise or float ordinary windows
const tiling = String(readConfig("Tiling", false)) === "true";
const near = (a, b) => Math.abs(a - b) < 1;
const usable = w => w && !w.deleted && w.normalWindow && w.resourceClass !== "xwaylandvideobridge";
const tileable = w => usable(w) && !w.fullScreen && !w.minimized && !w.transient && w.resizeable;
const together = (a, b) => a.output === b.output
    && (a.onAllDesktops || b.onAllDesktops || a.desktops.some(d => b.desktops.indexOf(d) >= 0));
const born = new Map(); // window -> time it opened
const floated = new Set(); // windows that were too big for their tile

function evenGap(w) {
    if (!usable(w) || w.fullScreen || w.minimized || w.move || w.resize || w.maximizeMode !== 3) return;
    const a = workspace.clientArea(KWin.MaximizeArea, w), g = w.frameGeometry;
    const t = {x: a.x + gap, y: a.y + gap, width: a.width - 2 * gap, height: a.height - 2 * gap};
    if (near(g.x, t.x) && near(g.y, t.y) && near(g.width, t.width) && near(g.height, t.height)) return;
    // Only correct the full-size geometry KWin sets itself, so an app that refuses the size cannot cause a loop
    if (!(near(g.x, a.x) && near(g.y, a.y))) return;
    w.frameGeometry = t;
}

// KWin has its own gap for snapped windows, normally 0. The layouts made in KDE's tile editor have their own setting
function snapGap(w) {
    if (!usable(w) || !w.tile) return;
    let root = w.tile;
    while (root.parent) root = root.parent;
    if (String(root).indexOf("QuickRootTile") >= 0 && root.padding !== gap) root.padding = gap;
}

// w just arrived on this screen: maximised neighbours would cover it, so they become tiles again
function makeRoom(w) {
    if (!tiling || !tileable(w)) return;
    const others = workspace.stackingOrder.filter(o => o !== w && tileable(o) && together(o, w));
    others.filter(o => o.maximizeMode !== 0).forEach(o => o.setMaximize(false, false));
    if (others.length && w.maximizeMode !== 0) w.setMaximize(false, false);
}

function maximised(w) {
    // Apps that maximise themselves while starting; later on it is the user's choice and stays
    if (w.maximizeMode !== 0 && Date.now() - (born.get(w) || 0) < 3000) makeRoom(w);
    evenGap(w);
}

function centre(w) {
    const a = workspace.clientArea(KWin.MaximizeArea, w), g = w.frameGeometry;
    w.frameGeometry = {
        x: Math.round(a.x + Math.max(0, (a.width - g.width) / 2)),
        y: Math.round(a.y + Math.max(0, (a.height - g.height) / 2)),
        width: Math.min(g.width, a.width), height: Math.min(g.height, a.height),
    };
}

function floatIfTooBig(w) {
    // Krohnkite keeps its tiles below other windows, so keepBelow means "is a tile"
    if (!tiling || floated.has(w) || !tileable(w) || !w.keepBelow || w.move || w.resize || w.maximizeMode !== 0) return;
    const a = workspace.clientArea(KWin.MaximizeArea, w), g = w.frameGeometry;
    if (g.x + g.width <= a.x + a.width + 1 && g.y + g.height <= a.y + a.height + 1) return;
    // Only when the app itself is the reason, and not while a slow app is still resizing
    if (g.width > w.minSize.width + 1 && g.height > w.minSize.height + 1) return;
    floated.add(w); // once: tiling it again by hand is the user's choice
    const before = workspace.activeWindow;
    workspace.activeWindow = w; // Krohnkite's shortcut works on the active window
    callDBus("org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component", "invokeShortcut", "KrohnkiteToggleFloat", () => {
        if (w.deleted) return;
        if (!w.keepBelow) centre(w);
        if (before && before !== w && !before.deleted) workspace.activeWindow = before;
    });
}

function watch(w) {
    if (!w.normalWindow) return;
    const f = () => { evenGap(w); floatIfTooBig(w); };
    w.maximizedChanged.connect(() => maximised(w));
    w.tileChanged.connect(() => snapGap(w));
    w.frameGeometryChanged.connect(f);
    w.fullScreenChanged.connect(f);
    w.minimizedChanged.connect(() => { makeRoom(w); f(); });
    w.outputChanged.connect(() => { makeRoom(w); f(); });
    w.desktopsChanged.connect(() => makeRoom(w));
    snapGap(w);
    f();
}

workspace.stackingOrder.forEach(watch);
workspace.windowAdded.connect(w => { born.set(w, Date.now()); watch(w); makeRoom(w); });
workspace.windowRemoved.connect(w => { born.delete(w); floated.delete(w); });
