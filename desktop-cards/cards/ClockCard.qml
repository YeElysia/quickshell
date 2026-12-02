import Quickshell
import QtQuick
import "../components" as Components

Components.CardFrame {
    required property QtObject theme
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Column { anchors.fill: parent; anchors.margins: 19; spacing: 0
        Text { text: Qt.formatDateTime(clock.date, "dddd  ·  MMM d").toUpperCase(); color: theme.muted; font.family: theme.uiFont; font.pixelSize: 10; font.weight: Font.DemiBold; font.letterSpacing: 1.8 }
        Text { text: Qt.formatDateTime(clock.date, "hh:mm"); color: theme.ink; font.family: theme.uiFont; font.pixelSize: 57; font.letterSpacing: -2 }
        Rectangle { width: 42; height: 2; radius: 1; color: theme.accent }
    }
}
