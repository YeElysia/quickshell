import Quickshell
import Quickshell.Wayland
import QtQuick

// 左下卡片列：笔记在上，课程表在下
PanelWindow {
    id: leftStack
    required property QtObject theme
    required property QtObject notesService
    required property QtObject homeworkService
    required property QtObject scheduleService
    required property QtObject layout
    property var targetScreen: null

    screen: targetScreen || Quickshell.screens.find(screen => screen.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { bottom: true; left: true }

    readonly property var layoutConfig: layout.payload.leftStack || ({})
    margins {
        bottom: layoutConfig.y !== undefined ? layoutConfig.y : 24
        left: layoutConfig.x !== undefined ? layoutConfig.x : 22
    }

    implicitWidth: layoutConfig.width || 960
    implicitHeight: layoutConfig.height || column.implicitHeight

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true
    WlrLayershell.namespace: "yee-left-cards"

    Column {
        id: column
        width: parent.width
        spacing: 10
        NotesCard {
            width: 390
            height: implicitHeight
            theme: leftStack.theme
            host: leftStack.notesService
            homeworkService: leftStack.homeworkService
        }
        ScheduleCard {
            width: parent.width
            height: implicitHeight
            theme: leftStack.theme
            service: leftStack.scheduleService
        }
    }
}
