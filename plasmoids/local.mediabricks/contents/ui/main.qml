import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.private.mpris as Mpris

PlasmoidItem {
    id: root
    readonly property var player: mpris.currentPlayer
    readonly property bool playing: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    readonly property bool active: (player?.playbackStatus ?? 0) > Mpris.PlaybackStatus.Stopped
    readonly property string title: !active ? "" : [player.artist, player.track].filter(s => s).join(" – ")
    preferredRepresentation: fullRepresentation
    toolTipMainText: active ? (player.track || player.identity) : "Nothing playing"
    toolTipSubText: active ? player.artist : ""
    Mpris.Mpris2Model { id: mpris }

    component Button: Brick {
        property string icon
        height: parent.height
        contentWidth: 16
        Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: parent.parent.icon; isMask: true; color: Plasmoid.configuration.accent }
    }
    fullRepresentation: Item {
        Layout.minimumWidth: row.implicitWidth
        Layout.preferredWidth: row.implicitWidth
        Layout.maximumWidth: row.implicitWidth
        Row {
            id: row
            height: parent.height
            Brick { // what is playing; click brings the player to the front
                visible: root.title !== ""
                height: parent.height
                contentWidth: Math.min(Plasmoid.configuration.maxTitleWidth, Math.ceil(tm.advanceWidth) + 2)
                onClicked: if (root.player?.canRaise) root.player.Raise()
                PC3.Label { id: lbl; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: root.title; textFormat: Text.PlainText; elide: Text.ElideRight; color: Plasmoid.configuration.accent }
                TextMetrics { id: tm; font: lbl.font; text: root.title }
            }
            Button { icon: "media-skip-backward"; dimmed: !(root.player?.canGoPrevious ?? false); onClicked: if (!dimmed) root.player.Previous() }
            Button { icon: root.playing ? "media-playback-pause" : "media-playback-start"; dimmed: !(root.player?.canControl ?? false); current: root.playing; onClicked: if (!dimmed) root.player.PlayPause() }
            Button { icon: "media-skip-forward"; dimmed: !(root.player?.canGoNext ?? false); onClicked: if (!dimmed) root.player.Next() }
        }
    }
}
