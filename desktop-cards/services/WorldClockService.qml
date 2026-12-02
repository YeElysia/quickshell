import Quickshell
import Quickshell.Io
import QtQuick

// 各时区当前的 UTC 偏移（含夏令时），每 30 分钟刷新一次
Scope {
    id: root

    property var cities: []
    property var entries: []
    property bool ready: false

    // 本地时区偏移（秒，东为正）
    readonly property int localOffset: -new Date().getTimezoneOffset() * 60

    function refresh() {
        if (cities.length === 0) return
        if (proc.running) return
        proc.command = ["python3", "-c", pyScript, JSON.stringify(cities)]
        proc.running = true
    }

    onCitiesChanged: if (ready) refresh()
    Component.onCompleted: { ready = true; refresh() }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    readonly property string pyScript:
        "import json,sys,datetime,zoneinfo\n" +
        "now=datetime.datetime.now(datetime.timezone.utc)\n" +
        "out=[]\n" +
        "for c in json.loads(sys.argv[1]):\n" +
        "    try:\n" +
        "        o=now.astimezone(zoneinfo.ZoneInfo(c['tz'])).utcoffset().total_seconds()\n" +
        "    except Exception:\n" +
        "        o=0\n" +
        "    out.append({'city':c['city'],'tz':c['tz'],'offset':int(o)})\n" +
        "print(json.dumps(out,ensure_ascii=False))"

    Process {
        id: proc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.entries = JSON.parse(text) } catch (e) { }
            }
        }
    }
}
