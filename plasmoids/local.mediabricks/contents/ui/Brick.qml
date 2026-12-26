import QtQuick
import org.kde.ksvg as KSvg

// One bracketed brick, drawn with the same theme image as the dock's apps
MouseArea {
    id: brick
    default property alias content: holder.data
    property bool current: false
    property bool dimmed: false
    property real contentWidth: 18
    implicitWidth: contentWidth + 2 * 21
    hoverEnabled: true
    KSvg.FrameSvgItem {
        anchors.fill: parent
        imagePath: "widgets/tasks"
        prefix: brick.current ? "focus" : (brick.containsMouse && !brick.dimmed ? "hover" : "minimized")
    }
    Item {
        id: holder
        anchors.centerIn: parent
        width: brick.contentWidth
        height: parent.height
        opacity: brick.dimmed ? 0.45 : 1
    }
}
