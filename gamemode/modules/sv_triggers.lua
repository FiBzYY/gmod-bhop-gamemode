--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: sv_triggers.lua
		desc: Load triggers and prepares for modifying.
---------------------------------------------------------------------------]]

local ents_FindByClass = ents.FindByClass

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
