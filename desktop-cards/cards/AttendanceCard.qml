import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property QtObject theme
    required property QtObject service

    function eventTime(value) {
        return value ? value.replace("T", " ").slice(0, 16) : ""
    }

    function nextStart(value) {
        return value ? new Date(value).toLocaleString(Qt.locale(), "MM-dd HH:mm") : ""
    }

    function statusText() {
        if (!service.payload.active) return "已停止"
        if (service.payload.mode === "sleeping") return "休眠中"
        if (service.payload.mode === "monitoring") return "监控中"
        if (service.payload.mode === "error") return "异常"
        return "启动中"
    }

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 9

        Row {
            width: parent.width
            height: 25
            spacing: 8

            Text {
                text: "签到"
                color: theme.ink
                font.family: theme.cjkFont
                font.pixelSize: theme.fontTitle
                font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }
            Rectangle {
                width: 6; height: 6; radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: !service.payload.active ? theme.warning
                    : service.payload.mode === "sleeping" ? theme.muted
                    : service.payload.mode === "error" ? theme.warning
                    : theme.success
            }
            Text {
                text: card.statusText()
                color: theme.muted
                font.family: theme.cjkFont
                font.pixelSize: theme.fontSmall
                anchors.verticalCenter: parent.verticalCenter
            }
            Item { width: Math.max(0, parent.width - 114 - action.width); height: 1 }
            Rectangle {
                id: action
                width: 49; height: 24; radius: 8
                color: service.busy ? theme.ringTrack : theme.control
                border.width: 1
                border.color: theme.iconBorder
                Text {
                    anchors.centerIn: parent
                    text: service.busy ? "稍候" : (service.payload.active ? "停止" : "启动")
                    color: theme.ink
                    font.family: theme.cjkFont
                    font.pixelSize: theme.fontSmall
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !service.busy
                    cursorShape: Qt.PointingHandCursor
                    onClicked: service.setActive(!service.payload.active)
                }
            }
        }

        Text {
            width: parent.width
            text: service.payload.lastEvent || "暂无签到事件"
            color: service.payload.error ? theme.warning : theme.ink
            font.family: theme.cjkFont
            font.pixelSize: theme.fontBody
            elide: Text.ElideRight
        }

        Row {
            width: parent.width
            spacing: 12
            Text {
                text: service.payload.pending ? "待发送 " + service.payload.pending : "通知已同步"
                color: service.payload.pending ? theme.warning : theme.muted
                font.family: theme.cjkFont
                font.pixelSize: theme.fontSmall
            }
            Text {
                text: card.eventTime(service.payload.lastAt)
                color: theme.muted
                font.family: theme.uiFont
                font.pixelSize: theme.fontSmall
            }
        }

        Text {
            width: parent.width
            text: service.payload.error
                || (service.payload.mode === "sleeping"
                    ? "下次监控 " + card.nextStart(service.payload.nextStart)
                    : service.payload.mode === "monitoring" ? "正在轮询点名" : "仅在目标课程时段监控")
            color: service.payload.error ? theme.warning : theme.muted
            font.family: theme.cjkFont
            font.pixelSize: theme.fontSmall
            elide: Text.ElideRight
        }
    }
}
