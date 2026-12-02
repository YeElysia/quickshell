# Quickshell 卡片架构规范

本文档是 `/home/yee/.config/quickshell` 下 Quickshell 配置的设计和维护规范。新增卡片、修改布局或接入数据源时，先遵循本文档的边界。

## 1. 当前目标

这套配置服务于一个个人桌面 Shell，重点是：

- 个人卡片、时钟、媒体、系统状态和 TokenGarden 长期稳定运行。
- 日历、AI 用量、GitHub、Notes 等卡片可以独立增加和修改。
- 视觉风格集中管理，修改字体、颜色、圆角和间距时不需要逐个搜索 QML 文件。
- 卡片数据来源和卡片绘制分离，网络失败或本地数据库缺失时只影响对应卡片。
- 所有桌面卡片使用底层 `WlrLayer.Bottom`，不覆盖普通应用窗口，也不占用窗口布局空间。

## 2. 目录职责

```text
quickshell/
├── ARCHITECTURE.md             # 本规范
└── desktop-cards/
    ├── shell.qml               # 唯一入口，只组合顶层窗口
    ├── cards/                   # 独立卡片和卡片容器
    │   ├── ToolCards.qml        # 工具区窗口和数据协调
    │   ├── CalendarCard.qml
    │   ├── AiUsageCard.qml
    │   ├── GithubCard.qml
    │   └── NotesCard.qml
    ├── components/              # 可复用的纯视觉组件
    │   └── CardFrame.qml
    ├── core/                    # 全局视觉和配置对象
    │   └── Theme.qml
    ├── services/                # QML 数据服务和轮询
    ├── config.json              # 外部路径配置
    ├── cards/ProfileCard.qml    # 现有个人卡片
    ├── components/MeterRing.qml # 系统指标组件
    ├── scripts/                 # 外部数据读取和同步脚本
    └── notes.json               # Notes 数据文件
```

目录规则：

- `shell.qml` 不直接绘制卡片内容，也不放数据读取逻辑。
- `cards/` 中的卡片只负责自己的视觉和交互。
- `components/` 不读取文件、不启动进程、不包含业务数据。
- `core/` 放主题、尺寸和全局配置，不放单张卡片的业务逻辑。
- Python、Node 脚本只输出 JSON，不输出给用户看的日志文本。
- 卡片不得依赖另一张卡片的内部控件；共享数据通过属性传入。

## 3. 顶层加载关系

```text
shell.qml
├── 主 PanelWindow
│   ├── Clock
│   ├── MediaCard
│   ├── TokenGardenCard
│   └── SystemCard
├── ProfileCard
└── ToolCards
    ├── CalendarCard
    ├── AiUsageCard
    └── NotesCard
```

`ToolCards.qml` 是工具区的窗口容器，不是业务卡片。它负责：

- 创建一个 `PanelWindow`。
- 把服务对象通过 `payload`、`theme` 和 `host` 属性传给子卡片。
- 控制子卡片的坐标和尺寸。

以后工具卡数量增加时，优先继续保持这个关系：窗口容器负责排列，独立卡片负责显示。

## 4. 卡片接口

每张独立卡片必须使用统一的主题属性；需要业务数据的卡片按数据类型声明
`payload`、`service` 或 `host`。典型的数据卡片接口如下：

```qml
Components.CardFrame {
    required property QtObject theme
    required property var payload
}
```

约定说明：

- `theme` 是 `core/Theme.qml` 的实例。
- `payload` 是数据服务返回的对象。不要使用 `data` 作为业务数据属性名，因为 `Item.data` 是 QtQuick 内置属性。
- 仅使用服务对象的卡片可以声明 `required property QtObject service`；需要写入数据的卡片可以声明 `required property var host`。
- 交互需要写入数据时，通过 `host` 暴露最小操作函数，例如 `writeNote()`、`refresh()`。
- 卡片不直接访问另一张卡片的 `id`。
- 卡片必须能处理空对象、缺失字段和服务失败状态。
- 卡片的宽高由父容器设置，卡片内部使用 `anchors` 和 `Column` / `Row` 排版。

## 5. 主题和字体

所有新卡片使用 `core/Theme.qml`：

