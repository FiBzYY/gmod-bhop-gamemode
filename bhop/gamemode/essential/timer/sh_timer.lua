--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy (www.steamcommunity.com/id/just_adam)

		file: sh_timer.lua
		desc: This is the shared timer file, mainly for getting values.
---------------------------------------------------------------------------]]

-- Module
TIMER = TIMER or {}

-- Keep the existing LJ record IDs when adding tracker categories.
TIMER.LJTypes = {"LongJump", "DropJump", "UpJump", "LadderJump", "WeirdJump", "CountJump", "BhopJump", "SurfJump"}

function TIMER:GetLJTypeName(jumpType)
    return self.LJTypes[jumpType]
end

-- KZ is a map category, stored separately from difficulty tiers 1-10.
TIMER.KZTier = -1

local TierColours = {
    [TIMER.KZTier] = Color(60, 0, 255),
    [0] = Color(120, 250, 43),
    [1] = Color(53, 255, 0),
    [2] = Color(106, 255, 0),
    [3] = Color(159, 255, 0),
    [4] = Color(212, 255, 0),
    [5] = Color(255, 246, 0),
    [6] = Color(255, 193, 0),
    [7] = Color(255, 140, 0),
    [8] = Color(255, 87, 0),
    [9] = Color(255, 35, 0),
    [10] = Color(255, 17, 0)
}

function TIMER:GetTierColour(tier)
    return TierColours[tonumber(tier)] or color_white
end

function TIMER:ResolveMapTier(map, tier)
    if string.sub(map, 1, 3) == "kz_" or string.sub(map, 1, 7) == "bhop_kz" then
        return self.KZTier
    end
    return tonumber(tier) or 0
end

function TIMER:FormatTier(tier, prefix)
    if tonumber(tier) == self.KZTier then return "KZ" end
    return (prefix and "Tier " or "") .. tostring(tier or 0)
end

-------------------------------------------------
-- Group multipliers (strict ladder, always less)
-------------------------------------------------
TIMER.WRBaseMultiplier = 1.5
TIMER.WRMultiplierStep = 0.25
TIMER.WRPlayersPerStep = 10
TIMER.WRMultiplierCap = 3

-- Thresholds (ascending ratios from WR)
TIMER.GroupThresholds = {
	[1] = {1.02, 1.1, 1.2, 1.4, 1.7, 2},
	[2] = {1.05, 1.1, 1.2, 1.4, 1.7, 2},
	[3] = {1.1, 1.2, 1.4, 1.6, 1.8, 2},
	[4] = {1.1, 1.2, 1.4, 1.6, 1.8, 2},
	[5] = {1.2, 1.4, 1.6, 1.8, 1.9, 2},
	[6] = {1.1, 1.2, 1.4, 1.6, 1.8, 2},
	[7] = {1.2, 1.4, 1.6, 1.8, 2.2, 2.6},
	[8] = {1.3, 1.5, 1.7, 2.0, 2.4, 3.0},
	[9] = {1.4, 1.6, 1.8, 2.2, 2.8, 3.5}
}

-- Score Multipliers (descending reward)
TIMER.GroupScores = { 1.9, 1.7, 1.5, 1.3, 1.15, 1.05, 1.0 }

-------------------------------------------------
-- Base points per tier
-------------------------------------------------
TIMER.TierPoints = { [1] = 100, [2] = 110, [3] = 120, [4] = 130, [5] = 140, [6] = 150, [7] = 160, [8] = 170, [9] = 180 }

-------------------------------------------------
-- Placement ranks (Top 100)
-------------------------------------------------
TIMER.PlacementRanks = {
    { 1, 1, "God", Color(0, 206, 209) },
    { 2, 2, "Demon", Color(255, 0, 0) },
    { 3, 3, "Immortal", Color(186, 85, 211) },
    { 4, 4, "Nightmare", Color(139, 0, 0) },
    { 5, 5, "Boss", Color(255, 69, 9) },
    { 6, 6, "Legendary", Color(255, 140, 0) },
    { 7, 7, "Famous", Color(255, 215, 0) },
    { 8, 8, "Hotshot", Color(255, 105, 180) },
    { 9, 9, "Bishop", Color(0, 191, 255) },
    { 10, 10, "Executioner", Color(128, 0, 0) },
    { 11, 11, "Wizard", Color(72, 61, 139) },
    { 12, 12, "Divine", Color(255, 250, 205) },
    { 13, 13, "Lunatic", Color(199, 21, 133) },
    { 14, 14, "Genius", Color(65, 105, 225) },
    { 15, 15, "Champion", Color(34, 139, 34) },
    { 16, 30, "Veteran", Color(218, 165, 32) },
    { 31, 44, "Elite", Color(255, 165, 0) },
    { 45, 58, "Pro", Color(244, 164, 96) },
    { 59, 72, "Expert", Color(240, 230, 140) },
    { 73, 86, "Gamer", Color(0, 255, 255) },
    { 87,100, "Trained", Color(175, 238, 238) }
}

