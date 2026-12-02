import QtQuick
import "../components" as Components

Components.CardFrame {
    id: card
    required property var host
    required property QtObject homeworkService
    readonly property int rowHeight: 22
    readonly property var homeworkItems: homeworkService.payload.items || []
    readonly property int homeworkRows: Math.min(5, homeworkItems.length)
    readonly property int homeworkAreaHeight: Math.max(28, homeworkRows * 36)
    // 高度跟着条数走：至少 1 行，最多 5 行，再多就滚动
    readonly property int visibleRows: Math.max(1, Math.min(5, host.model.count))
    readonly property int doneCount: {
        let n = 0
        for (let i = 0; i < host.model.count; i++) if (host.model.get(i).done) n++
        return n
    }
    implicitHeight: 28 + 16 + homeworkAreaHeight + 1 + 16 + visibleRows * rowHeight + 24 + 30

    function dueText(value) {
        if (!value) return "无截止时间"
        const date = new Date(value)
        if (isNaN(date.getTime())) return "无截止时间"
        return Qt.formatDateTime(date, "M/d hh:mm")
    }

    function commitInput() {
        const value = noteInput.text.trim()
        if (!value) return
        card.host.addNote(value)
        noteInput.text = ""
    }
    Column { anchors.fill: parent; anchors.margins: 14; spacing: 6
        Item { width: parent.width; height: 16
            Row { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Text { text: "作业"; color: card.theme.ink; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontTitle; font.weight: Font.DemiBold }
                Text { anchors.verticalCenter: parent.verticalCenter; text: card.homeworkItems.length + " 项待完成" + (card.homeworkService.error ? " · 部分来源失败" : ""); color: card.homeworkService.error ? card.theme.warning : card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall }
            }
            Text {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: card.homeworkService.refreshing ? "…" : "↻"
                color: homeworkRefresh.containsMouse ? card.theme.ink : card.theme.muted
                font.family: card.theme.uiFont; font.pixelSize: 14
                MouseArea { id: homeworkRefresh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.homeworkService.refresh() }
            }
        }
        Item { width: parent.width; height: card.homeworkAreaHeight
            ListView { id: homeworkList; anchors.fill: parent; model: card.homeworkItems; clip: true; spacing: 0
                delegate: Item {
                    required property var modelData
                    width: homeworkList.width; height: 36
                    Rectangle { anchors.fill: parent; anchors.bottomMargin: 3; radius: 6; color: homeworkHover.containsMouse ? card.theme.control : "transparent" }
                    Column { anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Text { width: parent.width; text: modelData.title; color: card.theme.ink; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontBody; elide: Text.ElideRight }
                        Text { width: parent.width; text: modelData.course + " · " + card.dueText(modelData.due); color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall; elide: Text.ElideRight }
                    }
                    MouseArea { id: homeworkHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (modelData.url) Qt.openUrlExternally(modelData.url) }
                }
            }
            Text { anchors.centerIn: parent; visible: card.homeworkItems.length === 0
                text: card.homeworkService.error ? card.homeworkService.error : (card.homeworkService.refreshing ? "正在获取作业…" : "暂无待完成作业")
                color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall
            }
        }
        Rectangle { width: parent.width; height: 1; color: card.theme.panelBorder }
        Item { width: parent.width; height: 16
            Row { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Text { text: "Notes"; color: card.theme.ink; font.family: card.theme.uiFont; font.pixelSize: card.theme.fontTitle; font.weight: Font.DemiBold }
                Text { anchors.verticalCenter: parent.verticalCenter; text: card.host.model.count ? (card.host.model.count - card.doneCount) + " 项待办" : "本地"; color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall }
            }
            Text {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                visible: card.doneCount > 0; text: "清除已完成"
                color: clearHover.containsMouse ? card.theme.ink : card.theme.muted
                font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall
                MouseArea { id: clearHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.host.writeNote(["--clear-done"]) }
            }
        }
        Item { width: parent.width; height: card.visibleRows * card.rowHeight
            ListView { id: list; anchors.fill: parent; model: card.host.model; clip: true; spacing: 0
                delegate: Item {
                    id: row
                    width: list.width; height: card.rowHeight
                    HoverHandler { id: rowHover }
                    Rectangle { id: check; width: 14; height: 14; radius: 4; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; color: done ? card.theme.success : card.theme.control; border.width: 1; border.color: card.theme.iconBorder
                        Text { anchors.centerIn: parent; text: done ? "✓" : ""; color: card.theme.checkMark; font.pixelSize: card.theme.fontSmall; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.host.writeNote(["--toggle", String(index)]) }
                    }
                    TextInput {
                        anchors.left: check.right; anchors.leftMargin: 7; anchors.right: del.left; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
                        text: model.text; clip: true
                        color: done ? card.theme.completedText : card.theme.ink; font.strikeout: done
                        font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontBody
                        onEditingFinished: if (text !== model.text) card.host.writeNote(["--set", String(index), text])
                    }
                    // 删除按钮：鼠标移到这一行时才出现
                    Text {
                        id: del
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: 16; horizontalAlignment: Text.AlignHCenter
                        text: "×"; opacity: rowHover.hovered ? 1 : 0
                        color: delHover.containsMouse ? card.theme.warning : card.theme.muted
                        font.family: card.theme.uiFont; font.pixelSize: 15
                        MouseArea { id: delHover; anchors.fill: parent; hoverEnabled: true; enabled: rowHover.hovered; cursorShape: Qt.PointingHandCursor; onClicked: card.host.writeNote(["--delete", String(index)]) }
                    }
                }
            }
            Text { anchors.centerIn: parent; text: "暂无笔记"; color: card.theme.muted; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall; visible: card.host.model.count === 0 }
        }
        Rectangle { width: parent.width; height: 24; radius: 7; color: card.theme.inputPanel; border.width: 1; border.color: noteInput.activeFocus ? card.theme.accent : card.theme.panelBorder
            TextInput { id: noteInput; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 6; verticalAlignment: TextInput.AlignVCenter; text: ""; color: card.theme.ink; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontBody; clip: true; onAccepted: card.commitInput(); onEditingFinished: card.commitInput() }
            Text { anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: "输入笔记，回车保存"; color: card.theme.placeholder; font.family: card.theme.cjkFont; font.pixelSize: card.theme.fontSmall; visible: !noteInput.text && !noteInput.activeFocus }
        }
    }
}
