--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: sv_map.lua
		desc: Load all fixes for all maps
---------------------------------------------------------------------------]]

MAP = MAP or {}
GM.MapData = GM.MapData or {}

-- Map Doors
MAP.Doors = {["bhop_monster_jam"] = true, ["bhop_bkz_goldbhop"] = true, ["bhop_aoki_final"] = true, ["bhop_areaportal_v1"] = true, ["bhop_ytt_space"] = true, ["bhop_archives_s"] = true, ["bhop_myyxtreme"] = true, ["bhop_exzha"] = true, ["bhop_poofart_xd"] = true, ["bhop_multycolorcity_fixed"] = true}
MAP.NoDoors = { ["bhop_hive"] = true, ["bhop_fury"] = true }

local ents_FindByClass, ents_GetAll, game_GetMap, MapSetup = ents.FindByClass, ents.GetAll, game.GetMap, nil
local insert, explode, lower, gsub, sf, fo = table.insert, string.Explode, string.lower, string.gsub, string.find, string.format
local sf, sl, tn = string.find, string.lower, tonumber

-----------------------------
--  Setup Map
-----------------------------
function MAP:SetupMap()
	if MapSetup then return end
	MapSetup = true
	
	for _, ent in pairs(ents_FindByClass("func_door")) do 
		if not ent.IsP then continue end

		local mins = ent:OBBMins()
		local maxs = ent:OBBMaxs()
		local h = maxs[3] - mins[3]

		if h > 80 and not self.Doors[game_GetMap()] then continue end 

		local tab = ents.FindInBox(
			ent:LocalToWorld(mins) - Vector(0, 0, 10),
			ent:LocalToWorld(maxs) + Vector(0, 0, 5)
		)

		if tab or ent.BHSp > 100 then 
			local teleport

			for _, v2 in pairs(tab) do 
				if IsValid(v2) and v2:GetClass() == "trigger_teleport" then 
					teleport = v2
					break
				end
			end

			if teleport or ent.BHSp > 100 then 
				ent:Fire("Lock")
				ent:SetKeyValue("spawnflags", "1024")
				ent:SetKeyValue("speed", "0")
				ent:SetKeyValue("locked_sound", "None (Silent)")
				ent:SetRenderMode(RENDERMODE_TRANSALPHA)
				ent:SetNWInt("Platform", 1)
			end
		end
	end
	
	for _, ent in pairs(ents_FindByClass("func_button")) do 
		if not ent.IsP then continue end

		if ent.SpawnFlags == "256" then 
			local mins = ent:OBBMins()
			local maxs = ent:OBBMaxs()

			local tab = ents.FindInBox(
				ent:LocalToWorld(mins) - Vector(0, 0, 10),
				ent:LocalToWorld(maxs) + Vector(0, 0, 5)
			)

			if tab then
				local teleport

				for _, v2 in pairs(tab) do
					if IsValid(v2) and v2:GetClass() == "trigger_teleport" then 
						teleport = v2
						break
					end
				end

				if teleport then 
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
end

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