-------------------------------------------------
-- Points ranks (Outside Top 100)
-------------------------------------------------
TIMER.PointRanks = {
    { 0, 1000, "Newcomer", Color(200, 200, 200) },
    { 1000, 3000, "Beginner", Color(166, 166, 166) },
    { 3000, 5000, "Learning", Color(107, 142, 35) },
    { 5000, 7000, "Experienced", Color(65, 105, 225) },
    { 7000, 9000, "Skilled", Color(180, 180, 180) },
    { 9000, math.huge, "Advanced", Color(240, 230, 140) }
}

-- Style IDs are persisted in records. Keep each file's ID unchanged.
TIMER.StyleInfo = {}

local styleFiles = {
    "normal", "sideways", "half-sideways", "w-only", "a-only",
    "400-velocity", "scroll", "low-gravity", "swift", "high-gravity",
    "prespeed", "autostrafe", "moonman", "stamina", "backwards",
    "surf-half-sideways", "speedrun", "ez-scroll", "energy-boost", "slow", "mlg", "unreal"
}

for _, name in ipairs(styleFiles) do
    local path = "styles/" .. name .. ".lua"
    if SERVER then AddCSLuaFile(path) end
    local id, info = include(path)

    -- Normal loads first and supplies the default projection limit.
    info.mv = info.mv or TIMER.StyleInfo[1].mv
    TIMER.StyleInfo[id] = info
end

--------------------------------
-- Unique #1 Placement Ranks
--------------------------------
TIMER.UniqueRanks = {
	{
		"Speedster", -- Normal
		"Disorientated",
		"Starter Style",
		"Whale",
		"Sicko Mode",
		"Legit",
		"Almost Legit",
		"Astronaut",
		"Lightning",
		"Obese",
		"+left",
		"Strafe Hacker",
		"Moon Bouncer",
		"Wannabe Legit",
		"Backwards Facer",
		"Wannabe HSW",
		"Speedy",
		"Wannabe Scroll",
		"Boost God",
		"Time Traveller",
		"MLG",
		"Unreal"
	},
	{
		"Strafe Hacker", -- Bonus
		"Wswswswsw",
		"Wannabe SW",
		"Still Whale",
		"Spin God",
		"Scroller",
		"Almost Scroller",
		"Moon Man",
		"Nutter",
		"Heavy Footed",
		"+right",
		"AutoZoomer",
		"Crater Face",
		"Wannabe Legit",
		"Backwards Facer",
		"Wannabe HSW",
		"Speedzor",
		"Wannabe Scroll",
		"Boost God",
		"Time Traveller",
		"MLG",
		"Unreal"
	}
}

------------------------
-- Zone Defaults
------------------------
TIMER.ZoneColours = {
	["start"] = Color(255, 255, 255, 255),
	["end"] = Color(255, 0, 0, 255),
	["bStart"] = Color(127, 140, 141, 255),
	["bEnd"] = Color(52, 73, 118, 255),
	["anticheat"] = Color(153, 0, 153, 100),
	["nanticheat"] = Color(255, 0, 0, 100),
	["banticheat"] = Color(0, 0, 153, 100),
	["tpzonestart"] = Color(200, 200, 0),
	["tpzoneend"] = Color(255, 255, 0),
	["restart"] = Color(255, 80, 80),
	["booster"] = Color(115, 231, 53),
	["helper"] = Color(0, 200, 255),
	["stage"] = Color(238, 123, 6)
}

---------------------------
-- Bad Improvement Sounds
---------------------------
TIMER.ExcludeWRSounds = {
    "wrsounds/baka.wav",
    "wrsounds/no_improvement.mp3"
}

