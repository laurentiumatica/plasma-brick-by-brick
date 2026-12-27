import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus

// The bars come from visualiser.py, which only listens while a media player is playing
PlasmoidItem {
    id: root
    PanelCare {}
    preferredRepresentation: fullRepresentation
    property var levels: []

    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "local.brickbybrick.Visualiser"
        path: "/Visualiser"
        iface: "local.brickbybrick.Visualiser"
        function dbusLevels(text) {
            const line = String(text), next = new Array(line.length);
            for (let i = 0; i < line.length; i++) next[i] = (line.charCodeAt(i) - 48) / 60;
            root.levels = next;
        }
    }

    fullRepresentation: Item {
        id: brick
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: 60
        Layout.preferredWidth: 200

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            spacing: 6
            PC3.Label { text: "["; color: Kirigami.Theme.focusColor }
            Item {
                id: area
                Layout.fillWidth: true
                Layout.fillHeight: true
                readonly property int bars: Math.max(1, Math.floor((width + 2) / 6)) // 4 wide, 2 apart
                readonly property real tallest: Math.min(24, height - 12)
                Row {
                    anchors.centerIn: parent
                    height: area.tallest
                    spacing: 2
                    Repeater {
                        model: area.bars
                        Rectangle {
                            required property int index
                            // The bands are spread over however many bars fit on this screen
                            readonly property real at: area.bars > 1 ? index * (root.levels.length - 1) / (area.bars - 1) : 0
                            readonly property real level: {
                                const l = root.levels, i = Math.floor(at);
                                if (l.length === 0) return 0;
                                return l[i] + ((l[i + 1] ?? l[i]) - l[i]) * (at - i);
                            }
                            anchors.bottom: parent.bottom
                            width: 4
                            height: Math.max(2, Math.round(level * area.tallest))
                            color: Kirigami.Theme.focusColor
                            opacity: 0.3 + 0.7 * Math.min(1, level * 1.5)
                        }
                    }
                }
            }
            PC3.Label { text: "]"; color: Kirigami.Theme.focusColor }
        }
    }
}
