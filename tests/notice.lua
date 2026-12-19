local init, tick
local function object(fields)
    fields.IsValid = function() return true end
    return fields
end
local state = object({ PlayerArray = {}, GetFullName = function() return '/Map_Lobby.Test' end })
function FText(s) return { value = s } end
package.loaded.UEHelpers = { GetKismetSystemLibrary = function()
    return { IsStandalone = function(_, mode) return mode.solo end }
end }
function RegisterInitGameStatePostHook(fn) init = fn end
function LoopInGameThreadWithDelay(ms, fn) assert(ms == 250 and not tick); tick = fn end
dofile('Mods/DumpsterRoomNotice/scripts/main.lua')
local function enter(solo)
    init({ get = function() return { GameState = state, solo = solo } end })
end
local function player(id, name)
    local inbox = {}
    local owner = object({
        IsA = function(_, class) return class == '/Script/Engine.PlayerController' end,
        OC_ExterminatorAlert = function(_, text) inbox[#inbox + 1] = text.value end
    })
    return object({ name = name, inbox = inbox, owner = owner,
        GetOwner = function(self) return self.owner end, GetAddress = function() return id end,
        GetPlayerName = function(self) return { ToString = function() return self.name end } end })
end
enter(true); assert(not tick)
enter(false); tick()
local host, a, b = player(1, '房主'), player(2, ''), player(3, '阿明')
state.PlayerArray = { host }; tick()
state.PlayerArray = { host, a }; tick(); assert(#host.inbox == 0)
a.name = '阿明'; tick(); tick()
assert(#host.inbox == 1 and host.inbox[1] == '阿明 加入了房间')
assert(#a.inbox == 1 and a.inbox[1] == host.inbox[1])
state.PlayerArray = { host, b }; tick()
assert(host.inbox[2] == '阿明 加入了房间\n阿明 退出了房间')
assert(b.inbox[1] == host.inbox[2] and #a.inbox == 1)
b.bIsInactive = true; tick()
assert(host.inbox[3] == '阿明 退出了房间' and #b.inbox == 1)
enter(false); tick(); assert(#host.inbox == 3)
local missing, broken = player(4, '甲'), player(5, '乙')
missing.owner = nil
broken.owner.OC_ExterminatorAlert = function() error('RPC unavailable') end
state.PlayerArray = { missing, broken, host, a }; tick()
assert(host.inbox[4] == '甲 加入了房间\n乙 加入了房间\n阿明 加入了房间')
assert(a.inbox[2] == host.inbox[4])
state.PlayerArray = { host, a }; tick()
assert(a.inbox[3] == '甲 退出了房间\n乙 退出了房间' or a.inbox[3] == '乙 退出了房间\n甲 退出了房间')
assert(host.inbox[5] == a.inbox[3])
state.TravelCommitted = true; state.PlayerArray = { host }; tick()
assert(#host.inbox == 5)
print('notice: OK')
