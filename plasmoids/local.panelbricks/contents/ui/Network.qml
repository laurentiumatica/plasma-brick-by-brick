import org.kde.plasma.networkmanagement as PlasmaNM
Source {
    PlasmaNM.NetworkStatus { id: st }
    PlasmaNM.ConnectionIcon { id: ic; connectivity: st.connectivity }
    available: true; button: true
    popup: "org.kde.plasma.networkmanagement"
    dimmed: ic.connecting || /disconnect|offline|unavailable|available$/.test(ic.connectionIcon)
    title: "Network"
    hint: st.activeConnections || "Not connected"
    icon: ic.connectionIcon + "-symbolic"
}
