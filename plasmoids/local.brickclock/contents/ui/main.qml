import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.calendar as PlasmaCalendar

PlasmoidItem {
    id: root
    PanelCare {}
    readonly property string time: Qt.formatTime(clock.dateTime, Qt.locale().timeFormat(Locale.ShortFormat))
    preferredRepresentation: compactRepresentation
    toolTipMainText: time
    toolTipSubText: Qt.formatDate(clock.dateTime, Qt.locale().dateFormat(Locale.LongFormat))

    PlasmaClock.Clock { id: clock }

    component Part: PC3.Label {
        color: Plasmoid.configuration.accent
        font.family: Plasmoid.configuration.fontFamily
        font.pointSize: Plasmoid.configuration.fontSize
        font.bold: true
    }

    compactRepresentation: MouseArea {
        property bool wasExpanded: false
        Layout.minimumWidth: row.implicitWidth + 4
        Layout.preferredWidth: row.implicitWidth + 4
        Layout.maximumWidth: row.implicitWidth + 4
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Part { text: "[" }
            Part { text: "\u{F0954}" } // clock face from the Nerd Font
            Part { text: root.time }
            Part { text: "]" }
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        Layout.minimumHeight: Kirigami.Units.gridUnit * 18
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: Kirigami.Units.gridUnit * 22
        PlasmaCalendar.MonthView {
            id: calendar
            anchors.fill: parent
            borderOpacity: 0.25
            today: clock.dateTime
            firstDayOfWeek: Qt.locale().firstDayOfWeek
            eventPluginsManager: PlasmaCalendar.EventPluginsManager {}
        }
        Connections {
            target: root
            function onExpandedChanged() { if (root.expanded) calendar.resetToToday(); }
        }
    }
}
