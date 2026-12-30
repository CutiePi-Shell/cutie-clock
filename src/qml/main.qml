import Cutie
import Cutie.Clock
import QtQuick
import QtQuick.Layouts

CutieWindow {
    id: mainWindow
    width: 400
    height: 800
    visible: true
    title: qsTr("Clock")

    property date now: new Date()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: mainWindow.now = new Date()
    }

    property var pages: [
        {
            text: qsTr("Clock"),
            subText: qsTr("Current time and date"),
            icon: "preferences-system-time-symbolic",
            componentPath: "ClockPage.qml"
        },
        {
            text: qsTr("Alarm"),
            subText: qsTr("Wakes device %1s early via D-Bus").arg(AlarmManager.wakeLeadSeconds),
            icon: "alarm-symbolic",
            componentPath: "AlarmPage.qml"
        },
        {
            text: qsTr("Stopwatch"),
            subText: qsTr("Measure elapsed time and laps"),
            icon: "chronometer-symbolic",
            componentPath: "StopwatchPage.qml"
        },
        {
            text: qsTr("Timer"),
            subText: qsTr("Countdown with alert"),
            icon: "preferences-system-time-symbolic",
            componentPath: "TimerPage.qml"
        }
    ]

    initialPage: CutiePage {
        width: mainWindow.width
        height: mainWindow.height

        Flickable {
            anchors.fill: parent
            contentHeight: rootColumn.height + 32
            clip: true

            Column {
                id: rootColumn
                width: parent.width
                spacing: 16

                CutiePageHeader {
                    width: parent.width
                    title: mainWindow.title
                }

                // Live time summary card at the top of the home screen
                Card {
                    spacing: 4

                    CutieLabel {
                        text: Qt.formatTime(mainWindow.now, "HH:mm:ss")
                        font.pixelSize: 44
                        font.bold: true
                        Layout.alignment: Qt.AlignHCenter
                    }

                    CutieLabel {
                        text: Qt.formatDate(mainWindow.now, "dddd, MMM d, yyyy")
                        font.pixelSize: 14
                        opacity: 0.75
                        Layout.alignment: Qt.AlignHCenter
                    }
                }

                // Navigation list (same pattern as cutie-settings)
                Column {
                    width: parent.width

                    Repeater {
                        model: mainWindow.pages

                        CutieListItem {
                            text: modelData.text
                            subText: modelData.subText
                            icon.name: modelData.icon
                            icon.color: Atmosphere.textColor

                            onClicked: {
                                var comp = Qt.createComponent(modelData.componentPath)
                                if (comp.status === Component.Ready) {
                                    mainWindow.pageStack.push(comp, {})
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Full-window ringing overlay whenever an alarm or timer goes off
    AlarmRingingOverlay {
        anchors.fill: parent
        z: 100
    }
}
