const gap = Number(readConfig("Gap", 5));
const near = (a, b) => Math.abs(a - b) < 1;
function apply(w) {
    if (!w || w.deleted || !w.normalWindow || w.fullScreen || w.minimized || w.move || w.resize) return;
    if (w.resourceClass === "xwaylandvideobridge" || w.maximizeMode !== 3) return;
    const a = workspace.clientArea(KWin.MaximizeArea, w), g = w.frameGeometry;
    const t = {x: a.x + gap, y: a.y + gap, width: a.width - 2 * gap, height: a.height - 2 * gap};
    if (near(g.x, t.x) && near(g.y, t.y) && near(g.width, t.width) && near(g.height, t.height)) return;
    // Only correct the full-size geometry KWin sets itself, so an app that refuses the size cannot cause a loop
    if (!(near(g.x, a.x) && near(g.y, a.y))) return;
    w.frameGeometry = t;
}
function watch(w) {
    if (!w.normalWindow) return;
    const f = () => apply(w);
    w.maximizedChanged.connect(f); w.frameGeometryChanged.connect(f); w.fullScreenChanged.connect(f);
    w.minimizedChanged.connect(f); w.outputChanged.connect(f);
    apply(w);
}
workspace.stackingOrder.forEach(watch);
workspace.windowAdded.connect(watch);
