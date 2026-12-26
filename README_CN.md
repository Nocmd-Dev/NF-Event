# NF-Event —— 迷你世界 2.0 全局事件内核

> Language: [English](README.md) | [简体中文](README_CN.md)

作者：**NoCmd（Vale）** ｜ 哔哩哔哩：**Version_Vale** ｜ 协议：MIT

**NF-Event**（简称 NF）是一个纯全局的 Lua 事件框架：按**界面 ID** 直接定向监听界面交互（按钮点击、输入框失焦……），所有逻辑脚本放在全局环境就能注册和运行。

> 仅用于迷你世界地图玩法脚本的学习与开发；非官方项目，请勿用于破坏游戏公平或违反用户协议的行为。

## 它解决了什么

在迷你世界 2.0 的脚本环境里，`UI.Button.Click`、`UI.LostFocus` 这类 UI 事件必须让引擎知道“它属于哪个界面”。

带来的问题：

- 逻辑脚本被迫跟某个界面绑死；界面删了、换 ID 了，逻辑全废
- 每改一个脚本都要考虑“它和哪个界面绑定”
- 多个脚本各自注册事件、各自去重，回调越叠越多
- 换个加载位置就收不到事件

NF 的做法是：**用 `ScriptSupportEvent:addDynamicEvent(事件名, { callback, ssmod = { coustomuiid = 界面ID } })` 按界面 ID 直接挂事件**；脚本本身是纯全局脚本，顶层直接 `NF.On(...)`。

## 原理一图流

```
引擎事件（UI.Button.Click / Player.NewInputContent / Game.RunTime ...）
   │
   ├── 原生通道  ScriptSupportEvent:registerEvent(ev, cb)      ← 全局脚本也能收
   │
   └── 定向通道  ScriptSupportEvent:addDynamicEvent(ev, {       ← 按界面 ID 定向派发
                     callback = cb,
                     ssmod = { coustomuiid = "界面ID" }
                 })
   │
   ▼
NF.dispatch(evName, ev)
   ├── 同 tick 60ms 时间窗去重（原生 + 定向两条通道同一次点击只算一次）
   ├── 按 uiId 匹配（uielement 前缀 / CustomUI 字段）
   ├── 逐个 handler 用 pcall 隔离，出错不影响其他人
   └── 派发给 NF.On(事件, 界面ID, 函数) 注册的所有模块
```

## 快速开始

1. 把 `lua/NF_Core.lua` 放进地图的全局环境，只放一份
2. 新建你自己的逻辑脚本，同样放全局环境：

```lua
local UI_ID = "你的界面ID"

NF.On("UI.Button.Click", UI_ID, function(ev)
    if ev.uielement ~= UI_ID .. "_1" then return end
    Chat:sendSystemMsg("#G 点击成功", ev.eventobjid)
end)
```

3. 保存即可，加载后事件监听自动生效。

## API

| 方法 | 说明 |
|---|---|
| `NF.On(evName, [uiId], fn)` | 注册事件。`evName` 含 `UI.` 时必须带 `uiId`，其余事件可省略。重复注册同一个 `(事件,uiId,fn)` 会自动忽略 |
| `NF.Off(evName, [uiId], [fn])` | 取消注册；`fn` 省略则清掉该事件该界面的全部处理函数 |
| `NF.Reset()` | 清空所有处理函数（重置用） |

### 支持的事件

所有 `ScriptSupportEvent` 支持的事件都可以，例如：

- UI：`UI.Button.Click`、`UI.LostFocus`、`UI.TouchDown`、`UI.TouchUp`
- 玩家：`Player.NewInputContent`、`Player.AddItem`、`Player.Die`
- 流程：`Game.AnyPlayer.EnterGame`、`Game.AnyPlayer.LeaveGame`、`Game.Run`、`Game.RunTime`

其中 `UI.Button.Click` / `UI.TouchDown` / `UI.TouchUp` 会走 60ms 去重，避免两条通道重复触发；又不会吞掉人手正常速度的连点。

## 性能说明

- 每个事件全局只调用一次 `registerEvent`，每个 `(事件, 界面ID)` 只调用一次 `addDynamicEvent`，加多少模块回调数不涨
- UI 事件去重只在当前 tick 内用小表记录，跨 tick 自动换表，窗口 60ms
- `Game.Run` 这种每帧事件**不要**在 handler 里做重活；NF 不会替你节流，请像 `examples/` 那样按需注册、做完就 `NF.Off`

## 独立性与兼容性

- 本仓库**只包含独立实现的全局事件内核、示例和文档**，不包含任何业务逻辑脚本
- 代码完全自包含，不依赖任何外部脚本或派发器
- 仅使用游戏官方提供的 `ScriptSupportEvent`、`Customui` 等接口；实现代码为独立编写，版权归 NoCmd (Vale) 所有，以 MIT 协议发布
- 同一个界面不要重复监听同一事件（会各触发一次）

## 目录

```
lua/NF_Core.lua          内核（单文件，复制即用）
examples/01_hello_button.lua   最小示例
docs/WHY.md              原理解释
LICENSE                  MIT
```

## 免责声明

Copyright (c) 2026 NoCmd (Vale)，Bilibili: Version_Vale。本项目为个人开发者整理的地图脚本工具，与迷你世界官方无关。`ScriptSupportEvent`、`Customui` 等接口能力以游戏当前版本为准；接口变动可能导致功能失效。
