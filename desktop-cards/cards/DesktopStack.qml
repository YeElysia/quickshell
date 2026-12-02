import Quickshell
import Quickshell.Wayland
import QtQuick

// 右侧单列：时间 → 环境 → 媒体/用量 → 系统
PanelWindow {
    id: stack
    required property QtObject theme
    required property QtObject metrics
    required property QtObject media
    required property QtObject tokenGarden
    required property QtObject pomodoro
    required property QtObject aiService
    required property QtObject weatherService
    required property QtObject worldClockService
    required property QtObject layout
    property var targetScreen: null

    screen: targetScreen || Quickshell.screens.find(screen => screen.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true; right: true }

    readonly property var layoutConfig: layout.payload.desktop || ({})
    margins { top: layoutConfig.y || 46; right: layoutConfig.x || 34 }

    implicitWidth: layoutConfig.width || 304
    implicitHeight: layoutConfig.height || column.implicitHeight

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "yee-desktop-cards"

    Column {
        id: column
        width: parent.width
        spacing: 10

        ClockCard { width: parent.width; height: 136; theme: stack.theme }

        CalendarCard { width: parent.width; height: implicitHeight; theme: stack.theme }

        WeatherCard {
            width: parent.width; height: implicitHeight
            theme: stack.theme; service: stack.weatherService
        }

        // 世界时钟先关掉；要恢复把这三行取消注释即可
        // WorldClockCard {
        //     width: parent.width; height: implicitHeight
        //     theme: stack.theme; service: stack.worldClockService
        // }

        // 没有进度信息时不留进度条那一行
        MediaCard {
            width: parent.width
            height: stack.media.length > 0 ? 88 : 70
            theme: stack.theme; service: stack.media
        }

        AiUsageCard {
            width: parent.width; height: 134
            theme: stack.theme; payload: stack.aiService.payload; service: stack.aiService
        }

        TokenGardenCard { width: parent.width; height: 86; theme: stack.theme; service: stack.tokenGarden }

        SystemCard { width: parent.width; height: 153; theme: stack.theme; metrics: stack.metrics }

        PomodoroCard { width: parent.width; height: 64; theme: stack.theme; service: stack.pomodoro }
    }
}
