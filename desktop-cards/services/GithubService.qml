import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    property var payload: ({ available: false })
    property string error: ""
    Process {
        id: process
        command: ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/github_metrics.py"]
        running: true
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
    Timer { interval: 900000; repeat: true; running: true; onTriggered: process.running = true }
}
