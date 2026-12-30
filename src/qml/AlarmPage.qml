import Cutie
import Cutie.Clock
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

CutiePage {
    id: alarmPage

    function pad2(n) {
        return (n < 10 ? "0" : "") + n
    }

    Component.onCompleted: {
        var now = new Date()
        hourTumbler.currentIndex = now.getHours()
        minuteTumbler.currentIndex = (now.getMinutes() + 1) % 60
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
                title: qsTr("Alarm")
                description: qsTr("Wakes device %1s early via systemd D-Bus").arg(AlarmManager.wakeLeadSeconds)
            }

            // ── New Alarm Picker Card (matches cutie-settings DateAndTime.qml) ──
            Card {
                spacing: 14

                CutieLabel {
                    text: qsTr("New Alarm")
                    font.pixelSize: 16
                    font.bold: true
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: pickerRow.implicitWidth + 28
                    implicitHeight: pickerRow.implicitHeight + 16
                    color: "transparent"
                    border.color: Atmosphere.primaryColor
                    border.width: 2
                    radius: 14

                    RowLayout {
                        id: pickerRow
                        anchors.centerIn: parent
                        spacing: 12

                        Tumbler {
                            id: hourTumbler
                            model: 24
                            visibleItemCount: 3
                            height: 180
                            Layout.preferredWidth: 80
                            delegate: Text {
                                text: alarmPage.pad2(modelData)
                                font.pixelSize: hourTumbler.currentIndex === index ? 44 : 26
                                font.bold: hourTumbler.currentIndex === index
                                opacity: hourTumbler.currentIndex === index ? 1.0 : 0.25
                                color: Atmosphere.textColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                height: 60
                            }
                        }

                        Text {
                            text: ":"
                            color: Atmosphere.textColor
                            font.pixelSize: 44
                            opacity: 0.45
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Tumbler {
                            id: minuteTumbler
                            model: 60
                            visibleItemCount: 3
                            height: 180
                            Layout.preferredWidth: 80
                            delegate: Text {
                                text: alarmPage.pad2(modelData)
                                font.pixelSize: minuteTumbler.currentIndex === index ? 44 : 26
                                font.bold: minuteTumbler.currentIndex === index
                                opacity: minuteTumbler.currentIndex === index ? 1.0 : 0.25
                                color: Atmosphere.textColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                height: 60
                            }
                        }
                    }
                }

                CutieTextField {
                    id: labelField
                    Layout.fillWidth: true
                    placeholderText: qsTr("Label (optional, e.g. Wake up)")
                }

                CutieButton {
                    text: qsTr("Add Alarm")
                    Layout.fillWidth: true
                    onClicked: {
                        AlarmManager.addAlarm(
                            hourTumbler.currentIndex,
                            minuteTumbler.currentIndex,
                            labelField.text
                        )
                        labelField.text = ""
                    }
                }

                CutieLabel {
                    visible: AlarmManager.wakeStatus !== ""
                    text: AlarmManager.wakeStatus
                    font.pixelSize: 12
                    opacity: 0.75
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            // ── Saved Alarms List ───────────────────────────────────────────────
            Card {
                spacing: 12

                CutieLabel {
                    text: qsTr("Alarms")
                    font.pixelSize: 16
                    font.bold: true
                }

                CutieLabel {
                    visible: AlarmManager.alarms.length === 0
                    text: qsTr("No alarms set yet.")
                    font.pixelSize: 13
                    opacity: 0.65
                }

                Repeater {
                    model: AlarmManager.alarms

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                CutieLabel {
                                    text: alarmPage.pad2(modelData.hour) + ":" + alarmPage.pad2(modelData.minute)
                                    font.pixelSize: 28
                                    font.bold: true
                                    opacity: modelData.enabled ? 1.0 : 0.45
                                }

                                CutieLabel {
                                    text: modelData.label
                                    font.pixelSize: 13
                                    opacity: modelData.enabled ? 0.8 : 0.45
                                }
                            }

                            CutieToggle {
                                checked: modelData.enabled
                                onToggled: AlarmManager.setAlarmEnabled(modelData.id, checked)
                            }

                            CutieButton {
                                text: "×"
                                implicitWidth: 38
                                color: "transparent"
                                onClicked: AlarmManager.removeAlarm(modelData.id)
                            }
                        }

                        Rectangle {
                            visible: index < AlarmManager.alarms.length - 1
                            Layout.fillWidth: true
                            height: 1
                            color: Atmosphere.secondaryAlphaColor
                            opacity: 0.15
                        }
                    }
                }
            }
        }
    }
}
