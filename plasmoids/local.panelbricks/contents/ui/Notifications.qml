Source {
    // Mirrors the state of KDE's own notification widget in the tray
    readonly property int unread: kdeItem?.unreadCount ?? 0
    readonly property bool quiet: kdeItem?.inhibitedOrBroken ?? false
    wantsKdeItem: true
    available: true; button: true
    popup: "org.kde.plasma.notifications"
    dimmed: quiet
    badge: unread > 0 ? String(unread) : ""
    title: "Notifications"
    hint: kdeItem?.toolTipSubText ?? ""
    icon: quiet ? "notifications-disabled-symbolic" : unread > 0 ? "notification-active-symbolic" : "notification-inactive-symbolic"
}
