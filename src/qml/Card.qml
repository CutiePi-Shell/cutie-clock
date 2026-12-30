import QtQuick
import QtQuick.Layouts
import Cutie

// Rounded translucent panel matching cutie-system-monitor's Card design.
// Put any child items inside:
//
//   Card {
//       spacing: 12
//       CutieLabel { text: "Hello" }
//   }
Rectangle {
    id: card

    default property alias content: layout.data
    property alias spacing: layout.spacing
    property int padding: 18

    width: parent.width - 32
    anchors.horizontalCenter: parent.horizontalCenter
    height: layout.implicitHeight + padding * 2
    radius: 16
    color: Qt.rgba(
        Atmosphere.secondaryAlphaColor.r,
        Atmosphere.secondaryAlphaColor.g,
        Atmosphere.secondaryAlphaColor.b,
        0.1
    )

    ColumnLayout {
        id: layout
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: card.padding
        }
    }
}
