--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: strafe/cl_trainers.lua
        desc: per-player platform teleports and door boosters
---------------------------------------------------------------------------]]

if CLIENT then return end

local timer_Simple, IsValid, CurTime = timer.Simple, IsValid, CurTime
local map = game.GetMap()

-- Platform timing from rtldg and DaFox's mpbhops_but_working.
local teleportDelay, platformCooldown = 0.06, 1.10

local Boosters = { ["bhop_challenge2"] = 1, ["bhop_ytt_space"] = 1.1, ["bhop_dan"] = 1.5 }

function Core:MPHops(client, mv)
    if map == "bhop_badges" or client:IsBot() then return end
    if not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK then
        client.mpbhopblock, client.mpbhoptime = nil, nil
        return
    end

    local ent = client:GetGroundEntity()
    if not IsValid(ent) or not IsValid(ent.bhteleport) then return end

    local time = CurTime()
    local deadline = client.mpbhoptime

    if client.mpbhopblock ~= ent or not deadline or time - deadline > platformCooldown then
        client.mpbhopblock = ent
        client.mpbhoptime = time + teleportDelay
        return
    end

    -- Keep the SourcePawn timing: its deadline and comparison each add 0.06s.
    -- Airborne ticks leave this state intact so a second landing still counts.
    if time - deadline <= teleportDelay then return end

    return PLAYER:TeleportFromTrigger(client, ent.bhteleport, mv)
end

function Core:BoostPlatform(client)
    if map == "bhop_badges" or not IsValid(client) then return end

    local ent = client:GetGroundEntity()
    if not IsValid(ent) or IsValid(ent.bhteleport) then return end
    if ent:GetNWInt("Platform", 0) == 0 then return end
    if not ent.BHSp or ent.BHSp <= 100 then return end

    -- Preserve the existing booster impulse independently of platform teleports.
    local boost = ent.BHSp * (Boosters[map] or 1.3)
    LJStats:Invalidate(client, "booster")

    timer_Simple(0.02, function()
        if IsValid(client) and client:Alive() then
            LJStats:Invalidate(client, "booster")
            client:SetVelocity(Vector(0, 0, boost))
        end
    end)
end