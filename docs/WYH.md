# NF-Event 的工作原理

## 1. 两种注册方式的区别

`ScriptSupportEvent` 提供两套监听入口：

| 入口 | 作用域 | 说明 |
|---|---|---|
| `registerEvent(evName, fn)` | 全局 | 只能收到不区分界面的事件；`UI.*` 事件在全局脚本里通常收不到 |
| `addDynamicEvent(evName, { callback = fn, ssmod = { coustomuiid = uiId } })` | 指定界面 | 按界面 ID 定向挂载，事件到来时引擎按界面 ID 派发 |

NF 对 `UI.*` 事件走 `addDynamicEvent`，在调用时就写明了界面 ID，所以脚本放在全局环境同样能收到该界面的点击。

## 2. 脚本形态

```lua
NF.On("UI.Button.Click", "界面ID", function(ev) ... end)
```

脚本是**纯全局脚本**：顶层直接调用 `NF.On(...)`，注册动作发生在脚本加载的那一刻，直接调到引擎。

## 3. 两条通道兜底

- **原生通道** `registerEvent`：收 `Player.NewInputContent`、`EnterGame`、`LeaveGame`、`Game.Run`、`Game.RunTime` 等非 UI 事件，以及部分版本可以直接收到的 UI 事件
- **定向通道** `addDynamicEvent`：按 `coustomuiid` 定向收 `UI.*` 事件

两条通道同时注册同一事件时，同一次点击可能各来一次。NF 用 `Game.RunTime` 维护一个共享 tick，并在同一 tick 内按 `事件|玩家|元素` 做 60ms 时间窗去重：

- 原生 + 定向同一毫秒到达 → 第二次被丢弃
- 人手连点（间隔通常 > 60ms）→ 正常触发
- 没有 `threadpool:msec()` 的环境 → 回退为“同 tick 只认一次”

## 4. 为什么这符合“UI 事件需要界面上下文”

`addDynamicEvent` 里的 `ssmod.coustomuiid` 就是那个上下文。界面的控件创建、初始隐藏、写文本、换颜色仍然由界面相关脚本负责。NF 解耦的是**逻辑**：逻辑只需要知道“哪个界面的哪个元素被点了”，这件事用界面 ID 就能描述。

换句话说：

- 界面侧：负责控件的创建、初始隐藏、写文本、换颜色
- NF 模块：负责事件触发之后做什么、数据、定时任务

## 5. 已知边界

- `ssmod.coustomuiid` 的格式是 `界面ID_控件ID` 的前缀，即 `界面ID` 本身（例如 `1234567890123456789-1234` 这样的形式）；不同版本/不同地图里界面 ID 不同，不能写死通用
- `Customui:getText` 在部分版本不存在，输入框读取只能靠 `UI.LostFocus` 的 `content` 字段，或者改用 `Player.NewInputContent`（聊天栏指令）录入
- 同一个界面不要用两套监听重复注册同一事件，否则会重复执行；NF 内部已经做了去重