-- Cache locals
local Iv, ct, HSVToColor, sub, inS = IsValid, CurTime, HSVToColor, string.sub, table.insert
local round, TEAM_SPECTATOR = math.Round, TEAM_SPECTATOR
local pairs, ipairs, ma = pairs, ipairs, math.abs
local lp, fl, fo = LocalPlayer, math.floor, string.format
local tick, tickcount = engine.TickInterval(), engine.TickCount
local setting_truevel = CreateClientConVar("bhop_truevel", 0, true, false, "Show speed true velocity (3D)")

-------------------------------------------------
-- Rainbow Chat
-------------------------------------------------
function TIMER:Rainbow(str)
	local text = {}
	local frequency = 20
	for i = 1, #str do 
		inS(text, HSVToColor(i * frequency % 360, 1, 1))
		inS(text, sub(str, i, i))
	end

	return text
end

-------------------------------------------------
-- Rainbow Scoreboard
-------------------------------------------------
function TIMER:RainbowLive(str)
    if not str or str == "" then 
        return {}
    end

    local rainbow = {}
    local frequency = 20

    for i = 1, #str do
        local char = sub(str, i, i)
        local color = HSVToColor(i * frequency % 360, 1, 1)
        inS(rainbow, {text = char, color = color})
    end

    return rainbow
end

-------------------------------------------------
-- Getting a players mode
-------------------------------------------------
function TIMER:GetMode(client)
	return client.mode and client.mode or 1
end

-------------------------------------------------
-- Getting a players style
-------------------------------------------------
function TIMER:GetStyle(client)
	return client.style and client.style or 1
end

function TIMER:GetTimeScale(client)
	local info = self.StyleInfo[self:GetStyle(client)]
	return client.timescale or (info and info.timescale) or 1
end

function TIMER:GetTickTime(startTick, startOffset, endTick, endOffset, timescale)
	if not startTick or not endTick then return end
	-- Both offsets are forward fractions of their sampled movement interval.
	return ((endTick - startTick) * tick - (startOffset or 0) + (endOffset or 0)) * (timescale or 1)
end

-------------------------------------------------
-- Getting a personal best
-------------------------------------------------
function TIMER:GetPersonalBest(client, mode, style)
	mode = mode or self:GetMode(client)
	style = style or self:GetStyle(client)

	if (not client.personalbest) or (not client.personalbest[mode]) or (not client.personalbest[mode][style]) then 
		return false 
	else 
		return unpack(client.personalbest[mode][style])
	end
end

-------------------------------------------------
-- Is it a TAS style?
-------------------------------------------------
function TIMER:IsTAS(style)
	return style < 0
end

-------------------------------------------------
--  Time Format System
-------------------------------------------------
function TIMER:GetFormatted(ns, style)
    if type(ns) == "boolean" then ns = 0 end
    ns = ns or 0
    style = style or 1

    local h = fl(ns / 3600)
    local m = fl(ns / 60 % 60)
    local s = fl(ns % 60)

    if style == 2 then
        -- CS:S Style
        local ms = fl(ns * 10 % 10)

        if ns > 3600 then 
            return fo("%d:%.2d:%.2d.%.1d", h, m, s, ms)
        elseif ns > 60 then 
            return fo("%.1d:%.2d.%.1d", m, s, ms)
        else
            return fo("%.1d.%.1d", s, ms)
        end

    elseif style == 3 then 
        -- WR Style
        local ms = (ns - fl(ns)) * 1000

        if ns > 3600 then 
            return fo("%i:%.02i:%.02i.%.03i", h, m, s, ms)
        elseif ns > 60 then 
            return fo("%.01i:%.02i.%.03i", m, s, ms)
        else
            return fo("%.01i.%.03i", s, ms)
        end
	elseif style == 4 then 
		-- WR Difference Style
		local absSeconds = ma(ns)

		if absSeconds >= 60 then 
			local mins = fl(absSeconds / 60)
			local secs = absSeconds % 60
			return fo("%d:%.1f", mins, secs)
		else
			return fo("%.1f", absSeconds)
		end
	elseif style == 5 then 
		-- Time Difference Style
		if ns < 60 then 
			return fo("%.2f", ns)
		elseif ns >= 3600 then 
			return fo("%d:%02d:%02d.%02d", fl(ns / 3600), fl(ns / 60 % 60), fl(ns % 60), fl(ns * 100 % 100))
		else
			return fo("%02d:%02d.%02d", fl(ns / 60), fl(ns % 60), fl(ns * 100 % 100))
		end
	elseif style == 6 then 
		-- Time Left Style
		if ns > 3600 then 
			return fo("%d:%.2d:%.2d", fl(ns / 3600), fl(ns / 60 % 60), fl(ns % 60))
		elseif ns > 60 then 
			return fo("%.1d:%.2d", fl(ns / 60 % 60), fl(ns % 60))
		else
			return fo("%.1d", fl(ns % 60))
		end
	elseif style == 7 then 
		-- Advanced Style
        local ms = fl(ns * 100000000 % 100000000)

        if ns > 3600 then
            return fo("%d:%.2d:%.2d.%.8d", h, m, s, ms)
        else
            return fo("%.2d:%.2d.%.8d", m, s, ms)
        end
    else
        -- Default Style
        local ms = fl(ns * 1000 % 1000)

        if ns > 3600 then
            return fo("%d:%.2d:%.2d.%.3d", h, m, s, ms)
        else
            return fo("%.2d:%.2d.%.3d", m, s, ms)
        end
    end
