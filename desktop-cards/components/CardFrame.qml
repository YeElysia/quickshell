import QtQuick
import "../core" as Core

Rectangle {
    Core.Theme { id: fallbackTheme }
    property QtObject theme: fallbackTheme
    radius: theme.radius
    color: theme.panel
    gradient: Gradient {
        GradientStop { position: 0.0; color: theme.panel }
        GradientStop { position: 1.0; color: theme.panelOverlayEnd }
    }
    border.width: 1
    border.color: theme.panelBorder

    // Subtle top edge specular highlight for glass depth
    Rectangle {
        z: 10
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: theme.radius
        anchors.rightMargin: theme.radius
        height: 1
        color: "#22ffffff"
    }
}
