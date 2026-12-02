import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property var payload
    Column { anchors.fill: parent; anchors.margins: 14; spacing: 8
        Row { spacing: 8
            Text { text: "GitHub"; color: card.theme.ink; font.family: card.theme.uiFont; font.pixelSize: 12; font.weight: Font.DemiBold }
            Text { text: "yeelysia"; color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: 10 }
        }
        Text { text: (card.payload || {}).available ? ((card.payload || {}).name || "yeelysia") : ((card.payload || {}).error || "GitHub 数据不可用"); color: card.theme.ink; font.family: card.theme.cjkFont; font.pixelSize: 11; elide: Text.ElideRight; width: parent.width }
        Row { spacing: 18
            Text { text: "仓库 " + ((card.payload || {}).publicRepos || 0); color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: 10 }
            Text { text: "关注者 " + ((card.payload || {}).followers || 0); color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: 10 }
        }
        Text { text: "★ " + ((card.payload || {}).stars || 0) + "  ·  following " + ((card.payload || {}).following || 0); color: card.theme.accent; font.family: card.theme.uiFont; font.pixelSize: 10 }
    }
}
