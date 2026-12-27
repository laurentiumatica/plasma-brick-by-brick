import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// Keeps a copied or moved panel looking right. Panel Colorizer ties its rules to widget numbers, and a
// copied panel gets new ones; it also stores line widths that only suit one screen's scaling.
Item {
    id: care
    property real scaling: 0 // measured below; Qt rounds 1.25 and 1.75 up to 2
    readonly property real line: Math.max(1, Math.round(1.6 * scaling)) / scaling // whole pixels on this screen
    readonly property string place: Screen.name + Screen.width + "x" + Screen.height
    onPlaceChanged: check.restart()
    Component.onCompleted: check.restart()

    // A picture of a 100 wide item is as wide as the real pixels it covers
    Item { id: ruler; width: 100; height: 1 }
    Image {
        id: picture
        visible: false
        cache: false
        onStatusChanged: {
            if (status !== Image.Ready) return;
            const measured = Math.round(sourceSize.width / 5) / 20;
            source = "";
            if (measured >= 0.5 && measured <= 5) care.scaling = measured;
            care.repair();
        }
    }

    Connections {
        target: Plasmoid.containment
        function onAppletAdded() { check.restart(); }
        function onAppletRemoved() { check.restart(); }
    }
    Timer { id: check; interval: 1500; onTriggered: if (!ruler.grabToImage(result => { picture.source = result.url; })) care.repair() }

    // Points entries at this panel's own widget of the same kind; true if something changed
    function relink(entries, applets) {
        let changed = false;
        const has = (e, a) => a.id === e.id && a.pluginName === e.name;
        for (const entry of entries ?? []) {
            if (applets.some(a => has(entry, a))) continue;
            const free = applets.find(a => a.pluginName === entry.name && !entries.some(e => has(e, a)));
            if (free) { entry.id = free.id; changed = true; }
        }
        return changed;
    }
    // Sets every brick outline (they are all close to 1.6) to the width for this screen
    function fitLines(node) {
        let changed = false;
        if (scaling <= 0) return false;
        for (const key in node) {
            const value = node[key];
            if (!value || typeof value !== "object") continue;
            if (key === "border" && value.enabled && value.width > 1.2 && value.width < 2.2 && Math.abs(value.width - line) > 0.001) {
                value.width = line;
                changed = true;
            }
            changed = fitLines(value) || changed;
        }
        return changed;
    }
    // Panel Colorizer turns points into pixels with the screen's physical density, so the same size comes
    // out bigger on a small sharp screen. Store the size that gives the panel's normal text height here.
    Text { id: sample; visible: false; text: "["; font: Kirigami.Theme.defaultFont }
    function fitSymbols(data) {
        const font = data.configurationOverrides?.overrides?.accentButton?.normal?.fontConfig?.font;
        const density = Screen.pixelDensity * 25.4;
        if (!font?.pointSizeOverride || !(density > 20)) return false;
        const size = Math.round(sample.fontInfo.pixelSize * 72 / density * 100) / 100;
        if (Math.abs(font.pointSize - size) < 0.02) return false;
        font.pointSize = size;
        return true;
    }
    // Panel Colorizer can miss the tray's arrow, or not redraw it on a copied panel: tint it directly
    property int arrowTries: 0
    Timer { id: arrowAgain; interval: 2000; onTriggered: care.tintArrow() }
    function tintArrow() {
        const find = (item, test) => {
            for (const child of item?.children ?? []) {
                const found = test(child) ? child : find(child, test);
                if (found) return found;
            }
            return null;
        };
        let top = care;
        while (top.parent) top = top.parent;
        const tray = find(top, item => item.systemTrayState !== undefined && item.hiddenModel !== undefined);
        const grid = find(tray, item => item.itemAtIndex !== undefined);
        const arrow = grid ? Array.from(grid.parent.children).find(item => item.iconSize !== undefined && item.arrowAnimationDuration !== undefined) : null;
        if (!arrow) {
            if (++arrowTries < 15) arrowAgain.restart(); // the tray loads later at login
            return;
        }
        for (const icon of arrow.children) {
            if (!(icon instanceof Kirigami.Icon)) continue;
            icon.isMask = true;
            icon.color = Qt.binding(() => care.Kirigami.Theme.focusColor);
        }
    }
    function repair() {
        arrowTries = 0;
        tintArrow();
        const applets = Array.from(Plasmoid.containment?.applets ?? []);
        const colorizer = applets.find(a => a.pluginName === "luisbocanegra.panel.colorizer");
        if (!colorizer) return;
        const config = colorizer.configuration;
        const update = (key, change) => {
            if (!config[key]) return;
            try {
                const data = JSON.parse(config[key]);
                if (change(data)) config[key] = JSON.stringify(data);
            } catch (error) {
                console.warn("Brick by Brick: cannot read the panel's " + key + ": " + error);
            }
        };
        update("globalSettings", data => {
            const linked = relink(data.configurationOverrides?.associations, applets);
            const lines = fitLines(data), symbols = fitSymbols(data);
            return linked || lines || symbols;
        });
        for (const key of ["hiddenWidgets", "blacklistedWidgets"])
            update(key, data => relink(data.widgets, applets));
    }
}
