--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: ent/server.lua
		desc: main server timer updates. new timer moves off ENTs

		DOTO: Move StartTouch stuff into the new timer.
---------------------------------------------------------------------------]]

local TEAM_SPECTATOR, SOLID_BBOX, MOVETYPE_NOCLIP, gticks, gticksnoclip = TEAM_SPECTATOR, SOLID_BBOX, MOVETYPE_NOCLIP, 25, 50

-----------------------------
-- Initialize
-----------------------------
function ENT:Initialize()
	-- Static trigger bounds do not need a VPhysics body.
	self:SetMoveType(MOVETYPE_NONE)
	self:SetSolid(SOLID_BBOX)
	self:SetNotSolid(true)
	self:SetCollisionBoundsWS(self.min, self.max)
	self:SetTrigger(self.zonetype ~= "helper")
	self:DrawShadow(false)
	self:SetNoDraw(false)
end

-----------------------------
-- StartTouch
-----------------------------
function ENT:StartTouch(client)
    local zone = self.zonetype

    if not IsValid(client) or not client:IsPlayer() then return end 
    if not Zones:CanTouchPolygon(self, client) then return end
    if not TIMER:ValidTimer(client, zone) then return end 

    local mode = client.mode
    local absMode = math.abs(mode)
    local isBonus = absMode >= 2
    local isSegmented = TIMER:IsSegmentedMode(client)

    -- Anticheat Zones --
    if (zone == "anticheat" and client.mode == 1)
        or (zone == "banticheat" and (isBonus or isSegmented))
        or (zone == "nanticheat" and (not isBonus or isSegmented)) then
        if not client.startTick or client.finished then return end

        TIMER:Disable(client)
        TIMER:Print(client, "Timer disabled for entering an anticheat zone.")
    elseif zone == "legitspeed" then
        client:SetLegitSpeed(self.speed)
    elseif zone == "tpzonestart" then 
	    local data = Zones.Teleports[self.TPID]
	    if not data or not data.endpos then return end
	    client.prevPos = nil
	    client:SetPos(data.endpos)
    end
end

function ENT:Touch(client)
    if self.polygon then self:StartTouch(client) end
end

function ENT:EndTouch(client)
    if self.polygontouches then self.polygontouches[client] = nil end
end
