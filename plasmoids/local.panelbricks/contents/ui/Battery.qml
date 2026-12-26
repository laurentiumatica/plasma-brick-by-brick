import org.kde.plasma.private.battery
Source {
    BatteryControlModel { id: b }
    available: b.hasInternalBatteries
    percent: b.percent
    warning: !b.pluggedIn && b.percent <= 20
    popup: "org.kde.plasma.battery"
    title: "Battery"
    hint: b.pluggedIn ? "Plugged in" : "On battery"
    icon: b.pluggedIn ? "battery-full-charging-symbolic" : "battery-full-symbolic"
}
