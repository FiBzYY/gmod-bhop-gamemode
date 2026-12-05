--[[------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential/timer/sv_webhooks.lua
		desc: Handling discord posts.
---------------------------------------------------------------------------]]

-- Math funcs
local fo, math_floor, tonumber = string.format, math.floor, tonumber
local ipairs, pairs, sq, ma = ipairs, pairs, sql.SQLStr, math.abs

local RD = Color(255, 255, 0)

-----------------------------
-- Discord Module
-----------------------------
local ok, loadedReqwest = pcall(require, "reqwest")
if ok and loadedReqwest then 
    reqwest = loadedReqwest
else
    UTIL:Notify(RD, "Module", "reqwest not found — skipping discord features.")
end

-- Web Hooks
local WEBHOOK = file.Read("bhop_wr_webhook.txt", "DATA")
local WEBHOOKOFF = file.Read("bhop_wr_webhook_offstyles.txt", "DATA")
local REPORT_WEBHOOK = file.Read("bhop_reports_webhook.txt", "DATA")
local API_KEY = string.Trim(file.Read("bhop_steam_api_key.txt", "DATA") or "")
local DEFAULT_AVATAR = "https://i.imgur.com/VMWgSfj.png"

-----------------------------
--  Discord Posts
-----------------------------
local AvatarCache = {}

function UTIL:GetAvatar(steam64, callback)
    if not steam64 or steam64 == "" then
        callback(DEFAULT_AVATAR)
        return
    end

    if AvatarCache[steam64] then 
        callback(AvatarCache[steam64])
        return
    end

    if API_KEY == "" then
        callback(DEFAULT_AVATAR)
        return
    end

    local url = "https://api.steampowered.com/ISteamUser/GetPlayerSummaries/v2/?key=" .. API_KEY .. "&steamids=" .. steam64

    reqwest({
        url = url,
        method = "GET",
        timeout = 5,

        success = function(code, body)
            local data = code == 200 and util.JSONToTable(body)
            local avatar = nil

            if data and data.response and data.response.players and data.response.players[1] then 
                avatar = data.response.players[1].avatarfull
            end

            if not avatar or avatar == "" then 
                avatar = DEFAULT_AVATAR
            end

            AvatarCache[steam64] = avatar
            callback(avatar)
        end,

        failed = function()
            AvatarCache[steam64] = DEFAULT_AVATAR
            callback(DEFAULT_AVATAR)
        end
    })
end

-----------------------------
--  Post Discord WR
-----------------------------
function TIMER:PostDiscordWR(record)
    if not reqwest or not record then return end

    local mapName = record.map
    local tier = self:GetMapTier(mapName)
    local tierColour = self:GetTierColour(tier)
    local tierIcon = "http://velcioty.site.nfoservers.com/tiers/" .. (tier == self.KZTier and "kz" or "t" .. tier) .. ".png"
    local styleID, mode = record.style, record.mode
    local webhookURL

    local isNormalStyle = styleID == 1
    local isNormalMode = mode == 1

    if isNormalStyle and isNormalMode then 
        if not WEBHOOK then return end
        webhookURL = WEBHOOK
    else 
        if not WEBHOOKOFF then return end
        webhookURL = WEBHOOKOFF
    end

    local playerName = record.player
    local playerSteam64 = record.steam64 or util.SteamIDTo64(record.steamid)
    local formattedTime = TIMER:GetFormatted(record.time)
    local sync = fo("%.2f%%", record.sync or 0)
    local jumps = record.jumps or 0
    local strafes = record.strafes or 0
    local topSpeed = math_floor(record.tspeed or 0)
    local points = record.points or 0

    local serverName = GetHostName()
    local runDate = record.date or os.date("!%Y-%m-%d %H:%M:%S")
    local fullStyleName = self:GetFullStateByStyleMode(styleID, mode)

    local oldWR = tonumber(record.oldWR) or 0
    local wrText = oldWR > 0 and fo(" (WR -%s)", TIMER:GetFormatted(ma(oldWR - record.time), 3)) or ""
    local runID = record.runid or "Unknown"

    local fields = {
        {
            name = "**Player**",
            value = fo("[**%s**](https://steamcommunity.com/profiles/%s)", playerName, playerSteam64),
            inline = true
        },
        {
            name = "**Time**",
            value = fo("%s%s", formattedTime, wrText),
            inline = true
        },
        {
            name = "**Additional**",
            value = fo("**Sync:** %s **Strafes:** %d **Jumps:** %d\n**Top Speed:** %d u/s\n**Run ID:** %s\n**Date:** %s\n**Points:** %d", sync, strafes, jumps, topSpeed, runID, runDate, points),
            inline = false
        },
        {
            name = "**Server**",
            value = fo("%s\nJoin: steam://connect/%s", serverName, game.GetIPAddress()),
            inline = false
        }
    }

    UTIL:GetAvatar(playerSteam64, function(avatar)
        local compiled = {
            username = "Server Record",
            embeds = {{
                author = {
                    name = mapName .. " - " .. fullStyleName,
                    icon_url = tierIcon
                },
                color = tierColour.r * 65536 + tierColour.g * 256 + tierColour.b,
                thumbnail = {
                    url = avatar
                },
                fields = fields,
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
                footer = { text = "Top time on server" }
            }}
        }

        reqwest({
            method = "POST",
            url = webhookURL,
            body = util.TableToJSON(compiled, false),
                headers = {
                    ["Content-Type"] = "application/json",
                    ["User-Agent"] = "GMod-Timer/1.0",
                },

            success = function(code, body)
                print("[Discord] SUCCESS:", code)
                print(body)
            end,

            failed = function(err)
                print("[Discord] FAILED:", err)
            end
        })
    end)
end