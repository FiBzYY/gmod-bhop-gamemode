ENT.Type = "anim"
ENT.Base = "base_anim"

local SOLID_BBOX = SOLID_BBOX

if SERVER then
    AddCSLuaFile()

    function ENT:Initialize()
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_BBOX)
        self:SetNotSolid(true)
        self:SetCollisionBoundsWS(self.min, self.max)

        self:SetTrigger(true)
        self:DrawShadow(false)
        self:SetNoDraw(not self.polygon)

        self:SetNWString("zonetype", self.zonetype)
    end

    function ENT:StartTouch(client)
        if not IsValid(client) or not client:IsPlayer() or client:IsBot() or not client:Alive() then return end
        if not Zones:CanTouchPolygon(self, client) then return end
        if client.Spectating or client:Team() == TEAM_SPECTATOR then return end

        Command:Restart(client)
    end

    function ENT:Touch(client)
        if self.polygon then self:StartTouch(client) end
    end

    function ENT:EndTouch(client)
        if self.polygontouches then self.polygontouches[client] = nil end
    end
else
    function ENT:Initialize() end 
    function ENT:Draw()
        if not GetConVar("bhop_zones"):GetBool() then return end
        UTIL:DrawPolygonEntity(self, TIMER.ZoneColours.restart or color_white)
    end
end
