import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    property real cpuUsage: 0
    property real memoryUsage: 0
    property real batteryLevel: -1
    property real gpuUsage: -1
    property real gpuTemp: -1
    property real netDown: 0
    property real netUp: 0
    property real diskFree: -1
    property real diskTotal: -1
    property string error: ""

    Process {
        id: process
        command: ["python3", "/home/yee/.config/quickshell/desktop-cards/scripts/metrics.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text)
                    cpuUsage = data.cpu || 0
                    memoryUsage = data.memory || 0
                    batteryLevel = data.battery === undefined || data.battery === null ? -1 : Number(data.battery)
                    if (!Number.isFinite(batteryLevel)) batteryLevel = -1
                    gpuUsage = data.gpu ? data.gpu.usage : -1
                    gpuTemp = data.gpu ? data.gpu.temp : -1
                    netDown = data.net ? data.net.down : 0
                    netUp = data.net ? data.net.up : 0
                    diskFree = data.disk ? data.disk.free : -1
                    diskTotal = data.disk ? data.disk.total : -1
                    error = ""
                } catch (e) {
                    cpuUsage = 0
                    memoryUsage = 0
                    batteryLevel = -1
                    gpuUsage = -1
                    gpuTemp = -1
                    error = String(e)
                }
            }
        }
    }
    Timer { interval: 4000; repeat: true; running: true; onTriggered: { if (!process.running) process.running = true } }
}