end

-------------------------------------------------
-- Get Speed Formatted
-------------------------------------------------
function TIMER:GetSpeedFormatted(client)
	local vel = client:GetVelocity()
	local types = setting_truevel:GetInt() == 1
	local speed = types and vel:Length() or vel:Length2D()
	return fl(speed + 0.5)
end

-------------------------------------------------
-- Get time
-------------------------------------------------
function TIMER:GetTime(client)
	if not Iv(client) then return 0 end
	if client:GetNWBool("checkpointHeld", false) then return client:GetNWFloat("checkpointTime", 0) end

	local finished = client.finished
	if type(finished) == "number" then return finished end

	if SERVER and not client:IsBot() then
		if not client.running or not client.startTick then return 0 end
		return math.max(self:GetTickTime(client.startTick, client.startOffset, tickcount(), 0, self:GetTimeScale(client)), 0)
	end

	local replayElapsed = client.replayelapsed
	if client:IsBot() and type(replayElapsed) == "number" then
		local elapsed = replayElapsed
		local synced = client.replaysynced

		if not client.status and type(synced) == "number" then
			elapsed = elapsed + ((tickcount() - synced) * tick * (tonumber(client.speed) or 1))
		end

		local replayTime = tonumber(client.pb) or 0
		if replayTime > 0 then
			return math.Clamp(elapsed, 0, replayTime)
		end

		return math.max(elapsed, 0)
	end

	if not client.timersynced or type(client.timerelapsed) ~= "number" then return 0 end
	return math.max(client.timerelapsed + (tickcount() - client.timersynced) * tick * self:GetTimeScale(client), 0)
end

-------------------------------------------------
-- Get WR Difference
-------------------------------------------------
local wrAheadColour, wrBehindColour = Color(0, 255, 0), Color(255, 0, 0)
local lastWRDiff, lastWRParens, lastWRText

function TIMER:GetWRTimeDiff(client, wr, colour, parens)
	if not IsValid(client) or client:IsBot() or client.finished or not client.time or client.time <= 0 then 
		if colour then 
			return "", color_white
		end
		return ""
	end

	if not wr or wr <= 0 then 
		if colour then 
			return "", color_white
		end
		return ""
	end

	local curTicks = TIMER:GetTime(client) or 0 
	local diff = curTicks - wr

	if diff == 0 then  
		if colour then 
			return "", color_white
		end
		return ""
	end

	parens = parens ~= false

	-- Render frames can repeat the same tick. Keep only the latest result.
	if diff ~= lastWRDiff or parens ~= lastWRParens then
		local sign = diff < 0 and "- " or "+ "
		local baseText = sign .. self:GetFormatted(diff, 4)
		lastWRText = parens and (" (" .. baseText .. ")") or baseText
		lastWRDiff, lastWRParens = diff, parens
	end

	if colour then 
		return lastWRText, diff < 0 and wrAheadColour or wrBehindColour
	end

	return lastWRText
end

-------------------------------------------------
-- Get Stage Difference
-------------------------------------------------
function TIMER:GetStageTimeDiff(client, colour, parens, style)
    if not IsValid(client) or not client.stageDiff then 
        if colour then 
            return "", color_white 
        end
        return ""
    end

    local diff = client.stageDiff
    if diff == 0 then 
        if colour then 
            return "", color_white
        end
        return ""
    end

    style = style or 2

    local sign = diff < 0 and "- " or "+ "
    local formatted = self:GetFormatted(math.abs(diff), style)

    local baseText = sign .. formatted
    local txt = (parens == false) and baseText or (" (" .. baseText .. ")")

    if colour then 
        local clr = diff < 0 and Color(0, 255, 0) or Color(255, 0, 0)
        return txt, clr
    end

    return txt
