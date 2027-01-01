import Cutie
import QtQuick
import QtQuick.Layouts

Item {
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

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        CutiePageHeader {
            Layout.fillWidth: true
            title: qsTr("Stopwatch")
        }

        // Main readout + optional laps list
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 16

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: stopwatchPage.laps.length === 0
                    Layout.preferredHeight: stopwatchPage.laps.length > 0 ? 110 : 0

                    CutieLabel {
                        anchors.centerIn: parent
                        text: stopwatchPage.formatElapsed(stopwatchPage.elapsedMs)
                        font.pixelSize: 58
                        font.weight: Font.Normal
                    }
                }

                // Scrollable laps list when laps are recorded
                Flickable {
                    visible: stopwatchPage.laps.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: lapsCol.implicitHeight + 16
                    clip: true

                    Column {
                        id: lapsCol
                        width: parent.width
                        spacing: 8

                        Repeater {
                            model: stopwatchPage.laps

                            Card {
                                padding: 14

                                RowLayout {
                                    Layout.fillWidth: true

                                    CutieLabel {
                                        text: qsTr("Lap %1").arg(modelData.number)
                                        font.pixelSize: 14
                                        opacity: 0.65
                                        Layout.fillWidth: true
                                    }

                                    CutieLabel {
                                        text: modelData.time
                                        font.pixelSize: 17
                                        font.bold: true
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Bottom circular/pill controls (matching reference)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 112

            // Idle: single centered wide pill Play button
            Rectangle {
                visible: stopwatchPage.elapsedMs === 0 && !stopwatchPage.running
                width: 128
                height: 60
                radius: 30
                anchors.centerIn: parent
                color: Atmosphere.primaryColor
                border.color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.12)
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: 2
                    text: "▶"
                    font.pixelSize: 22
                    color: Atmosphere.accentColor
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        stopwatchPage.lastTickMs = Date.now()
                        stopwatchPage.running = true
                    }
                }
            }

            // Active or paused: two circular buttons side by side
            Row {
                visible: stopwatchPage.elapsedMs > 0 || stopwatchPage.running
                anchors.centerIn: parent
                spacing: 72

                // Left button: Lap (when running) or Reset/Stop (when paused)
                Rectangle {
                    width: 64
                    height: 64
                    radius: 32
                    color: Atmosphere.primaryColor
                    border.color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.12)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: stopwatchPage.running ? "⚑" : "■"
                        font.pixelSize: stopwatchPage.running ? 22 : 20
                        color: Atmosphere.accentColor
                    }

                    MouseArea {
                        anchors.fill: parent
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

                // Right button: Pause (when running) or Play/Resume (when paused)
                Rectangle {
                    width: 64
                    height: 64
                    radius: 32
                    color: Atmosphere.primaryColor
                    border.color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.12)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: stopwatchPage.running ? 0 : 2
                        text: stopwatchPage.running ? "⏸" : "▶"
                        font.pixelSize: 22
                        color: Atmosphere.accentColor
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (stopwatchPage.running) {
                                stopwatchPage.running = false
                            } else {
                                stopwatchPage.lastTickMs = Date.now()
                                stopwatchPage.running = true
                            }
                        }
                    }
                }
            }
        }
    }
}
