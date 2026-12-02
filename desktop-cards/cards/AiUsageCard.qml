import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property var payload
    property var service: null

    Column { anchors.fill: parent; anchors.margins: 14; spacing: 5
        Text { text: "Codex · 5 小时"; color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: 10 }
        Rectangle { width: parent.width; height: 6; radius: 3; color: card.theme.control
            Rectangle { width: parent.width * Math.min(1, ((card.payload.codex || {}).primary || {}).used / 100); height: parent.height; radius: 3; color: card.theme.accent }
        }
        Text { text: card.payload.codex && card.payload.codex.available ? Math.round(card.payload.codex.primary.used) + "% 已用" : (card.payload.error || "暂无 Codex 数据"); color: card.theme.ink; font.family: card.theme.uiFont; font.pixelSize: 10; elide: Text.ElideRight }
        Text { text: "Codex · 7 天周限额"; color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: 10 }
        Rectangle { width: parent.width; height: 6; radius: 3; color: card.theme.control
            Rectangle { width: parent.width * Math.min(1, ((card.payload.codex || {}).secondary || {}).used / 100); height: parent.height; radius: 3; color: card.theme.quotaAccent }
        }
        Text { text: card.payload.codex && card.payload.codex.available ? Math.round(card.payload.codex.secondary.used) + "% 已用" : (card.payload.error || "暂无周限额数据"); color: card.theme.ink; font.family: card.theme.uiFont; font.pixelSize: 10; elide: Text.ElideRight }
    }

    // 右上角手动刷新
    Item {
        id: refreshButton
        width: 20; height: 20
        anchors { top: parent.top; right: parent.right; topMargin: 8; rightMargin: 10 }
        opacity: card.service && card.service.refreshing ? 0.5 : 1

        Text {
            anchors.centerIn: parent
            text: card.service && card.service.refreshing ? "…" : "↻"
            color: refreshArea.containsMouse ? card.theme.accent : card.theme.muted
            font.family: card.theme.uiFont
            font.pixelSize: 13
        }

        MouseArea {
            id: refreshArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (card.service) card.service.refresh()
        }
    }
}
