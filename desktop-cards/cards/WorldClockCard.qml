import QtQuick
import "../components" as Components

// 世界时钟：时区偏移由 WorldClockService 用 python zoneinfo 算好（含夏令时）
Components.CardFrame {
    id: card
    property var service: null

    property double nowMs: Date.now()

    readonly property var list: (service && service.entries) ? service.entries : []
    readonly property int localOffset: -new Date().getTimezoneOffset() * 60

    implicitHeight: 14 + 16 + 6 + Math.max(1, list.length) * 22 + 12

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: card.nowMs = Date.now()
    }

    // 把某个时区的“墙上时间”转成 Date，再用本地格式显示
    function timeIn(offset) {
        return new Date(card.nowMs + (offset - card.localOffset) * 1000)
    }

    function dayBadge(offset) {
        const target = card.timeIn(offset)
        const now = new Date(card.nowMs)
        const a = target.getFullYear() * 10000 + (target.getMonth() + 1) * 100 + target.getDate()
        const b = now.getFullYear() * 10000 + (now.getMonth() + 1) * 100 + now.getDate()
        if (a > b) return "明天"
        if (a < b) return "昨天"
        return ""
    }

    function offsetLabel(offset) {
        const diff = Math.round((offset - card.localOffset) / 3600)
        if (diff === 0) return "本地"
        return (diff > 0 ? "+" : "") + diff + "h"
    }

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 2

        Item {
            width: parent.width
            height: 15
            Text {
                text: "世界时钟"
                color: card.theme.ink
                font.family: card.theme.cjkFont
                font.pixelSize: card.theme.fontTitle
                font.weight: Font.DemiBold
            }
            Text {
                anchors.right: parent.right
                text: Qt.formatDateTime(new Date(card.nowMs), "HH:mm")
                color: card.theme.accent
                font.family: card.theme.uiFont
                font.pixelSize: card.theme.fontSmall
            }
        }

        Item { width: parent.width; height: 4 }

        Repeater {
            model: card.list
            delegate: Item {
                width: parent.width
                height: 22

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.city
                    color: card.theme.muted
                    font.family: card.theme.cjkFont
                    font.pixelSize: card.theme.fontBody
                }

                Text {
                    anchors.centerIn: parent
                    text: Qt.formatDateTime(card.timeIn(modelData.offset), "HH:mm")
                    color: card.theme.ink
                    font.family: card.theme.uiFont
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    Text {
                        text: card.dayBadge(modelData.offset)
                        color: card.theme.quotaAccent
                        font.family: card.theme.cjkFont
                        font.pixelSize: card.theme.fontSmall
                    }
                    Text {
                        text: card.offsetLabel(modelData.offset)
                        color: card.theme.muted
                        font.family: card.theme.uiFont
                        font.pixelSize: card.theme.fontSmall
                    }
                }
            }
        }
    }
}
