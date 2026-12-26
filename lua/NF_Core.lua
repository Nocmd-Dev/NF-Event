--[[
NF Core - 迷你世界 2.0 全局事件内核
Copyright (c) 2026 NoCmd (Vale) | Bilibili: Version_Vale
SPDX-License-Identifier: MIT
]]--

local function getSSE()
    if type(ScriptSupportEvent) == "table" or type(ScriptSupportEvent) == "userdata" then return ScriptSupportEvent end
    if type(_G) == "table" and ScriptSupportEvent ~= nil then return _G.ScriptSupportEvent end
    if type(_G_) == "table" then return _G_.ScriptSupportEvent end
    if type(_GScriptFenv_) == "table" then return _GScriptFenv_.ScriptSupportEvent end
    if type(_UScriptFenv_) == "table" then return _UScriptFenv_.ScriptSupportEvent end
    return nil
end

NF = NF or {}
NF.EV = NF.EV or { handlers = {}, nativeBound = {}, dynBound = {}, tick = 0, clockOn = false, lastSig = {} }

local EV = NF.EV

local DEDUPE = { ["UI.Button.Click"] = true, ["UI.TouchDown"] = true, ["UI.TouchUp"] = true }

local function isUiEvent(evName)
    return string.sub(evName, 1, 3) == "UI."
end

local function uiMatch(uiId, ev)
    if not uiId or uiId == "*" then return true end
    if type(ev) ~= "table" then return false end
    local el = ev.uielement
    if type(el) == "string" then
        if el == uiId then return true end
        if string.sub(el, 1, #uiId + 1) == uiId .. "_" then return true end
    end
    if ev.CustomUI == uiId or ev.customuiid == uiId then return true end
    return false
end

local function nowMs()
    local ok, v = pcall(function()
        local tp = threadpool
        if type(tp) ~= "table" and type(tp) ~= "userdata" then return nil end
        if type(tp.msec) ~= "function" then return nil end
        return tp:msec()
    end)
    if ok and type(v) == "number" then return v end
    return nil
end

local function dispatch(evName, ev)
    if not EV.clockOn then
        EV.clockOn = true
        local sse = getSSE()
        if sse and type(sse.registerEvent) == "function" then
            pcall(function()
                sse:registerEvent("Game.RunTime", function() EV.tick = EV.tick + 1 end)
            end)
        end
    end
    if DEDUPE[evName] and type(ev) == "table" then
        if EV.lastTick ~= EV.tick then
            EV.lastTick = EV.tick
            EV.lastSig = {}
        end
        local sig = tostring(evName) .. "|" .. tostring(ev.eventobjid) .. "|" .. tostring(ev.uielement)
        local now = nowMs()
        local prev = EV.lastSig[sig]
        if prev ~= nil then
            if now ~= nil and type(prev) == "number" then
                if now >= prev and (now - prev) < 60 then return end
            else
                return
            end
        end
        EV.lastSig[sig] = now or true
    end
    local list = EV.handlers[evName]
    if not list then return end
    for i = 1, #list do
        local item = list[i]
        if uiMatch(item.uiId, ev) then
            local ok, err = pcall(item.fn, ev)
            if not ok then
                local pid = type(ev) == "table" and ev.eventobjid or nil
                pcall(function()
                    Chat:sendSystemMsg("#c1ee0aa [NF] " .. tostring(evName) .. " 处理出错: " .. tostring(err), pid)
                end)
                print("[NF] " .. tostring(evName) .. " error: " .. tostring(err))
            end
        end
    end
end

local function bindDynamic(evName, uiId)
    if not uiId or uiId == "*" or not isUiEvent(evName) then return end
    EV.dynBound[evName] = EV.dynBound[evName] or {}
    if EV.dynBound[evName][uiId] then return end
    local sse = getSSE()
    if not sse or type(sse.addDynamicEvent) ~= "function" then return end
    local ok = pcall(function()
        sse:addDynamicEvent(evName, {
            callback = function(ev) dispatch(evName, ev) end,
            ssmod = { coustomuiid = uiId },
        })
    end)
    if ok then EV.dynBound[evName][uiId] = true end
end

local function bindNative(evName)
    if EV.nativeBound[evName] then return end
    local sse = getSSE()
    if not sse or type(sse.registerEvent) ~= "function" then return end
    local ok = pcall(function()
        sse:registerEvent(evName, function(ev) dispatch(evName, ev) end)
    end)
    if ok then EV.nativeBound[evName] = true end
end

function NF.On(evName, uiId, fn)
    if type(evName) ~= "string" or evName == "" then return false end
    if type(uiId) == "function" then fn = uiId; uiId = nil end
    if type(fn) ~= "function" then return false end
    if not uiId or uiId == "" then uiId = "*" end
    EV.handlers[evName] = EV.handlers[evName] or {}
    local list = EV.handlers[evName]
    for i = 1, #list do
        if list[i].uiId == uiId and list[i].fn == fn then return true end
    end
    list[#list + 1] = { uiId = uiId, fn = fn }
    bindNative(evName)
    if uiId ~= "*" then bindDynamic(evName, uiId) end
    return true
end

function NF.Off(evName, uiId, fn)
    if type(evName) ~= "string" then return false end
    if type(uiId) == "function" then fn = uiId; uiId = nil end
    if not uiId or uiId == "" then uiId = "*" end
    local list = EV.handlers[evName]
    if not list then return false end
    for i = #list, 1, -1 do
        if list[i].uiId == uiId and (fn == nil or list[i].fn == fn) then table.remove(list, i) end
    end
    return true
end

function NF.Reset()
    EV.handlers = {}
    EV.lastSig = {}
    EV.lastTick = nil
    return true
end

_G.NF = NF
if type(_G_) == "table" then _G_.NF = NF end
if type(_GScriptFenv_) == "table" then _GScriptFenv_.NF = NF end
if type(_UScriptFenv_) == "table" then _UScriptFenv_.NF = NF end