- 英文、数字和等宽数据默认使用 `Maple Mono NF`。
- 中文文本使用 `LXGW Screen`。
- 颜色使用 `theme.ink`、`theme.muted`、`theme.accent`、`theme.panel`、`theme.panelBorder`、`theme.control` 和其他 `Theme.qml` 令牌。
- 卡片外框统一使用 `components/CardFrame.qml`。
- 不在卡片中硬编码新的全局颜色、圆角或字体名称；确实是局部状态色时才使用局部值，例如成功、警告和错误颜色。

## 6. 数据服务

数据服务按以下规则设计：

1. 服务启动时输出一份完整 JSON。
2. 没有数据时输出 `available: false` 和可显示的默认字段。
3. 网络请求必须有超时，失败不能阻塞 QML。
4. 本地数据库读取失败时返回空数据，不让 Shell 崩溃。
5. 数值字段必须避免整数溢出；用量和百分比在 QML 中按 `real` 使用。
6. 服务不负责排版、字体和颜色。
7. 刷新操作必须复用同一服务，不在卡片里重复实现数据读取。

推荐的数据格式：

```json
{
  "available": true,
  "updatedAt": "2026-10-27T14:36:00+08:00",
  "error": "",
  "value": {}
}
```

## 7. 输入和层级

需要输入的卡片必须声明：

```qml
WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
WlrLayershell.focusable: true
```

普通桌面卡片仍使用：

```qml
WlrLayershell.layer: WlrLayer.Bottom
exclusionMode: ExclusionMode.Ignore
```

这样 Notes 等需要输入的区域可以按需获得键盘焦点，同时不会让卡片覆盖普通应用。

不要为了让按钮可点击而把整个 Shell 提升到 `WlrLayer.Top`。如果只有局部区域需要输入，应优先使用按需键盘焦点和局部 `MouseArea`。

## 8. 布局规则

- 工具卡保持单列，避免双列卡片在窄屏上跳动。
- 顶层窗口从 `layout.json` 经 `LayoutService` 读取 `margins` 和 `implicitWidth`，卡片用显式 `x`、`y`、`width`、`height`。
- 相邻卡片间距默认 10 px。
- 日历、AI、Notes 的顺序保持稳定，新增卡片放在末尾，除非用户明确调整信息优先级。GitHub 卡片目前暂时禁用，相关源码保留以便恢复。
- 卡片内部保留底部余量，文字不能贴住边缘。
- 卡片内容为空时仍显示状态文本，不显示纯空白面板。

## 9. 新增卡片流程

1. 在 `cards/` 创建 `ExampleCard.qml`。
2. 继承 `Components.CardFrame`，声明 `theme` 和 `payload`。
3. 在 `ToolCards.qml` 中增加数据属性、服务进程和卡片实例。
4. 在服务脚本中定义稳定 JSON 输出。
5. 将颜色、字体、圆角接入 `Theme.qml`。
6. 使用 `qmllint` 检查所有 QML。
7. 使用 Python 的 `py_compile` 或 Node 的 `--check` 检查辅助脚本。
8. 重启 `qs -c desktop-cards`，检查卡片是否被普通应用遮挡、是否能获得输入焦点、空数据是否有提示。

## 10. 验证命令

```bash
qmllint desktop-cards/*.qml \
  desktop-cards/cards/*.qml \
  desktop-cards/components/*.qml \
  desktop-cards/core/*.qml \
  desktop-cards/services/*.qml

python3 -m py_compile desktop-cards/scripts/*.py
node --check desktop-cards/scripts/tokengarden_refresh.mjs
qs -c desktop-cards
```

运行中的桌面截图使用 Wayland 的 `grim`：

```bash
grim /tmp/current-desktop.png
```

由于卡片位于 `WlrLayer.Bottom`，截图时如果有普通窗口铺满屏幕，卡片会被窗口遮挡；检查卡片视觉时应回到空桌面或切换到没有应用覆盖的工作区。

## 11. 后续演进顺序

当前卡片和数据服务已经拆分。下一步按以下顺序完善：

1. 将卡片注册表和启用开关接入布局服务。
2. 继续统一局部状态色到主题令牌。
3. 再考虑接入 Desktop Widget Control 的单个模块或编辑器，不直接引入完整 end-4 Shell。
