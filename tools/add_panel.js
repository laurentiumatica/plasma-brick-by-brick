// Adds one panel from panels/panels.json. Used by apply_panels.py, the global theme's layout and the panel templates.
// choose(panel), if given, can return another [spec, look] once the new panel has a screen and an edge.
function addPanel(spec, look, choose) {
    var panel = new Panel;
    var other = choose ? choose(panel) : null;
    if (other) { spec = other[0]; look = other[1]; }
    if (spec.screen !== undefined) panel.screen = spec.screen;
    panel.location = spec.location;
    panel.height = spec.height;
    panel.lengthMode = "fill";
    panel.hiding = "none";
    panel.floating = false;
    var ids = {};
    spec.widgets.forEach(function (w) {
        var widget = panel.addWidget(w.type);
        if (!widget) { print("  ! could not add " + w.type); return; }
        widget.currentConfigGroup = ["General"];
        for (var key in w.config) widget.writeConfig(key, w.config[key]);
        ids[w.type] = widget.id;
    });
    // Panel Colorizer refers to widgets by ID, and IDs are new on every panel
    var links = look.configurationOverrides;
    links.associations = links.associations.filter(function (a) { return a.id === -1 || a.name in ids; });
    links.associations.forEach(function (a) { if (a.id !== -1) a.id = ids[a.name]; }); // -1 is the tray's arrow
    var colorizer = panel.addWidget("luisbocanegra.panel.colorizer");
    if (!colorizer) {
        print("  ! Panel Colorizer is not installed, so " + spec.name + " has no colours or borders");
    } else {
        var separator = "org.kde.plasma.marginsseparator";
        colorizer.currentConfigGroup = ["General"];
        colorizer.writeConfig("globalSettings", JSON.stringify(look));
        if (separator in ids) {
            colorizer.writeConfig("blacklistedWidgets", JSON.stringify({widgets: [{id: ids[separator], name: separator, blacklisted: true}]}));
            colorizer.writeConfig("hiddenWidgets", JSON.stringify({widgets: [{id: ids[separator], name: separator, hide: true}]}));
        }
        colorizer.writeConfig("enableDBusService", false);
        colorizer.writeConfig("hideWidget", true);
    }
}
