--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam)

		file: essential/sh_utilities.lua
		desc: Functions that come in handy in most scenarios.
---------------------------------------------------------------------------]]

-- Globalize
UTIL = UTIL or {}

-----------------------------
--  Get players name
-----------------------------
cache_player_names = {}
function UTIL:GetPlayerName(x)
    if type(x) == "table" then 
        x = x.steamid or x[1] or tostring(x)
    end

    if type(x) == 'string' then 
        x = util.SteamIDTo64(x)
    end

    if cache_player_names[x] then 
        return cache_player_names[x]
    else
        cache_player_names[x] = "Loading..."

        steamworks.RequestPlayerInfo(x, function(name)
            cache_player_names[x] = name
        end)

        return cache_player_names[x]
    end
end

-----------------------------
--  Finds a player by SteamID
-----------------------------
function UTIL:FindBySteamID(steamid)
    for _, v in ipairs(player.GetAll()) do 
        if v:SteamID() == steamid then 
            return v
        end
    end
    return nil
end

-----------------------------
--  Find value in table
-----------------------------
function UTIL:FindValueInTable(var, tab)
	for k, v in pairs(tab) do 
		if var == v then 
			return k 
		end 
	end 

	return false 
end 

-----------------------------
--  Find a player
-----------------------------
function UTIL:FindPlayer(name)
	name = string.lower(name)
	players = {}

	for player_id, player_ent in pairs(player.GetAll()) do 
		local player_name = string.lower(player_ent:Name())
		if string.match(player_name, string.PatternSafe(name)) ~= nil then 
			table.insert(players, player_ent)
		end
	end

	-- No players
	if #players == 0 then return false end 

	return #players == 1 and players[1] or players
end

---------------------------------
--  Drawing a blurred rectangle
---------------------------------
local blur = Material("pp/blurscreen")
function UTIL:DrawBlurRect(panel, layers, density, alpha)
	local x, y = panel:LocalToScreen(0, 0)

	surface.SetDrawColor(255, 255, 255, alpha)
	surface.SetMaterial(blur)

	for i = 1, 3 do 
		blur:SetFloat( "$blur", (i / layers) * density)
		blur:Recompute()

		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect(-x, -y, ScrW(), ScrH())
	end
end