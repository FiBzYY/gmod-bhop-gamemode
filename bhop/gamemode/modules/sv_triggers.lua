--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: sv_triggers.lua
		desc: load triggers and prepares for modifying.
---------------------------------------------------------------------------]]

local ents_FindByClass = ents.FindByClass
local IsValid, band = IsValid, bit.band

local function FindTeleportTarget(name, client)
    if not name or name == "" then return end
    if name == "!activator" or name == "!caller" then return client end

    return ents.FindByName(name)[1]
end

--------------------------------------------------
-- Platform Teleport
--------------------------------------------------
function PLAYER:TeleportFromTrigger(client, ent, mv)
    if not IsValid(ent) or band(ent:GetSolidFlags(), FSOLID_TRIGGER) == 0 then return end

    local flags = ent:GetSpawnFlags()
    if band(flags, 1 + 64) == 0 then return end -- Clients or everything.
    if band(flags, 32) ~= 0 and not client:InVehicle() then return end
    if band(flags, 512) ~= 0 and client:InVehicle() then return end

    local filter = ent:GetInternalVariable("m_hFilter")
    if IsValid(filter) and not filter:PassesFilter(ent, client) then return end

    local destination = FindTeleportTarget(ent:GetInternalVariable("m_target"), client)
    if not IsValid(destination) then return end

    local landmark = FindTeleportTarget(ent:GetInternalVariable("m_iLandmark"), client)
    local pos, angles = destination:GetPos()

    if IsValid(landmark) then
        pos = pos + mv:GetOrigin() - landmark:GetPos()
    else
        pos[3] = pos[3] - client:OBBMins()[3]
        if band(flags, 32) == 0 then angles = destination:GetAngles() end
    end

    -- trigger_teleport has no Teleport input. Apply its movement here and use
    -- the same timer/SSJ/TeleFix notification as ordinary map teleports.
    GAMEMODE:AcceptInput(client, "teleported", client, ent)

    client.PendingTeleDest = angles and destination or nil
    client:SetGroundEntity(NULL)
    client:RemoveFlags(FL_ONGROUND)

    mv:SetOrigin(pos)

    if angles then
        client:SetEyeAngles(angles)
        mv:SetMoveAngles(angles)
    end

    return angles, true
end

--------------------------------------------------
-- Push Trigger Fix
--------------------------------------------------
function PLAYER:FixPushTriggers()
    for _, ent in ipairs(ents_FindByClass("trigger_push")) do 
        ent:Fire("AddOutput", "OnStartTouch !activator:pushed:0:0:-1")
    end
end

--------------------------------------------------
-- Teleport RNG Fix (mei)
--------------------------------------------------
function PLAYER:FixTeleportEndTouch()
    for _, ent in ipairs(ents_FindByClass("trigger_teleport")) do 
        if not IsValid(ent) then continue end
        if not ent.Fire then continue end

        ent:Fire("AddOutput", "OnEndTouch !activator:Teleported")
    end
end

--------------------------------------------------
-- Teleport RNG Fix
--------------------------------------------------
function PLAYER:CreateTeleportTriggers()
    for _, ent in ipairs(ents_FindByClass("trigger_teleport")) do 
        local pos = ent:GetPos()
        local mins, maxs = ent:GetCollisionBounds()

        local trigger = ents.Create("ent_trigger")
        trigger:SetPos(pos)
        trigger:SetPositions(mins, maxs)
        trigger:Spawn()
    end
end

--------------------------------------------------
-- Stuck Teleport Fix
--------------------------------------------------
function PLAYER:FixTeleportStuck()
    for _, ent in ipairs(ents_FindByClass("info_teleport_destination")) do
        self:CheckAndFixTeleport(ent)
    end
end

--------------------------------------------------
-- Force Teleport Outputs
--------------------------------------------------
function PLAYER:ForceTeleportOutputs()
    for _, ent in ipairs(ents_FindByClass("trigger_teleport")) do 
        ent:Fire("AddOutput", "OnStartTouch !activator:teleported:0:0:-1")
        ent:Fire("AddOutput", "OnEndTouch !activator:teleported:0:0:-1")
    end
end