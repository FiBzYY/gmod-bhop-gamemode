--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa edited by fibzy

		file: ent/server.lua
		desc: main server timer updates
---------------------------------------------------------------------------]]

local TEAM_SPECTATOR, SOLID_BBOX, MOVETYPE_NOCLIP, gticks, gticksnoclip = TEAM_SPECTATOR, SOLID_BBOX, MOVETYPE_NOCLIP, 25, 50

-----------------------------
-- Initialize
-----------------------------
function ENT:Initialize()
	local box = (self.max - self.min) * 2
	self:SetSolid(SOLID_NONE)
    self:PhysicsInitBox(-box, box)
	self:SetCollisionBoundsWS(self.min, self.max)
	self:SetTrigger(true)
	self:DrawShadow(false)
	self:SetNotSolid(true)
	self:SetNoDraw(false)

	-- Disable collisions
	self._obj_physics = self:GetPhysicsObject()
	if (self._obj_physics) and self._obj_physics:IsValid() then 
		self._obj_physics:Sleep()
		self._obj_physics:EnableCollisions(false)
	end
end

-----------------------------
-- StartTouch
-----------------------------
function ENT:StartTouch(client)
    local zone = self.zonetype

    if not IsValid(client) or not client:IsPlayer() then return end 
    if not TIMER:ValidTimer(client, zone) then return end 

    local mode = client.mode
    local absMode = math.abs(mode)
    local isBonus = absMode >= 2
    local isSegmented = TIMER:IsSegmentedMode(client)

    -- Anticheat Zones --
    if zone == "anticheat" and client.mode == 1 then 
        TIMER:Disable(client)
        TIMER:Print(client, "Timer disabled for entering an anticheat zone.")
    elseif zone == "banticheat" and (isBonus or isSegmented) then
        TIMER:Disable(client)
        TIMER:Print(client, "Timer disabled for entering an anticheat zone.")
    elseif zone == "nanticheat" and (not isBonus or isSegmented) then
        TIMER:Disable(client)
        TIMER:Print(client, "Timer disabled for entering an anticheat zone.")
    elseif zone == "legitspeed" then
        client:SetLegitSpeed(self.speed)
    elseif zone == "tpzonestart" then 
	    local data = Zones.Teleports[self.TPID]
	    if not data or not data.endpos then return end
	    client:SetPos(data.endpos)
    end
end