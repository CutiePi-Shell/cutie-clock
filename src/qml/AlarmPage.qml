import Cutie
import Cutie.Clock
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: alarmPage

    property bool use24Hour: false
    property bool showAddSheet: false

    function pad2(n) {
        return (n < 10 ? "0" : "") + n
    }

    function formatDisplayTime(hour, minute) {
        if (use24Hour)
            return pad2(hour) + ":" + pad2(minute)
        var h12 = hour % 12
        if (h12 === 0)
            h12 = 12
        return pad2(h12) + ":" + pad2(minute)
    }

    function meridiem(hour) {
        return hour >= 12 ? "pm" : "am"
    }

    function openAddSheet() {
        var next = new Date(Date.now() + 60000)
        hourTumbler.currentIndex = next.getHours()
        minuteTumbler.currentIndex = next.getMinutes()
        labelField.text = ""
        showAddSheet = true
    }

    Flickable {
        anchors.fill: parent
        contentHeight: mainColumn.height + 96
        clip: true

        Column {
            id: mainColumn
            width: parent.width
            spacing: 12

            CutiePageHeader {
                width: parent.width
                title: qsTr("Alarm")
            }

            // Empty state when no alarms exist
            Item {
                visible: AlarmManager.alarms.length === 0
                width: parent.width
                height: Math.max(260, alarmPage.height - 220)

                Column {
                    anchors.centerIn: parent
                    spacing: 10

                    CutieLabel {
                        text: qsTr("No alarms set")
                        font.pixelSize: 16
                        opacity: 0.55
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    CutieLabel {
                        text: qsTr("Tap + to add an alarm")
                        font.pixelSize: 13
                        opacity: 0.4
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }

            // Individual alarm cards (matching reference layout)
            Repeater {
                model: AlarmManager.alarms

                Card {
                    id: alarmCard
                    padding: 20

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: timeCol.implicitHeight

                            Column {
                                id: timeCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                spacing: 4

                                Row {
                                    spacing: 6

                                    CutieLabel {
                                        text: alarmPage.formatDisplayTime(modelData.hour, modelData.minute)
                                        font.pixelSize: 34
                                        font.weight: Font.Normal
                                        opacity: modelData.enabled ? 1.0 : 0.45
                                    }

                                    CutieLabel {
                                        visible: !alarmPage.use24Hour
                                        text: alarmPage.meridiem(modelData.hour)
                                        font.pixelSize: 14
                                        opacity: modelData.enabled ? 0.85 : 0.4
                                        anchors.baseline: parent.children[0].baseline
                                    }
                                }

                                CutieLabel {
                                    text: (modelData.label && modelData.label !== "Alarm")
                                        ? modelData.label
                                        : qsTr("Once")
                                    font.pixelSize: 13
                                    opacity: modelData.enabled ? 0.65 : 0.35
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onPressAndHold: alarmMenu.open()
                                onClicked: alarmMenu.open()
                            }

                            CutieMenu {
                                id: alarmMenu

                                CutieMenuItem {
                                    text: qsTr("Delete Alarm")
                                    onClicked: AlarmManager.removeAlarm(modelData.id)
                                }
                            }
                        }

                        CutieToggle {
                            checked: modelData.enabled
                            onToggled: AlarmManager.setAlarmEnabled(modelData.id, checked)
                        }
                    }
                }
            }

            CutieLabel {
                visible: AlarmManager.wakeStatus !== ""
                text: AlarmManager.wakeStatus
                width: parent.width - 40
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 12
                opacity: 0.55
                wrapMode: Text.WordWrap
            }
        }
    }

    // Floating '+' Action Button (bottom-right)
    Rectangle {
        id: addFab
        width: 58
        height: 58
        radius: 29
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 22
        anchors.bottomMargin: 22
        color: Atmosphere.primaryColor
        border.color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.12)
        border.width: 1
        z: 10

        Text {
            anchors.centerIn: parent
            text: "+"
            font.pixelSize: 32
            font.weight: Font.Light
            color: Atmosphere.textColor
        }

        MouseArea {
            anchors.fill: parent
            onClicked: alarmPage.openAddSheet()
        }
    }

    // New Alarm Modal Overlay
    Rectangle {
        visible: alarmPage.showAddSheet
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.55)
        z: 20

        MouseArea {
            anchors.fill: parent
            onClicked: alarmPage.showAddSheet = false
        }

        Card {
            anchors.centerIn: parent
            spacing: 16
            color: Atmosphere.primaryColor

            MouseArea {
                anchors.fill: parent
            }

            CutieLabel {
                text: qsTr("New Alarm")
                font.pixelSize: 18
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14

                Tumbler {
                    id: hourTumbler
                    model: 24
                    visibleItemCount: 5
                    height: 210
                    Layout.preferredWidth: 82
                    delegate: Text {
                        readonly property int dist: Math.min(
                            Math.abs(hourTumbler.currentIndex - index),
                            24 - Math.abs(hourTumbler.currentIndex - index)
                        )
                        text: alarmPage.pad2(modelData)
                        font.pixelSize: dist === 0 ? 38 : (dist === 1 ? 26 : 19)
                        font.bold: dist === 0
                        opacity: dist === 0 ? 1.0 : (dist === 1 ? 0.35 : 0.14)
                        color: Atmosphere.textColor
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        height: 42
                    }
                }

                Rectangle {
                    width: 1
                    height: 150
                    color: Qt.alpha(Qt.color(Atmosphere.textColor), 0.12)
                    Layout.alignment: Qt.AlignVCenter
                }

                Tumbler {
                    id: minuteTumbler
                    model: 60
                    visibleItemCount: 5
                    height: 210
                    Layout.preferredWidth: 82
                    delegate: Text {
                        readonly property int dist: Math.min(
                            Math.abs(minuteTumbler.currentIndex - index),
                            60 - Math.abs(minuteTumbler.currentIndex - index)
                        )
                        text: alarmPage.pad2(modelData)
                        font.pixelSize: dist === 0 ? 38 : (dist === 1 ? 26 : 19)
                        font.bold: dist === 0
                        opacity: dist === 0 ? 1.0 : (dist === 1 ? 0.35 : 0.14)
                        color: Atmosphere.textColor
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        height: 42
                    }
                }
            }

            CutieTextField {
                id: labelField
                Layout.fillWidth: true
                placeholderText: qsTr("Label (optional)")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                CutieButton {
                    Layout.fillWidth: true
                    text: qsTr("Cancel")
                    color: Qt.alpha(Qt.color(Atmosphere.secondaryAlphaColor), 0.25)
                    onClicked: alarmPage.showAddSheet = false
                }

                CutieButton {
                    Layout.fillWidth: true
                    text: qsTr("Add")
                    onClicked: {
                        AlarmManager.addAlarm(
                            hourTumbler.currentIndex,
                            minuteTumbler.currentIndex,
                            labelField.text
                        )
                        alarmPage.showAddSheet = false
                    }
                }
            }
        }
    }
}
