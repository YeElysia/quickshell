import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: panel
    required property QtObject theme
    required property QtObject service
    required property QtObject layout

    screen: Quickshell.screens.find(screen => screen.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { bottom: true; right: true }

    readonly property var layoutConfig: layout.payload.attendance || ({})
    margins {
        bottom: layoutConfig.y !== undefined ? layoutConfig.y : 170
        right: layoutConfig.x !== undefined ? layoutConfig.x : 34
    }

    implicitWidth: layoutConfig.width || 304
    implicitHeight: 146
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true
    WlrLayershell.namespace: "yee-attendance-card"

    AttendanceCard { anchors.fill: parent; theme: panel.theme; service: panel.service }
}
