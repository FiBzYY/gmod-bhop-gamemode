--[[------------------------------------------------------------
   Bunny Hop
        file by: fibzy

		file: sv_zones.lua
		desc: Handles zones setup and cache for Bunny Hop.
---------------------------------------------------------------]]

Zones = Zones or {}

-----------------------------
-- Zone Types
-----------------------------
Zones.Types = {"start", "end", "bStart", "bEnd", "anticheat", "freestyle", "banticheat", "nanticheat", "tpzonestart", "tpzoneend", "restart", "booster", "gravity", "stepsize", "fullbright", "legitspeed", "helper", "stage"}

-- Setup cache
Zones.Runtime = Zones.Runtime or {}
Zones.Cache = Zones.Cache or {}
Zones.Pending = Zones.Pending or {}
Zones.DatabaseIDs = Zones.DatabaseIDs or {}
Zones.NextID = Zones.NextID or 0
Zones.Loaded = Zones.Loaded or Zones.Ready or false
Zones.Entities = Zones.Entities or {}
Zones.Editor = Zones.Editor or {}
Zones.Teleports = Zones.Teleports or {}

for id in pairs(Zones.Cache) do
    if id > 0 then Zones.DatabaseIDs[id] = id end
end

-- Cache locaks
local Vector, Iv, ipairs, RENDERMODE_TRANSALPHA = Vector, IsValid, ipairs, RENDERMODE_TRANSALPHA
local table_sort, table_insert = table.sort, table.insert
local mm, mx = math.min, math.max

-----------------------------
-- Spawn Points
-----------------------------
Zones.Spawns = Zones.Spawns or {}

-----------------------------
-- Custom Zones
-----------------------------
Zones.TypeHandlers = {
    ["restart"] = function(self, zone) return self:CreateGenericZoneEnt("ent_restart", zone) end,
    ["booster"] = function(self, zone) return self:CreateGenericZoneEnt("ent_booster", zone) end,
    ["anticheat"] = function(self, zone) return self:CreateGenericZoneEnt("ent_solid", zone) end
}

-----------------------------
-- Setup Zones
-----------------------------
function Zones:Setup()
    self.Entities = {}
    self.Spawns = {}
    self.Teleports = {}

    -- Build a sortable list
    local zoneList = {}
    for id, zone in pairs(self.Cache) do
        zone.ID = id
        table_insert(zoneList, zone)
    end

    -- Sort stage zones numerically by StageID leave others unchanged
    table_sort(zoneList, function(a, b)
        if a.Type == "stage" and b.Type == "stage" then 
            return (a.StageID or 0) < (b.StageID or 0)
        end
        return false
    end)

    for _, zone in ipairs(zoneList) do 
        local zoneType = string.lower(zone.Type or "")
        local handler = self.TypeHandlers[zoneType]
        local ent
        if handler then ent = handler(self, zone) else ent = self:CreateZoneEnt(zone) end

        if Iv(ent) then
            self:RegisterZone(zone, ent)
            self:SpawnPointsSetup(zone, ent)
        end
    end

    self:BuildRuntime()

    NETWORK:StartNetworkMessage(nil, "zones.avaliable", TIMER.modes)
    self:SendZoneCache()
end

-----------------------------
-- Build Runtime
-----------------------------
function Zones:BuildRuntime()
    local runtime = self.Runtime
    local previousStages = self:GetMaxStages()

    runtime.start = nil
    runtime["end"] = nil

    runtime.bStart = {}
    runtime.bEnd = {}
    runtime.stages = {}
    runtime.maxStage = 0

    for _, zone in pairs(self.Cache) do 
        local p1, p2 = zone.P1, zone.P2
        local data = { min = Vector(mm(p1[1], p2[1]), mm(p1[2], p2[2]), mm(p1[3], p2[3])), max = Vector(mx(p1[1], p2[1]), mx(p1[2], p2[2]), mx(p1[3], p2[3])) }
        data.polygon = zone.Polygon
        local zoneType = zone.Type

        if zoneType == "start" then 
            runtime.start = data
        elseif zoneType == "end" then 
            runtime["end"] = data
        elseif zoneType == "bStart" then 
            runtime.bStart[zone.BonusID or 1] = data
        elseif zoneType == "bEnd" then 
            runtime.bEnd[zone.BonusID or 1] = data
        elseif zoneType == "stage" then
            local stageID = tonumber(zone.StageID) or 1

            data.stageID = stageID
            runtime.stages[stageID] = data
            runtime.maxStage = mx(runtime.maxStage, stageID)
        end
    end

    for stageID = 1, runtime.maxStage do
        if not runtime.stages[stageID] then
            UTIL:Notify(Color(255, 0, 0), "Zones", "Missing Stage " .. stageID .. " runtime zone.")
        end
    end

    -- Zone edits must refresh the count for players and their spectators.
    local maxStages = self:GetMaxStages()
    if self.Ready and maxStages ~= previousStages then
        for _, client in ipairs(player.GetAll()) do
            if not client.loadpending then
                NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "maxStages", maxStages)
            end
        end
    end
