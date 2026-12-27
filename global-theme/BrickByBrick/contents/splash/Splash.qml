// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// A brick that fills up while the desktop loads
Rectangle {
    id: root
    property int stage // 1 to 6, set by KDE
    readonly property color accent: "#ffaa00"
    readonly property real unit: Math.max(1, Math.min(width, height) / 270)
    color: "#1c2127"

    Rectangle {
        anchors.centerIn: parent
        width: row.width + 14 * root.unit
        height: 32 * root.unit
        radius: 2 * root.unit
        color: "#2c3239"
        border { color: root.accent; width: Math.max(1, Math.round(root.unit)) }
        opacity: root.stage > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 5 * root.unit
            Text { text: "["; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -root.unit }
                color: root.accent; font { family: "JetBrainsMonoNL Nerd Font, monospace"; pixelSize: 15 * root.unit } }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1.5 * root.unit
                Repeater {
                    model: 18
                    Rectangle {
                        required property int index
                        width: 4 * root.unit
                        height: 13 * root.unit
                        color: root.accent
                        opacity: index < root.stage * 3 ? 1 : 0.18
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                    }
                }
            }
            Text { text: "]"; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -root.unit }
                color: root.accent; font { family: "JetBrainsMonoNL Nerd Font, monospace"; pixelSize: 15 * root.unit } }
        }
    }
}
