import org.kde.plasma.private.volume as Vol
Source {
    readonly property var sink: Vol.PreferredDevice.sink
    available: !!sink && sink.name !== "auto_null"
    percent: available ? sink.volume / Vol.PulseAudio.NormalVolume * 100 : 0
    dimmed: available && sink.muted
    popup: "org.kde.plasma.volume"
    title: dimmed ? "Volume (muted)" : "Volume"
    hint: "Scroll to change, middle-click to mute"
    icon: dimmed ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
    function step(d) { sink.volume = Math.max(0, Math.min(100, Math.round(percent) + d)) / 100 * Vol.PulseAudio.NormalVolume }
    function activate() { sink.muted = !sink.muted }
}
