--[[----------------------------------------------------------
   Bunny Hop
		by: fibzy

		file: sv_zones.lua
		desc: Handles zones setup and cache for Bunny Hop.
-------------------------------------------------------------]]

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
    for _, zone in pairs(self.Cache) do 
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
        local ent = handler and handler(self, zone) or self:CreateZoneEnt(zone)

        if ent then
            self:RegisterZone(zone, ent)
            self:SpawnPointsSetup(zone, ent)
        end
    end

    self:BuildRuntime()

    NETWORK:StartNetworkMessage(nil, "zones.avaliable", TIMER.modes)
end

-----------------------------
-- Build Runtime
-----------------------------
function Zones:BuildRuntime()
    local runtime = self.Runtime

    runtime.start = nil
    runtime["end"] = nil

    runtime.bStart = {}
    runtime.bEnd = {}
    runtime.stages = {}
    runtime.maxStage = 0

    for _, zone in pairs(self.Cache) do 
        local p1, p2 = zone.P1, zone.P2
        local data = { min = Vector(mm(p1[1], p2[1]), mm(p1[2], p2[2]), mm(p1[3], p2[3])), max = Vector(mx(p1[1], p2[1]), mx(p1[2], p2[2]), mx(p1[3], p2[3])) }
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

    ent.zonetype = zone.Type
    ent.TPID = zone.TPID or 1

    -- Stage Zone Type
    if zone.Type == "stage" then 
        ent.StageID = zone.StageID or nil
    end

    -- Teleport zones
    if zone.Type == "tpzonestart" then 
	    Zones.Teleports[zone.TPID] = Zones.Teleports[zone.TPID] or {}
	    Zones.Teleports[zone.TPID].start = ent
    end

    if zone.Type == "tpzoneend" then 
	    Zones.Teleports[zone.TPID] = Zones.Teleports[zone.TPID] or {}
	    Zones.Teleports[zone.TPID].endpos = (zone.P1 + zone.P2) / 2
    end

    if ent.SetNWString then 
        ent:SetNWString("zonetype", zone.Type)
    end

    ent:Spawn()
    return ent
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
            if pos:WithinAABox(zone.min, zone.max) then 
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

    -- Send updated zones to editor player
    if Iv(client) then
        self:SendZoneCache(client)
    end

    -- Refresh zones for anyone currently editing
    for pl, _ in pairs(self.Editor) do
        if Iv(pl) and pl ~= client then
            self:SendZoneCache(pl)
        end
    end
    return true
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