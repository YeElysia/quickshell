import QtQuick
import "../components" as Components

Components.CardFrame {
    id: system
    required property QtObject theme
    required property QtObject metrics
    readonly property int ringWidth: 60
    function formatRate(bytes) {
        if (bytes >= 1048576) return (bytes / 1048576).toFixed(1) + " MB/s"
        if (bytes >= 1024) return Math.round(bytes / 1024) + " KB/s"
        return Math.round(bytes) + " B/s"
    }
    function formatSize(bytes) {
        if (bytes < 0) return "—"
        if (bytes >= 1099511627776) return (bytes / 1099511627776).toFixed(1) + "T"
        return Math.round(bytes / 1073741824) + "G"
    }

    Column { anchors.fill: parent; anchors.margins: 15; spacing: 6
        Text { text: "系统"; color: theme.muted; font.family: theme.cjkFont; font.pixelSize: theme.fontSmall; font.weight: Font.DemiBold; font.letterSpacing: 1.8 }
        Row { width: parent.width; spacing: (parent.width - 4 * system.ringWidth) / 3
            Components.MeterRing { width: system.ringWidth; height: 78; theme: system.theme; label: "CPU"; value: metrics.cpuUsage; displayValue: Math.round(metrics.cpuUsage) + "%"; ringColor: system.theme.quotaAccent }
            Components.MeterRing { width: system.ringWidth; height: 78; theme: system.theme; label: "RAM"; value: metrics.memoryUsage; displayValue: Math.round(metrics.memoryUsage) + "%"; ringColor: "#9fc9d8" }
            Components.MeterRing { width: system.ringWidth; height: 78; theme: system.theme; label: metrics.gpuTemp >= 0 ? "GPU " + Math.round(metrics.gpuTemp) + "°" : "GPU"; value: Math.max(0, metrics.gpuUsage); displayValue: metrics.gpuUsage < 0 ? "—" : Math.round(metrics.gpuUsage) + "%"; ringColor: "#b7a6d9" }
            Components.MeterRing { width: system.ringWidth; height: 78; theme: system.theme; label: "BAT"; value: Math.max(0, metrics.batteryLevel); displayValue: metrics.batteryLevel < 0 ? "—" : Math.round(metrics.batteryLevel) + "%"; ringColor: system.theme.iconAccent }
        }
        Rectangle { width: parent.width; height: 1; color: theme.panelBorder }
        Item { width: parent.width; height: 14
            Text { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "↓ " + system.formatRate(metrics.netDown) + "   ↑ " + system.formatRate(metrics.netUp); color: theme.ink; font.family: theme.uiFont; font.pixelSize: theme.fontSmall }
            Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "磁盘 " + system.formatSize(metrics.diskFree) + " 可用"; color: theme.muted; font.family: theme.cjkFont; font.pixelSize: theme.fontSmall }
        }
    }
}
