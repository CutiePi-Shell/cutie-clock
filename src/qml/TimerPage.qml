import Cutie
import Cutie.Clock
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

CutiePage {
    id: timerPage

    property bool running: false
    property int totalSeconds: 0
    property int remainingSeconds: 0

    function pad2(n) {
        return (n < 10 ? "0" : "") + n
    }

    function formatRemaining(sec) {
        var h = Math.floor(sec / 3600)
        var m = Math.floor((sec % 3600) / 60)
        var s = sec % 60
        return pad2(h) + ":" + pad2(m) + ":" + pad2(s)
    }

    function startTimerFromPickers() {
        var secs = hoursTumbler.currentIndex * 3600
                 + minutesTumbler.currentIndex * 60
                 + secondsTumbler.currentIndex
        if (secs <= 0)
            return
        totalSeconds = secs
        remainingSeconds = secs
        running = true
    }

    function setPresetMinutes(mins) {
        running = false
        totalSeconds = 0
        remainingSeconds = 0
        hoursTumbler.currentIndex = Math.floor(mins / 60)
        minutesTumbler.currentIndex = mins % 60
        secondsTumbler.currentIndex = 0
    }

    Timer {
        interval: 1000
        running: timerPage.running
        repeat: true
        onTriggered: {
            if (timerPage.remainingSeconds > 1) {
                timerPage.remainingSeconds -= 1
            } else {
                timerPage.remainingSeconds = 0
                timerPage.running = false
                AlarmManager.triggerAlert(qsTr("Timer Finished"), "00:00:00")
            }
        }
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
                title: qsTr("Timer")
            }

            Card {
                spacing: 16

                // Show countdown when active, or H:M:S tumblers when idle
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    visible: timerPage.remainingSeconds > 0 || timerPage.running

                    CutieLabel {
                        text: timerPage.formatRemaining(timerPage.remainingSeconds)
                        font.pixelSize: 48
                        font.bold: true
                        Layout.alignment: Qt.AlignHCenter
                    }

                    // Simple progress bar
                    Rectangle {
                        Layout.fillWidth: true
                        height: 6
                        radius: 3
                        color: Atmosphere.secondaryAlphaColor
                        opacity: 0.3

                        Rectangle {
                            height: parent.height
                            radius: 3
                            color: Atmosphere.primaryColor
                            width: timerPage.totalSeconds > 0
                                ? parent.width * (timerPage.remainingSeconds / timerPage.totalSeconds)
                                : 0
                        }
                    }
                }

                Rectangle {
                    visible: !timerPage.running && timerPage.remainingSeconds === 0
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: tumblerRow.implicitWidth + 24
                    implicitHeight: tumblerRow.implicitHeight + 16
                    color: "transparent"
                    border.color: Atmosphere.primaryColor
                    border.width: 2
                    radius: 14

                    RowLayout {
                        id: tumblerRow
                        anchors.centerIn: parent
                        spacing: 8

                        Tumbler {
                            id: hoursTumbler
                            model: 24
                            visibleItemCount: 3
                            height: 165
                            Layout.preferredWidth: 64
                            delegate: Text {
                                text: timerPage.pad2(modelData)
                                font.pixelSize: hoursTumbler.currentIndex === index ? 36 : 22
                                font.bold: hoursTumbler.currentIndex === index
                                opacity: hoursTumbler.currentIndex === index ? 1.0 : 0.25
                                color: Atmosphere.textColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                height: 55
                            }
                        }

                        Text { text: ":"; color: Atmosphere.textColor; font.pixelSize: 34; opacity: 0.45 }

                        Tumbler {
                            id: minutesTumbler
                            model: 60
                            currentIndex: 5
                            visibleItemCount: 3
                            height: 165
                            Layout.preferredWidth: 64
                            delegate: Text {
                                text: timerPage.pad2(modelData)
                                font.pixelSize: minutesTumbler.currentIndex === index ? 36 : 22
                                font.bold: minutesTumbler.currentIndex === index
                                opacity: minutesTumbler.currentIndex === index ? 1.0 : 0.25
                                color: Atmosphere.textColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                height: 55
                            }
                        }

                        Text { text: ":"; color: Atmosphere.textColor; font.pixelSize: 34; opacity: 0.45 }

                        Tumbler {
                            id: secondsTumbler
                            model: 60
                            visibleItemCount: 3
                            height: 165
                            Layout.preferredWidth: 64
                            delegate: Text {
                                text: timerPage.pad2(modelData)
                                font.pixelSize: secondsTumbler.currentIndex === index ? 36 : 22
                                font.bold: secondsTumbler.currentIndex === index
                                opacity: secondsTumbler.currentIndex === index ? 1.0 : 0.25
                                color: Atmosphere.textColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                height: 55
                            }
                        }
                    }
                }

                // Quick presets (only when idle)
                RowLayout {
                    visible: !timerPage.running && timerPage.remainingSeconds === 0
                    Layout.fillWidth: true
                    spacing: 8

                    CutieButton { Layout.fillWidth: true; text: "1m"; onClicked: timerPage.setPresetMinutes(1) }
                    CutieButton { Layout.fillWidth: true; text: "5m"; onClicked: timerPage.setPresetMinutes(5) }
                    CutieButton { Layout.fillWidth: true; text: "10m"; onClicked: timerPage.setPresetMinutes(10) }
                }

                // Action buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    CutieButton {
                        Layout.fillWidth: true
                        text: timerPage.running ? qsTr("Pause")
                            : (timerPage.remainingSeconds > 0 ? qsTr("Resume") : qsTr("Start"))
                        onClicked: {
                            if (timerPage.running) {
                                timerPage.running = false
                            } else if (timerPage.remainingSeconds > 0) {
                                timerPage.running = true
                            } else {
                                timerPage.startTimerFromPickers()
                            }
                        }
                    }

                    CutieButton {
                        Layout.fillWidth: true
                        text: qsTr("Reset")
                        enabled: timerPage.remainingSeconds > 0 || timerPage.running
                        onClicked: {
                            timerPage.running = false
                            timerPage.remainingSeconds = 0
                            timerPage.totalSeconds = 0
                        }
                    }
                }
            }
        }
    }
}
