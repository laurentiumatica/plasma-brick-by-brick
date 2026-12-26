import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root
    readonly property string metric: Plasmoid.configuration.metric
    readonly property var files: ({volume: "Volume.qml", brightness: "Brightness.qml", battery: "Battery.qml", cpu: "Cpu.qml", memory: "Memory.qml", network: "Network.qml", bluetooth: "Bluetooth.qml", microphone: "Microphone.qml", notifications: "Notifications.qml"})
    readonly property var src: loader.item
    readonly property bool ready: src !== null && src.available
    readonly property int pct: ready ? Math.max(0, Math.min(100, Math.round(src.percent))) : 0
    readonly property color fill: !ready || src.dimmed ? Kirigami.Theme.disabledTextColor
                                 : src.warning ? Kirigami.Theme.negativeTextColor : Plasmoid.configuration.accent

    readonly property bool button: src !== null && src.button
    preferredRepresentation: fullRepresentation
    toolTipMainText: ready ? (button ? src.title : src.title + ": " + pct + "%") : "Bricks"
    toolTipSubText: ready ? src.hint : "Not available"

    Loader { id: loader; source: root.files[root.metric] ?? "" }

    fullRepresentation: MouseArea {
        id: area
        property int wheelAcc: 0
        Layout.minimumWidth: row.implicitWidth + 4
        Layout.preferredWidth: row.implicitWidth + 4
        Layout.maximumWidth: row.implicitWidth + 4
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        property bool wasOpen: false
        readonly property TrayPopup popup: TrayPopup { plugin: root.ready ? root.src.popup : ""; anchorItem: area }
        Timer { // the tray loads after the bricks at login, so keep looking until it is there
            interval: 1000; repeat: true; triggeredOnStart: true
            running: root.src !== null && root.src.wantsKdeItem && root.src.kdeItem === null
            onTriggered: root.src.kdeItem = area.popup.widget()
        }
        function toggle(open) { if (popup.plugin !== "") { if (open) popup.close(); else popup.open(); } }
        onPressed: wasOpen = popup.plugin !== "" && popup.isOpen()
        onClicked: mouse => {
            if (!root.ready) return;
            if (mouse.button === Qt.MiddleButton || root.src.popup === "") root.src.activate();
            else toggle(wasOpen);
        }
        Connections { // keyboard shortcut assigned to the brick
            target: root.Plasmoid
            function onActivated() { area.toggle(area.popup.isOpen()) }
        }
        onWheel: wheel => {
            wheelAcc += wheel.angleDelta.y;
            const n = Math.trunc(wheelAcc / 120);
            if (n !== 0) { wheelAcc -= n * 120; if (root.ready) root.src.step(n * 5); }
        }
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: root.button ? 6 : 4
            PC3.Label { visible: root.button; text: "["; color: root.fill }
            PC3.Label {
                visible: root.ready && root.src.label !== ""
                text: root.ready ? root.src.label : ""
                color: root.fill; font.bold: true
            }
            Kirigami.Icon {
                visible: !root.ready || root.src.label === ""
                source: root.ready ? root.src.icon : "dialog-question-symbolic"
                isMask: true; color: root.fill
                Layout.preferredWidth: root.button ? 18 : 16; Layout.preferredHeight: root.button ? 18 : 16
            }
            PC3.Label { visible: !root.button; text: "["; color: root.fill }
            Row {
                visible: !root.button
                spacing: 1
                Repeater {
                    model: Plasmoid.configuration.cells
                    Rectangle {
                        required property int index
                        width: 4; height: 14
                        color: root.fill
                        // The last lit cell fades with the remainder, so small changes stay visible
                        opacity: 0.18 + 0.82 * Math.max(0, Math.min(1, root.pct / 100 * Plasmoid.configuration.cells - index))
                    }
                }
            }
            PC3.Label {
                visible: root.ready && root.src.badge !== ""
                text: root.ready ? root.src.badge : ""
                color: Kirigami.Theme.textColor; font.bold: true
            }
            PC3.Label { text: "]"; color: root.fill }
            PC3.Label {
                id: pctLabel
                visible: !root.button
                text: root.ready ? root.pct + "%" : "--"
                color: root.ready && root.src.warning ? root.fill : Kirigami.Theme.textColor
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: tm.width
                TextMetrics { id: tm; font: pctLabel.font; text: "100%" }
            }
        }
    }
}
