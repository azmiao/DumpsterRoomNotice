local UEHelpers = require("UEHelpers")
local room, started

local function valid(object)
    return object and object:IsValid()
end

local function announce(current, name, suffix)
    local messages = current.messages
    messages[#messages + 1] = name .. suffix
end

local function sendAlert(controller, text)
    controller:OC_ExterminatorAlert(text)
end

local function broadcast(current, roster)
    local messages = current.messages
    if not messages[1] then return end
    -- One native alert per update so simultaneous changes don't overlap.
    local text = FText(table.concat(messages, "\n"))
    local sent, active = 0, 0
    for i = 1, #roster do
        local player = roster[i]
        if valid(player) and not player.bIsInactive then
            active = active + 1
            local controller = player:GetOwner()
            if valid(controller) and controller:IsA("/Script/Engine.PlayerController") then
                local ok, err = pcall(sendAlert, controller, text)
                if ok then
                    sent = sent + 1
                else
                    print("[DumpsterRoomNotice] OC_ExterminatorAlert failed: " .. tostring(err) .. "\n")
                end
            end
        end
    end
    print(string.format("[DumpsterRoomNotice] RPC calls=%d active=%d %s\n",
        sent, active, table.concat(messages, " / ")))
    for i = 1, #messages do messages[i] = nil end
end

local function update()
    local current = room
    if not current then return end
    local state = current.state
    if not valid(state) or state.TravelCommitted then
        room = nil
        return
    end
    current.tick = current.tick + 1
    local roster = state.PlayerArray
    for i = 1, #roster do
        local player = roster[i]
        if valid(player) and not player.bIsInactive then
            local id = player:GetAddress()
            local entry = current.players[id]
            if not entry then
                entry = { initial = not current.ready }
                current.players[id] = entry
            end
            entry.seen = current.tick
            if not entry.name then
                local name = player:GetPlayerName():ToString():gsub("%c", " ")
                if name:find("%S") then
                    entry.name = name
                    if not entry.initial then announce(current, name, " 加入了房间") end
                end
            end
        end
    end
    if next(current.players) then current.ready = true end
    for id, entry in pairs(current.players) do
        if entry.seen ~= current.tick then
            if entry.name then announce(current, entry.name, " 退出了房间") end
            current.players[id] = nil
        end
    end
    broadcast(current, roster)
end

RegisterInitGameStatePostHook(function(context)
    room = nil
    local mode = context:get()
    local state = mode.GameState
    if not valid(state) or state:GetFullName():find("/MainMenu.", 1, true)
        or UEHelpers.GetKismetSystemLibrary():IsStandalone(mode) then return end
    room = { state = state, tick = 0, players = {}, messages = {} }
    if not started then
        LoopInGameThreadWithDelay(250, update)
        started = true
    end
end)
