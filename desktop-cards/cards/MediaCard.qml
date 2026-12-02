import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property QtObject theme
    required property QtObject service
    readonly property bool active: service.hasPlayer
    function formatTime(seconds) {
        const s = Math.max(0, Math.floor(seconds))
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    Item {
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; anchors.topMargin: 12; anchors.bottomMargin: 10

        // 封面：有封面图就显示，没有就显示音符
        Rectangle {
            id: cover
            width: 46; height: 46; radius: 10
            anchors.left: parent.left; anchors.top: parent.top
            color: theme.control; border.width: 1; border.color: theme.iconBorder; clip: true
            Text { anchors.centerIn: parent; text: "♫"; color: theme.accent; font.family: theme.uiFont; font.pixelSize: 18; visible: art.status !== Image.Ready }
            Image { id: art; anchors.fill: parent; anchors.margins: 1; source: card.service.artUrl; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true; sourceSize.width: 92; sourceSize.height: 92 }
        }

        Column {
            anchors.left: cover.right; anchors.leftMargin: 11; anchors.right: controls.left; anchors.rightMargin: 8
            anchors.verticalCenter: cover.verticalCenter; spacing: 3
            Text { width: parent.width; text: card.service.title; color: theme.ink; font.family: theme.cjkFont; font.pixelSize: theme.fontTitle; font.weight: Font.DemiBold; elide: Text.ElideRight }
            Text { width: parent.width; text: card.service.artist; color: theme.muted; font.family: theme.cjkFont; font.pixelSize: theme.fontSmall; elide: Text.ElideRight }
        }

        Row {
            id: controls
            spacing: 4; anchors.right: parent.right; anchors.verticalCenter: cover.verticalCenter
            opacity: card.active ? 1 : 0.35
            Repeater {
                model: ["‹", card.service.playing ? "❚❚" : "▶", "›"]
                delegate: Rectangle {
                    width: 24; height: 24; radius: 12
                    color: hover.containsMouse && card.active ? card.theme.iconBorder : card.theme.control
                    border.width: 1; border.color: card.theme.iconBorder
                    Text { anchors.centerIn: parent; text: modelData; color: theme.accent; font.family: theme.uiFont; font.pixelSize: index === 1 ? 9 : 15 }
                    MouseArea {
                        id: hover
                        anchors.fill: parent; hoverEnabled: true; enabled: card.active
                        cursorShape: card.active ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: index === 0 ? card.service.previous() : index === 1 ? card.service.togglePlaying() : card.service.next()
                    }
                }
            }
        }

        // 进度条：播放器不提供时长时隐藏
        Item {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: 12; visible: card.service.length > 0
            Text { id: elapsed; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: card.formatTime(card.service.position); color: theme.muted; font.family: theme.uiFont; font.pixelSize: theme.fontSmall }
            Text { id: total; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: card.formatTime(card.service.length); color: theme.muted; font.family: theme.uiFont; font.pixelSize: theme.fontSmall }
            Rectangle {
                anchors.left: elapsed.right; anchors.leftMargin: 8; anchors.right: total.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                height: 3; radius: 2; color: theme.ringTrack
                Rectangle { width: parent.width * Math.min(1, card.service.position / Math.max(1, card.service.length)); height: parent.height; radius: 2; color: theme.accent }
            }
        }
    }
}
