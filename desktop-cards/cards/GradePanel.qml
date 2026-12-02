import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: panel
    required property QtObject theme
    required property QtObject service
    required property QtObject layout
    property var targetScreen: null

    screen: targetScreen || Quickshell.screens.find(screen => screen.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { bottom: true; right: true }

    readonly property var layoutConfig: layout.payload.grade || ({})
    margins {
        bottom: layoutConfig.y !== undefined ? layoutConfig.y : 24
        right: layoutConfig.x !== undefined ? layoutConfig.x : 34
    }

    implicitWidth: layoutConfig.width || 304
    implicitHeight: 134
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true
    WlrLayershell.namespace: "yee-grade-card"

    GradeCard { anchors.fill: parent; theme: panel.theme; service: panel.service }
}
