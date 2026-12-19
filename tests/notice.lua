local tick, state
local shown = {}
local function object(fields)
    fields.IsValid = function() return true end
    return fields
end
local system = {
    IsStandalone = function(_, s) return s.solo end,
    IsServer = function(_, s) return not s.client end,
}
local localController = object({ GetAddress = function() return 1 end })
package.loaded.UEHelpers = {
    GetGameStateBase = function() return state end,
    GetKismetSystemLibrary = function() return system end,
    GetGameplayStatics = function() return { GetPlayerController = function() return localController end } end,
}
function FText(s) return { value = s } end
function StaticFindObject(path)
    if path ~= '/Script/UMG.Default__WidgetBlueprintLibrary' then return nil end
    return object({ Create = function(_, context, class, owner)
        assert(context == state and class.alert and owner == localController)
        return object({ AddToViewport = function(self)
            shown[#shown + 1] = self.AlertTextText.value
        end })
    end })
end
function LoadAsset(path) return object({ alert = path:find('UI_ExterminatorEnterWarning_C', 1, true) }) end
function LoopInGameThreadWithDelay(ms, fn) assert(ms == 250 and not tick); tick = fn end
dofile('Mods/DumpsterRoomNotice/scripts/main.lua')
local generation = 0
local function enter(map, roster, client, solo)
    generation = generation + 1
    state = object({ PlayerArray = roster, client = client, solo = solo, id = generation,
        GetAddress = function(self) return self.id end,
        GetFullName = function() return '/Game/Maps/' .. map .. '.Test' end })
    tick()
end
local function player(id, name)
    local inbox = {}
    local owner = object({
        IsA = function(_, class) return class == '/Script/Engine.PlayerController' end,
        GetAddress = function() return id end,
        ExterminatorAlert_Int = function(_, text) inbox[#inbox + 1] = text.value end,
    })
    return object({ name = name, inbox = inbox, owner = owner, PlayerId = id,
        GetOwner = function(self) return self.owner end,
        GetPlayerName = function(self) return { ToString = function() return self.name end } end })
end
local host, a, b = player(1, '房主'), player(2, ''), player(3, '阿明')
enter('Map_Lobby', {host}, false, true)
state.PlayerArray = {host, b}; tick(); assert(#shown == 0)
enter('Map_Lobby', {host})
state.PlayerArray = {host, a}; tick(); assert(#shown == 0)
a.name = '阿明'; tick(); tick(); assert(#shown == 1 and shown[1] == '阿明 加入了房间')
state.PlayerArray = {host}; tick(); assert(shown[2] == '阿明 退出了房间')
enter('Map_Lobby', {host, a}, true)
state.PlayerArray = {host, a, b}; tick(); assert(shown[3] == '阿明 加入了房间')
assert(#host.inbox == 0 and #a.inbox == 0)
enter('Map_House_01', {host}, false, true)
state.solo = false; tick()
state.PlayerArray = {host, a}; tick()
assert(shown[4] == '阿明 加入了房间' and a.inbox[1] == shown[4])
state.PlayerArray = {host, player(2, '阿明')}; tick()
state.PlayerArray = {host, b}; tick()
assert(#shown == 4 and #b.inbox == 0)
state.PlayerArray = {host, b, a}; tick()
assert(shown[5] == '阿明 加入了房间' and b.inbox[1] == shown[5] and a.inbox[2] == shown[5])
state.PlayerArray = {host, b}; tick()
assert(shown[6] == '阿明 退出了房间' and b.inbox[2] == shown[6])
state['LevelHasStarted?'] = true
state.PlayerArray = {host, b, a}; tick()
assert(shown[7] == '阿明 加入了房间' and b.inbox[3] == shown[7])
a.bIsInactive = true; tick()
assert(shown[8] == '阿明 退出了房间' and b.inbox[4] == shown[8] and #a.inbox == 3)
local missing, broken = player(4, '甲'), player(5, '乙')
missing.owner = nil
broken.owner.ExterminatorAlert_Int = function() error('RPC unavailable') end
state.PlayerArray = {missing, broken, host, b}; tick()
assert(shown[9] == '甲 加入了房间\n乙 加入了房间' or shown[9] == '乙 加入了房间\n甲 加入了房间')
assert(b.inbox[5] == shown[9] and #host.inbox == 0)
state.TravelCommitted = true; state.PlayerArray = {host}; tick()
enter('Map_House_01', {host, b}, true)
state['LevelHasStarted?'] = true; state.PlayerArray = {host}; tick()
assert(#host.inbox == 0 and #shown == 9)
print('notice: OK')
