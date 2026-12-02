import QtQuick
import "../components" as Components

// 当前天气（wttr.in，免 key）。没有网络时保持上一次数据并显示 ——
Components.CardFrame {
    id: card
    property var service: null

    readonly property var w: (service && service.data) ? service.data : ({})
    readonly property bool hasData: w.temp !== undefined

    implicitHeight: 118

    // wttr.in 的中文翻译只覆盖一部分天气码，这里补一层常用映射
    readonly property var zhMap: ({
        "Sunny": "晴", "Clear": "晴", "Partly cloudy": "多云", "Cloudy": "多云",
        "Overcast": "阴", "Mist": "薄雾", "Fog": "雾", "Freezing fog": "冻雾",
        "Haze": "霾", "Smoky haze": "烟霾", "Light drizzle": "毛毛雨",
        "Patchy rain nearby": "局部有雨", "Patchy rain possible": "可能有雨",
        "Light rain": "小雨", "Moderate rain": "中雨", "Heavy rain": "大雨",
        "Patchy light rain": "零星小雨", "Light rain shower": "阵雨",
        "Moderate or heavy rain shower": "强阵雨",
        "Thundery outbreaks possible": "可能有雷阵雨",
        "Patchy light rain with thunder": "雷阵雨",
        "Light snow": "小雪", "Moderate snow": "中雪", "Heavy snow": "大雪",
        "Blizzard": "暴雪", "Sleet": "雨夹雪", "Patchy snow possible": "可能有雪",
        "Light freezing rain": "冻雨", "Patchy sleet possible": "可能有雨夹雪",
    })

    function zh(desc) {
        const key = (desc || "").trim()
        return zhMap[key] || key
    }

    function iconFor(code) {        const c = Number(code)
        if (c === 113) return "󰖙"
        if (c === 116) return "󰖕"
        if (c === 119 || c === 122) return "󰖐"
        if (c === 143 || c === 248 || c === 260) return "󰖑"
        if ([176, 263, 266, 293, 296, 299, 302, 305, 308, 353, 356, 359].indexOf(c) >= 0) return "󰖖"
        if ([179, 182, 185, 227, 230, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].indexOf(c) >= 0) return "󰖘"
        if ([200, 386, 389, 392, 395].indexOf(c) >= 0) return "󰙾"
        return "󰖐"
    }

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 4

        Item {
            width: parent.width
            height: 15
            Text {
                text: card.hasData
                      ? ((card.service && card.service.config && card.service.config.cityLabel) || card.w.area)
                      : "天气"
                color: card.theme.ink
                font.family: card.theme.cjkFont
                font.pixelSize: card.theme.fontTitle
                font.weight: Font.DemiBold
            }
            Text {
                anchors.right: parent.right
                text: card.service && card.service.loading ? "更新中…"
                      : (card.service && card.service.error ? "离线" : (card.w.observed || ""))
                color: card.theme.muted
                font.family: card.theme.cjkFont
                font.pixelSize: card.theme.fontSmall
            }
        }

        Item {
            width: parent.width
            height: 42
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: card.hasData ? card.w.temp + "°" : "--°"
                color: card.theme.ink
                font.family: card.theme.uiFont
                font.pixelSize: 38
                font.letterSpacing: -1
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: card.hasData ? card.iconFor(card.w.code) : "󰖐"
                color: card.theme.accent
                font.family: card.theme.uiFont
                font.pixelSize: 30
            }
        }

        Text {
            width: parent.width
            text: card.hasData ? card.zh(card.w.desc) : "——"
            color: card.theme.ink
            elide: Text.ElideRight
            font.family: card.theme.cjkFont
            font.pixelSize: card.theme.fontBody
        }

        Text {
            width: parent.width
            text: card.hasData
                  ? ("体感 " + card.w.feels + "°  ·  湿度 " + card.w.humidity + "%  ·  " + card.w.wind + " km/h")
                  : "在 config.json 里设置 weather.city"
            color: card.theme.muted
            elide: Text.ElideRight
            font.family: card.theme.cjkFont
            font.pixelSize: card.theme.fontSmall
        }
    }
}