end

-------------------------------------------------
-- Translate Mode
-------------------------------------------------
function TIMER:TranslateMode(mode)
	if mode == 1 then 
		return ""
	elseif mode == 2 then 
		return "Bonus"
	else
		return "Bonus " .. (mode - 1)
	end
end

-------------------------------------------------
-- Translate Style
-------------------------------------------------
local styleFields = {"displayName", "shortName", "commands"}
function TIMER:TranslateStyle(style, index)
	return self.StyleInfo[style][styleFields[index or 1]]
end

-------------------------------------------------
-- Get full mode/style state 
-------------------------------------------------
function TIMER:GetFullStateByStyleMode(style, mode)
	local nmode = self:TranslateMode(ma(mode))
	local style_name = self:TranslateStyle(ma(style))

	if mode < 0 then 
		if CLIENT then
			return nmode .. (nmode == "" and "" or " ") .. L("menu_segmented_mode", nil, {mode = style_name})
		end

		return nmode .. (nmode == "" and "" or " ") .. "Segmented " .. style_name
	else 
		return (nmode == "") and style_name or (nmode .. " " .. style_name)
	end
end

-------------------------------------------------
-- Get full player mode/style state 
-------------------------------------------------
function TIMER:GetFullState(client)
	local style = self:GetStyle(client)
	local mode = self:TranslateMode(ma(self:GetMode(client)))
	local style_name = self:TranslateStyle(ma(style))

	if self:GetMode(client) < 0 then 
		return mode .. (mode ~= "" and " " or "")  .. "Segmented " .. style_name
	else 
		return (mode == "") and style_name or (mode .. " " .. style_name)
	end
end

-------------------------------------------------
-- Get Rank
-------------------------------------------------
function TIMER:GetRank(client, _style, _mode)
    _mode = ma(_mode or self:GetMode(client))
    _mode = _mode == 1 and 1 or 2
    _style = _style or self:GetStyle(client)

    local brank = client.brank and client.brank[_mode] and client.brank[_mode][_style]

    if brank then 
        return brank.placement, brank.rankName, brank.rankColor
    end

    return -1, "Unranked", Color(255, 255, 255)
end

-------------------------------------------------
-- Translate Rank
-------------------------------------------------
function TIMER:TranslateRank(placement, points)
    -- Top 100 placement ranks
    if placement and placement > 0 and placement <= 100 then 
        for _, data in ipairs(self.PlacementRanks) do  
            local minP, maxP, name, color = unpack(data)
            if placement >= minP and placement <= maxP then 
                return name, color
            end
        end
    end

    -- Point-based ranks
    if points then 
        for _, data in ipairs(self.PointRanks) do 
            local minPts, maxPts, name, color = unpack(data)
            if points >= minPts and points < maxPts then
                return name, color
            end
        end
    end

    -- Default if nothing matches
    return "Unranked", Color(255, 255, 255)
end

-------------------------------------------------
-- Get Points
-------------------------------------------------
function TIMER:GetPoints(client, _style, _mode)
	_mode = _mode or self:GetMode(client)
	_mode = _mode == 1 and 1 or 2
	_style = _style or self:GetStyle(client)
	return client.points and client.points[_mode] and client.points[_mode][_style] or 0
end

-------------------------------------------------
-- Get rank by placement OR points
-------------------------------------------------
function TIMER:GetRankByPlacement(placement, totalPlayers, points)
    if not placement or placement <= 0 then  
        return -1, "Unranked", Color(255, 255, 255)
    end

    if placement <= 100 then 
        for id, data in ipairs(self.PlacementRanks) do  
            local minP, maxP, name, color = unpack(data)
            if placement >= minP and placement <= maxP then 
                return id, name, color
            end
        end
    end

    if points then 
        for id, data in ipairs(self.PointRanks) do 
            local minPts, maxPts, name, color = unpack(data)
            if points >= minPts and points < maxPts then 
                return id, name, color
            end
        end
    end

    return -1, "Unranked", Color(255, 255, 255)
end

