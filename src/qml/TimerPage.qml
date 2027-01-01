import Cutie
import Cutie.Clock
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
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

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        CutiePageHeader {
            Layout.fillWidth: true
            title: qsTr("Timer")
        }

        // Center area: 5-row H:M:S tumblers when idle, or large countdown when active
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Idle: 3-column 5-row tumbler picker with vertical hairlines (matching reference)
            RowLayout {
                visible: !timerPage.running && timerPage.remainingSeconds === 0
                anchors.centerIn: parent
                width: Math.min(parent.width - 32, 340)
                spacing: 0

                Tumbler {
                    id: hoursTumbler
                    model: 24
                    visibleItemCount: 5
                    height: 280
                    Layout.fillWidth: true
                    delegate: Text {
                        readonly property int dist: Math.min(
                            Math.abs(hoursTumbler.currentIndex - index),
                            24 - Math.abs(hoursTumbler.currentIndex - index)
                        )
                        text: timerPage.pad2(modelData)
                        font.pixelSize: dist === 0 ? 44 : (dist === 1 ? 30 : 22)
                        font.weight: dist === 0 ? Font.Normal : Font.Light
                        opacity: dist === 0 ? 1.0 : (dist === 1 ? 0.30 : 0.12)
                        color: Atmosphere.textColor
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        height: 56
                    }
                }

                Rectangle {
                    width: 1
                    height: 200
                    color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.1)
                    Layout.alignment: Qt.AlignVCenter
                }

                Tumbler {
                    id: minutesTumbler
                    model: 60
                    currentIndex: 5
                    visibleItemCount: 5
                    height: 280
                    Layout.fillWidth: true
                    delegate: Text {
                        readonly property int dist: Math.min(
                            Math.abs(minutesTumbler.currentIndex - index),
                            60 - Math.abs(minutesTumbler.currentIndex - index)
                        )
                        text: timerPage.pad2(modelData)
                        font.pixelSize: dist === 0 ? 44 : (dist === 1 ? 30 : 22)
                        font.weight: dist === 0 ? Font.Normal : Font.Light
                        opacity: dist === 0 ? 1.0 : (dist === 1 ? 0.30 : 0.12)
                        color: Atmosphere.textColor
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        height: 56
                    }
                }

                Rectangle {
                    width: 1
                    height: 200
                    color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.1)
                    Layout.alignment: Qt.AlignVCenter
                }

                Tumbler {
                    id: secondsTumbler
                    model: 60
                    visibleItemCount: 5
                    height: 280
                    Layout.fillWidth: true
                    delegate: Text {
                        readonly property int dist: Math.min(
                            Math.abs(secondsTumbler.currentIndex - index),
                            60 - Math.abs(secondsTumbler.currentIndex - index)
                        )
                        text: timerPage.pad2(modelData)
                        font.pixelSize: dist === 0 ? 44 : (dist === 1 ? 30 : 22)
                        font.weight: dist === 0 ? Font.Normal : Font.Light
                        opacity: dist === 0 ? 1.0 : (dist === 1 ? 0.30 : 0.12)
                        color: Atmosphere.textColor
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        height: 56
                    }
                }
            }

            // Active countdown display
            Column {
                visible: timerPage.running || timerPage.remainingSeconds > 0
                anchors.centerIn: parent
                width: Math.min(parent.width - 48, 320)
                spacing: 20

                CutieLabel {
                    text: timerPage.formatRemaining(timerPage.remainingSeconds)
                    font.pixelSize: 56
                    font.weight: Font.Normal
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                Rectangle {
                    width: parent.width
                    height: 5
                    radius: 3
                    color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.14)

                    Rectangle {
                        height: parent.height
                        radius: 3
                        color: Atmosphere.accentColor
                        width: timerPage.totalSeconds > 0
                            ? parent.width * (timerPage.remainingSeconds / timerPage.totalSeconds)
                            : 0
                    }
                }
            }
        }

        // Bottom pill / circular controls (matching reference)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 112

            // Idle: centered pill Play button
            Rectangle {
                visible: !timerPage.running && timerPage.remainingSeconds === 0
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
                    onClicked: timerPage.startTimerFromPickers()
                }
            }

            // Running / Paused: Reset + Pause/Resume circular buttons
            Row {
                visible: timerPage.running || timerPage.remainingSeconds > 0
                anchors.centerIn: parent
                spacing: 72

                Rectangle {
                    width: 64
                    height: 64
                    radius: 32
                    color: Atmosphere.primaryColor
                    border.color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.12)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "■"
                        font.pixelSize: 20
                        color: Atmosphere.accentColor
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            timerPage.running = false
                            timerPage.remainingSeconds = 0
                            timerPage.totalSeconds = 0
                        }
                    }
                }

                Rectangle {
                    width: 64
                    height: 64
                    radius: 32
                    color: Atmosphere.primaryColor
                    border.color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.12)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: timerPage.running ? 0 : 2
                        text: timerPage.running ? "⏸" : "▶"
                        font.pixelSize: 22
                        color: Atmosphere.accentColor
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: timerPage.running = !timerPage.running
                    }
                }
            }
        }
    }
}