end

function Zones:CreateZoneEnt(zone)
    return self:CreateGenericZoneEnt("ent_timer", zone)
end

-----------------------------
--  Zone Cache
-----------------------------
function Zones:SendZoneCache(client)
	local list = {}

	for id, zone in pairs(self.Cache) do 
        local p1, p2 = zone.P1, zone.P2
		if zone.Type == "stage" then 
			list[id] = {p1, p2, zone.Type, zone.StageID or 1}
		elseif zone.Type == "tpzonestart" or zone.Type == "tpzoneend" then 
			list[id] = {p1, p2, zone.Type, zone.TPID or 1}
		else
			list[id] = {p1, p2, zone.Type, zone.BonusID or 1}
		end
	end

	NETWORK:StartNetworkMessage(client, "admin.retrievezones", list)

    -- Send corners in bounded packets; a map's outlines need not fit one net message.
    for id, zone in pairs(self.Cache) do
        if zone.Points then
            for first = 1, #zone.Points, 128 do
                local points = {}
                local last = math.min(first + 127, #zone.Points)
                for i = first, last do points[#points + 1] = zone.Points[i] end
                NETWORK:StartNetworkMessage(client, "zones.polygon", id, points, zone.P1[3], zone.P2[3], first == 1, last == #zone.Points)
            end
        end
    end
end

-----------------------------
-- Zone Entity Creator
-----------------------------
function Zones:CreateGenericZoneEnt(entType, zone)
    local ent = ents.Create(entType)
    if not Iv(ent) then return nil end

    local p1, p2 = zone.P1, zone.P2
    local midpoint = (p1 + p2) / 2
    ent:SetPos(midpoint)

    local min = Vector(p1[1], p1[2], p1[3])
    local max = Vector(p2[1], p2[2], p2[3])

    min[3] = min[3]
    max[3] = max[3]

    ent.min = min
    ent.max = max
    ent.polygon = zone.Polygon
    ent:SetNWInt("zoneID", zone.ID or 0)
    ent:SetNWBool("polygon", zone.Polygon ~= nil)

    ent.zonetype = zone.Type
    ent.TPID = zone.TPID or 1

    -- Stage Zone Type
    if zone.Type == "stage" then 
        ent.StageID = zone.StageID or nil
        ent:SetNWInt("stageID", tonumber(zone.StageID) or 1)
    end

    -- Teleport zones
    if zone.Type == "tpzonestart" then 
	    Zones.Teleports[zone.TPID] = Zones.Teleports[zone.TPID] or {}
	    Zones.Teleports[zone.TPID].start = ent
    end

    if zone.Type == "tpzoneend" then 
	    Zones.Teleports[zone.TPID] = Zones.Teleports[zone.TPID] or {}
	    local destination = (zone.P1 + zone.P2) / 2
        if zone.Polygon then
            destination[1], destination[2] = zone.Polygon.center[1], zone.Polygon.center[2]
        end
        Zones.Teleports[zone.TPID].endpos = destination
    end

    if ent.SetNWString then 
        ent:SetNWString("zonetype", zone.Type)
    end

    ent:Spawn()
    return Iv(ent) and ent or nil
end

-----------------------------
-- Get Max Stage Zones
-----------------------------
function Zones:GetMaxStages()
    local maxStage = self.Runtime and self.Runtime.maxStage or 0
    return maxStage > 0 and (maxStage + 1) or 0
end

-----------------------------
-- Spawn Points Setup
-----------------------------
function Zones:SpawnPointsSetup(zone, ent)
    local point1, point2 = zone.P1, zone.P2
    local midpoint = (point1 + point2) / 2
    if zone.Polygon then midpoint[1], midpoint[2] = zone.Polygon.center[1], zone.Polygon.center[2] end

    if zone.Type == "start" then 
        self.Spawns["start"] = { p1 = point1, p2 = point2, mid = midpoint }
    elseif zone.Type == "bStart" then 
        local bonusid = zone.BonusID or 1
        self.Spawns["bStart"] = self.Spawns["bStart"] or {}
        self.Spawns["bStart"][bonusid] = { p1 = point1, p2 = point2, mid = midpoint }
    elseif zone.Type == "end" then 
        self.Spawns["end"] = { p1 = point1, p2 = point2, mid = midpoint }
    elseif zone.Type == "bEnd" then 
        local bonusid = zone.BonusID or 1
        self.Spawns["bEnd"] = self.Spawns["bEnd"] or {}
        self.Spawns["bEnd"][bonusid] = { p1 = point1, p2 = point2, mid = midpoint }
    elseif zone.Type == "tpzonestart" then 
        self.Spawns["tpzonestart"] = self.Spawns["tpzonestart"] or {}
        table.insert(self.Spawns["tpzonestart"], { p1 = point1, p2 = point2, mid = midpoint })
    elseif zone.Type == "stage" then 
        local stageid = zone.StageID or 1
        self.Spawns["stage"] = self.Spawns["stage"] or {}
        self.Spawns["stage"][stageid] = { p1 = point1, p2 = point2, mid = midpoint }
    end
end

-----------------------------
--  Register the zone entity
-----------------------------
function Zones:RegisterZone(zone, ent)
    table_insert(self.Entities, ent)
end

-----------------------------
--  Get the zone spawn vector
-----------------------------
function Zones:GetSpawnPoint(data)
    if not data or not data.mid then 
        return Vector(0, 0, 0)
    end
    return Vector(data.mid[1], data.mid[2], data.p1[3] + 5)
end

-----------------------------
--  Get spawn point
-----------------------------
function Zones:GetZoneSpawn(type)
    return self.Spawns[type] and self.Spawns[type].mid or Vector(0, 0, 0)
end

-----------------------------
--  Is player inside a Zone 
-----------------------------
function Zones:IsInside(client, type)
    local pos = client:GetPos()
    for _, zone in ipairs(self.Entities) do 
        if IsValid(zone) and zone.zonetype == type then 
            if pos:WithinAABox(zone.min, zone.max)
                and (not zone.polygon or self:PolygonContains(zone.polygon, zone.min[3], zone.max[3], pos, vector_origin, vector_origin)) then
                return true
            end
        end
    end
    return false
end

-----------------------------
--  Reload Zones
-----------------------------
function Zones:Reload(client)
    if not self.Loaded then return false end
    self:ClearEntities()
    self:Setup()

    -- Setup publishes both box metadata and polygon outlines to all clients.
    return true
end

-- Entity triggers use their box as a broad phase, then the actual polygon.
-- Touch checks allow entry through a diagonal while already inside that box.
function Zones:CanTouchPolygon(ent, client)
    if not ent.polygon then return true end
    if not IsValid(client) or not client:IsPlayer() then return false end

    ent.polygontouches = ent.polygontouches or setmetatable({}, {__mode = "k"})
    local mins, maxs = client:GetCollisionBounds()
    local inside = self:PolygonContains(ent.polygon, ent.min[3], ent.max[3], client:GetPos(), mins, maxs)
    local previous = ent.polygontouches[client]

    ent.polygontouches[client] = inside or nil
    return inside and not previous
end

-----------------------------
--  Clear Zones
-----------------------------
function Zones:ClearEntities()
    for _, ent in ipairs(self.Entities) do 
        if Iv(ent) then 
            ent:Remove()
        end
    end
    self.Entities = {}
end