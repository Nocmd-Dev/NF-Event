# NF-Event — A Global Event Kernel for MiniWorld 2.0

> Language: [English](README.md) | [简体中文](README_CN.md)

Author: **NoCmd (Vale)** | Bilibili: **Version_Vale** | License: MIT

**NF-Event** (short for **NF**) is a pure Lua global event framework. It listens to UI interactions (button clicks, input blur, etc.) directly by **UI ID**, so all of your logic scripts can simply live in the global environment and register themselves there.

> For learning and developing map gameplay scripts only. This is an unofficial project — do not use it to undermine game fairness or violate the game's terms of service.

## What problem does it solve?

In the MiniWorld 2.0 scripting environment, UI events such as `UI.Button.Click` and `UI.LostFocus` must tell the engine *which UI they belong to*.

That causes a few headaches:

- Logic scripts get tied to a specific UI; delete the UI or change its ID and the logic breaks
- Every script has to worry about which UI it is bound to
- Multiple scripts register events on their own and implement their own deduplication, so callbacks pile up
- Moving a script to a different loading point can silently stop events from firing

NF's approach: **attach events directly by UI ID via `ScriptSupportEvent:addDynamicEvent(eventName, { callback, ssmod = { coustomuiid = uiId } })`**; the scripts themselves are plain global scripts that just call `NF.On(...)` at the top level.

## How it works

```
Engine events (UI.Button.Click / Player.NewInputContent / Game.RunTime ...)
   │
   ├── Native channel   ScriptSupportEvent:registerEvent(ev, cb)      ← global scripts receive these too
   │
   └── Targeted channel ScriptSupportEvent:addDynamicEvent(ev, {       ← dispatched by UI ID
                            callback = cb,
                            ssmod = { coustomuiid = "uiId" }
                        })
   │
   ▼
NF.dispatch(evName, ev)
   ├── 60ms dedupe window within the same tick (one click = one dispatch across both channels)
   ├── Match by uiId (uielement prefix / CustomUI field)
   ├── Isolate every handler with pcall so one error never breaks the others
   └── Deliver to all handlers registered via NF.On(event, uiId, fn)
```

## Quick start

1. Put `lua/NF_Core.lua` in the map's global environment — **only one copy**.
2. Create your own logic script, also in the global environment:

```lua
local UI_ID = "your_ui_id"

NF.On("UI.Button.Click", UI_ID, function(ev)
    if ev.uielement ~= UI_ID .. "_1" then return end
    Chat:sendSystemMsg("#G Clicked!", ev.eventobjid)
end)
```

3. Save and run — listeners take effect automatically on load.

## API

| Method | Description |
|---|---|
| `NF.On(evName, [uiId], fn)` | Register a handler. When `evName` starts with `UI.`, `uiId` is required; other events may omit it. Registering the same `(event, uiId, fn)` twice is ignored. |
| `NF.Off(evName, [uiId], [fn])` | Unregister. Omit `fn` to clear every handler for that event / UI ID. |
| `NF.Reset()` | Clear all handlers (for resets). |

### Supported events

Any event supported by `ScriptSupportEvent` works, for example:

- UI: `UI.Button.Click`, `UI.LostFocus`, `UI.TouchDown`, `UI.TouchUp`
- Player: `Player.NewInputContent`, `Player.AddItem`, `Player.Die`
- Lifecycle: `Game.AnyPlayer.EnterGame`, `Game.AnyPlayer.LeaveGame`, `Game.Run`, `Game.RunTime`

`UI.Button.Click` / `UI.TouchDown` / `UI.TouchUp` use a 60ms dedupe window so the native and targeted channels do not fire twice for the same click, while normal repeated clicks by a human still get through.

## Performance notes

- Each event calls `registerEvent` only once globally, and each `(event, uiId)` pair calls `addDynamicEvent` only once — adding more modules does not increase the number of native callbacks.
- UI dedupe uses a small per-tick table that rotates automatically across ticks (60ms window).
- Do **not** do heavy work inside handlers for per-frame events like `Game.Run`; NF does not throttle them for you. Register only when needed and call `NF.Off` once done, as in `examples/`.

## Independence & compatibility

- This repository contains **only the standalone global event kernel, examples, and documentation** — no business logic scripts.
- The code is fully self-contained and depends on no external scripts or dispatchers.
- It uses only official game APIs such as `ScriptSupportEvent` and `Customui`. The implementation is written independently by NoCmd (Vale) and released under the MIT License.
- Avoid listening to the same event twice for the same UI ID (each listener will fire once).

## Repository layout

```
lua/NF_Core.lua                 Single-file kernel, copy and run
examples/01_hello_button.lua    Minimal example
docs/WHY.md                     Design notes (Chinese)
LICENSE                         MIT
```

## Disclaimer

Copyright (c) 2026 NoCmd (Vale), Bilibili: Version_Vale. This is a personal map-scripting utility and is not affiliated with MiniWorld. `ScriptSupportEvent`, `Customui`, and other API behavior is subject to the current game version; API changes may cause features to stop working.
