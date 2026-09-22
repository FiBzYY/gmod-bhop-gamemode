--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/sv_location.lua
		desc: Gets players loection and prints on join
---------------------------------------------------------------------------]]

PLAYER.LocationCache = PLAYER.LocationCache or {}

-- Location Player Stats
-- DOTO: add them to mysql instead
local locationCacheFile = "locations.txt"

-- Colours
local colours = {highlight = UTIL.Colour["Server"]}

local function PrintConnection(playername, steamid, country)
    local values = {player = playername, steamid = steamid}

    for _, target in ipairs(player.GetHumans()) do
        values.country = country or L("local_network", target)
        GSV:Print(target, LANG:Chat("player_connected", target, values, colours))
    end
end

-- Load cache from file
function PLAYER:LoadLocationCache()
    if not file.Exists(locationCacheFile, "DATA") then
        self.LocationCache = {}
        return
    end

    local data = file.Read(locationCacheFile, "DATA")
    self.LocationCache = util.JSONToTable(data) or {}
end

-- Save cache to file
function PLAYER:SaveLocationCache()
    file.Write(locationCacheFile, util.TableToJSON(self.LocationCache))
end

-- Main function to fetch country
function PLAYER:GetPlayerCountry(client)
    local ip = client:IPAddress()
    if not ip or ip == "" then 
        ip = "127.0.0.1"
    end

    local sanitizedIP = string.match(ip, "^(%d+%.%d+%.%d+%.%d+)")

    if not sanitizedIP then 
        sanitizedIP = "127.0.0.1"
        local playername = client:Nick()
        local steamid = client:SteamID()

        PrintConnection(playername, steamid)
        return
    end

    local playername = client:Nick()
    local steamid = client:SteamID()

    -- Cache check
    if self.LocationCache[sanitizedIP] then 
        local cachedCountry = self.LocationCache[sanitizedIP]

        if cachedCountry == "United States" then cachedCountry = "The United States" end
        if cachedCountry == "United Kingdom" then cachedCountry = "The United Kingdom" end

        PrintConnection(playername, steamid, cachedCountry)
        return
    end

    local apiURL = "https://ipapi.co/" .. sanitizedIP .. "/json/"
    HTTP({
        url = apiURL,
        method = "GET",
        success = function(code, body)
            if code ~= 200 then return end

            local jsonResponse = util.JSONToTable(body)
            if not jsonResponse or not jsonResponse.country_name then return end

            local countryName = jsonResponse.country_name

            if countryName == "United States" then 
                countryName = "The United States"
            elseif countryName == "United Kingdom" then 
                countryName = "The United Kingdom"
            end

            self.LocationCache[sanitizedIP] = countryName
            self:SaveLocationCache()

            PrintConnection(playername, steamid, countryName)
        end
    })
end