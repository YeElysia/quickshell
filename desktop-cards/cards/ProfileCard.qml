import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: card
    required property QtObject theme
    required property QtObject layout
    property string avatarSource: ""
    property var targetScreen: null

    screen: targetScreen || Quickshell.screens.find(screen => screen.name === "HDMI-A-1") || Quickshell.screens[0]

    anchors {
        top: true
        left: true
    }
    margins {
        top: layoutConfig.y !== undefined ? layoutConfig.y : 46
        left: layoutConfig.x !== undefined ? layoutConfig.x : 22
    }

    readonly property var layoutConfig: layout.payload.profile || ({})
    implicitWidth: layoutConfig.width !== undefined ? layoutConfig.width : 286
    implicitHeight: layoutConfig.height !== undefined ? layoutConfig.height : 92
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "yee-profile-card"

    property string hostName: ""
    property int uptimeSeconds: 0

    readonly property string greeting: {
        const h = new Date().getHours()
        if (h < 5) return "夜深了"
        if (h < 9) return "早上好"
        if (h < 12) return "上午好"
        if (h < 14) return "中午好"
        if (h < 18) return "下午好"
        if (h < 23) return "晚上好"
        return "夜深了"
    }

    readonly property string uptimeText: {
        const s = uptimeSeconds
        const d = Math.floor(s / 86400)
        const h = Math.floor((s % 86400) / 3600)
        const m = Math.floor((s % 3600) / 60)
        if (d > 0) return "已运行 " + d + " 天 " + h + " 小时"
        if (h > 0) return "已运行 " + h + " 小时 " + m + " 分"
        return "刚开机 " + m + " 分钟"
    }

    Process {
        id: hostProc
        command: ["cat", "/proc/sys/kernel/hostname"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: card.hostName = text.trim()
        }
    }

    Process {
        id: uptimeProc
        command: ["cat", "/proc/uptime"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const secs = parseFloat(text.trim().split(" ")[0])
                if (!isNaN(secs)) card.uptimeSeconds = Math.floor(secs)
            }
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: uptimeProc.running = true
    }

    Rectangle {
        id: panel
        anchors.fill: parent
        radius: theme.radius
        color: theme.panel
        gradient: Gradient {
            GradientStop { position: 0.0; color: theme.panel }
            GradientStop { position: 1.0; color: theme.panelOverlayEnd }
        }
        border.width: 1
        border.color: theme.panelBorder

        // Subtle top edge specular highlight matching CardFrame
        Rectangle {
            z: 10
            anchors.top: parent.top
            anchors.topMargin: 1
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: theme.radius
            anchors.rightMargin: theme.radius
            height: 1
            color: "#22ffffff"
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14

            Rectangle {
                id: avatarRing
                width: 52
                height: 52
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                radius: 26
                color: theme.control
                border.width: 2
                border.color: theme.avatarBorder

                Image {
                    id: face
                    visible: false
                    source: card.avatarSource
                    onStatusChanged: if (status === Image.Ready) avatarCanvas.requestPaint()
                }

                Canvas {
                    id: avatarCanvas
                    anchors.fill: parent
                    anchors.margins: 2
                    visible: face.status === Image.Ready
                    onPaint: {
                        if (face.status !== Image.Ready) return
                        const ctx = getContext("2d")
                        const w = width
                        const h = height
                        ctx.clearRect(0, 0, w, h)
                        ctx.save()
                        ctx.beginPath()
                        ctx.arc(w / 2, h / 2, Math.min(w, h) / 2, 0, Math.PI * 2)
                        ctx.closePath()
                        ctx.clip()
                        ctx.drawImage(face, 0, 0, w, h)
                        ctx.restore()
                    }
                }

                // 没网/没图时退回首字母
                Text {
                    anchors.centerIn: parent
                    visible: face.status !== Image.Ready
                    text: "Y"
                    color: theme.ink
                    font.family: theme.uiFont
                    font.pixelSize: 22
                    font.weight: Font.DemiBold
                }
            }

            Column {
                anchors.left: avatarRing.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Row {
                    spacing: 6
                    Text {
                        text: "yee"
                        color: theme.ink
                        font.family: theme.uiFont
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        width: 7
                        height: 7
                        radius: 3.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: theme.success
                    }
                }

                Text {
                    text: card.greeting + " · " + (card.hostName || "hyprland")
                    color: theme.muted
                    font.family: theme.cjkFont
                    font.pixelSize: theme.fontSmall
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.3
                }

                Text {
                    text: card.uptimeText
                    color: theme.muted
                    opacity: 0.85
                    font.family: theme.cjkFont
                    font.pixelSize: theme.fontSmall
                }
            }
        }
    }
}
