import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property QtObject theme
    required property QtObject service
    readonly property var metrics: service.payload.metrics || ({})

    function value(number, digits) {
        return typeof number === "number" && isFinite(number) ? number.toFixed(digits) : "—"
    }

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        Row {
            width: parent.width
            height: 25
            spacing: 8

            Text {
                text: "成绩"
                color: theme.ink
                font.family: theme.cjkFont
                font.pixelSize: theme.fontTitle
                font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }
            Rectangle {
                width: 6; height: 6; radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: service.payload.active ? theme.success : theme.warning
            }
            Text {
                text: service.payload.active ? "监控中" : "已停止"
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

        Row {
            width: parent.width
            height: 46
            spacing: 8
            Repeater {
                model: [
                    { label: "绩点", value: card.value(card.metrics.gpa, 2) },
                    { label: "主修均绩", value: card.value(card.metrics.majorGpa, 2) },
                    { label: "总学分", value: card.value(card.metrics.totalCredits, 1) }
                ]
                Column {
                    required property var modelData
                    width: (card.width - 28 - 16) / 3
                    spacing: 4
                    Text {
                        text: modelData.value
                        color: theme.ink
                        font.family: theme.uiFont
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: modelData.label
                        color: theme.muted
                        font.family: theme.cjkFont
                        font.pixelSize: theme.fontSmall
                    }
                }
            }
        }

        Text {
            width: parent.width
            text: service.payload.error || (service.payload.lastSync ? "更新于 " + service.payload.lastSync.slice(0, 16) : "等待首次成绩同步")
            color: service.payload.error ? theme.warning : theme.muted
            font.family: theme.cjkFont
            font.pixelSize: theme.fontSmall
            elide: Text.ElideRight
        }
    }
}
