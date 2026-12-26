import org.kde.plasma.private.volume as Vol
Source {
    readonly property var mic: Vol.PreferredDevice.source
    available: !!mic; button: true
    dimmed: available && mic.muted
    title: "Microphone"
    hint: !available ? "No microphone" : (mic.muted ? "Muted" : "On") + " - click to toggle"
    icon: dimmed ? "microphone-sensitivity-muted-symbolic" : "microphone-sensitivity-high-symbolic"
    function activate() { mic.muted = !mic.muted }
}
