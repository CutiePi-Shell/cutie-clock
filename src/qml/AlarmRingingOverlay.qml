import Cutie
import Cutie.Clock
import QtQuick
import QtQuick.Layouts

// Full-window overlay displayed whenever an alarm or timer is ringing.
Rectangle {
    id: overlay
    visible: AlarmManager.ringing
    color: Qt.rgba(0, 0, 0, 0.88)

    // Block clicks from reaching the page behind the overlay
    MouseArea {
        anchors.fill: parent
    }

    Card {
        anchors.centerIn: parent
        spacing: 20

        CutieLabel {
            text: AlarmManager.ringingLabel
            font.pixelSize: 22
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        CutieLabel {
            text: AlarmManager.ringingTime
            font.pixelSize: 48
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            CutieButton {
                Layout.fillWidth: true
                text: qsTr("Snooze (5m)")
                onClicked: AlarmManager.snooze(5)
            }

            CutieButton {
                Layout.fillWidth: true
                text: qsTr("Dismiss")
                onClicked: AlarmManager.dismiss()
            }
        }
    }
}