-------------------------------------------------
-- Get sync
-------------------------------------------------
function TIMER:GetSync(client)
	if not self.SyncMonitored[client] then return 0 end

	-- Return 
	if SERVER then 
		local x = round((((self.SyncB[client] / self.SyncTick[client]) * 100) + ((self.SyncA[client] / self.SyncTick[client]) * 100)) / 2, 2)
		if x ~= x then 
			return 0 
		else 
			return x 
		end
	else 
		return client.sync
	end
end

-------------------------------------------------
-- Get jumps
-------------------------------------------------
function TIMER:GetJumps(client)
	if Core.PlayerJumps and Core.PlayerJumps[client] then 
		return Core.PlayerJumps[client]
	else 
		return 0 
	end 
end 

-------------------------------------------------
-- Networking
-------------------------------------------------
if CLIENT then 
	NETWORK:GetNetworkMessage("UpdateSingleVar", function(client, data)
		local pl = data[1]
		local key = data[2]
		local value = data[3]

		-- That was easy!
		pl[key] = value
	end)

	NETWORK:GetNetworkMessage("UpdateMultiVar", function(client, data)
		local pl = data[1]
		local keys = data[2]
		local values = data[3]

		for k, v in pairs(keys) do 
			if v == 'time' then 
				pl[v] = type(values[k]) == 'number' and ct() - values[k] or values[k]

				-- Advance from receipt ticks using the server's elapsed-time snapshot.
				pl.timerelapsed = type(values[k]) == 'number' and values[k] or nil
				pl.timersynced = pl.timerelapsed and tickcount() or nil
			elseif v == 'replayelapsed' then
				pl[v] = values[k]
				pl.replaysynced = type(values[k]) == 'number' and tickcount() or nil
			elseif v == 'finished' then
				pl[v] = values[k]
			else
				pl[v] = values[k]
			end
		end
	end)
	
	NETWORK:GetNetworkMessage("UpdateWR", function(client, data)
		TIMER.WorldRecord = data[1]
	end)

	NETWORK:GetNetworkMessage("Sync", function(client, data)
		local pl = data[1]
		local a = data[2]
		local b = data[3]
		local sync = data[4]

		pl.async = a 
		pl.bsync = b
		pl.sync = sync
	end)

	NETWORK:GetNetworkMessage("SpectatorList", function(client, data)
		local pl = data[1]
		local list = data[2]

		if IsValid(pl) then
			pl.SpectatorList = istable(list) and list or {}
		end
	end)

	local RECORDS = {}
	NETWORK:GetNetworkMessage("SendAllRecords", function(_, data)
		RECORDS = data[1]
	end)

	NETWORK:GetNetworkMessage("RecordPage", function(_, data)
		local style, mode, first, page = data[1], data[2], data[3], data[4]
		RECORDS[style] = RECORDS[style] or {}
		if first == 1 then RECORDS[style][mode] = {} end
		local times = RECORDS[style][mode]
		if not times then return end
		for i, time in ipairs(page) do times[first + i - 1] = time end
	end)

	mapTier = 0
	NETWORK:GetNetworkMessage("MapTierSync", function(client, args)
		mapTier = args[1] or 0
	end)

	NETWORK:GetNetworkMessage("WRDiff", function(_, data)
		local client = data[1]
		if IsValid(client) then
			client.wrtime = data[2]
		end
	end)

	NETWORK:GetNetworkMessage("UpdateLang", function(_, args)
		lp().lang = args[1]

		if IsValid(UI.mainmenu) then
			UI:RefreshMainmenu()
		end
	end)

	-- Get live numbered placement
	function GetCurrentPlacement(cur, style, mode)
		local styleTable = RECORDS[style]
		if not styleTable then return 1 end 

		local timeList = styleTable[mode]
		if not timeList or next(timeList) == nil then 
			return 1
		end

		local c = #timeList + 1
		for k, v in ipairs(timeList) do 
			if cur < v then
				c = k
				break
			end
		end

		return c
	end

	-- Drop
	function GM:OnSpawnMenuOpen()
		NETWORK:StartNetworkMessage(false, 'drop_weapon')
	end

	-- F2 menu
	concommand.Add("spectate_dialog", function()
		UI.SpecDialog = UI:DialogBox(fo("Do you wish to %s spectator mode?", lp():Team() == TEAM_SPECTATOR and "leave" or "enter"), false, function()  
			lp():ConCommand("spectate")
		end, function() 
		end)
	end)
end