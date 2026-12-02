import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property var payload: ({ available: false })
    property string error: ""
    property bool queued: false
    readonly property bool refreshing: process.running

    // 手动刷新：运行中则排队，结束后立刻再跑一次
    function refresh() {
        if (process.running) {
            root.queued = true
            return
        }
        refreshTimer.restart()
        process.running = true
    }

    Process {
        id: process
        command: ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/ai_usage_metrics.py"]
        running: true
        onExited: {
            if (root.queued) {
                root.queued = false
                Qt.callLater(() => { process.running = true })
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text)
                    payload = data && typeof data === "object" ? data : ({ available: false })
                    error = ""
                } catch (e) {
                    error = String(e)
                    payload = ({ available: false, error: error })
                }
            }
        }
    }
    Timer { id: refreshTimer; interval: 900000; repeat: true; running: true; onTriggered: process.running = true }
}
