--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: sv_playerclass.lua
		desc: This is the server player file that loads on joins.
---------------------------------------------------------------------------]]

PLAYER = PLAYER or {}

-- Save styles
local PD_STYLE, PD_MODE = "jcs_style", "jcs_mode"

-- Local cache
local Iv, MOVETYPE_NONE, Color = IsValid, MOVETYPE_NONE, Color
local fo, floor, ct, ma = string.format, math.floor, CurTime, math.abs

-- Colours
local CW, SR, TC = color_white, UTIL.Colour["Server"], UTIL.Colour["Timer"]

-------------------------------------------------
-- Setup Player Chat
-------------------------------------------------
function SVPrint(prefix, target, ...)
    local args = {...}

    UTIL:Print(target, prefix, unpack(#args == 1 and istable(args[1]) and args[1] or args))
end

-- Return Prefix: Notification
function PLAYER:Print(target, ...)
    SVPrint("Notification", target, ...)
end

-------------------------------------------------
-- Main Player Spawn
-------------------------------------------------
function PLAYER:Spawn(client)
    if not Iv(client) then return end 
    client.prevPos = nil

    -- Models & Teams
	client:SetModel(Core.PlayerModel)
	client:SetTeam(Core.PlayerTeam.Bunnyhopper)

    -- Movement Setup
    Core:MovementSetup(client)

    -- Is Bot?
    if client:IsBot() then 
    	client:SetModel(Core.ReplayModel)
        client:SetMoveType(MOVETYPE_NONE)
		client:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        client:SetGravity(0)
        return
    end

    -- Reset Timer
    TIMER:Reset(client)

    -- Reset Jumps
    TIMER:SetJumps(client, 0)

    -- Reset Style Gravity
    self:ResetPlayerStyle(client)

    -- Reset the SSJ chain along with its record validation.
    SSJ:ResetJumps(client)

    -- Load any set spawns
    self:ZoneSpawnChecks(client)

	if not client:IsBot() and client:GetMoveType() ~= MOVETYPE_WALK then 
		client:SetMoveType(MOVETYPE_WALK)
	end
end

-------------------------------------------------
-- Reset Player Style
-------------------------------------------------
function PLAYER:ResetPlayerStyle(client, prev, start)
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]

    client.timescale = (info and info.timescale) or 1
    client:SetLaggedMovementValue(client.timescale)

    if client.practicetimescale then
        client.practicetimescale = nil
        NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "timescale", client.timescale)
    end

    local gravity = (info and info.gravitymultiplier) or 1
    client:SetGravity(gravity)
end

-------------------------------------------------
-- Spawn Point Setup
-------------------------------------------------
function PLAYER:ZoneSpawnChecks(client)
    local mode = client.mode or TIMER:GetMode(client)
    local absMode = ma(mode)
    local isBonus = absMode >= 2
    local bonusID = isBonus and (absMode - 1) or 0
    local map, steamID = game.GetMap(), client:SteamID()

    local index = SETSPAWN.Points and SETSPAWN.Points[map] and SETSPAWN.Points[map][steamID] and SETSPAWN.Points[map][steamID][bonusID]
    local usedCustomSpawn = false

    if index then 
        client:SetPos(index[1])
        client:SetEyeAngles(index[2])
        usedCustomSpawn = true
    elseif isBonus and Zones.Spawns["bStart"] and Zones.Spawns["bStart"][bonusID] then 
        client:SetPos(Zones:GetSpawnPoint(Zones.Spawns["bStart"][bonusID]))
    elseif not isBonus and Zones.Spawns["start"] then 
        client:SetPos(Zones:GetSpawnPoint(Zones.Spawns["start"]))
    end

    if not usedCustomSpawn and SpawnAngles[steamID] then 
        client:SetEyeAngles(SpawnAngles[steamID])
    end

    local spawnZoneType = isBonus and "bStart" or "start"

    client.spawnedOutside = not Zones:IsInside(client, spawnZoneType)

    if client.spawnedOutside then 
        client.inStartZone = false
        NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"InStartZone"}, {false})
    else
        client.inStartZone = true
        NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"InStartZone"}, {true})
    end

   if client.spawnedOutside then 
        client.running = false
        client.finished = false
        client.startTick = nil
        client.startOffset = 0
        client.blockStart = false

        client:SetNWBool("inPractice", true)
        TIMER:Disable(client)
    end
end

