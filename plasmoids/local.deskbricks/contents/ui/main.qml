import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root
    PanelCare {}
    preferredRepresentation: fullRepresentation
    TaskManager.VirtualDesktopInfo { id: info }
    function go(number) {
        DBus.SessionBus.asyncCall({service: "org.kde.KWin", path: "/KWin", iface: "org.kde.KWin", member: "setCurrentDesktop", arguments: [new DBus.int32(number)]});
    }
    fullRepresentation: Item {
        Layout.minimumWidth: row.implicitWidth
        Layout.preferredWidth: row.implicitWidth
        Layout.maximumWidth: row.implicitWidth
        Row {
            id: row
            height: parent.height
            Repeater {
                model: info.desktopIds
                Brick {
                    id: brick
                    required property int index
                    required property var modelData
                    height: row.height
                    contentWidth: 14
                    current: modelData === info.currentDesktop
                    onClicked: root.go(index + 1)
                    PC3.Label { anchors.centerIn: parent; text: brick.index + 1; color: Kirigami.Theme.focusColor; font.bold: true }
                    PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: info.desktopNames[brick.index] ?? "" }
                }
            }
        }
    }
}
