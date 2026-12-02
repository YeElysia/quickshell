import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    property var notes: []
    property string error: ""
    property alias model: notesModel

    function reload() { read.running = true }
    function writeNote(args) {
        write.command = ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/notes_store.py"].concat(args)
        write.running = false
        write.running = true
    }
    function addNote(text) { if (text && text.trim()) writeNote(["--add", text.trim()]) }

    ListModel { id: notesModel }
    function reset(items) {
        notes = items || []
        notesModel.clear()
        for (const item of notes) notesModel.append({text: item.text || "", done: !!item.done})
    }
    Process {
        id: read
        command: ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/notes_store.py", "--read"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: { try { reset(JSON.parse(this.text).items || []); error = "" } catch (e) { error = String(e) } }
        }
    }
    Process { id: write; stdout: StdioCollector { onStreamFinished: reload() } }
}
