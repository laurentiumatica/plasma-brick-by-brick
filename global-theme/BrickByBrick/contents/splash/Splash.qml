// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.kirigami as Kirigami

// A brick that fills up while the desktop loads.
// It has its final size from the first frame: an early frame can stay visible for a moment at login
Rectangle {
    id: root
    property int stage // 1 to 6, set by KDE
    readonly property color ink: "#e4e6e9"
    readonly property real unit: Math.max(1, Math.min(width, height) / 270)
    readonly property int blocks: 18
    readonly property bool animated: Kirigami.Units.longDuration > 1 // off when animations are off in System Settings
    // Filled blocks. KDE closes the splash right at step 6, so the brick is full at step 5
    property real level: Math.min(1, stage / 5) * blocks
    property real glint: -4 // position of the moving light, in blocks
    color: "#1c2127"

    // One block after another, even when KDE takes several steps at once
    Behavior on level { enabled: root.animated; SmoothedAnimation { velocity: 14; duration: -1 } }
    SequentialAnimation on glint {
        running: root.animated && root.stage > 0
        loops: Animation.Infinite
        NumberAnimation { from: -4; to: root.blocks + 3; duration: 1500; easing.type: Easing.InOutQuad }
        PauseAnimation { duration: 100 }
    }

    component Bracket: Text {
        anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -root.unit }
        color: root.ink
        font { family: "JetBrainsMonoNL Nerd Font, monospace"; pixelSize: 15 * root.unit }
    }

    Rectangle {
        id: brick
        readonly property real side: 7 * root.unit // between the outline and a bracket
        anchors.centerIn: parent
        width: 2 * (side + left.width + 5 * root.unit) + bar.width
        height: 32 * root.unit
        radius: 2 * root.unit
        color: "#2a2f35"
        border { color: root.ink; width: Math.max(1, Math.round(root.unit)) }

        Bracket { id: left; text: "["; x: brick.side }
        Bracket { text: "]"; x: brick.width - brick.side - width }

        Row {
            id: bar
            anchors.centerIn: parent
            spacing: 1.5 * root.unit
            Repeater {
                model: root.blocks
                Rectangle {
                    id: block
                    required property int index
                    readonly property real light: Math.max(0, 1 - Math.abs(index - root.glint) / 3.5)
                    readonly property real part: Math.max(0, Math.min(1, (root.level - index) / Math.min(2, root.blocks - index)))
                    readonly property real fill: 1 + 2.7 * Math.pow(part - 1, 3) + 1.7 * Math.pow(part - 1, 2) // pops a little past full size
                    width: 4 * root.unit
                    height: 13 * root.unit
                    color: root.ink
                    opacity: 0.13 + 0.1 * light + fill * (0.6 + 0.17 * light)
                    transform: Scale { origin.y: block.height / 2; yScale: 0.72 + 0.28 * block.fill }
                }
            }
        }
    }
}
