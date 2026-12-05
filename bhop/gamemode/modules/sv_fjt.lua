--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: modules/sv_fjt.lua
        desc: first jump tick
---------------------------------------------------------------------------]]

FJT = FJT or {}

-----------------------------
-- First Jump Tick
-----------------------------
local jumpedInZone = {}
local col = UTIL.Colour["SSJ"]
local tickcount = engine.TickCount
local round = math.Round

-----------------------------
-- Get Tick
-----------------------------
function FJT:GetTick(client)
    if not client.startTick then 
        return 0
    end

    local tick = round(tickcount() - client.startTick)

    -- Only negatives for chat print
    if jumpedInZone[client] then 
        return -tick
    end

    return tick
end

-----------------------------
-- Print
-----------------------------
function FJT:PrintJumpTick(client)
    local tick = self:GetTick(client)

    -- Only print negatives
    if tick >= 0 then 
        return
    end

    NETWORK:StartNetworkMessage(client, "FJT", tostring(tick))

    if SETTING:Get(client, "ssj_enabled") and SETTING:Get(client, "ssj_chat") and SETTING:Get(client, "ssj_firstjump") then
        UTIL:Print(client, "SSJ", "FJT: ", col, tostring(tick))
    end
end

-----------------------------
-- Jump
-----------------------------
function FJT:OnPlayerJump(client)
    if not client.startTick then 
        return 0
    end

    if client.inStartZone then 
        jumpedInZone[client] = true
        client.fjt = round(tickcount() - client.startTick)
        return
    end

    if client.running and Core.PlayerJumps[client] == 1 then 
        client.fjt = round(tickcount() - client.startTick)
        NETWORK:StartNetworkMessage(client, "FJT", tostring(client.fjt))
    end
end

-----------------------------
-- Left Zone
-----------------------------
function FJT:LeftZone(client)
    if not client.fjtArmed then return end
    client.fjtArmed = false

    self:PrintJumpTick(client)
end