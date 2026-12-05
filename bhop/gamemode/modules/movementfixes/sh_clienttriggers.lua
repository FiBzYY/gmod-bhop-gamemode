--[[-----------------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: modules/movementfixes/sh_clienttriggers
        desc: Removes/replaces default hammer trigger functions with lag free ones

        DOTO: Recode this
-------------------------------------------------------------------------------------]]

------------------------------------------------------------
-- Client cache
------------------------------------------------------------
--[[JCS = JCS or {}
JCS.Boosters = JCS.Boosters or {}

local hook_Add = hook.Add
local bit_band = bit.band
local FL_ONGROUND = FL_ONGROUND
local FrameTime = FrameTime
local IsValid = IsValid

-- Player hull values
local HULL_MIN = { -16, -16, 0 }
local HULL_MAX = { 16, 16, 62 }

hook.Add("PlayerInitialSpawn", "TriggerFixSetup", function(ply)
    ply.TriggerFix = { Enabled = true }
end)

-----------------------------
-- Analyse boosters types and values for different 
-----------------------------
local function AnalyseBoosters(ent, k, v)
	if ent:GetClass() ~= "trigger_multiple" then return end
	if not (k == "OnStartTouch" or k == "OnEndTouch") then return end

	local prefix = "!activator,AddOutput,"
	if not string.StartWith(v, prefix) then return end

	local raw = string.sub(v, #prefix + 1)
	local split = string.Explode(",", raw)
	local args = string.Explode(" ", split[1] or "")
	local timer = tonumber(split[2]) or 0
	local b = { Output = k, Change = args[1], Value = args[3] and Vector(args[2], args[3], args[4]) or args[2], Timer = timer }

	if b.Change == "gravity" then
		local g = tonumber(b.Value)
		if not g or g >= 2 then return end
	elseif b.Change ~= "basevelocity" then
		return
	end

	ent.Booster = ent.Booster or {}
	table.insert(ent.Booster, b)
end
hook_Add("EntityKeyValue", "AnalyseBoosters", AnalyseBoosters)

-----------------------------
-- Disable trigger boosters fully
-----------------------------
local function DisableBoosters(ent, input, activator, caller)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    if not activator.TriggerFix or not activator.TriggerFix.Enabled then return end
    if not IsValid(caller) then return end
    if caller:GetClass() ~= "trigger_multiple" then return end

    if caller.Booster then
        for i = 1, #caller.Booster do
            local b = caller.Booster[i]

            if b.Change == "basevelocity" then return true end
        end
    end
end
hook_Add("AcceptInput", "TriggerFix_DisableBoosters", DisableBoosters)

-----------------------------
-- Replaces trigger_multiple
-----------------------------
if SERVER then
      hook_Add("InitPostEntity", "JCS_FindBoosterTriggers", function()

        JCS.Boosters = {}

        for _, ent in ipairs(ents.GetAll()) do
            local class = ent:GetClass()
            if ent.Booster then
                local mins, maxs = ent:GetCollisionBounds()
                local pos = ent:GetPos()
                local worldMin = pos + mins
                local worldMax = pos + maxs

                for i = 1, #ent.Booster do
                    local b = ent.Booster[i]
                    if b.Change == "basevelocity" and isvector(b.Value) then
                        JCS.Boosters[#JCS.Boosters + 1] = { min = worldMin, max = worldMax, boost = b.Value, type = 1 }
                    elseif b.Change == "gravity" then
                        local grav = tonumber(b.Value)

                        if grav then
                            JCS.Boosters[#JCS.Boosters + 1] = { min = worldMin, max = worldMax, gravity = grav, timer = b.Timer, type = 3 }
                        end
                    end
                end
            end
        end
    end)

    hook_Add("PlayerInitialSpawn", "JCS_SendBoosters", function(client)
        NETWORK:StartNetworkMessage(client, "JCS_Boosters", JCS.Boosters)
    end)
end

NETWORK:GetNetworkMessage("JCS_Boosters", function(_, args)
    JCS.Boosters = args[1]
end)

hook_Add("SetupMove", "JCS.BoostersCombined", function(client, data)
    if not client:Alive() then return end
    if not JCS.Boosters or #JCS.Boosters == 0 then return end

    client.JCSInside = client.JCSInside or {}

    local vel = data:GetVelocity()
    local onGround = bit_band(client:GetFlags(), FL_ONGROUND) ~= 0
    local jumppower = client:GetJumpPower()
    local isJumpingAuto = data:KeyDown(IN_JUMP)

    -- Position
    local pos = data:GetOrigin()
    local px, py, pz = pos:Unpack()

    -- Hull bounds
    local pminx = px + HULL_MIN[1]
    local pminy = py + HULL_MIN[2]
    local pminz = pz + HULL_MIN[3]

    local pmaxx = px + HULL_MAX[1]
    local pmaxy = py + HULL_MAX[2]
    local pmaxz = pz + HULL_MAX[3]

    for i = 1, #JCS.Boosters do 
        local b = JCS.Boosters[i]
        if b.type ~= 1 then continue end

        local wasInside = client.JCSInside[i] or false

        local inside = pmaxx >= b.min[1] and pminx <= b.max[1] and pmaxy >= b.min[2] and pminy <= b.max[2] and pmaxz >= b.min[3] and pminz <= b.max[3]

        -- StartTouch
        if inside and not wasInside then 
            client.JCSInside[i] = true
        -- EndTouch
        elseif not inside and wasInside then 
            client.JCSInside[i] = false
             local bx, by, bz = b.boost:Unpack()

            vel[1] = vel[1] + bx
            vel[2] = vel[2] + by
            vel[3] = vel[3] + bz
        end
    end

    mv:SetVelocity(vel)
end)--]]