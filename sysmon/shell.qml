import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    property string sortBy: "cpu"
    property var stats: ({
        host: "honkai", ip: "",
        uptime_h: 0, uptime_m: 0, load: "0.00 0.00 0.00",
        profile: "balanced", ac_online: true, battery_pct: 80,
        cpu_pct: 0, cpu_freq_ghz: 0, cpu_temp: 0, cores: [],
        fans: [], nvmes: [],
        gpu: { ok: false, util: 0, temp: 0, mem_used_mb: 0, mem_total_mb: 8188, power_w: 0, clock_mhz: 0 },
        mem: { used_gb: 0, cached_gb: 0, avail_gb: 0, total_gb: 32, pct: 0, cached_pct: 0, swap_used_gb: 0, swap_total_gb: 0, swap_pct: 0 },
        disks: [],
        disk_io: { read_mbs: 0, write_mbs: 0 },
        procs: []
    })
    property var cpuHist: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var gpuHist: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]

    function tempColor(t) {
        if (t >= 85) return "#d38e8e"
        if (t >= 75) return "#d3bd8f"
        return "#a8c9d8"
    }

    Process {
        id: pollProc
        command: ["/usr/bin/python3", "/home/yee/.config/quickshell/sysmon/sysmon-data.py", root.sortBy]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const obj = JSON.parse(text.trim())
                    root.stats = obj
                    const ch = root.cpuHist.slice(1); ch.push(obj.cpu_pct || 0); root.cpuHist = ch
                    const gh = root.gpuHist.slice(1); gh.push((obj.gpu && obj.gpu.util) || 0); root.gpuHist = gh
                    cpuChart.requestPaint()
                    coreChart.requestPaint()
                    gpuChart.requestPaint()
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: {
            if (!pollProc.running) {
                pollProc.command = ["/usr/bin/python3", "/home/yee/.config/quickshell/sysmon/sysmon-data.py", root.sortBy]
                pollProc.running = true
            }
        }
    }

    Process {
        id: actionProc
        running: false
        onExited: if (!pollProc.running) pollProc.running = true
    }

    function runCmd(cmdList) {
        actionProc.command = cmdList
        actionProc.running = true
    }

    PanelWindow {
        id: win
        implicitWidth: 960
        implicitHeight: 686
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        WlrLayershell.focusable: true
        WlrLayershell.namespace: "yee-sysmon"

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: 18
            color: "#d8101924"
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#dc14202e" }
                GradientStop { position: 1.0; color: "#e80d1520" }
            }
            border.width: 1
            border.color: "#48a8cce0"
            focus: true
            Keys.onEscapePressed: Qt.quit()

            Rectangle {
                anchors.top: parent.top; anchors.topMargin: 1
                anchors.left: parent.left; anchors.right: parent.right
                anchors.leftMargin: 18; anchors.rightMargin: 18
                height: 1; color: "#28ffffff"
            }

            Column {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // ================= HEADER =================
                Item {
                    width: parent.width
                    height: 30

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12

                        Text {
                            text: "󰍛  SYSTEM MONITOR"
                            color: "#a8c9d8"
                            font.family: "Maple Mono NF"
                            font.pixelSize: 15; font.bold: true
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: root.stats.host + "  ·  up " + root.stats.uptime_h + "h " + root.stats.uptime_m + "m  ·  load " + root.stats.load + (root.stats.ip ? ("  ·  " + root.stats.ip) : "")
                            color: "#8ea0b2"
                            font.family: "Maple Mono NF"
                            font.pixelSize: 12
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            model: [
                                { id: "power-saver", api: "low-power", label: "安静" },
                                { id: "balanced", api: "balanced", label: "均衡" },
                                { id: "performance", api: "performance", label: "性能" }
                            ]
                            Rectangle {
                                required property var modelData
                                readonly property bool active: root.stats.profile === modelData.api || root.stats.profile === modelData.id
                                width: 46; height: 24; radius: 8
                                color: active ? "#a8c9d8" : "#263544"
                                border.width: 1
                                border.color: active ? "#a8c9d8" : "#3a5064"
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData.label
                                    color: parent.active ? "#0d131c" : "#aab7c5"
                                    font.family: "LXGW WenKai Mono Screen"
                                    font.pixelSize: 11; font.bold: parent.active
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runCmd(["powerprofilesctl", "set", parent.modelData.id])
                                }
                            }
                        }

                        Rectangle {
                            width: 26; height: 24; radius: 8
                            color: closeMa.containsMouse ? "#55d38e8e" : "#263544"
                            border.width: 1; border.color: "#3a5064"
                            Text { anchors.centerIn: parent; text: "✕"; color: "#f1f4f8"; font.family: "Maple Mono NF"; font.pixelSize: 12 }
                            MouseArea {
                                id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.quit()
                            }
                        }
                    }
                }

                // ================= ROW 1: CPU (+Per-Core Bars) & GPU =================
                Row {
                    width: parent.width
                    height: 176
                    spacing: 12

                    // CPU Card
                    Rectangle {
                        width: (parent.width - 12) * 0.54
                        height: parent.height
                        radius: 14
                        color: "#55182534"
                        border.width: 1; border.color: "#2ea8cce0"

                        Column {
                            anchors.fill: parent; anchors.margins: 12; spacing: 6

                            Row {
                                width: parent.width
                                Text {
                                    text: "CPU  " + root.stats.cpu_pct.toFixed(1) + "%   " + root.stats.cpu_freq_ghz.toFixed(2) + " GHz"
                                    color: "#d3bd8f"
                                    font.family: "Maple Mono NF"; font.pixelSize: 13; font.bold: true
                                    width: parent.width * 0.65
                                }
                                Text {
                                    text: "󰔏 " + root.stats.cpu_temp.toFixed(1) + "°C"
                                    color: root.tempColor(root.stats.cpu_temp)
                                    font.family: "Maple Mono NF"; font.pixelSize: 13; font.bold: true
                                    horizontalAlignment: Text.AlignRight
                                    width: parent.width * 0.35
                                }
                            }

                            Canvas {
                                id: cpuChart
                                width: parent.width; height: 80
                                onPaint: {
                                    const ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.strokeStyle = "rgba(168, 204, 224, 0.10)"
                                    ctx.lineWidth = 1
                                    for (let g = 1; g <= 2; g++) {
                                        const y = (height / 3) * g
                                        ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke()
                                    }
                                    const pts = root.cpuHist
                                    if (!pts || pts.length < 2) return
                                    const step = width / (pts.length - 1)
                                    ctx.beginPath(); ctx.moveTo(0, height)
                                    for (let i = 0; i < pts.length; i++) {
                                        ctx.lineTo(i * step, height - (Math.min(100, pts[i]) / 100) * (height - 6) - 2)
                                    }
                                    ctx.lineTo(width, height); ctx.closePath()
                                    const grad = ctx.createLinearGradient(0, 0, 0, height)
                                    grad.addColorStop(0, "rgba(211, 189, 143, 0.36)")
                                    grad.addColorStop(1, "rgba(211, 189, 143, 0.02)")
                                    ctx.fillStyle = grad; ctx.fill()

                                    ctx.beginPath()
                                    for (let i = 0; i < pts.length; i++) {
                                        const x = i * step, y = height - (Math.min(100, pts[i]) / 100) * (height - 6) - 2
                                        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                                    }
                                    ctx.strokeStyle = "#d3bd8f"; ctx.lineWidth = 2; ctx.stroke()
                                }
                            }

                            // Per-core mini bar visualizer (like btop core meters)
                            Canvas {
                                id: coreChart
                                width: parent.width; height: 38
                                onPaint: {
                                    const ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    const cs = root.stats.cores || []
                                    if (!cs.length) return
                                    const gap = 3
                                    const bw = Math.max(4, (width - gap * (cs.length - 1)) / cs.length)
                                    for (let i = 0; i < cs.length; i++) {
                                        const v = Math.min(100, cs[i] || 0)
                                        const x = i * (bw + gap)
                                        ctx.fillStyle = "rgba(38, 53, 68, 0.85)"
                                        ctx.fillRect(x, 0, bw, height)
                                        const h = Math.max(2, (v / 100) * height)
                                        ctx.fillStyle = v >= 80 ? "#d38e8e" : (v >= 50 ? "#d3bd8f" : "#9fc9a8")
                                        ctx.fillRect(x, height - h, bw, h)
                                    }
                                }
                            }
                        }
                    }

                    // GPU Card
                    Rectangle {
                        width: (parent.width - 12) * 0.46
                        height: parent.height
                        radius: 14
                        color: "#55182534"
                        border.width: 1; border.color: "#2ea8cce0"

                        Column {
                            anchors.fill: parent; anchors.margins: 12; spacing: 6

                            Row {
                                width: parent.width
                                Text {
                                    text: "RTX 4060  " + (root.stats.gpu ? root.stats.gpu.util : 0) + "%"
                                    color: "#a8c9d8"
                                    font.family: "Maple Mono NF"; font.pixelSize: 13; font.bold: true
                                    width: parent.width * 0.50
                                }
                                Text {
                                    text: "󰔏 " + (root.stats.gpu ? root.stats.gpu.temp : 0) + "°C · " + (root.stats.gpu ? root.stats.gpu.power_w.toFixed(1) : "0.0") + "W"
                                    color: root.tempColor(root.stats.gpu ? root.stats.gpu.temp : 0)
                                    font.family: "Maple Mono NF"; font.pixelSize: 12; font.bold: true
                                    horizontalAlignment: Text.AlignRight
                                    width: parent.width * 0.50
                                }
                            }

                            Canvas {
                                id: gpuChart
                                width: parent.width; height: 80
                                onPaint: {
                                    const ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.strokeStyle = "rgba(168, 204, 224, 0.10)"
                                    ctx.lineWidth = 1
                                    for (let g = 1; g <= 2; g++) {
                                        const y = (height / 3) * g
                                        ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke()
                                    }
                                    const pts = root.gpuHist
                                    if (!pts || pts.length < 2) return
                                    const step = width / (pts.length - 1)
                                    ctx.beginPath(); ctx.moveTo(0, height)
                                    for (let i = 0; i < pts.length; i++) {
                                        ctx.lineTo(i * step, height - (Math.min(100, pts[i]) / 100) * (height - 6) - 2)
                                    }
                                    ctx.lineTo(width, height); ctx.closePath()
                                    const grad = ctx.createLinearGradient(0, 0, 0, height)
                                    grad.addColorStop(0, "rgba(168, 201, 216, 0.36)")
                                    grad.addColorStop(1, "rgba(168, 201, 216, 0.02)")
                                    ctx.fillStyle = grad; ctx.fill()

                                    ctx.beginPath()
                                    for (let i = 0; i < pts.length; i++) {
                                        const x = i * step, y = height - (Math.min(100, pts[i]) / 100) * (height - 6) - 2
                                        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                                    }
                                    ctx.strokeStyle = "#a8c9d8"; ctx.lineWidth = 2; ctx.stroke()
                                }
                            }

                            // VRAM bar + clock
                            Column {
                                width: parent.width; spacing: 4
                                Rectangle {
                                    width: parent.width; height: 7; radius: 3; color: "#263544"
                                    Rectangle {
                                        width: parent.width * (root.stats.gpu && root.stats.gpu.mem_total_mb > 0 ? Math.min(1, root.stats.gpu.mem_used_mb / root.stats.gpu.mem_total_mb) : 0)
                                        height: parent.height; radius: 3; color: "#a8c9d8"
                                    }
                                }
                                Row {
                                    width: parent.width
                                    Text {
                                        text: "VRAM " + (root.stats.gpu ? root.stats.gpu.mem_used_mb : 0) + "/" + (root.stats.gpu ? root.stats.gpu.mem_total_mb : 0) + " MB"
                                        color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11
                                        width: parent.width * 0.65
                                    }
                                    Text {
                                        text: (root.stats.gpu ? root.stats.gpu.clock_mhz : 0) + " MHz"
                                        color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11
                                        horizontalAlignment: Text.AlignRight
                                        width: parent.width * 0.35
                                    }
                                }
                            }
                        }
                    }
                }

                // ================= ROW 2: MEM & THERMAL/DISK (2-COLUMN) =================
                Row {
                    width: parent.width
                    height: 146
                    spacing: 12

                    // Memory & Swap breakdown
                    Rectangle {
                        width: (parent.width - 12) * 0.48
                        height: parent.height
                        radius: 14
                        color: "#55182534"
                        border.width: 1; border.color: "#2ea8cce0"
                        Column {
                            anchors.fill: parent; anchors.margins: 12; spacing: 7
                            Row {
                                width: parent.width
                                Text { text: "󰘚 内存  " + root.stats.mem.pct + "%"; color: "#9fc9a8"; font.family: "Maple Mono NF"; font.pixelSize: 13; font.bold: true; width: parent.width * 0.65 }
                                Text { text: root.stats.mem.total_gb + " GB"; color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11; horizontalAlignment: Text.AlignRight; width: parent.width * 0.35 }
                            }
                            Rectangle {
                                width: parent.width; height: 9; radius: 4; color: "#263544"; clip: true
                                Row {
                                    anchors.fill: parent
                                    Rectangle { width: parent.width * Math.min(1, root.stats.mem.pct / 100); height: parent.height; color: "#9fc9a8" }
                                    Rectangle { width: parent.width * Math.min(1 - root.stats.mem.pct / 100, root.stats.mem.cached_pct / 100); height: parent.height; color: "#55a8c9d8" }
                                }
                            }
                            Text { text: "已用 " + root.stats.mem.used_gb + "G  ·  缓存 " + root.stats.mem.cached_gb + "G  ·  可用 " + root.stats.mem.avail_gb + "G"; color: "#f1f4f8"; font.family: "Maple Mono NF"; font.pixelSize: 11 }
                            Rectangle {
                                width: parent.width; height: 6; radius: 3; color: "#263544"
                                Rectangle { width: parent.width * Math.min(1, root.stats.mem.swap_pct / 100); height: parent.height; radius: 3; color: "#d3bd8f" }
                            }
                            Text { text: "Swap: " + root.stats.mem.swap_used_gb + " / " + root.stats.mem.swap_total_gb + " GB (" + root.stats.mem.swap_pct + "%)"; color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11 }
                        }
                    }

                    // Thermal, Fans & Disks
                    Rectangle {
                        width: (parent.width - 12) * 0.52
                        height: parent.height
                        radius: 14
                        color: "#55182534"
                        border.width: 1; border.color: "#2ea8cce0"
                        Column {
                            anchors.fill: parent; anchors.margins: 12; spacing: 6
                            Row {
                                width: parent.width
                                Text { text: "󰈐 散热、风扇与磁盘"; color: "#a8c9d8"; font.family: "Maple Mono NF"; font.pixelSize: 13; font.bold: true; width: parent.width * 0.55 }
                                Text {
                                    text: (root.stats.ac_online ? "󰂄 插电 " : "󰁹 电池 ") + root.stats.battery_pct + "%"
                                    color: root.stats.ac_online ? "#9fc9a8" : "#d3bd8f"
                                    font.family: "Maple Mono NF"; font.pixelSize: 11; horizontalAlignment: Text.AlignRight; width: parent.width * 0.45
                                }
                            }
                            Row {
                                width: parent.width
                                Text {
                                    text: root.stats.fans && root.stats.fans.length >= 2
                                        ? ("Fan1: " + root.stats.fans[0] + " RPM   Fan2: " + root.stats.fans[1] + " RPM")
                                        : "Fan: EC 自动托管"
                                    color: "#f1f4f8"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.62
                                }
                                Text {
                                    text: "IO: R " + root.stats.disk_io.read_mbs + " / W " + root.stats.disk_io.write_mbs + " MB/s"
                                    color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 10; horizontalAlignment: Text.AlignRight; width: parent.width * 0.38
                                }
                            }
                            Text {
                                text: "NVMe 温度: " + (root.stats.nvmes && root.stats.nvmes.length ? root.stats.nvmes.join("°C  /  ") + "°C" : "--")
                                color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11
                            }
                            Repeater {
                                model: root.stats.disks
                                Row {
                                    required property var modelData
                                    width: parent.width; spacing: 8
                                    Text { text: modelData.label; color: "#cbd5e1"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: 46 }
                                    Rectangle {
                                        width: parent.width - 170; height: 6; radius: 3; color: "#263544"; anchors.verticalCenter: parent.verticalCenter
                                        Rectangle { width: parent.width * Math.min(1, modelData.pct / 100); height: parent.height; radius: 3; color: modelData.pct >= 85 ? "#d38e8e" : "#a8c9d8" }
                                    }
                                    Text {
                                        text: modelData.pct + "% (剩" + modelData.free_gb + "G)"
                                        color: modelData.pct >= 85 ? "#d38e8e" : "#8ea0b2"
                                        font.family: "Maple Mono NF"; font.pixelSize: 10; horizontalAlignment: Text.AlignRight; width: 108
                                    }
                                }
                            }
                        }
                    }
                }

                // ================= ROW 3: TOP PROCESSES (SORTABLE) =================
                Rectangle {
                    width: parent.width
                    height: 254
                    radius: 14
                    clip: true
                    color: "#55182534"
                    border.width: 1; border.color: "#2ea8cce0"

                    Column {
                        anchors.fill: parent; anchors.margins: 14; spacing: 6

                        Row {
                            width: parent.width
                            Text { text: "TOP 进程"; color: "#a8c9d8"; font.family: "Maple Mono NF"; font.pixelSize: 12; font.bold: true; width: parent.width * 0.38 }
                            Text { text: "PID"; color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.12; horizontalAlignment: Text.AlignRight }
                            Text { text: "线程"; color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.08; horizontalAlignment: Text.AlignRight }
                            Text {
                                text: root.sortBy === "cpu" ? "CPU% ▼" : "CPU%"
                                color: root.sortBy === "cpu" ? "#d3bd8f" : "#8ea0b2"
                                font.family: "Maple Mono NF"; font.pixelSize: 11; font.bold: root.sortBy === "cpu"
                                width: parent.width * 0.12; horizontalAlignment: Text.AlignRight
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.sortBy = "cpu"; pollProc.command = ["/usr/bin/python3", "/home/yee/.config/quickshell/sysmon/sysmon-data.py", "cpu"]; pollProc.running = true }
                                }
                            }
                            Text {
                                text: root.sortBy === "mem" ? "MEM ▼" : "MEM"
                                color: root.sortBy === "mem" ? "#9fc9a8" : "#8ea0b2"
                                font.family: "Maple Mono NF"; font.pixelSize: 11; font.bold: root.sortBy === "mem"
                                width: parent.width * 0.22; horizontalAlignment: Text.AlignRight
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.sortBy = "mem"; pollProc.command = ["/usr/bin/python3", "/home/yee/.config/quickshell/sysmon/sysmon-data.py", "mem"]; pollProc.running = true }
                                }
                            }
                            Text { text: "结束"; color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.08; horizontalAlignment: Text.AlignRight }
                        }

                        Rectangle { width: parent.width; height: 1; color: "#24a8cce0" }

                        Repeater {
                            model: root.stats.procs
                            Row {
                                required property var modelData
                                width: parent.width; height: 21
                                Text { text: modelData.name; color: "#f1f4f8"; font.family: "Maple Mono NF"; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width * 0.38; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.pid; color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.12; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.threads; color: "#8ea0b2"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.08; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.cpu.toFixed(1) + "%"; color: modelData.cpu >= 30 ? "#d38e8e" : "#d3bd8f"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.12; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.mem.toFixed(1) + "% (" + Math.round(modelData.rss_mb) + "M)"; color: "#9fc9a8"; font.family: "Maple Mono NF"; font.pixelSize: 11; width: parent.width * 0.22; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                                Item {
                                    width: parent.width * 0.08; height: parent.height
                                    Text {
                                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                        text: "✕"; color: killMa.containsMouse ? "#ff7a9e" : "#71818d"
                                        font.family: "Maple Mono NF"; font.pixelSize: 11
                                    }
                                    MouseArea {
                                        id: killMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: root.runCmd(["kill", String(modelData.pid)])
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
