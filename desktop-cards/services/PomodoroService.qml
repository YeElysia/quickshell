import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property int focusMinutes: 25
    property int breakMinutes: 5
    property bool focusMode: true
    property bool running: false
    property int remaining: focusMinutes * 60
    property int completedToday: 0
    property string countDate: ""
    // 刚结束的几秒内为 true，卡片用来闪烁提示
    property bool justFinished: false

    readonly property int totalSeconds: (focusMode ? focusMinutes : breakMinutes) * 60
    readonly property real progress: 1 - remaining / Math.max(1, totalSeconds)
    readonly property string display: Math.floor(remaining / 60) + ":" + String(remaining % 60).padStart(2, "0")

    function toggle() { running = !running; justFinished = false }
    function reset() { running = false; remaining = totalSeconds; justFinished = false }
    function switchMode() { focusMode = !focusMode; reset() }

    function finish() {
        running = false
        const today = new Date().toDateString()
        if (countDate !== today) { countDate = today; completedToday = 0 }
        if (focusMode) completedToday += 1
        notify.command = ["notify-send", "-a", "番茄钟", "-i", "alarm-symbolic",
            focusMode ? "专注结束" : "休息结束",
            focusMode ? "休息 " + breakMinutes + " 分钟吧" : "开始下一个专注"]
        notify.running = true
        sound.running = true
        justFinished = true
        flashTimer.restart()
        focusMode = !focusMode
        remaining = totalSeconds
    }

    Timer {
        interval: 1000; repeat: true; running: root.running
        onTriggered: { if (root.remaining > 1) root.remaining -= 1; else root.finish() }
    }
    Timer { id: flashTimer; interval: 8000; onTriggered: root.justFinished = false }
    Process { id: notify }
    Process { id: sound; command: ["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"] }
}
