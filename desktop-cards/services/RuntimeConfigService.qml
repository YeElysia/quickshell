import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    property var payload: ({})
    property string error: ""
    Process {
        command: ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/read_config.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { payload = JSON.parse(this.text); error = "" }
                catch (e) { error = String(e); payload = ({}) }
            }
        }
    }
}
