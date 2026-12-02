import Quickshell
import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property QtObject service

    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property var dayNames: ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
    readonly property var periodTimes: ["08:00", "08:50", "10:00", "10:50", "11:40", "13:25", "14:15", "15:05", "16:15", "17:05", "18:50"]
    readonly property var courses: service.payload.courses || []
    readonly property int today: (clock.date.getDay() + 6) % 7 + 1
    readonly property int periodHeight: 34
    readonly property int railWidth: 64
    readonly property int weekNumber: {
        const parts = (service.payload.winterWeek1Monday || "").split("-")
        if (parts.length !== 3) return 0
        const start = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]), 12)
        const date = clock.date
        const now = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12)
        return Math.max(1, Math.floor((now - start) / 604800000) + 1)
    }
    implicitHeight: 12 + 20 + 8 + 24 + 4 + periodHeight * 11 + 12

    Column {
        anchors.fill: parent; anchors.margins: 12; spacing: 4
        Item {
            width: parent.width; height: 20
            Text {
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                text: card.service.payload.term || "课程表"
                color: card.theme.ink; font.family: card.theme.cjkFont
                font.pixelSize: card.theme.fontTitle; font.weight: Font.DemiBold
            }
            Text {
                anchors.right: refresh.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                text: card.weekNumber > 0 ? "第 " + card.weekNumber + " 周" : ""
                color: card.theme.muted; font.family: card.theme.cjkFont
                font.pixelSize: card.theme.fontSmall
            }
            Text {
                id: refresh
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: "↻"; color: refreshArea.containsMouse ? card.theme.ink : card.theme.muted
                font.family: card.theme.uiFont; font.pixelSize: 14
                MouseArea {
                    id: refreshArea; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.service.reload()
                }
            }
        }

        Row {
            width: parent.width; height: 24; spacing: 4
            Item { width: card.railWidth; height: parent.height }
            Repeater {
                model: 7
                delegate: Rectangle {
                    required property int index
                    width: (card.width - 24 - card.railWidth - 7 * 4) / 7
                    height: 24; radius: 6
                    color: card.today === index + 1 ? card.theme.control : "transparent"
                    Text {
                        anchors.centerIn: parent; text: card.dayNames[index]
                        color: card.today === index + 1 ? card.theme.ink : card.theme.muted
                        font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontBody
                        font.weight: card.today === index + 1 ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }

        Item {
            width: parent.width; height: card.periodHeight * 11
            Repeater {
                model: 11
                delegate: Item {
                    required property int index
                    x: 0; y: index * card.periodHeight
                    width: card.railWidth; height: card.periodHeight
                    Text {
                        anchors.left: parent.left; anchors.top: parent.top
                        text: card.periodTimes[index]
                        color: card.theme.muted; font.family: card.theme.uiFont
                        font.pixelSize: card.theme.fontSmall
                    }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 50; anchors.top: parent.top
                        text: index + 1
                        color: card.theme.placeholder; font.family: card.theme.uiFont
                        font.pixelSize: card.theme.fontSmall
                    }
                }
            }

            Repeater {
                model: 11
                delegate: Rectangle {
                    required property int index
                    x: card.railWidth; y: index * card.periodHeight
                    width: parent.width - x; height: 1
                    color: card.theme.panelBorder; opacity: 0.32
                }
            }

            Row {
                x: card.railWidth + 4; width: parent.width - x; height: parent.height; spacing: 4
                Repeater {
                    model: 7
                    delegate: Item {
                        required property int index
                        readonly property int day: index + 1
                        width: (card.width - 24 - card.railWidth - 7 * 4) / 7
                        height: card.periodHeight * 11
                        Rectangle {
                            anchors.fill: parent; radius: 7
                            color: card.today === day ? card.theme.control : "transparent"
                            opacity: card.today === day ? 0.34 : 0
                        }
                        Repeater {
                            model: card.courses.filter(course => course.day === day)
                            delegate: Rectangle {
                                required property var modelData
                                x: 2; y: (modelData.start - 1) * card.periodHeight + 2
                                width: parent.width - 4
                                height: (modelData.end - modelData.start + 1) * card.periodHeight - 4
                                radius: 7; color: card.theme.courseAccent
                                Column {
                                    anchors.fill: parent; anchors.margins: 5; spacing: 2
                                    Text {
                                        width: parent.width; text: modelData.name
                                        color: card.theme.checkMark; font.family: card.theme.cjkFont
                                        font.pixelSize: card.theme.fontBody; font.weight: Font.DemiBold
                                        wrapMode: Text.Wrap; elide: Text.ElideRight
                                        maximumLineCount: modelData.end - modelData.start >= 2 ? 3 : 2
                                    }
                                    Text {
                                        width: parent.width; text: modelData.location
                                        color: card.theme.checkMark; opacity: 0.78
                                        font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall
                                        wrapMode: Text.Wrap; elide: Text.ElideRight
                                        maximumLineCount: 2
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Text {
                anchors.centerIn: parent; visible: card.service.error !== ""
                text: "课程表读取失败"
                color: card.theme.warning; font.family: card.theme.cjkFont
                font.pixelSize: card.theme.fontBody
            }
        }
    }
}
