import Cutie
import QtQuick
import QtQuick.Layouts

CutiePage {
    id: clockPage

    property date now: new Date()
    property bool use24Hour: true

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: clockPage.now = new Date()
    }

    Flickable {
        anchors.fill: parent
        contentHeight: mainColumn.height + 40
        clip: true

        Column {
            id: mainColumn
            width: parent.width
            spacing: 20

            CutiePageHeader {
                width: parent.width
                title: qsTr("Clock")
            }

            // Main digital readout card
            Card {
                spacing: 8

                CutieLabel {
                    text: Qt.formatTime(clockPage.now, clockPage.use24Hour ? "HH:mm:ss" : "hh:mm:ss AP")
                    font.pixelSize: 48
                    font.bold: true
                    Layout.alignment: Qt.AlignHCenter
                }

                CutieLabel {
                    text: Qt.formatDate(clockPage.now, "dddd, MMMM d, yyyy")
                    font.pixelSize: 15
                    opacity: 0.8
                    Layout.alignment: Qt.AlignHCenter
                }
            }

            // Simple 24-hour format toggle card
            Card {
                RowLayout {
                    Layout.fillWidth: true

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        CutieLabel {
                            text: qsTr("24-Hour Format")
                            font.pixelSize: 15
                            font.bold: true
                        }

                        CutieLabel {
                            text: qsTr("Display time from 00:00 to 23:59")
                            font.pixelSize: 12
                            opacity: 0.7
                        }
                    }

                    CutieToggle {
                        checked: clockPage.use24Hour
                        onToggled: clockPage.use24Hour = checked
                    }
                }
            }
        }
    }
}
