# Quickshell Configuration

基于 [Quickshell](https://quickshell.outfoxxed.me/) 与 Wayland Layer Shell 的个人桌面组件配置集，按独立可启动的模块组织。

## 模块总览

| 模块 | 说明 | 启动命令 |
| --- | --- | --- |
| [`desktop-cards/`](./desktop-cards/) | 底层（`WlrLayer.Bottom`）桌面卡片系统，包含时钟、个人资料、MPRIS 媒体、系统状态、TokenGarden、日历、AI 用量、天气、世界时钟、番茄钟、笔记与课程表等 | `qs -c desktop-cards` |
| [`cheatsheet/`](./cheatsheet/) | 快捷键速查浮层面板，支持通过 `CHEAT_SCREEN` 指定显示器及点击复制 | `qs -c cheatsheet` |
| [`sysmon/`](./sysmon/) | 实时系统监控面板，展示 CPU / 单核 / GPU 曲线、温度、风扇、内存、磁盘 I/O 与按 CPU/内存排序的进程列表 | `qs -c sysmon` |
| [`translate/`](./translate/) | 快捷翻译面板，支持中英智能互译及日文目标语，提供音标、词典释义与剪贴板读写 | `qs -c translate` |

## 目录结构

```text
quickshell/
├── ARCHITECTURE.md      # 卡片分层架构、主题令牌与开发规范
├── desktop-cards/       # 桌面卡片主配置（cards / components / core / services / scripts）
│   └── README.md        # desktop-cards 详细说明
├── cheatsheet/          # 快捷键速查面板
├── sysmon/              # 系统监控面板与 Python 采集脚本
├── translate/           # 快捷翻译面板与 Google Translate 后端脚本
└── docs/                # 设计与实施计划文档
```

## 学校相关模块（ZJU）

`desktop-cards` 中包含若干面向浙江大学（ZJU）日常使用的卡片与服务，部分模块依赖本机外部项目（`ZJU-live-better`）及 `systemd --user` 服务：

| 模块 | 状态 | 相关文件 | 数据来源与说明 |
| --- | --- | --- | --- |
| **课表（Schedule）** | 启用 | `cards/ScheduleCard.qml`、`services/ScheduleService.qml`、`schedule.json` | 纯本地 JSON 配置，无外部依赖。通过 `winterWeek1Monday` 计算当前周次，编辑 `schedule.json` 后点击卡片 `↻` 即可重载 |
| **课程作业（Homework）** | 启用 | `cards/NotesCard.qml`、`services/HomeworkService.qml` | 集成在 Notes 卡片上半区，启动时及每 30 分钟调用 `/data/Apps/ZJU-live-better/courses.zju/reliableTodolist.js --json --courses-only`（读取该项目 `.env`）获取未完成作业；下半区本地笔记存放在 `notes.json` |
| **成绩监控（Grade）** | 启用 | `cards/GradePanel.qml`、`cards/GradeCard.qml`、`services/GradeService.qml`、`scripts/grade_card.py` | 读取 `/data/Apps/ZJU-live-better/state/grades.json` 展示 GPA、主修 GPA、总学分与同步时间，并可通过按钮控制用户态服务 `zju-grade-monitor.service` 启停 |
| **考勤监控（Attendance）** | 未挂载（保留源码） | `cards/AttendancePanel.qml`、`cards/AttendanceCard.qml`、`services/AttendanceService.qml`、`scripts/attendance_card.py` | 原用于读取 `/data/Apps/ZJU-live-better/state/attendance.json` 并控制 `zju-attendance-monitor.service`，当前未在 `shell.qml` 中加载，源码保留备用 |

> **说明**：所有数据服务与界面解耦，未部署 `ZJU-live-better` 或对应 systemd 服务时仅影响对应卡片状态，不会导致 Shell 崩溃。如不需要这些模块，可在 `desktop-cards/shell.qml` 中移除 `GradePanel` / `HomeworkService` 相关挂载。

## 环境依赖

- **核心**：Quickshell（Wayland / Hyprland 环境）
- **运行脚本**：`python3`、Node.js（`desktop-cards` 部分数据源）
- **常用工具**：`wl-clipboard`（`wl-copy` / `wl-paste`）、`playerctl`（媒体卡片）
- **推荐字体**：`Maple Mono NF`（英文 / 数字 / 等宽）、`LXGW Screen`（中文）

## 使用说明

1. 克隆到 Quickshell 默认配置目录：

   ```bash
   git clone https://github.com/YeElysia/quickshell.git ~/.config/quickshell
   ```

2. 按需修改本地路径与偏好配置：
   - `desktop-cards/config.json`：天气城市、世界时钟、头像及外部工具路径
   - `desktop-cards/layout.json`：卡片布局坐标与尺寸
   - `desktop-cards/schedule.json`：本地课程表数据

3. 启动任意模块：

   ```bash
   qs -c desktop-cards
   qs -c cheatsheet
   qs -c sysmon
   qs -c translate
   ```

## 开发与校验

卡片架构规范见 [ARCHITECTURE.md](./ARCHITECTURE.md)，`desktop-cards` 细项见 [desktop-cards/README.md](./desktop-cards/README.md)。常用校验命令：

```bash
qmllint desktop-cards/*.qml \
  desktop-cards/cards/*.qml \
  desktop-cards/components/*.qml \
  desktop-cards/core/*.qml \
  desktop-cards/services/*.qml

python3 -m py_compile desktop-cards/scripts/*.py sysmon/sysmon-data.py translate/translate.py
node --check desktop-cards/scripts/tokengarden_refresh.mjs
```
