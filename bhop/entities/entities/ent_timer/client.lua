--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: ent/timer/client.lua
		desc: client display for drawing zones
---------------------------------------------------------------------------]]

-- Cache
local Vector = Vector

-----------------------------
-- ENT:Initialize
-----------------------------
function ENT:Initialize()
    local min, max = self:GetCollisionBounds()
    self:SetRenderBounds(min, max)

    self.initialized = true
end

-----------------------------
-- ENT:Draw
-----------------------------
function ENT:Draw()
    -- Bounds
    local min, max = self:GetCollisionBounds()
    self:SetRenderBounds(min, max)

    -- Zone Type
    local zoneType = self:GetNWString("zonetype", "start")
    if not GetConVar("bhop_zones"):GetBool() then return end

    if zoneType:find("anticheat") and not GetConVar("bhop_anticheats"):GetBool() then return end
    if zoneType == "stage" then
        if not GetConVar("bhop_stages"):GetBool() then return end

        if not (ZEdit and ZEdit.state) then
            local client = LocalPlayer()
            if not IsValid(client) or not client.time or client.finished or client:GetNWBool("inPractice", false) then return end

            local stageID = client.stageID or 0
            if stageID < 1 or self:GetNWInt("stageID", 0) ~= stageID then return end
        end
    end

    -- Colour
    local activeTheme = theme.getTheme(THEME_ZONES)
    local color

    if activeTheme and activeTheme.settings and activeTheme.settings.scheme then 
        if zoneType:find("start") and not zoneType:find("bonus") then 
            color = activeTheme.settings.scheme["Start Zone"]
        elseif zoneType:find("end") and not zoneType:find("bonus") then 
            color = activeTheme.settings.scheme["End Zone"]
        elseif zoneType:find("bonus") and zoneType:find("start") then 
            color = activeTheme.settings.scheme["Bonus Start"]
        elseif zoneType:find("bonus") and zoneType:find("end") then 
            color = activeTheme.settings.scheme["Bonus End"]
        end
    end

    if not color then 
        color = TIMER.ZoneColours and TIMER.ZoneColours[zoneType] or color_white 
    end

    if UTIL:DrawPolygonEntity(self, color, zoneType:find("anticheat") ~= nil) then return end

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

    local solid = zoneType:find("anticheat") ~= nil

    UTIL:DrawZone(mins, maxs, color, solid, pos)
end