-------------------------------------------------
-- Player Load
-------------------------------------------------
function PLAYER:Load(client)
    -- Load SSJ
    SSJ:Init(client)

    -- Setup ranks and styles load saved style mode
    local savedStyle = tonumber(client:GetPData(PD_STYLE, TIMER:GetStyleID("Normal"))) or TIMER:GetStyleID("Normal")
    local savedMode = tonumber(client:GetPData(PD_MODE, 1)) or 1

    -- client int
    client.style = savedStyle
    client.mode = savedMode
    client.record = 0 
    client.brank = {} 
    client.points = {} 
    client.maxtrys = client.maxtrys or 0

    -- Is Bot?
    if client:IsBot() then 
        client.Temporary = true
        client.brank = {}
        client.points = {}

        client:SetMoveType(MOVETYPE_NONE)
        client:SetGravity(0)
        return
    end

    -- Apply movement now; load records and send the style after joining.
    self:ResetPlayerStyle(client)

    -- Get players country
    self:GetPlayerCountry(client)

    -- Start replay status
    BOT:CheckStatus()

    -- Start the Replay
    BOT:StartRecording(client)

    -- Sync
    TIMER:Monitor(client, true)
    client.SyncDisplay = ""

    -- Admin rank
    Admin:SetAdminRank(client)

    -- Whitelist
    WHITELIST:KickNonWhitelisted(client)

    -- VIP rank
    VIP:LoadVIPLevel(client)

    -- SSJTop & LJTop
    SSJTop:LoadSSJTop(client)
    LJTop:LoadLJTop(client)

    -- Paint
    Paint:PaintOnJoin(client)

    -- Multi Language
    client.lang = client:GetPData("jcs_lang", LANG.Default)

    -- Command mode preference
    client.ihatemain = client:GetPData("jcs_ihatemain", "0") == "1"

    -- Is muted?
    client.gagged = client:GetPData("is_gagged") == "1"
    client.muted = client:GetPData("is_muted") == "1"

    -- Telefix Mei
    client.TeleFix = { Enabled = false }

    -- Stop Sound
    client.soundscapeMode = tonumber(client:GetPData("soundscapeMode", 0)) or 0
    TIMER:ApplySoundscape(client, client.soundscapeMode)

    -- AFK
    client.MV = {LastActivity = ct(), Away = false}

    client:AddEFlags(EFL_NO_DAMAGE_FORCES)

    client.loadpending = true
    MV:SendMapList(client)
end

-------------------------------------------------
-- Player Load Style
-------------------------------------------------
function PLAYER:LoadStyle(client, style, mode)
    style = style or client.style or 1
    mode = mode or client.mode or 1

    client.style = style
    client.mode = mode

    -- Reset bonus notify when going back main
    if mode == 1 then 
        client.hasSeenBonusMessage = false
    end

    -- Apply style defaults
    self:ResetPlayerStyle(client, style)

    -- Load PB
    self:LoadBest(client)

    -- Restart the player
    Command:Restart(client)

    -- Update WRs again if mode changed
    TIMER:UpdateWRs(client)

    -- Sync again to client
    NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"style", "timescale"}, {style, client.timescale})
    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "mode", mode)

    -- Style chat info
    TIMER:Print(client, "Your style has been set to ", TC, TIMER:GetFullStateByStyleMode(style, mode), color_white, ".")

    -- Legit/Easy Scroll warning
    if style == 7 or style == 6 or style == 18 then 
        TIMER:Print(client, "Your airacceleration has been changed from ", TC, "1000", color_white, " to ", TC, "100", color_white, ".")
        TIMER:Print(client, "Using any form of scripts or scroll macros on this style is considered cheating, and will get you banned.")
    end

    -- Swift
    if style == 19 then 
        TIMER:Print(client, "Your airacceleration has been changed from ", TC, "1000", color_white, " to ", TC, "1500", color_white, ".")
    end

    -- Bonus notify only once
    if mode == 2 and not client.hasSeenBonusMessage then 
        client.hasSeenBonusMessage = true

        TIMER:Print(client, "To exit bonus do ", TC, client.ihatemain and "!r" or "!main", color_white, ".")
    end
end

-------------------------------------------------
-- Load Players Best Time cached
-------------------------------------------------
function PLAYER:LoadBest(client)
    if not Iv(client) or not client:IsPlayer() then return end 
    if not TIMER.FinishCacheReady or not TIMER.GlobalWRCacheReady then return end
    local style, mode = TIMER:GetStyle(client), TIMER:GetMode(client)
    local map, steamID = game.GetMap(), client:SteamID()

    -- Init personalbest table
    client.personalbest = client.personalbest or {}
    client.personalbest[mode] = client.personalbest[mode] or {}

    -- Practice skip
    local practiceID = self.GetStyleID and self:GetStyleID("practice") 
    if practiceID and style == practiceID then 
        local record = client.record or 0
        local wrCount = client.WRCount or 0

        NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"Record", "WRCount"}, {record, wrCount})

        return
    end

    -- Pull PB rank from FinishCache
    local c = TIMER.FinishCache and TIMER.FinishCache[map] and TIMER.FinishCache[map][style] and TIMER.FinishCache[map][style][mode]
    local record, rank = 0, 0
    if c then 
        -- Check player’s PB
        record = c.timesByUID and c.timesByUID[steamID] or 0

        if record > 0 then
            rank = TIMER:GetPlacement(c, record)
        end
    end

    client.record = record
    client.Placement = rank

    -- Scoreboard networking
    client:SetNWFloat("Record", record)
    client:SetNWInt("Placement", rank)

    -- Personal Best
    client.personalbest[mode][style] = {rank, record}
    NETWORK:StartNetworkMessage(false, "UpdateSingleVar", client, "personalbest", client.personalbest)

    local wrTable = (TIMER.GlobalWRs[steamID] and TIMER.GlobalWRs[steamID][style] and TIMER.GlobalWRs[steamID][style][mode]) or {}
    client.FirstPlaceTimes = wrTable
    client.WRCount = table.Count(wrTable)

    -- World Records count
    client:SetNWInt("WRs", client.WRCount)
