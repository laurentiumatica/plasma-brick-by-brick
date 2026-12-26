import org.kde.bluezqt as BluezQt
Source {
    readonly property var mgr: BluezQt.Manager
    readonly property bool on: mgr.bluetoothOperational && !mgr.bluetoothBlocked
    available: true; button: true
    popup: "org.kde.plasma.bluetooth"
    dimmed: !on
    title: "Bluetooth"
    hint: !on ? "Off" : mgr.connectedDevices.length ? mgr.connectedDevices.map(d => d.name).join(", ") : "On, nothing connected"
    icon: on ? "network-bluetooth-symbolic" : "network-bluetooth-inactive-symbolic"
}
