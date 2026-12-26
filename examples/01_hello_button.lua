--[[
NF 示例：最小按钮模块
Copyright (c) 2026 NoCmd (Vale) | Bilibili: Version_Vale
SPDX-License-Identifier: MIT
]]--

local UI_ID = "你的界面ID_控件ID前缀"
local BTN_HELLO = UI_ID .. "_1"

NF.On("UI.Button.Click", UI_ID, function(ev)
    if ev.uielement ~= BTN_HELLO then return end
    Chat:sendSystemMsg("#G Hello NF! 这次点击只执行了一次", ev.eventobjid)
end)

NF.On("Game.AnyPlayer.EnterGame", function(ev)
    Customui:setText(ev.eventobjid, UI_ID, UI_ID .. "_2", "欢迎回来")
end)

NF.On("Game.AnyPlayer.LeaveGame", function(ev)
    if ev.eventobjid then
        Customui:hideElement(ev.eventobjid, UI_ID, UI_ID .. "_3")
    end
end)
