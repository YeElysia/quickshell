import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property var payload: ({ active: false, metrics: ({}), lastSync: "", error: "" })
    property bool busy: false
    readonly property string script: "/home/yee/.config/quickshell/desktop-cards/scripts/grade_card.py"

    function refresh() {
        if (!reader.running) reader.running = true
    }

    function setActive(active) {
        if (busy) return
        busy = true
        control.command = ["python3", script, active ? "start" : "stop"]
        control.running = true
    }

    Process {
        id: reader
        command: ["python3", root.script, "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.payload = JSON.parse(this.text) }
                catch (e) { root.payload = ({ active: false, metrics: ({}), lastSync: "", error: "状态读取失败" }) }
            }
        }
    }

    Process {
        id: control
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.payload = JSON.parse(this.text) }
                catch (e) { root.payload = ({ active: false, metrics: ({}), lastSync: "", error: "服务操作失败" }) }
            }
        }
        onExited: {
            root.busy = false
            root.refresh()
        }
    }

    Timer { interval: 30000; repeat: true; running: true; onTriggered: root.refresh() }
}
