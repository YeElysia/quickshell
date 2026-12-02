import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: toolsPanel
    required property QtObject theme
    required property QtObject aiService
    required property QtObject notesService
    required property QtObject weatherService
    required property QtObject worldClockService
    required property QtObject layout
    screen: Quickshell.screens.find(screen => screen.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true; right: true }
    readonly property var layoutConfig: layout.payload.tools || ({})
    margins { top: layoutConfig.y || 46; right: layoutConfig.x || 356 }
    implicitWidth: layoutConfig.width || 286; implicitHeight: layoutConfig.height || column.implicitHeight
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true
    WlrLayershell.namespace: "yee-tool-cards"

    Column { id: column; width: parent.width; spacing: 10
        CalendarCard { width: parent.width; height: implicitHeight; theme: toolsPanel.theme }
        WeatherCard { width: parent.width; height: implicitHeight; theme: toolsPanel.theme; service: toolsPanel.weatherService }
        WorldClockCard { width: parent.width; height: implicitHeight; theme: toolsPanel.theme; service: toolsPanel.worldClockService }
        AiUsageCard { width: parent.width; height: 134; theme: toolsPanel.theme; payload: toolsPanel.aiService.payload }
    }
}
