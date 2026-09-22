ENT.Type = "anim"
ENT.Base = "base_anim"

local Iv = IsValid
if SERVER then
	AddCSLuaFile()
	
	function ENT:Initialize()  
		self:SetSolid(SOLID_BBOX)
		
		local bbox = (self.max - self.min) / 2
		self:PhysicsInitBox(-bbox, bbox)
		self:SetCollisionBoundsWS(self.min, self.max)
	
		self:SetTrigger(true)
		self:DrawShadow(false)
		self:SetNotSolid(true)
		self:SetNoDraw(false)
	
		self.Phys = self:GetPhysicsObject()
		if IsValid(self.Phys) then 
			self.Phys:Sleep()
			self.Phys:EnableCollisions(false)
		end
	end

	function ENT:StartTouch(ent)
		if IsValid(ent) and ent:IsPlayer() then 
			local vel = ent:GetVelocity()
			if vel.z > 0 then 
				if ent.BoosterZone and CurTime() - ent.BoosterZone < 20 then return end 
				ent:SetLocalVelocity(vel + self.speed)
				ent.BoosterZone = CurTime()
			end
		end
	end
else
    function ENT:Initialize()
        local minBound, maxBound = self:GetCollisionBounds()
        self:SetRenderBounds(minBound, maxBound)
    end

    function ENT:Draw()
        if not GetConVar("bhop_zones"):GetBool() then return end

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