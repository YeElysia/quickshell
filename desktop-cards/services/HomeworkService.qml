import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property var payload: ({ items: [], errors: [] })
    property string error: ""
    property bool queued: false
    readonly property bool refreshing: reader.running

    function refresh() {
        if (reader.running) { queued = true; return }
        reader.running = true
    }

    Process {
        id: reader
        command: [
            "timeout", "60s",
            "/home/yee/.nvm/versions/node/v24.21.0/bin/node",
            "--env-file=/data/Apps/ZJU-live-better/.env",
            "/data/Apps/ZJU-live-better/courses.zju/reliableTodolist.js",
            "--json", "--courses-only"
        ]
        running: true
        onExited: {
            if (root.queued) {
                root.queued = false
                Qt.callLater(() => { reader.running = true })
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const line = this.text.split("\n").find(line => line.startsWith("HOMEWORK_JSON:"))
                    if (!line) throw new Error("Missing homework payload")
                    const data = JSON.parse(line.slice("HOMEWORK_JSON:".length))
                    if (!data || !Array.isArray(data.items)) throw new Error("Invalid homework data")
                    root.payload = data
                    root.error = (data.errors || []).join("、")
                } catch (e) {
                    root.error = "作业获取失败"
                }
            }
        }
    }

    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; onTriggered: root.refresh() }
}
