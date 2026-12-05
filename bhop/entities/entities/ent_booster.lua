ENT.Type = "anim"
ENT.Base = "base_anim"

local Iv = IsValid
if SERVER then
	AddCSLuaFile()
	
	function ENT:Initialize()  
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_BBOX)
		self:SetNotSolid(true)
		self:SetCollisionBoundsWS(self.min, self.max)
	
		self:SetTrigger(true)
		self:DrawShadow(false)
		self:SetNoDraw(false)
	end

	function ENT:StartTouch(ent)
		if IsValid(ent) and ent:IsPlayer() then 
			if not Zones:CanTouchPolygon(self, ent) then return end
			local vel = ent:GetVelocity()
			if vel.z > 0 then 
				if ent.BoosterZone and CurTime() - ent.BoosterZone < 20 then return end 
				ent:SetLocalVelocity(vel + self.speed)
				ent.BoosterZone = CurTime()
			end
		end
	end

    function ENT:Touch(client)
        if self.polygon then self:StartTouch(client) end
    end

    function ENT:EndTouch(client)
        if self.polygontouches then self.polygontouches[client] = nil end
    end
else
    function ENT:Initialize()
        local minBound, maxBound = self:GetCollisionBounds()
        self:SetRenderBounds(minBound, maxBound)
    end

    function ENT:Draw()
        if not GetConVar("bhop_zones"):GetBool() then return end
        if UTIL:DrawPolygonEntity(self, TIMER.ZoneColours.booster or color_white) then return end

		local zoneType = self:GetNWString("zonetype", "start")

		local min, max = self:GetCollisionBounds()
		self:SetRenderBounds(min, max)

		-- Pos
		local pos = self:GetPos()

		min = pos + min
		max = pos + max

		local t = theme.getTheme(THEME_ZONES)
		local mat = t.settings.material or DEFAULT_ZONE_MAT

		if mat ~= "zone/default" then 
			min[3] = min[3] + 1
		end

		local pos = self:GetPos()

		local mins = select(1, self:GetCollisionBounds())
		local maxs = select(2, self:GetCollisionBounds())

		UTIL:DrawZone(mins, maxs, color, solid, pos)
    end
end
