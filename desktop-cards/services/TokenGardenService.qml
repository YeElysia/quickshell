import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    property bool available: false
    property real total: 0
    property real requests: 0
    property string lastAt: "—"
    property var days: []
    property string refreshStatus: ""
    property string error: ""
    readonly property bool syncing: sync.running
    function refresh() { if (!sync.running) { refreshStatus = "同步中…"; error = ""; sync.running = true } }

    Process {
        id: read
        command: ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/tokengarden_metrics.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text)
                    available = !!data.available; total = data.total || 0; requests = data.requests || 0
                    lastAt = data.lastAt || "—"; days = Array.isArray(data.days) ? data.days : []; error = ""
                } catch (e) {
                    available = false
                    total = 0
                    requests = 0
                    lastAt = "—"
                    days = []
                    error = String(e)
                }
            }
        }
    }
    Process {
        id: sync
        // node 装在 nvm 里，不在 qs 的 PATH 上，必须写绝对路径（与 config.json 的 tokenGarden.node 一致）
        command: ["/home/yee/.nvm/versions/node/v24.21.0/bin/node", "/home/yee/.config/quickshell/desktop-cards/scripts/tokengarden_refresh.mjs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const data = JSON.parse(this.text); refreshStatus = data.ok ? "已同步" : "同步失败"; error = data.ok ? "" : (data.failed || []).map(item => item.output || item.label).join("; ") }
                catch (e) { refreshStatus = "同步失败"; error = String(e) }
                read.running = false; read.running = true
            }
        }
    }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: { if (!read.running) read.running = true } }
}
