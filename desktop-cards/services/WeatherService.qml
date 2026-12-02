import Quickshell
import Quickshell.Io
import QtQuick

// wttr.in 拉当前天气（免 API key）
Scope {
    id: root

    property var config: ({})
    property var data: ({})
    property string error: ""
    property bool loading: false

    // 正在请求的城市，用来判断返回后配置是否已经变了
    property string inflightCity: ""

    readonly property string city: (config.city && config.city.length > 0) ? config.city : "Shanghai"
    readonly property int refreshMinutes: Math.max(5, config.refreshMinutes || 20)
    readonly property string url: "https://wttr.in/" + encodeURIComponent(city) + "?format=j1&lang=zh-cn"

    function refresh() {
        if (proc.running) return          // 在飞就先不管，回来后 onStreamFinished 会自动补一次
        inflightCity = city
        loading = true
        proc.command = ["curl", "-sS", "--max-time", "20", url]
        proc.running = true
    }

    onConfigChanged: refresh()
    Component.onCompleted: refresh()

    Timer {
        interval: root.refreshMinutes * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: proc
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                // 请求期间城市被改了 → 丢弃这次结果，立刻重来
                if (root.city !== root.inflightCity) { root.refresh(); return }

                const raw = text.trim()
                if (raw.length === 0) { root.error = "无数据"; return }
                try {
                    const d = JSON.parse(raw)
                    const c = d.current_condition[0]
                    const zh = c["lang_zh-cn"] && c["lang_zh-cn"][0] ? c["lang_zh-cn"][0].value : ""
                    root.data = {
                        temp: c.temp_C,
                        feels: c.FeelsLikeC,
                        humidity: c.humidity,
                        desc: zh || c.weatherDesc[0].value.trim(),
                        code: c.weatherCode,
                        wind: c.windspeedKmph,
                        area: (d.nearest_area && d.nearest_area[0].areaName[0].value) || root.city,
                        observed: c.observation_time,
                    }
                    root.error = ""
                } catch (e) {
                    root.error = String(e)
                }
            }
        }
        onExited: (code) => { if (code !== 0) root.loading = false }
    }
}