end

-------------------------------------------------
-- Disconnect
-------------------------------------------------
function PLAYER:Disconnect(client)
    -- Functions to remove on leave
    BOT:CheckEndFrames(client)
    BOT:RemovePlayer(client)
    TIMER:RemovePlayer(client)
    Core.PlayerJumps[client] = nil
    Zones.Editor[client] = nil
    PATH:RemovePlayer(client)
    Paint:RemovePlayer(client)

    -- If this was the last player, we could save bot state here
    if #player.GetHumans() - 1 < 1 then 
        if BOT and BOT.SaveData then
            BOT:SaveData()
        end
    end

    -- Save Settings
    self:SaveAllSettings(client)

    -- Track player time on server
    self:PlayTimeLeave(client)

    -- Kill spectator view if they were spectating
    if client.Spectating then 
        TIMER:End(client, client:GetObserverTarget())
        client.Spectating = nil 
    end

    TIMER:FixSpectators(client)

    -- Map Voting
    if MV then 
        -- Dont bother if a vote is already underway
        if MV.VotePossible then return end

        local votes, required = MV:RecountVotes(client)

        if votes >= required and votes > 0 then
            MV:Start()
        end
    end

    -- Server Disconnect message
    GSV:Print(nil, SR, client:Nick(), CW, " (", SR, client:SteamID(), CW, ") has disconnected.")
end

-------------------------------------------------
-- Send Initial Client State
-------------------------------------------------
function PLAYER:SendJoinState(client)
    if not Iv(client) or not client.loadpending then return end

    -- A valid client and completed database caches are separate requirements.
    if not TIMER.FinishCacheReady or not TIMER.GlobalWRCacheReady or not TIMER.MapTiersReady then return end
    if not TIMER.BlacklistReady then return end
    if not Zones.Ready then return end

    client.loadpending = nil

    -- Check saved bonuses after the map's zones have loaded.
    local mode = client.mode
    local bonusID = ma(mode) - 1
    if bonusID > 0 and (not Zones.Spawns["bStart"] or not Zones.Spawns["bStart"][bonusID]) then
        mode = 1
    end

    -- The player has already spawned. Only correct a missing bonus/spawn.
    if mode ~= client.mode or client.spawnedOutside then
        client.mode = mode
        self:ZoneSpawnChecks(client)
    end

    self:LoadBest(client)
    TIMER:UpdateWRs(client)
    TIMER:SendRecordsToAll(client)
    NETWORK:StartNetworkMessage(false, "UpdateMultiVar", client, {"style", "mode"}, {client.style, client.mode})
    self:LoadPlayerPointsAndRanks(client)
    self:LoadSettings(client)

    local maxStages = Zones:GetMaxStages() or 0

    NETWORK:StartNetworkMessage(client, "UpdateLang", client.lang)
	NETWORK:StartNetworkMessage(client, "zones.avaliable", TIMER.modes)
    NETWORK:StartNetworkMessage(client, "UpdateSingleVar", client, "maxStages", maxStages)

    client:SetNWBool("segmented", TIMER:IsSegmentedMode(client))

    if TIMER:IsSegmentedMode(client) then 
        UI:SendToClient(client, "checkpoints")
    end

    local players = player.GetAll()
    for i = 1, #players do 
        local other = players[i]
        if not Iv(other) then continue end
        local time = other.time or false
        if not other:IsBot() then
            time = false
            if other.running and other.startTick then
                time = TIMER:GetTime(other)
            end
        end

        NETWORK:StartNetworkMessage(client, "UpdateMultiVar", other, {"style", "mode", "speed", "timescale", "points", "brank", "time", "finished", "personalbest", "InStartZone"}, {other.style or 1, other.mode or 1, other.speed or 1, TIMER:GetTimeScale(other), other.points or {}, other.brank or {}, time, other.finished or false, other.personalbest or {}, other.inStartZone or false})
        NETWORK:StartNetworkMessage(client, "admin", "rank", other, other.rank or "user")
    end

    local tier = TIMER:GetMapTier(game.GetMap())

    -- All Map Tiers
	NETWORK:StartNetworkMessage(client, "MapTierSync", tier)

    -- Join messages and lists
    TIMER:NotifysPlayer(client)
    TIMER:SendRequestList(client)
    PATH:PathOnJoin(client)

    -- Zone Cache
    Zones:SendZoneCache(client)

    -- Load Bot Info
	BOT:SendAllReplayInfo(client)

    -- Bot UID
    for _, bot in pairs(BOT.Bots or {}) do 
        if IsValid(bot) then 
            NETWORK:StartNetworkMessage(client, "UpdateSingleVar", bot, "uid", bot.uid)
        end
    end
end
