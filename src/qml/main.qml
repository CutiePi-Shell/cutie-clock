import Cutie
import Cutie.Clock
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

CutieWindow {
    id: mainWindow
    width: 400
    height: 800
    visible: true
    allowSplitLayout: false
    title: qsTr("Clock")

    property bool use24Hour: false

    readonly property var tabs: [
        { label: qsTr("Alarm"), icon: "alarm-symbolic" },
        { label: qsTr("Clock"), icon: "preferences-system-time-symbolic" },
        { label: qsTr("Stopwatch"), icon: "chronometer-symbolic" },
        { label: qsTr("Timer"), icon: "hourglass-symbolic" }
    ]

    initialPage: CutiePage {
        width: mainWindow.width
        height: mainWindow.height

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Swipeable tab pages (kept alive so Stopwatch & Timer keep running across tabs)
            SwipeView {
                id: tabSwipeView
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: 0
                clip: true

                AlarmPage {
                    use24Hour: mainWindow.use24Hour
                }

                ClockPage {
                    use24Hour: mainWindow.use24Hour
                    onToggle24Hour: mainWindow.use24Hour = !mainWindow.use24Hour
                }

                StopwatchPage {}

                TimerPage {}
            }

            // Thin divider above bottom navigation bar
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.1)
            }

            // Bottom 4-tab navigation bar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 68
                color: Qt.alpha(Qt.color(Atmosphere.primaryAlphaColor), 0.65)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 0

                    Repeater {
                        model: mainWindow.tabs

                        Item {
                            id: tabItem
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            readonly property bool active: tabSwipeView.currentIndex === index

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                // Icon rendered cleanly via QML Canvas/text fallback + theme icon
                                Item {
                                    width: 24
                                    height: 24
                                    anchors.horizontalCenter: parent.horizontalCenter

                                    Image {
                                        id: tabIcon
                                        anchors.fill: parent
                                        source: "image://icon/" + modelData.icon
                                        sourceSize: Qt.size(24, 24)
                                        fillMode: Image.PreserveAspectFit
                                        opacity: tabItem.active ? 1.0 : 0.42
                                        visible: status === Image.Ready
                                    }

                                    // Clean geometric fallback if icon theme lacks one of the symbolic names
                                    Canvas {
                                        id: fallbackIcon
                                        anchors.fill: parent
                                        visible: tabIcon.status !== Image.Ready
                                        opacity: tabItem.active ? 1.0 : 0.42

                                        onVisibleChanged: if (visible) requestPaint()
                                        Connections {
                                            target: tabItem
                                            function onActiveChanged() { fallbackIcon.requestPaint() }
                                        }

                                        onPaint: {
                                            var ctx = getContext("2d")
                                            ctx.reset()
                                            var c = Atmosphere.textColor
                                            ctx.strokeStyle = c
                                            ctx.fillStyle = c
                                            ctx.lineWidth = 2
                                            ctx.lineCap = "round"
                                            ctx.lineJoin = "round"

                                            if (index === 0) {
                                                // Alarm
                                                ctx.beginPath()
                                                ctx.arc(12, 13, 7.5, 0, Math.PI * 2)
                                                ctx.stroke()
                                                ctx.beginPath()
                                                ctx.moveTo(12, 9)
                                                ctx.lineTo(12, 13)
                                                ctx.lineTo(15, 14.5)
                                                ctx.moveTo(5, 5)
                                                ctx.lineTo(7.5, 7)
                                                ctx.moveTo(19, 5)
                                                ctx.lineTo(16.5, 7)
                                                ctx.stroke()
                                            } else if (index === 1) {
                                                // Clock
                                                ctx.beginPath()
                                                ctx.arc(12, 12, 8.5, 0, Math.PI * 2)
                                                ctx.stroke()
                                                ctx.beginPath()
                                                ctx.moveTo(12, 7.5)
                                                ctx.lineTo(12, 12)
                                                ctx.lineTo(15.5, 14)
                                                ctx.stroke()
                                            } else if (index === 2) {
                                                // Stopwatch
                                                ctx.beginPath()
                                                ctx.arc(12, 13.5, 7.5, 0, Math.PI * 2)
                                                ctx.stroke()
                                                ctx.beginPath()
                                                ctx.moveTo(9.5, 3.5)
                                                ctx.lineTo(14.5, 3.5)
                                                ctx.moveTo(12, 13.5)
                                                ctx.lineTo(12, 9)
                                                ctx.stroke()
                                            } else {
                                                // Timer (hourglass)
                                                ctx.beginPath()
                                                ctx.moveTo(7, 4)
                                                ctx.lineTo(17, 4)
                                                ctx.moveTo(7, 20)
                                                ctx.lineTo(17, 20)
                                                ctx.moveTo(8, 4)
                                                ctx.lineTo(16, 20)
                                                ctx.moveTo(16, 4)
                                                ctx.lineTo(8, 20)
                                                ctx.stroke()
                                            }
                                        }
                                    }
                                }

                                CutieLabel {
                                    text: modelData.label
                                    font.pixelSize: 11
                                    font.bold: tabItem.active
                                    opacity: tabItem.active ? 1.0 : 0.48
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: tabSwipeView.currentIndex = index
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
