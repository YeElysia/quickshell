import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property QtObject theme
    required property QtObject service
    readonly property color modeColor: service.focusMode ? theme.quotaAccent : theme.success
    border.color: service.justFinished ? modeColor : theme.panelBorder

    // 结束提示：边框闪烁几秒
    SequentialAnimation on opacity {
        running: card.service.justFinished; loops: Animation.Infinite
        NumberAnimation { to: 0.55; duration: 500 }
        NumberAnimation { to: 1; duration: 500 }
        onRunningChanged: if (!running) card.opacity = 1
    }

    Item {
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14

        Components.MeterRing {
            id: ring
            width: 40; height: 40; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            theme: card.theme; size: 40; lineWidth: 3; label: ""
            value: card.service.progress * 100; displayValue: ""; ringColor: card.modeColor
        }

        Column {
            anchors.left: ring.right; anchors.leftMargin: 11; anchors.verticalCenter: parent.verticalCenter; spacing: 1
            Row { spacing: 6
                Text {
                    text: card.service.focusMode ? "专注" : "休息"; color: card.modeColor
                    font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall; font.weight: Font.DemiBold
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.service.switchMode() }
                }
                Text { text: "今日 " + card.service.completedToday + " 个"; color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall }
            }
            Text { text: card.service.display; color: card.theme.ink; font.family: card.theme.uiFont; font.pixelSize: 20; font.weight: Font.DemiBold }
        }

        Row {
            spacing: 4; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: [card.service.running ? "❚❚" : "▶", "↺"]
                delegate: Rectangle {
                    width: 26; height: 26; radius: 13
                    color: hover.containsMouse ? card.theme.iconBorder : card.theme.control
                    border.width: 1; border.color: card.theme.iconBorder
                    Text { anchors.centerIn: parent; text: modelData; color: card.theme.accent; font.family: card.theme.uiFont; font.pixelSize: index === 0 ? 9 : 14 }
                    MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: index === 0 ? card.service.toggle() : card.service.reset() }
                }
            }
        }
    }
}
