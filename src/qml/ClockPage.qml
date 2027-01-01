import Cutie
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: clockPage

    property bool use24Hour: false
    property date now: new Date()
    property var worldClocks: []
    property bool showCitySheet: false

    signal toggle24Hour()

    readonly property var availableCities: [
        { name: "UTC", offsetMinutes: 0 },
        { name: "London", offsetMinutes: 0 },
        { name: "Paris", offsetMinutes: 60 },
        { name: "Helsinki", offsetMinutes: 120 },
        { name: "Dubai", offsetMinutes: 240 },
        { name: "Mumbai", offsetMinutes: 330 },
        { name: "Singapore", offsetMinutes: 480 },
        { name: "Tokyo", offsetMinutes: 540 },
        { name: "Sydney", offsetMinutes: 600 },
        { name: "New York", offsetMinutes: -300 },
        { name: "Chicago", offsetMinutes: -360 },
        { name: "Los Angeles", offsetMinutes: -480 }
    ]

    function pad2(n) {
        return (n < 10 ? "0" : "") + n
    }

    function formatClockTime(d) {
        if (use24Hour)
            return Qt.formatTime(d, "HH:mm:ss")
        return Qt.formatTime(d, "hh:mm:ss")
    }

    function formatCurrentSubtitle(d) {
        var datePart = Qt.formatDate(d, "dd/MM/yyyy")
        if (use24Hour)
            return qsTr("Current: %1").arg(datePart)
        var ap = d.getHours() >= 12 ? "pm" : "am"
        return qsTr("Current: %1 %2").arg(datePart).arg(ap)
    }

    function formatCityTime(offsetMinutes) {
        var utcMs = clockPage.now.getTime() + clockPage.now.getTimezoneOffset() * 60000
        var cityDate = new Date(utcMs + offsetMinutes * 60000)
        var h = cityDate.getHours()
        var m = cityDate.getMinutes()
        if (use24Hour)
            return pad2(h) + ":" + pad2(m)
        var h12 = h % 12
        if (h12 === 0)
            h12 = 12
        return pad2(h12) + ":" + pad2(m) + (h >= 12 ? " pm" : " am")
    }

    function formatOffsetLabel(offsetMinutes) {
        var sign = offsetMinutes >= 0 ? "+" : "-"
        var absM = Math.abs(offsetMinutes)
        var h = Math.floor(absM / 60)
        var m = absM % 60
        return "UTC" + sign + h + (m > 0 ? (":" + pad2(m)) : "")
    }

    function addCity(city) {
        for (var i = 0; i < worldClocks.length; ++i) {
            if (worldClocks[i].name === city.name)
                return
        }
        var updated = worldClocks.slice()
        updated.push(city)
        worldClocks = updated
    }

    function removeCity(name) {
        var updated = []
        for (var i = 0; i < worldClocks.length; ++i) {
            if (worldClocks[i].name !== name)
                updated.push(worldClocks[i])
        }
        worldClocks = updated
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: clockPage.now = new Date()
    }

    Flickable {
        anchors.fill: parent
        contentHeight: mainColumn.height + 96
        clip: true

        Column {
            id: mainColumn
            width: parent.width
            spacing: 14

            Item {
                width: parent.width
                height: header.height

                CutiePageHeader {
                    id: header
                    width: parent.width
                    title: qsTr("Clock")
                }

                // Overflow menu button (top-right, matching reference)
                Item {
                    width: 40
                    height: 40
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: "⋮"
                        font.pixelSize: 22
                        color: Atmosphere.textColor
                        opacity: 0.75
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: clockMenu.open()
                    }

                    CutieMenu {
                        id: clockMenu

                        CutieMenuItem {
                            text: clockPage.use24Hour
                                ? qsTr("Switch to 12-Hour Format")
                                : qsTr("Switch to 24-Hour Format")
                            onClicked: clockPage.toggle24Hour()
                        }
                    }
                }
            }

            // Large centered digital time readout
            Column {
                width: parent.width
                spacing: 6
                topPadding: 8
                bottomPadding: 16

                CutieLabel {
                    text: clockPage.formatClockTime(clockPage.now)
                    font.pixelSize: 52
                    font.weight: Font.Normal
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                CutieLabel {
                    text: clockPage.formatCurrentSubtitle(clockPage.now)
                    font.pixelSize: 14
                    opacity: 0.6
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }

            // Empty state when no world clocks are added (matching reference)
            Item {
                visible: clockPage.worldClocks.length === 0
                width: parent.width
                height: Math.max(220, clockPage.height - 320)

                Column {
                    anchors.centerIn: parent
                    spacing: 12

                    Canvas {
                        id: pinCanvas
                        width: 56
                        height: 56
                        anchors.horizontalCenter: parent.horizontalCenter
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.fillStyle = Qt.alpha(Qt.color(Atmosphere.accentColor), 0.35)
                            ctx.beginPath()
                            ctx.arc(28, 22, 16, Math.PI, 0, false)
                            ctx.quadraticCurveTo(44, 34, 28, 50)
                            ctx.quadraticCurveTo(12, 34, 12, 22)
                            ctx.closePath()
                            ctx.fill()

                            ctx.fillStyle = Atmosphere.primaryColor
                            ctx.beginPath()
                            ctx.arc(28, 22, 6, 0, Math.PI * 2)
                            ctx.fill()
                        }
                    }

                    CutieLabel {
                        text: qsTr("No clocks here")
                        font.pixelSize: 15
                        opacity: 0.45
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }

            // Added world clock cards
            Repeater {
                model: clockPage.worldClocks

                Card {
                    padding: 18

                    RowLayout {
                        Layout.fillWidth: true

                        Column {
                            Layout.fillWidth: true
                            spacing: 2

                            CutieLabel {
                                text: modelData.name
                                font.pixelSize: 18
                                font.bold: true
                            }

                            CutieLabel {
                                text: clockPage.formatOffsetLabel(modelData.offsetMinutes)
                                font.pixelSize: 12
                                opacity: 0.6
                            }
                        }

                        CutieLabel {
                            text: clockPage.formatCityTime(modelData.offsetMinutes)
                            font.pixelSize: 26
                            font.weight: Font.Normal
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressAndHold: cityMenu.open()
                        onClicked: cityMenu.open()
                    }

                    CutieMenu {
                        id: cityMenu

                        CutieMenuItem {
                            text: qsTr("Remove %1").arg(modelData.name)
                            onClicked: clockPage.removeCity(modelData.name)
                        }
                    }
                }
            }
        }
    }

    // Floating '+' Action Button (bottom-right)
    Rectangle {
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
            onClicked: clockPage.showCitySheet = true
        }
    }

    // World Clock City Picker Modal
    Rectangle {
        visible: clockPage.showCitySheet
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.55)
        z: 20

        MouseArea {
            anchors.fill: parent
            onClicked: clockPage.showCitySheet = false
        }

        Card {
            anchors.centerIn: parent
            spacing: 12
            color: Atmosphere.primaryColor

            MouseArea {
                anchors.fill: parent
            }

            CutieLabel {
                text: qsTr("Add World Clock")
                font.pixelSize: 18
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            Flickable {
                Layout.fillWidth: true
                Layout.preferredHeight: 280
                contentHeight: cityCol.implicitHeight
                clip: true

                Column {
                    id: cityCol
                    width: parent.width

                    Repeater {
                        model: clockPage.availableCities

                        CutieListItem {
                            text: modelData.name
                            subText: clockPage.formatOffsetLabel(modelData.offsetMinutes)
                            onClicked: {
                                clockPage.addCity(modelData)
                                clockPage.showCitySheet = false
                            }
                        }
                    }
                }
            }

            CutieButton {
                Layout.fillWidth: true
                text: qsTr("Close")
                color: Qt.alpha(Qt.color(Atmosphere.secondaryAlphaColor), 0.25)
                onClicked: clockPage.showCitySheet = false
            }
        }
    }
}
