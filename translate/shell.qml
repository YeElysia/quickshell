import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    property string sourceLang: "auto"
    property string targetLang: "smart"
    property string translatedText: ""
    property string detectedLabel: ""
    property string targetLabel: ""
    property string phoneticText: ""
    property var dictEntries: []
    property bool loading: false
    property string statusHint: ""

    readonly property var targetOptions: [
        { code: "smart", label: "智能(中↔英)" },
        { code: "zh-CN", label: "简体中文" },
        { code: "en",    label: "English" },
        { code: "ja",    label: "日本語" }
    ]

    function triggerTranslate() {
        const txt = srcInput.text.trim()
        if (!txt) {
            translatedText = ""
            detectedLabel = ""
            targetLabel = ""
            phoneticText = ""
            dictEntries = []
            loading = false
            return
        }
        loading = true
        transProc.running = false
        transProc.command = ["/usr/bin/python3", "/home/yee/.config/quickshell/translate/translate.py", root.sourceLang, root.targetLang, txt]
        transProc.running = true
    }

    function copyTranslation() {
        if (!translatedText) return
        copyProc.command = ["bash", "-lc", "printf %s \"$1\" | wl-copy", "_", translatedText]
        copyProc.running = true
        statusHint = "✓ 已复制译文"
        hintTimer.restart()
    }

    function pasteClipboard() {
        pasteProc.running = true
    }

    function swapContent() {
        if (!translatedText) return
        const oldTr = translatedText
        srcInput.text = oldTr
        if (targetLang === "zh-CN") targetLang = "en"
        else if (targetLang === "en") targetLang = "zh-CN"
        debounceTimer.restart()
    }

    // Read initial text from /tmp/yee-translate-init.txt if present
    Process {
        id: initProc
        command: ["bash", "-lc", "if [ -s /tmp/yee-translate-init.txt ]; then cat /tmp/yee-translate-init.txt; rm -f /tmp/yee-translate-init.txt; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const initTxt = text.trim()
                if (initTxt) {
                    srcInput.text = initTxt
                    root.triggerTranslate()
                }
            }
        }
    }

    Process {
        id: transProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                try {
                    const obj = JSON.parse(text.trim())
                    if (obj.ok) {
                        root.translatedText = obj.translation || ""
                        root.detectedLabel = obj.detected_label || ""
                        root.targetLabel = obj.target_label || ""
                        root.phoneticText = obj.phonetic || ""
                        root.dictEntries = obj.dict || []
                    } else {
                        root.translatedText = "翻译失败: " + (obj.error || "网络异常")
                        root.dictEntries = []
                    }
                } catch (e) {
                    root.translatedText = "解析失败"
                }
            }
        }
    }

    Process { id: copyProc; running: false }

    Process {
        id: pasteProc
        command: ["wl-paste", "-n"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim()) {
                    srcInput.text = text.trim()
                    root.triggerTranslate()
                }
            }
        }
    }

    Timer {
        id: debounceTimer
        interval: 350
        repeat: false
        onTriggered: root.triggerTranslate()
    }

    Timer {
        id: hintTimer
        interval: 1800
        repeat: false
        onTriggered: root.statusHint = ""
    }

    PanelWindow {
        id: win
        implicitWidth: 840
        implicitHeight: 450
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.focusable: true
        WlrLayershell.namespace: "yee-translate"

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: 18
            color: "#dc101924"
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#e014202e" }
                GradientStop { position: 1.0; color: "#ea0d1520" }
            }
            border.width: 1
            border.color: "#4ca8cce0"

            // Top specular highlight
            Rectangle {
                anchors.top: parent.top; anchors.topMargin: 1
                anchors.left: parent.left; anchors.right: parent.right
                anchors.leftMargin: 18; anchors.rightMargin: 18
                height: 1; color: "#28ffffff"
            }

            Column {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // ================= HEADER =================
                Item {
                    width: parent.width
                    height: 30

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Text {
                            text: "󰗊  Google Translate"
                            color: "#a8c9d8"
                            font.family: "Maple Mono NF"
                            font.pixelSize: 15; font.bold: true
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            visible: root.detectedLabel !== "" && root.targetLabel !== ""
                            text: root.detectedLabel + "  →  " + root.targetLabel
                            color: "#8ea0b2"
                            font.family: "LXGW WenKai Mono Screen"
                            font.pixelSize: 12
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Repeater {
                            model: root.targetOptions
                            Rectangle {
                                required property var modelData
                                readonly property bool active: root.targetLang === modelData.code
                                height: 24
                                width: lbl.implicitWidth + 16
                                radius: 8
                                color: active ? "#a8c9d8" : "#263544"
                                border.width: 1
                                border.color: active ? "#a8c9d8" : "#3a5064"
                                Text {
                                    id: lbl
                                    anchors.centerIn: parent
                                    text: parent.modelData.label
                                    color: parent.active ? "#0d131c" : "#aab7c5"
                                    font.family: "LXGW WenKai Mono Screen"
                                    font.pixelSize: 11; font.bold: parent.active
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.targetLang = parent.modelData.code
                                        root.triggerTranslate()
                                    }
                                }
                            }
                        }

                        // Swap button
                        Rectangle {
                            width: 28; height: 24; radius: 8
                            color: swapMa.containsMouse ? "#384f66" : "#263544"
                            border.width: 1; border.color: "#3a5064"
                            Text { anchors.centerIn: parent; text: "⇄"; color: "#a8c9d8"; font.family: "Maple Mono NF"; font.pixelSize: 13 }
                            MouseArea {
                                id: swapMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.swapContent()
                            }
                        }

                        // Close button
                        Rectangle {
                            width: 26; height: 24; radius: 8
                            color: closeMa.containsMouse ? "#55d38e8e" : "#263544"
                            border.width: 1; border.color: "#3a5064"
                            Text { anchors.centerIn: parent; text: "✕"; color: "#f1f4f8"; font.family: "Maple Mono NF"; font.pixelSize: 12 }
                            MouseArea {
                                id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.quit()
                            }
                        }
                    }
                }

                // ================= DUAL PANE =================
                Row {
                    width: parent.width
                    height: 326
                    spacing: 12

                    // LEFT: SOURCE INPUT
                    Rectangle {
                        width: (parent.width - 12) / 2
                        height: parent.height
                        radius: 14
                        color: "#66162433"
                        border.width: 1
                        border.color: srcInput.activeFocus ? "#66a8c9d8" : "#2ea8cce0"

                        Flickable {
                            id: srcFlick
                            anchors.fill: parent
                            anchors.margins: 14
                            contentWidth: width
                            contentHeight: Math.max(height, srcInput.implicitHeight)
                            clip: true

                            TextEdit {
                                id: srcInput
                                width: srcFlick.width
                                height: Math.max(srcFlick.height, implicitHeight)
                                color: "#f1f4f8"
                                selectionColor: "#55a8c9d8"
                                selectedTextColor: "#ffffff"
                                font.family: "LXGW WenKai Mono Screen"
                                font.pixelSize: 15
                                wrapMode: TextEdit.Wrap
                                focus: true
                                onTextChanged: debounceTimer.restart()
                                Keys.onEscapePressed: Qt.quit()
                                Keys.onReturnPressed: (ev) => {
                                    if (ev.modifiers & Qt.ControlModifier) {
                                        root.copyTranslation()
                                        ev.accepted = true
                                    } else {
                                        ev.accepted = false
                                    }
                                }

                                Text {
                                    visible: srcInput.text.length === 0
                                    text: "输入或粘贴要翻译的文本...\n\n• 停顿自动实时翻译\n• Ctrl+Enter 复制译文\n• Esc 关闭窗口"
                                    color: "#647687"
                                    font.family: "LXGW WenKai Mono Screen"
                                    font.pixelSize: 14
                                    lineHeight: 1.45
                                }
                            }
                        }
                    }

                    // RIGHT: TRANSLATION RESULT
                    Rectangle {
                        width: (parent.width - 12) / 2
                        height: parent.height
                        radius: 14
                        color: "#55121d2a"
                        border.width: 1
                        border.color: "#2ea8cce0"

                        Flickable {
                            id: outFlick
                            anchors.fill: parent
                            anchors.margins: 14
                            contentWidth: width
                            contentHeight: outCol.implicitHeight
                            clip: true

                            Column {
                                id: outCol
                                width: outFlick.width
                                spacing: 10

                                Text {
                                    visible: root.loading
                                    text: "翻译中..."
                                    color: "#8ea0b2"
                                    font.family: "LXGW WenKai Mono Screen"
                                    font.pixelSize: 14
                                }

                                TextEdit {
                                    visible: !root.loading && root.translatedText !== ""
                                    width: parent.width
                                    text: root.translatedText
                                    readOnly: true
                                    selectByMouse: true
                                    color: "#f1f4f8"
                                    selectionColor: "#55a8c9d8"
                                    font.family: "LXGW WenKai Mono Screen"
                                    font.pixelSize: 16
                                    wrapMode: TextEdit.Wrap
                                }

                                Text {
                                    visible: !root.loading && root.phoneticText !== ""
                                    width: parent.width
                                    text: "/ " + root.phoneticText + " /"
                                    color: "#a8c9d8"
                                    font.family: "Maple Mono NF"
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                }

                                Rectangle {
                                    visible: !root.loading && root.dictEntries.length > 0
                                    width: parent.width; height: 1; color: "#24a8cce0"
                                }

                                Repeater {
                                    model: root.loading ? [] : root.dictEntries
                                    Column {
                                        required property var modelData
                                        width: outCol.width
                                        spacing: 2
                                        Text {
                                            text: modelData.pos
                                            color: "#d3bd8f"
                                            font.family: "Maple Mono NF"
                                            font.pixelSize: 11; font.bold: true
                                        }
                                        Text {
                                            width: parent.width
                                            text: modelData.terms
                                            color: "#aab7c5"
                                            font.family: "LXGW WenKai Mono Screen"
                                            font.pixelSize: 13
                                            wrapMode: Text.Wrap
                                        }
                                    }
                                }

                                Text {
                                    visible: !root.loading && root.translatedText === ""
                                    text: "译文与词典释义将显示在这里"
                                    color: "#526373"
                                    font.family: "LXGW WenKai Mono Screen"
                                    font.pixelSize: 14
                                }
                            }
                        }
                    }
                }

                // ================= BOTTOM ACTION BAR =================
                Item {
                    width: parent.width
                    height: 30

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.statusHint !== "" ? root.statusHint : "Google Translate · 自动检测 · 双栏实时翻译"
                        color: root.statusHint !== "" ? "#9fc9a8" : "#71818d"
                        font.family: "LXGW WenKai Mono Screen"
                        font.pixelSize: 12
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Rectangle {
                            width: 96; height: 28; radius: 8
                            color: pasteMa.containsMouse ? "#344a5e" : "#263544"
                            border.width: 1; border.color: "#3a5064"
                            Text { anchors.centerIn: parent; text: "󰅌 粘贴剪贴板"; color: "#cbd5e1"; font.family: "LXGW WenKai Mono Screen"; font.pixelSize: 11 }
                            MouseArea {
                                id: pasteMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.pasteClipboard()
                            }
                        }

                        Rectangle {
                            width: 58; height: 28; radius: 8
                            color: clearMa.containsMouse ? "#344a5e" : "#263544"
                            border.width: 1; border.color: "#3a5064"
                            Text { anchors.centerIn: parent; text: "清空"; color: "#cbd5e1"; font.family: "LXGW WenKai Mono Screen"; font.pixelSize: 11 }
                            MouseArea {
                                id: clearMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { srcInput.text = ""; srcInput.forceActiveFocus() }
                            }
                        }

                        Rectangle {
                            width: 116; height: 28; radius: 8
                            color: copyBtnMa.containsMouse ? "#bdd9e6" : "#a8c9d8"
                            Text { anchors.centerIn: parent; text: "复制译文  Ctrl↵"; color: "#0d131c"; font.family: "LXGW WenKai Mono Screen"; font.pixelSize: 11; font.bold: true }
                            MouseArea {
                                id: copyBtnMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.copyTranslation()
                            }
                        }
                    }
                }
            }
        }
    }
}
