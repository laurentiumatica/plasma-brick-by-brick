import QtQuick
import QtQuick.Window
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.brightnesscontrolplugin
Source {
    id: s
    property var all: []
    readonly property bool internal: /^(eDP|LVDS|DSI)/.test(Screen.name)
    // Follow the screen this panel is on
    readonly property var disp: all.find(d => d.internal === internal) ?? all[0] ?? null
    available: ctl.isBrightnessAvailable && disp !== null && disp.max > 0
    percent: available ? disp.value / disp.max * 100 : 0
    popup: "org.kde.plasma.brightness"
    title: "Brightness" + (disp ? " (" + disp.label + ")" : "")
    hint: "Scroll to change"
    icon: "brightness-high-symbolic"
    function step(d) { ctl.setBrightness(disp.name, Math.round(Math.max(5, Math.min(100, Math.round(percent) + d)) / 100 * disp.max)) }
    ScreenBrightnessControl { id: ctl; isSilent: true }
    function refresh() {
        const m = ctl.displays;
        if (!m) return;
        const role = n => m.KItemModels.KRoleNames.role(n);
        const out = [];
        for (let i = 0; i < m.rowCount(); i++) {
            const ix = m.index(i, 0);
            out.push({name: m.data(ix, role("displayName")), label: m.data(ix, role("label")), value: m.data(ix, role("brightness")),
                      max: m.data(ix, role("maxBrightness")), internal: m.data(ix, role("isInternal")) === true});
        }
        all = out;
    }
    Component.onCompleted: refresh()
    Connections {
        target: ctl.displays
        function onDataChanged() { s.refresh() }
        function onModelReset() { s.refresh() }
        function onRowsInserted() { s.refresh() }
        function onRowsRemoved() { s.refresh() }
        function onRowsMoved() { s.refresh() }
    }
}
