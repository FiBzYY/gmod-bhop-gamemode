ENT.Type = "anim"
ENT.Base = "base_anim"

local SOLID_BBOX = SOLID_BBOX
local MOVETYPE_NONE = MOVETYPE_NONE
local SOLID_VPHYSICS = SOLID_VPHYSICS

if SERVER then
   AddCSLuaFile()
   function ENT:Initialize()
        self:SetModel("models/hunter/blocks/cube025x025x025.mdl")
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_VPHYSICS)

        if self.polygon then
            if not Zones:SetupPolygonPhysics(self, self.polygon, self.min[3], self.max[3]) then
                ErrorNoHalt("[Zones] Failed to create polygon blocker physics.\n")
                self:Remove()
            end
            return
        end

        local BBOX = (self.max - self.min) / 2
        local difference = self.max - self.min

        self:SetSolid(SOLID_BBOX)
        self:PhysicsInitBox(-BBOX, BBOX)
        self:SetCollisionBoundsWS(self.min, self.max)

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:EnableMotion(false)
        end
    end
    else
        function ENT:Initialize()
            local minBound, maxBound = self:GetCollisionBounds()
            self:SetRenderBounds(minBound, maxBound)
        end

        function ENT:Think()
            if self.polygonphysics or not self:GetNWBool("polygon", false) then return end
            local data = Zones.Shapes and Zones.Shapes[self:GetNWInt("zoneID", 0)]
            if not data then return end
            self.polygonphysics = true
            if not Zones:SetupPolygonPhysics(self, data.shape, data.bottom, data.top) then
                ErrorNoHalt("[Zones] Failed to create client polygon blocker physics.\n")
            end
        end

        function ENT:Draw()
            if not GetConVar("bhop_zones"):GetBool() then return end
            if not GetConVar("bhop_anticheats"):GetBool() then return end
            if UTIL:DrawPolygonEntity(self, TIMER.ZoneColours.anticheat or color_white, true) then return end

            local minBound, maxBound = self:GetCollisionBounds()
            local pos = self:GetPos()
            local min = pos + minBound
            local max = pos + maxBound

            local color = TIMER.ZoneColours and TIMER.ZoneColours["anticheat"] or Color(255, 255, 0)
            -- UTIL:DrawZone(min, max, color, false, {set1 = {Vector(min[1], min[2], min[3]), Vector(min[1], max[2], min[3]), Vector(max[1], max[2], min[3]), Vector(max[1], min[2], min[3])}, set2 = {Vector(min[1], min[2], max[3]), Vector(min[1], max[2], max[3]), Vector(max[1], max[2], max[3]), Vector(max[1], min[2], max[3])}, min = min, max = max, pos = pos})
        end
    end
