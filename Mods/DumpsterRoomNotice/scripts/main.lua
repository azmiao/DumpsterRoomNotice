local UEHelpers = require("UEHelpers")
local ALERT = "/Game/UI/_MAIN/UI_ExterminatorEnterWarning.UI_ExterminatorEnterWarning_C"
local room

local function valid(object)
    return object and object:IsValid()
end

local function showLocalAlert(state, controller, text)
    if not valid(controller) then return false end
    local class = StaticFindObject(ALERT)
    if not valid(class) then class = LoadAsset(ALERT) end
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    if not valid(class) or not valid(library) then return false end
    local widget = library:Create(state, class, controller)
    if not valid(widget) then return false end
    widget.AlertTextText = text
    widget:AddToViewport(100)
    return true
end

local function sendAlert(controller, text)
    -- Let the controller Blueprint dispatch its owning-client RPC.
    controller:ExterminatorAlert_Int(text)
end

local function broadcast(current, roster, messages)
    local text = FText(table.concat(messages, "\n"))
    local summary = table.concat(messages, " / ")
    local host = UEHelpers.GetGameplayStatics():GetPlayerController(current.state, 0)
    local ok, shown = pcall(showLocalAlert, current.state, host, text)
    if not ok then print("[DumpsterRoomNotice] " .. tostring(shown) .. "\n") end
    -- The original receiving Blueprint skips Map_Lobby on unmodified clients.
    if current.lobby then
        print(string.format("[DumpsterRoomNotice] lobby local=%s %s\n", tostring(ok and shown), summary))
        return
    end
    local remoteCalls, active = 0, 0
    for i = 1, #roster do
        local player = roster[i]
        if valid(player) and not player.bIsInactive then
            active = active + 1
            local controller = player:GetOwner()
            if valid(controller) and controller:IsA("/Script/Engine.PlayerController")
                and (not valid(host) or controller:GetAddress() ~= host:GetAddress()) then
                local ok, err = pcall(sendAlert, controller, text)
                if not ok then
                    print("[DumpsterRoomNotice] ExterminatorAlert_Int failed: " .. tostring(err) .. "\n")
                else
                    remoteCalls = remoteCalls + 1
                end
            end
        end
    end
    print(string.format("[DumpsterRoomNotice] mission local=%s remote_calls=%d active=%d %s\n",
        tostring(ok and shown), remoteCalls, active, summary))
end

local function update()
    local state = UEHelpers.GetGameStateBase()
    if not valid(state) then room = nil; return end
    if not room or not valid(room.state) or room.state:GetAddress() ~= state:GetAddress() then
        local path = state:GetFullName()
        local lobby = path:find("/Map_Lobby.", 1, true) ~= nil
        room = { state = state, lobby = lobby, players = {}, changes = {}, menu = path:find("/MainMenu.", 1, true) }
    end
    if room.menu or state.TravelCommitted then return end
    if not room.enabled then
        -- The listen server can still be standalone on the first tick after travel.
        local system = UEHelpers.GetKismetSystemLibrary()
        if system:IsStandalone(state) or (not room.lobby and not system:IsServer(state)) then return end
        room.enabled = true
        print("[DumpsterRoomNotice] watching " .. state:GetFullName() .. "\n")
    end
    local roster = state.PlayerArray
    local players, changes = room.players, room.changes
    room.tick = (room.tick or 0) + 1
    -- Seamless travel replaces PlayerState objects, sometimes even their IDs.
    -- Only the first roster is a baseline: players can join before the mission starts.
    local notify = room.ready
    for i = 1, #roster do
        local player = roster[i]
        if valid(player) and not player.bIsInactive then
            local id = player.PlayerId
            local entry = players[id]
            if not entry then
                entry = { initial = not notify }
                players[id] = entry
            end
            entry.seen = room.tick
            if not entry.name then
                local name = player:GetPlayerName():ToString():gsub("%c", " ")
                if name:find("%S") then
                    entry.name = name
                    if not entry.initial and notify then changes[name] = (changes[name] or 0) + 1 end
                end
            end
        end
    end
    for id, entry in pairs(players) do
        if entry.seen ~= room.tick then
            local name = entry.name
            if notify and name then changes[name] = (changes[name] or 0) - 1 end
            players[id] = nil
        end
    end
    if next(players) then room.ready = true end
    local messages
    for name, delta in pairs(changes) do
        if delta ~= 0 then
            messages = messages or {}
            local line = name .. (delta > 0 and " 加入了房间" or " 退出了房间")
            for _ = 1, math.abs(delta) do messages[#messages + 1] = line end
        end
        changes[name] = nil
    end
    if messages then broadcast(room, roster, messages) end
end

LoopInGameThreadWithDelay(250, update)
