import Cutie
import QtQuick
import QtQuick.Layouts

CutiePage {
    id: stopwatchPage

    property bool running: false
    property int elapsedMs: 0
    property double lastTickMs: 0
    property var laps: []

    function formatElapsed(ms) {
        var totalSeconds = Math.floor(ms / 1000)
        var minutes = Math.floor(totalSeconds / 60)
        var seconds = totalSeconds % 60
        var centiseconds = Math.floor((ms % 1000) / 10)
        return (minutes < 10 ? "0" : "") + minutes + ":"
             + (seconds < 10 ? "0" : "") + seconds + "."
             + (centiseconds < 10 ? "0" : "") + centiseconds
    }

    Timer {
        interval: 33
        running: stopwatchPage.running
        repeat: true
        onTriggered: {
            var now = Date.now()
            stopwatchPage.elapsedMs += (now - stopwatchPage.lastTickMs)
            stopwatchPage.lastTickMs = now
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
                title: qsTr("Stopwatch")
            }

            Card {
                spacing: 18

                CutieLabel {
                    text: stopwatchPage.formatElapsed(stopwatchPage.elapsedMs)
                    font.pixelSize: 48
                    font.bold: true
                    Layout.alignment: Qt.AlignHCenter
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    CutieButton {
                        Layout.fillWidth: true
                        text: stopwatchPage.running ? qsTr("Pause") : qsTr("Start")
                        onClicked: {
                            if (stopwatchPage.running) {
                                stopwatchPage.running = false
                            } else {
                                stopwatchPage.lastTickMs = Date.now()
                                stopwatchPage.running = true
                            }
                        }
                    }

                    CutieButton {
                        Layout.fillWidth: true
                        text: stopwatchPage.running ? qsTr("Lap") : qsTr("Reset")
                        enabled: stopwatchPage.elapsedMs > 0
                        onClicked: {
                            if (stopwatchPage.running) {
                                var updated = stopwatchPage.laps.slice()
                                updated.unshift({
                                    number: updated.length + 1,
                                    time: stopwatchPage.formatElapsed(stopwatchPage.elapsedMs)
                                })
                                stopwatchPage.laps = updated
                            } else {
                                stopwatchPage.elapsedMs = 0
                                stopwatchPage.laps = []
                            }
                        }
                    }
                }
            }

            Card {
                visible: stopwatchPage.laps.length > 0
                spacing: 10

                CutieLabel {
                    text: qsTr("Laps")
                    font.pixelSize: 16
                    font.bold: true
                }

                Repeater {
                    model: stopwatchPage.laps

                    RowLayout {
                        Layout.fillWidth: true

                        CutieLabel {
                            text: qsTr("Lap %1").arg(modelData.number)
                            font.pixelSize: 14
                            opacity: 0.75
                            Layout.fillWidth: true
                        }

                        CutieLabel {
                            text: modelData.time
                            font.pixelSize: 16
                            font.bold: true
                        }
                    }
                }
            }
        }
    }
}
