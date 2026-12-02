import Quickshell
import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property date now: clock.date
    readonly property int offset: (new Date(now.getFullYear(), now.getMonth(), 1).getDay() + 6) % 7
    readonly property int daysInMonth: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
    // 只画本月需要的行数（4~6 行），卡片高度跟着变
    readonly property int rows: Math.ceil((offset + daysInMonth) / 7)
    readonly property int cell: 18
    implicitHeight: 12 + 15 + 5 + 14 + 5 + rows * cell + (rows - 1) * 1 + 12

    Column {
        anchors.fill: parent; anchors.margins: 12; spacing: 5
        Text { height: 15; text: card.now.getFullYear() + "年" + (card.now.getMonth() + 1) + "月"; color: card.theme.ink; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontTitle; font.weight: Font.DemiBold }
        Row { spacing: 4
            Repeater { model: ["一","二","三","四","五","六","日"]
                delegate: Text { width: 34; height: 14; horizontalAlignment: Text.AlignHCenter; text: modelData; color: index >= 5 ? card.theme.accent : card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall }
            }
        }
        Grid {
            columns: 7; columnSpacing: 4; rowSpacing: 1
            Repeater { model: card.rows * 7
                delegate: Item {
                    readonly property int day: index - card.offset + 1
                    readonly property bool valid: day > 0 && day <= card.daysInMonth
                    readonly property bool isToday: day === card.now.getDate()
                    width: 34; height: card.cell
                    Rectangle { anchors.centerIn: parent; width: card.cell; height: card.cell; radius: card.cell / 2; color: card.theme.accent; visible: parent.valid && parent.isToday }
                    Text {
                        anchors.centerIn: parent; visible: parent.valid; text: parent.day
                        color: parent.isToday ? card.theme.checkMark : (index % 7 >= 5 ? card.theme.accent : card.theme.muted)
                        opacity: parent.isToday || parent.day > card.now.getDate() ? 1 : 0.6
                        font.family: card.theme.uiFont; font.pixelSize: card.theme.fontSmall; font.weight: parent.isToday ? Font.Bold : Font.Normal
                    }
                }
            }
        }
    }
}
