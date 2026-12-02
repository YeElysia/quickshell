import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    property var payload: ({ term: "课程表", courses: [] })
    property string error: ""

    function reload() { reader.running = true }

    Process {
        id: reader
        command: ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/read_schedule.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text)
                    if (!data || !Array.isArray(data.courses)) throw new Error("Invalid schedule data")
                    payload = data
                    error = data.error || ""
                } catch (e) {
                    error = String(e)
                    payload = ({ term: "课程表", courses: [], error: error })
                }
            }
        }
    }
}
