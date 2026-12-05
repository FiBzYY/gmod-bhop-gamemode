--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: sv_map.lua
		desc: load all fixes for all maps
---------------------------------------------------------------------------]]

MAP = MAP or {}
GM.MapData = GM.MapData or {}

-- Map Doors
MAP.Doors = {["bhop_monster_jam"] = true, ["bhop_monster_jam_speedrun"] = true, ["bhop_bkz_goldbhop"] = true, ["bhop_aoki_final"] = true, ["bhop_areaportal_v1"] = true, ["bhop_ytt_space"] = true, ["bhop_archives_s"] = true, ["bhop_myyxtreme"] = true, ["bhop_exzha"] = true, ["bhop_poofart_xd"] = true, ["bhop_multycolorcity_fixed"] = true}
MAP.NoDoors = { ["bhop_hive"] = true, ["bhop_fury"] = true }

local ents_FindByClass, ents_GetAll, game_GetMap, MapSetup = ents.FindByClass, ents.GetAll, game.GetMap, nil
local insert, explode, lower, gsub, sf, fo = table.insert, string.Explode, string.lower, string.gsub, string.find, string.format
local sf, sl, tn = string.find, string.lower, tonumber

local function FindPlatformTeleport(ent)
	local startpos = ent:GetInternalVariable("m_vecPosition1")
	local endpos = ent:GetInternalVariable("m_vecPosition2")
	if startpos and endpos and endpos[3] > startpos[3] then return end

	local mins, maxs = ent:WorldSpaceAABB()
	local bottom = mins[3]
	mins[3] = bottom - 10
	maxs[3] = maxs[3] + 5

	-- Include the full downward travel, not just triggers next to the resting block.
	if startpos and endpos then
		mins[3] = mins[3] + math.min(endpos[3] - startpos[3], 0)
	end

	local teleport, distance
	for _, trigger in ipairs(ents.FindInBox(mins, maxs)) do
		if trigger:GetClass() ~= "trigger_teleport" then continue end

		local _, top = trigger:WorldSpaceAABB()
		local gap = math.max(bottom - top[3], 0)
		if not distance or gap < distance then
			teleport, distance = trigger, gap
		end
	end

	return teleport
end

-----------------------------
--  Setup Map
-----------------------------
function MAP:SetupMap()
	if MapSetup then return end
	MapSetup = true
	local keepDoors = GAMEMODE.MapData.KeepDoors
	
	for _, ent in pairs(ents_FindByClass("func_door")) do 
		if not ent.IsP then continue end
		if keepDoors and keepDoors[ent:GetName()] then continue end

		local mins = ent:OBBMins()
		local maxs = ent:OBBMaxs()
		local h = maxs[3] - mins[3]

		if h > 80 and not self.Doors[game_GetMap()] then continue end 

		local teleport = FindPlatformTeleport(ent)
		if teleport or (ent.BHSp and ent.BHSp > 100) then
			ent.bhteleport = teleport
			ent:Fire("Lock")
			ent:SetKeyValue("spawnflags", "1024")
			ent:SetKeyValue("speed", "0")
			ent:SetKeyValue("locked_sound", "None (Silent)")
			ent:SetRenderMode(RENDERMODE_TRANSALPHA)
			ent:SetNWInt("Platform", 1)
		end
	end
	
	for _, ent in pairs(ents_FindByClass("func_button")) do 
		if not ent.IsP then continue end

		if bit.band(tonumber(ent.SpawnFlags) or 0, 256) ~= 0 then
			local teleport = FindPlatformTeleport(ent)
			if teleport then
				ent.bhteleport = teleport
				ent:Fire("Lock")
				ent:SetKeyValue("spawnflags", "257")
				ent:SetKeyValue("speed", "0")
				ent:SetKeyValue("locked_sound", "None (Silent)")
				ent:SetRenderMode(RENDERMODE_TRANSALPHA)
				ent:SetNWInt("Platform", 1)
			end
		end
	end
end

hook.Add("PostCleanupMap", "MPHops.SetupMap", function()
	MapSetup = nil
	MAP:SetupMap()
end)

function MAP:SetupMapKeyValue(ent, key, value)
	if sf(value,"modelindex") and sf(value, "AddOutput") then return "" end

	local map = game_GetMap()	
	if MAP.NoDoors[map] then return end

	if ent:GetClass() == "func_door" then 
		if MAP.Doors and MAP.Doors[map] then
			ent.IsP = true
		end
		if sf(sl(key), "movedir") then 
			if value == "90 0 0" then 
				ent.IsP = true
			end
		end
		if sf(sl(key), "noise1") then
			ent.BHS = value
		end
		if sf(sl(key), "speed") then
			if tn(value) > 100 then
				ent.IsP = true
			end
			ent.BHSp = tn(value)
		end
	end
	
	if ent:GetClass() == "func_button" then 
		if MAP.Doors and MAP.Doors[map] then
			ent.IsP = true
		end
		if sf(sl(key), "movedir") then 
			if value == "90 0 0" then
				ent.IsP = true
			end
		end
		if key == "spawnflags" then ent.SpawnFlags = value end 
		if sf(sl(key), "sounds") then 
			ent.BHS = value
		end
		if sf(sl(key), "speed") then 
			if tn(value) > 100 then 
				ent.IsP = true
			end
			ent.BHSp = tn(value)
		end
	end
end

--------------------------------------------------
-- Remove Map Garbage
--------------------------------------------------
function MAP:CleanupMapEntities()
    for _, ent in ipairs(ents_FindByClass("player_weaponstrip")) do 
        ent:Remove()
    end

    local map = game_GetMap()
    if map == "bhop_exodus_fix" or map == "bhop_badges" then return end
    for _, ent in ipairs(ents_FindByClass("game_player_equip")) do 
        ent:Remove()
    end
end

-----------------------------
-- Get new maps
-----------------------------
function MAP:GetNewMaps(client)
	local files = file.Find("maps/*.bsp", "GAME")
	local mapInfo = {}

	for _, map in ipairs(files) do 
		local time = file.Time("maps/" .. map, "GAME") or 0
		insert(mapInfo, {map = gsub(map, "%.bsp", ""), time = time, tier = 0})
	end

    -- Sort newest first
    table.SortByMember(mapInfo, "time", true)

    -- Reverse it so newest ends up at index 1
    local top = {}
    for i = #mapInfo, math.max(#mapInfo - 29, 1), -1 do 
	    insert(top, mapInfo[i])
    end

	UI:SendToClient(client, "newmaps", top)
end

-----------------------------
--  Custom Map fixes
-----------------------------
local map = game.GetMap()
local path = Core.Name .. "/gamemode/maps/" .. map .. ".lua"

if file.Exists(path, "LUA") then 
    GM.MapData = include(path) or {}
end