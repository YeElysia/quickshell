import QtQuick

QtObject {
    readonly property color ink: "#f1f4f8"
    readonly property color muted: "#aab7c5"
    readonly property color accent: "#a8c9d8"
    readonly property color panel: "#7a101924"
    readonly property color panelBorder: "#28a8cce0"
    readonly property color panelOverlayStart: "#88101924"
    readonly property color panelOverlayMid: "#7a101924"
    readonly property color panelOverlayEnd: "#9a0d1520"
    readonly property color control: "#263544"
    readonly property color success: "#9fc9a8"
    readonly property color warning: "#d38e8e"
    readonly property color quotaAccent: "#d3bd8f"
    readonly property color courseAccent: "#599bd1"
    readonly property color iconAccent: "#a9c7a3"
    readonly property color iconBorder: "#3b5262"
    readonly property color ringTrack: "#33414d"
    readonly property color checkMark: "#13202a"
    readonly property color completedText: "#71818d"
    readonly property color placeholder: "#71818d"
    readonly property color today: "#e9f4ff"
    readonly property color inputPanel: "#162630"
    readonly property color avatarBorder: "#70d9e5ed"
    readonly property string uiFont: "Maple Mono NF"
    readonly property string cjkFont: "LXGW WenKai Mono Screen"
    readonly property int radius: 16
    // 字号：最小 10px，低于这个在 2K 屏上很难看清
    readonly property int fontSmall: 10
    readonly property int fontBody: 11
    readonly property int fontTitle: 12
}
