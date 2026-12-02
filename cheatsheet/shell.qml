import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls

// 每个显示器一个 PanelWindow（screen 固定）。
// 不要在一个窗口上改 screen —— Quickshell 0.3.2 在 setScreen 时会段错误。
Scope {
    id: root

    property var rows: []
    property bool shown: true
    property bool pendingShow: false
    property string targetScreen: Quickshell.env("CHEAT_SCREEN") || "HDMI-A-1"

    property real keyColW: 100
    property real actColW: 220
    property real tagColW: 60

    readonly property int padL: 18
    readonly property int padR: 24
    readonly property int padY: 16
    readonly property int rowH: 30
    readonly property int colGap: 26

    function reload() {
        loader.running = true
    }

    function recomputeWidths() {
        let kw = 0, aw = 0, tw = 0
        for (let i = 0; i < rows.length; i++) {
            mKey.text = rows[i].key;    kw = Math.max(kw, mKey.advanceWidth)
            mAct.text = rows[i].action; aw = Math.max(aw, mAct.advanceWidth)
            mTag.text = "[" + rows[i].cat + "]"; tw = Math.max(tw, mTag.advanceWidth)
        }
        keyColW = Math.ceil(kw) + 14
        actColW = Math.ceil(aw) + 22
        tagColW = Math.ceil(tw) + 10
    }

    function copyRow(r) {
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy", "sh",
                                 r.key + "  " + r.action])
    }

    function catColor(group) {
        switch (group) {
        case "应用与启动": return "#89b4fa"
        case "窗口":       return "#cba6f7"
        case "焦点与移动": return "#94e2d5"
        case "工作区":     return "#a6e3a1"
        case "截图与取色": return "#f9e2af"
        case "媒体与亮度": return "#fab387"
        case "壁纸":       return "#f5c2e7"
        case "系统":       return "#f38ba8"
        default:           return "#9399b2"
        }
    }

    IpcHandler {
        target: "cheatsheet"
        function showOn(name: string): void {
            root.shown = false
            if (name) root.targetScreen = name
            root.reload()
            root.pendingShow = true
        }
        function hide(): void { root.shown = false }
        function toggleOn(name: string): void {
            if (root.shown) { root.shown = false; return }
            root.showOn(name)
        }
    }

    Process {
        id: loader
        command: [(Quickshell.env("HOME") || "/home/yee") + "/.config/hypr/scripts/cheatsheet.sh", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    root.rows = d.rows || []
                    root.recomputeWidths()
                } catch (e) {
                    console.warn("cheatsheet: bad json:", e)
                }
            }
        }
    }

    TextMetrics { id: mKey; font.family: "Maple Mono NF"; font.pixelSize: 14 }
    TextMetrics { id: mAct; font.family: "Noto Sans CJK SC"; font.pixelSize: 14 }
    TextMetrics { id: mTag; font.family: "Noto Sans CJK SC"; font.pixelSize: 12 }

    Timer {
        id: showTimer
        interval: 40
        repeat: false
        running: root.pendingShow
        onTriggered: root.pendingShow = false, root.shown = true
    }

    Component.onCompleted: reload()

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.shown && modelData.name === root.targetScreen
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: win.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            WlrLayershell.focusable: true
            WlrLayershell.namespace: "yee-cheatsheet"

            readonly property string screenName: modelData.name
            readonly property int cols: modelData.width >= 1900 ? 3 : (modelData.width >= 900 ? 2 : 1)
            readonly property int colW: 14 + root.keyColW + root.actColW + root.tagColW
            readonly property int cardW: root.padL + cols * colW + (cols - 1) * root.colGap + root.padR
            readonly property var filtered: {
                const q = query.trim().toLowerCase()
                if (q === "") return root.rows
                return root.rows.filter(r => (r.key + " " + r.action + " " + r.group).toLowerCase().includes(q))
            }
            readonly property int perCol: Math.max(1, Math.ceil(filtered.length / cols))
            readonly property int listH: Math.min(modelData.height - 200, perCol * root.rowH + 26)
            readonly property int cardH: root.padY * 2 + 26 + 10 + 36 + 10 + listH

            property string query: ""

            function columnRows(i) {
                return filtered.slice(i * perCol, (i + 1) * perCol)
            }

            onVisibleChanged: {
                if (visible) { query = ""; list.contentY = 0 }
            }
            onFilteredChanged: list.contentY = 0

            MouseArea { anchors.fill: parent; onClicked: root.shown = false }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: Math.min(parent.width - 120, win.cardW)
                height: Math.min(parent.height - 120, win.cardH)
                radius: 18
                color: Qt.rgba(30 / 255, 30 / 255, 46 / 255, 0.97)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.09)
                clip: true

                MouseArea { anchors.fill: parent }

                Column {
                    x: root.padL
                    y: root.padY
                    width: card.width - root.padL - root.padR
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 26
                        Text {
                            text: "快捷键速查"
                            color: "#cdd6f4"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 17
                            font.bold: true
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.rows.length + " 条 · Esc 关闭 · 点击复制"
                            color: "#6c7086"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 12
                        }
                    }

                    TextField {
                        id: search
                        width: parent.width
                        height: 36
                        placeholderText: "输入关键字过滤 —— 工作区 / 截图 / 系统 / SUPER …"
                        color: "#cdd6f4"
                        placeholderTextColor: "#585b70"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 14
                        focus: win.visible
                        leftPadding: 12
                        background: Rectangle {
                            radius: 10
                            color: Qt.rgba(49 / 255, 50 / 255, 68 / 255, 0.75)
                            border.width: 1
                            border.color: search.activeFocus ? "#89b4fa" : Qt.rgba(1, 1, 1, 0.06)
                        }
                        onTextChanged: win.query = text
                        Keys.onEscapePressed: root.shown = false
                    }

                    Flickable {
                        id: list
                        width: parent.width
                        height: win.listH
                        contentHeight: colRow.height
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Keys.onEscapePressed: root.shown = false

                        Row {
                            id: colRow
                            spacing: root.colGap

                            Repeater {
                                model: win.cols
                                delegate: Column {
                                    id: colItem
                                    property int colIndex: index
                                    width: win.colW
                                    spacing: 0

                                    Item {
                                        width: parent.width
                                        height: 22
                                        Text {
                                            x: 14
                                            width: root.keyColW
                                            text: "键位"
                                            color: "#585b70"
                                            font.family: "Noto Sans CJK SC"
                                            font.pixelSize: 11
                                        }
                                        Text {
                                            x: 14 + root.keyColW
                                            width: root.actColW
                                            text: "动作"
                                            color: "#585b70"
                                            font.family: "Noto Sans CJK SC"
                                            font.pixelSize: 11
                                        }
                                        Text {
                                            x: 14 + root.keyColW + root.actColW
                                            width: root.tagColW
                                            text: "分类"
                                            color: "#585b70"
                                            horizontalAlignment: Text.AlignRight
                                            font.family: "Noto Sans CJK SC"
                                            font.pixelSize: 11
                                        }
                                    }

                                    Repeater {
                                        model: win.columnRows(colItem.colIndex)
                                        delegate: Rectangle {
                                            width: colItem.width
                                            height: root.rowH
                                            radius: 8
                                            color: hover.hovered ? Qt.rgba(49 / 255, 50 / 255, 68 / 255, 0.9) : "transparent"

                                            HoverHandler { id: hover }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.copyRow(modelData)
                                            }

                                            Rectangle {
                                                width: 3
                                                height: parent.height - 10
                                                anchors.left: parent.left
                                                anchors.verticalCenter: parent.verticalCenter
                                                radius: 2
                                                color: root.catColor(modelData.group)
                                                opacity: 0.9
                                            }

                                            Row {
                                                x: 14
                                                spacing: 0
                                                anchors.verticalCenter: parent.verticalCenter

                                                Text {
                                                    width: root.keyColW
                                                    text: modelData.key
                                                    color: "#89b4fa"
                                                    font.family: "Maple Mono NF"
                                                    font.pixelSize: 14
                                                    elide: Text.ElideRight
                                                }
                                                Text {
                                                    width: root.actColW
                                                    text: modelData.action
                                                    color: "#cdd6f4"
                                                    font.family: "Noto Sans CJK SC"
                                                    font.pixelSize: 14
                                                    elide: Text.ElideRight
                                                }
                                                Text {
                                                    width: root.tagColW
                                                    text: "[" + modelData.cat + "]"
                                                    color: root.catColor(modelData.group)
                                                    horizontalAlignment: Text.AlignRight
                                                    font.family: "Noto Sans CJK SC"
                                                    font.pixelSize: 12
                                                    opacity: 0.85
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
