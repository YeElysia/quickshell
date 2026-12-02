import QtQuick

Item {
    id: root

    required property QtObject theme
    property string label: ""
    property real value: 0
    property string displayValue: "0%"
    property color ringColor: "#a8c9d8"
    property int size: 60
    property real lineWidth: 3

    Column {
        anchors.fill: parent
        spacing: 2

        Item {
            width: root.size
            height: root.size
            anchors.horizontalCenter: parent.horizontalCenter

            Canvas {
                id: ring
                anchors.fill: parent

                onPaint: {
                    const ctx = getContext("2d")
                    const center = width / 2
                    const radius = center - root.lineWidth - 1
                    ctx.clearRect(0, 0, width, height)
                    ctx.lineWidth = root.lineWidth
                    ctx.lineCap = "round"

                    ctx.beginPath()
                    ctx.strokeStyle = root.theme.ringTrack
                    ctx.arc(center, center, radius, 0, Math.PI * 2)
                    ctx.stroke()

                    if (root.value > 0) {
                        ctx.beginPath()
                        ctx.strokeStyle = root.ringColor
                        ctx.arc(center, center, radius, -Math.PI / 2,
                            -Math.PI / 2 + Math.PI * 2 * Math.min(100, root.value) / 100)
                        ctx.stroke()
                    }
                }

                Connections {
                    target: root
                    function onValueChanged() { ring.requestPaint() }
                    function onRingColorChanged() { ring.requestPaint() }
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.displayValue
                color: root.theme.ink
                font.family: root.theme.uiFont
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
        }

        Text {
            width: parent.width
            text: root.label
            visible: root.label !== ""
            color: root.theme.muted
            horizontalAlignment: Text.AlignHCenter
            font.family: root.theme.uiFont
            font.pixelSize: root.theme.fontSmall
            font.weight: Font.DemiBold
            font.letterSpacing: 0.8
        }
    }
}
