ENT.Type = "anim"
ENT.Base = "base_anim"

local SOLID_BBOX = SOLID_BBOX

if SERVER then
    AddCSLuaFile()

    function ENT:Initialize()
        self:SetSolid(SOLID_BBOX)

        local BBOX = (self.max - self.min) / 2

        self:PhysicsInitBox(-BBOX, BBOX)
        self:SetCollisionBoundsWS(self.min, self.max)

        self:SetTrigger(true)
        self:DrawShadow(false)
        self:SetNotSolid(true)
        self:SetNoDraw(true)

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then 
            phys:EnableMotion(false)
        end

        self:SetNWInt("zonetype", self.zonetype)
    end

    function ENT:StartTouch(ent)
        if IsValid(ent) and ent:IsPlayer() then 
            TIMER:Reset(ent)
            ent:Spawn()
        end
    end
else
    function ENT:Initialize() end 
    function ENT:Draw() end 
end