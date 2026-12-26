import QtQuick
import org.kde.plasma.plasmoid

// Opens the genuine KDE widget that lives in this panel's system tray, anchored to a brick.
QtObject {
    id: tp
    property string plugin
    property Item anchorItem
    property var movedDialog: null
    property Item trayItem: null

    function findTray(item) {
        if (!item) return null;
        if (item.systemTrayState !== undefined && item.hiddenModel !== undefined) return item;
        for (const c of item.children) { const r = findTray(c); if (r) return r; }
        return null;
    }
    function tray() {
        if (!trayItem) { let top = anchorItem; while (top && top.parent) top = top.parent; trayItem = findTray(top); }
        return trayItem;
    }
    function widget() {
        const t = tray();
        if (!t) return null;
        const a = Array.from(t.Plasmoid.applets).find(x => x.pluginName === plugin);
        return a ? t.itemFor(a) : null;
    }
    function isOpen() { const w = widget(); return !!w && w.expanded && trayItem.systemTrayState.expanded; }
    function findDialog() {
        for (const c of trayItem.children)
            for (const d of c.data)
                if (d && d.objectName === "popupWindow" && d.visualParent !== undefined) return d;
        return null;
    }
    function close() { if (trayItem) trayItem.systemTrayState.expanded = false; }
    function open() {
        const w = widget();
        if (!w) { console.warn("Bricks: " + plugin + " is not in this panel's system tray"); return false; }
        const go = () => {
            const d = findDialog();
            if (d) { d.visualParent = anchorItem; movedDialog = d; }
            w.expanded = true;
        };
        if (trayItem.systemTrayState.expanded) { close(); Qt.callLater(go); } else go();
        return true;
    }
    // Hand the popup back to the tray once it closes, so tray icons open where they always did
    readonly property Connections watcher: Connections {
        target: tp.movedDialog
        function onVisibleChanged() {
            if (tp.movedDialog && !tp.movedDialog.visible) {
                if (tp.movedDialog.visualParent === tp.anchorItem) tp.movedDialog.visualParent = tp.trayItem;
                tp.movedDialog = null;
            }
        }
    }
}
