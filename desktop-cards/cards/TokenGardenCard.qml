import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property QtObject theme
    required property QtObject service
    Row { anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
        Rectangle { width: 38; height: 38; radius: 19; anchors.verticalCenter: parent.verticalCenter; color: theme.control; border.width: 1; border.color: theme.iconBorder
            Text { anchors.centerIn: parent; text: "⚑"; color: theme.iconAccent; font.family: theme.uiFont; font.pixelSize: 16 }
        }
        // 脚本给的是按周对齐的 5 周网格（一行一周，周一开头），今天金色圈，未来的日子不画；颜色按开方分 4 档
        Canvas { id: matrix; width: 77; height: 54; anchors.verticalCenter: parent.verticalCenter
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const days = (Array.isArray(card.service.days) ? card.service.days : []).slice(0, 35)
                const maxValue = Math.max(1, ...days.map(day => Number(day.total || 0)))
                const todayKey = Qt.formatDate(new Date(), "yyyy-MM-dd")
                const accent = card.theme.accent
                for (let i = 0; i < days.length; i++) {
                    if (days[i].date > todayKey) continue
                    const value = Number(days[i].total || 0)
                    const level = value ? Math.ceil(Math.sqrt(value / maxValue) * 4) : 0
                    const alpha = [0.12, 0.32, 0.52, 0.76, 1][level]
                    const x = (i % 7) * 11 + 5.5, y = Math.floor(i / 7) * 11 + 5
                    ctx.fillStyle = Qt.rgba(accent.r, accent.g, accent.b, alpha)
                    ctx.beginPath(); ctx.arc(x, y, 3.2, 0, Math.PI * 2); ctx.fill()
                    if (days[i].date === todayKey) {
                        ctx.strokeStyle = card.theme.quotaAccent; ctx.lineWidth = 1.2
                        ctx.beginPath(); ctx.arc(x, y, 5, 0, Math.PI * 2); ctx.stroke()
                    }
                }
            }
            Connections { target: card.service; function onDaysChanged() { matrix.requestPaint() } }
        }
        Column { width: parent.width - 38 - 77 - 24; anchors.verticalCenter: parent.verticalCenter; spacing: 3
            Item { width: parent.width; height: 22
                Text { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "今日用量"; color: theme.ink; font.family: theme.cjkFont; font.pixelSize: theme.fontTitle; font.weight: Font.DemiBold }
                Text {
                    id: refreshIcon
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: "↻"; color: refreshHover.containsMouse ? theme.ink : theme.accent; font.family: theme.uiFont; font.pixelSize: 15
                    RotationAnimation on rotation { running: card.service.syncing; from: 0; to: 360; duration: 900; loops: Animation.Infinite; onRunningChanged: if (!running) refreshIcon.rotation = 0 }
                    MouseArea { id: refreshHover; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.service.refresh() }
                }
            }
            Text { width: parent.width; text: card.service.available ? formatTokens(card.service.total) + "  ·  " + card.service.requests + " 次" : "暂无数据"; color: theme.ink; font.family: theme.uiFont; font.pixelSize: theme.fontBody; elide: Text.ElideRight }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: card.service.error || card.service.refreshStatus || ("更新于 " + card.service.lastAt)
                color: card.service.error ? theme.warning : theme.muted
                font.family: theme.cjkFont; font.pixelSize: theme.fontSmall
            }
        }
    }
    function formatTokens(value) { if (value >= 1000000000) return (value / 1000000000).toFixed(1) + "B"; if (value >= 1000000) return (value / 1000000).toFixed(1) + "M"; if (value >= 1000) return (value / 1000).toFixed(1) + "K"; return String(value) }
}
