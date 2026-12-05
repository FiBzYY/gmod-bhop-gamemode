--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/sv_bot.lua
		desc: replay module records and plays player movements.
---------------------------------------------------------------------------]]

-----------------------------
-- Simple names?
-----------------------------
CreateConVar("bhop_replay_simplenames", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enable or disable simplified BOT replay names")

-----------------------------
-- Cache
-----------------------------
local ct, st, Iv, MOVETYPE_NONE = CurTime, SysTime, IsValid, MOVETYPE_NONE
local BOT_SPEED, BOT_STATUS, BOT_TIME, BOT_SKIP = 1, 2, 3, 4
local ba, ma = bit.band, math.abs
local replayButtons = bit.bnot(bit.bor(IN_ATTACK, IN_ATTACK2, IN_RELOAD))
local os_time, os_date = os.time, os.date
local player_GetHumans = player.GetHumans
local WR_DIFF_INTERVAL = engine.TickInterval() * 2
local WR_SEARCH_BACK, WR_SEARCH_AHEAD = 8, 64
local WR_TELEPORT_DIST_SQR = 1024 * 1024

local function GetReplayFOV(value)
    value = tonumber(value) or 0
    return value > 0 and math.Clamp(value, 1, 179) or 100
end

-----------------------------
-- Core Bot Table
-----------------------------
BOT = BOT or {
    BotPlayer = {},
    BotFrame = {},
    BotFrames = {},
    BotData = {},
    BotInfo = {},
    Players = {},
    Active = {},
    Recording = {},
    Frame = {},
    StartedFrame = {},
    EndedFrame = {},
    RecordingFinished = {},
    RecordingFinishedData = {},
    ReplayAngleBridgeTime = 0.05,
    ReplayAngleBridges = {},
    PendingStrips = {},
    PausedBots = {},
    ForceNextFrame = {},
    BotDirection = {},
    FrameOverrides = {},
    BotSpeed = {},
    PausedBotsNow = {},
    Bots = {},
    LastWRDiffSend = {},
    WRProgress = {}
}

-----------------------------
-- Bot Types
-----------------------------
local BotType = { Main = 1, Multi = 2 }

-----------------------------
-- Setup BOT System
-----------------------------
function BOT:Setup()
    self.BotPlayer = {}
    self.BotFrame = {}
    self.BotFrames = {}
    self.BotData = {}
    self.BotInfo = {}
    self.Players = {}
    self.Active = {}
    self.Recording = {}
    self.Frame = {}
    self.StartedFrame = {}
    self.EndedFrame = {}
    self.RecordingFinished = {}
    self.RecordingFinishedData = {}
    self.ReplayAngleBridges = {}
    self.PendingStrips = {}
    self.PausedBots = {}
    self.PerStyle = {}
    self.Bots = {}
    self.LastWRDiffSend = {}
    self.WRProgress = {}

    self:LoadData()
end

function BOT:SendWRDiff(client, recipient)
    if not Iv(client) then return end

    local recipients = recipient
    if not recipients then
        recipients = {client}
        for _, spectator in ipairs(client.Watchers or {}) do
            if Iv(spectator) then
                recipients[#recipients + 1] = spectator
            end
        end
    end

    NETWORK:StartNetworkMessage(recipients, "WRDiff", client, self.LastWRDiffSend[client] or 0)
end

function BOT:ResetWRProgress(client, notify)
    if not Iv(client) then return end

    self.LastWRDiffSend = self.LastWRDiffSend or {}
    self.WRProgress = self.WRProgress or {}
    self.LastWRDiffSend[client] = notify and 0 or nil
    self.WRProgress[client] = nil

    if notify then
        self:SendWRDiff(client)
    end
end

function BOT:RemovePlayer(client)
    local key = self.BotPlayer and self.BotPlayer[client]
    if key and self.Bots[key] == client then self.Bots[key] = nil end
    for _, name in ipairs({"Recording", "Frame", "StartedFrame", "EndedFrame", "Players", "Active",
        "RecordingFinished", "RecordingFinishedData", "ReplayAngleBridges", "PendingStrips",
        "LastWRDiffSend", "WRProgress", "PausedBots", "PausedBotsNow", "ForceNextFrame", "BotPlayer"}) do
        if self[name] then self[name][client] = nil end
    end
end

-----------------------------
-- Start Recording
-----------------------------
function BOT:StartRecording(client)
    local isPractice = client:GetNWBool("inPractice", false)
    if isPractice then return end

    self:CheckEndFrames(client)
    self:ResetWRProgress(client)

    self.Recording[client] = {{}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}}
    client.lastLandingFrame = nil
    client.wasReplayGround = nil

    for i = 1, 2 do 
        for j = 1, 15 do
            self.Recording[client][j][i] = 0
        end
    end

    self.Players[client] = true
    self.Active[client] = true
    self.Frame[client] = 1
    self.StartedFrame[client] = 1
    self.ReplayAngleBridges = self.ReplayAngleBridges or {}
    self.ReplayAngleBridges[client] = nil
end

-----------------------------
-- Stop Recording
-----------------------------
function BOT:StopRecording(client, time, record)
    if not Iv(client) or not time then return end 
    if TIMER:IsBlacklisted(client) then return end

    -- A finish can happen before the delayed checkpoint strip expires.
    -- Commit it first so the saved replay uses the rebased branch.
    self:CommitPendingStrip(client)
    self:FinishReplayAngleBridge(client)

    if not self.Recording[client] or self.Frame[client] <= 1 then return end 
    if record and record ~= 0 and record < time then return end 

    local tempStyle = client.style or 1
    local tempMode = client.mode or 1
    local key = tempStyle .. "_" .. tempMode

    local oldTime = self.BotInfo[key] and self.BotInfo[key].Time or 0

    local isPractice = client:GetNWBool("inPractice", false)
    if isPractice then return end

    -- Don't save if old time exists and new time is slower or same
    if oldTime > 0 and time >= oldTime then return end 

    local endFrame = math.max(self.Frame[client] - 1, 1)
    local runStartFrame = math.Clamp(self.StartedFrame[client] or 1, 1, endFrame)
    local preFrames = 150
    local replayStartFrame = math.max(runStartFrame - preFrames, 1)
    local finishedRecording = { {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {} }

    -- Build a standalone replay containing only this completed run. The live
    -- recording remains untouched so segmented checkpoints can still rewind it.
    for channel = 1, #finishedRecording do
        local source = self.Recording[client][channel]
        local target = finishedRecording[channel]

        if source then
            local targetFrame = 1
            for sourceFrame = replayStartFrame, endFrame do
                target[targetFrame] = source[sourceFrame]
                targetFrame = targetFrame + 1
            end
        end
    end

    self.RecordingFinished[client] = key
    self.RecordingFinishedData[client] = finishedRecording
    self.EndedFrame[client] = endFrame

    self.BotInfo[key] = {
        Name = client:Name(),
        Time = time,
        FOV = GetReplayFOV(client:GetInfoNum("bhop_fov", 0)),
        Style = tempStyle,
        Mode = tempMode,
        SteamID = client:SteamID(),
        Date = os_date("%Y-%m-%d %H:%M:%S", os_time()),
        Saved = false,
        Start = ct(),
        -- Keep the recording scale with its bounds; old replays default to 1.
        Frame = {runStartFrame - replayStartFrame + 1, endFrame - replayStartFrame + 1, TIMER:GetTimeScale(client)}
    }

    self:CheckEndFrames(client)
end

-----------------------------
-- Mark Run Start
-----------------------------
function BOT:MarkRunStart(client)
    -- Joining or spawning outside the start zone enables practice before the
    -- initial recording can begin. Start the missing buffer once the player
    -- reaches a valid run start so their first completion still has a replay.
    if not self.Recording[client] then
        self:StartRecording(client)
    end

    if not self.Recording[client] or not self.Frame[client] then return end

    local isPractice = client:GetNWBool("inPractice", false)
    if isPractice then return end

    -- Do not compact or renumber the live recording here. Segmented
    -- checkpoints store absolute frame positions and must remain valid.
    self.StartedFrame[client] = self.Frame[client]
    self:ResetWRProgress(client, true)
end

-- Backwards-compatible name for callers outside this gamemode.
BOT.TrimRecording = BOT.MarkRunStart

-----------------------------
-- Check End Frames
-----------------------------
function BOT:CheckEndFrames(client)
    local key = self.RecordingFinished[client]
    if not key then return end 
    local finishedRecording = self.RecordingFinishedData[client]
    if not finishedRecording or not finishedRecording[1] then return end 

    self.BotData[key] = finishedRecording
    if PATH.ReplayCache then PATH.ReplayCache[key] = nil end
    self.BotFrame[key] = 1
    self.BotFrames[key] = #self.BotData[key][1]

    self:SetMultiBot(key)

    for _, target in ipairs(player.GetHumans()) do 
        if PATH.clientenabled[target] then 
            local style = PATH.clientstyle[target] or target.style or 1
            local mode = PATH.clientmode[target] or target.mode or 1

            if style == self.BotInfo[key].Style and mode == self.BotInfo[key].Mode then 
                UpdateClientPath(target)
            end
        end
    end

    local isPractice = client:GetNWBool("inPractice", false)
    if isPractice then return end

    self.RecordingFinished[client] = nil
    self.RecordingFinishedData[client] = nil

    if not TIMER:IsSegmentedMode(client) then 
        self.Recording[client] = nil
        self.Frame[client] = 0
        client.lastLandingFrame = nil
        client.wasReplayGround = nil
    end
end

-----------------------------
-- Load Data MySQL
-----------------------------
function BOT:LoadData()
    local mapName = game.GetMap()

    -- Create replay folder if it doesn't exist.
    -- This is safe to call multiple times.
    if not file.Exists("bhop/replays", "DATA") then 
        file.CreateDir("bhop/replays")
    end

    SQL:Start("SELECT * FROM bhop_replays WHERE map = " .. SQL:Escape(mapName) .. " ORDER BY style ASC, mode ASC", function(results)
        if not results or #results == 0 then return end

        for _, Info in ipairs(results) do 
            local style = tonumber(Info["style"]) or 1
            local mode = tonumber(Info["mode"]) or 1
            local key = style .. "_" .. mode

            local name = "bhop/replays/bot_" .. mapName
            if style ~= TIMER:GetStyleID("Normal") or mode ~= 1 then
                name = name .. "_" .. style .. "_" .. mode .. ".txt"
            else
                name = name .. ".txt"
            end

            local rawData = file.Read(name, "DATA")
            if not rawData or rawData == "" then continue end 

            local runData = util.Decompress(rawData)
            if not runData then continue end 

            local dataTable = util.JSONToTable(runData)
            if not dataTable then continue end 

            self.BotData[key] = dataTable

            if #self.BotData[key] > 1 then 
	            self.BotFrame[key] = 1
	            self.BotFrames[key] = #self.BotData[key][1]
            end

            local tempFrame = {0, self.BotFrames[key]}
            if Info["frame"] then 
                local convFrame = util.JSONToTable(Info["frame"])
                if convFrame then
                    tempFrame = {convFrame[1], convFrame[2], tonumber(convFrame[3]) or 1}
                end
            end

            self.BotInfo[key] = {
                Name = Info["player"],
                Time = tonumber(Info["time"]),
                FOV = GetReplayFOV(Info["fov"]),
                Style = style,
                Mode = mode,
                SteamID = Info["steam"],
                Date = Info["date"],
                Saved = true,
                Start = ct(),
                CompletedRun = true,
                Frame = tempFrame
            }
        end
    end)
end

-----------------------------
-- Clear Style
-----------------------------
function BOT:ClearStyle(key)
    if PATH.ReplayCache then PATH.ReplayCache[key] = nil end
    self.BotFrame[key] = nil
    self.BotFrames[key] = nil
    self.BotData[key] = nil
    self.BotInfo[key] = nil
end

-----------------------------
-- Remove a Replay
-----------------------------
function BOT:RemoveReplay(style, mode, info, callback)
    local key = style .. "_" .. mode
    if self.Saving or self.RemovingReplay then
        return callback(false, "command_replays_busy")
    end
    if self.BotInfo[key] ~= info then
        return callback(false, "command_replay_stale")
    end

    self.RemovingReplay = key
    local name = "bhop/replays/bot_" .. game.GetMap()
    if style ~= TIMER:GetStyleID("Normal") or mode ~= 1 then
        name = name .. "_" .. style .. "_" .. mode
    end

    -- The saved slot may still belong to an older WR than the loaded replay.
    local where = "map = " .. SQL:Escape(game.GetMap()) .. " AND style = " .. style .. " AND mode = " .. mode
    SQL:Start("DELETE FROM bhop_replays WHERE " .. where, function()
        local removed = true
        for _, path in ipairs({name .. ".txt", name .. "_pending.txt"}) do
            if file.Exists(path, "DATA") and not file.Delete(path) then removed = false end
        end

        -- A new finish can replace the replay while SQL is running.
        if self.BotInfo[key] == info then
            self:ClearStyle(key)
            self.PausedBots[key] = nil
            self.FrameOverrides[key] = nil
            self.BotDirection[key] = nil
            self.BotSpeed[key] = nil

            for client, replay in pairs(self.RecordingFinished) do
                if replay == key then
                    self.RecordingFinished[client] = nil
                    self.RecordingFinishedData[client] = nil
                end
            end

            -- Keep the entity assigned to an empty slot so the next WR can fill it.
            self.BotInfo[key] = {Style = style, Mode = mode, Time = 0, Saved = true, Waiting = true, Frame = {0, 0}}
            self.BotData[key] = {{}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}}
            self.BotFrames[key] = 0
            self.BotFrame[key] = 1
            self.PerStyle[key] = nil
            for client, replay in pairs(self.BotPlayer) do
                if replay == key and Iv(client) then
                    self.PausedBots[client] = nil
                    self.PausedBotsNow[client] = nil
                    self.ForceNextFrame[client] = nil
                    self:ResetReplayStats(client)
                    self:SetInfo(client, key, true)
                    if Movement and Movement.ResetSpectatorInput then
                        Movement:ResetSpectatorInput(client, 0, self:GetReplayWatchers(client))
                    end
                end
            end

            for _, client in ipairs(player_GetHumans()) do
                if client.style == style and client.mode == mode then self:ResetWRProgress(client, true) end
                if PATH.clientenabled[client] and (PATH.clientstyle[client] or client.style or 1) == style
                    and (PATH.clientmode[client] or client.mode or 1) == mode then
                    UpdateClientPath(client)
                end
            end
        end

        self.RemovingReplay = nil
        callback(true, not removed and "command_replay_file_failed" or nil)
    end, function()
        self.RemovingReplay = nil
        callback(false, "command_replay_database_failed")
    end)
end

-----------------------------
-- Set Multi Bot
-----------------------------
function BOT:SetMultiBot(key)
    local info = self.BotInfo[key]
    if not info then return end 

    local normalStyleID = TIMER:GetStyleID("Normal")
    local isNormal = info.Style == normalStyleID and info.Mode == 1
    local target = nil

    for _, bot in pairs(player.GetBots()) do 
        local matchesNormal = isNormal and bot.Style == normalStyleID and (bot.Mode or 1) == 1
        local matchesBonus = not isNormal and (bot.Style ~= normalStyleID or (bot.Mode or 1) ~= 1)

        if (matchesNormal or matchesBonus) and not bot.Temporary then 
            target = bot
            break
        end
    end

    if Iv(target) then 
        target.Style = info.Style
        target.Mode = info.Mode
        self:SetInfo(target, key, true)
        self.BotFrame[key] = 1
        self.BotInfo[key].CompletedRun = nil
        self.BotPlayer[target] = key
        self:NotifyRestart(key)
    else
        self:Spawn(not isNormal, key)
    end
end

-----------------------------
-- Spawn Bot
-----------------------------
function BOT:Spawn(multi, key, none)
    key = multi and key or "1_1"

    if not self.BotInfo[key] then 
        local style = tonumber(string.Explode("_", key)[1]) or 1
        local mode = tonumber(string.Explode("_", key)[2]) or 1

        self.BotInfo[key] = {
            Name = nil,
            Time = 0,
            Style = style,
            Mode = mode,
            SteamID = "",
            Date = "",
            Saved = false,
            Start = nil,
            Waiting = true,
            Frame = {0, 0}
        }

        self.BotData[key] = { {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {} }
        self.BotFrames[key] = 0
        self.BotFrame[key] = 1
    end

    for _, bot in pairs(player.GetBots()) do 
        if bot.Temporary then
            self:InitializeBot(bot, key)
            return true
        end
    end

    if #player.GetBots() < 2 then 
        self:CreateBot(multi, key, none)
    end
end

-----------------------------
-- Initialize Bot
-----------------------------
function BOT:InitializeBot(bot, key)
    if not Iv(bot) then return end 

    local info = self.BotInfo[key]
    if not info then return end 

    local style = info.Style or 1
    local mode = info.Mode or 1

    bot:SetMoveType(MOVETYPE_NONE)
	bot:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    bot:SetGravity(0)
    bot.Temporary = nil

    bot.Style = style
    bot.Mode = mode
    bot.ReplayKey = key
    BOT.Bots[key] = bot

    self:SetInfo(bot, key, true)

    bot.uid = (mode == 1 and style == TIMER:GetStyleID("Normal")) and 1 or 2

    self:NotifyRestart(key)
end

-----------------------------
-- Display Bot Info
-----------------------------
function BOT:DisplayBotInfo(replay)
    local info = self.BotInfo[replay]
    if info then 
        local name = info.Name or "Unknown"
        local time = info.Time or "No Time Recorded"
    end
end

-----------------------------
-- Shortens a Name
-----------------------------
local function ShortenName(name, maxLength)
    if string.len(name) > maxLength then 
        return string.sub(name, 1, maxLength - 3)
    else
        return name
    end
end

-----------------------------
-- Create Bots
-----------------------------
function BOT:CreateBot(multi, replay, bNone)
    local botType = multi and BotType.Multi or BotType.Main
    local info = self.BotInfo[replay]

    local maxNameLength = 10
    local displayName = nil

    local useSimplifiedNames = GetConVar("bhop_replay_simplenames"):GetBool()

    if info ~= nil and not useSimplifiedNames then 
        local formattedTime = info.Time
        local shortName = ShortenName(info.Name, maxNameLength)
        if botType == BotType.Main then 
            displayName = "Normal: " .. shortName .. " - " .. formattedTime
        elseif botType == BotType.Multi then 
            displayName = "Multi-Style: " .. shortName .. " - " .. formattedTime
        end
    else
        if botType == BotType.Main then 
            if useSimplifiedNames then 
                displayName = "Normal Replay"
            else
                displayName = "Normal Replay: No Record"
            end
        elseif botType == BotType.Multi then 
            if useSimplifiedNames then 
                displayName = "Multi-Style Replay"
            else
                displayName = "Multi-Style Replay: No Record"
            end
        end
    end

    player.CreateNextBot(displayName) 
    self:Spawn(multi, replay)
end

-----------------------------
-- Check Bot Status
-----------------------------
function BOT:CheckStatus()
    if self.IsStatusCheck then return true end 
    self.IsStatusCheck = true

    local hasNormal, hasMulti = false, false

    for _, bot in pairs(player.GetBots()) do 
        if bot.Style == TIMER:GetStyleID("Normal") and (bot.Mode or 1) == 1 then
            hasNormal = true
        else
            hasMulti = true
        end
    end

    -- Always spawn normal bot --
    if not hasNormal then 
        self:Spawn(false, "1_1")
    end

    -- Multi-Style bot check --
    if not hasMulti then 
        local multiKey = nil
        for key, info in pairs(self.BotInfo) do
            if info.Style ~= TIMER:GetStyleID("Normal") or info.Mode ~= 1 then
                multiKey = key
                break
            end
        end

        if not multiKey then 
            multiKey = "2_3"
        end

        self:Spawn(true, multiKey)
    end

    self.IsStatusCheck = nil
end

-----------------------------
-- Save Data
-----------------------------

function BOT:SaveData(callback)
    if self.RemovingReplay then
        if isfunction(callback) then callback(false) end
        return
    end

    self.SaveCallbacks = self.SaveCallbacks or {}
    if isfunction(callback) then self.SaveCallbacks[#self.SaveCallbacks + 1] = callback end
    if self.Saving then return end
    self.Saving = true

    local startTime = SysTime()
    local savedCount = 0
    local mapName = game.GetMap()

    local function finish(success)
        self.Saving = nil

        local duration = SysTime() - startTime
        local formattedDuration = string.format("%.3f", duration)
        local secondsWord = (math.floor(duration) == 1) and "second" or "seconds"

        if savedCount > 0 then
            TIMER:Print(nil, color_white, "Replays will now be saved, a short period of lag may occur.")
            TIMER:Print(nil, "A total of ", UTIL.Colour["Timer"], tostring(savedCount), color_white, " replays have been saved in ", UTIL.Colour["Timer"], formattedDuration, color_white, " " .. secondsWord .. ".")
        end

        local callbacks = self.SaveCallbacks
        self.SaveCallbacks = {}
        for _, pending in ipairs(callbacks) do pending(success) end
    end

    local function saveNext()
        local key, info, data
        for replay, recording in pairs(self.BotData) do
            local current = self.BotInfo[replay]
            if current and not current.Saved and recording[1] and #recording[1] > 0 then
                key, info, data = replay, current, recording
                break
            end
        end

        if not key then return finish(true) end

        local style, mode = info.Style or 1, info.Mode or 1
        local fileName = "bhop/replays/bot_" .. mapName

        if style ~= TIMER:GetStyleID("Normal") or mode ~= 1 then
            fileName = fileName .. "_" .. style .. "_" .. mode
        end

        local fullPath, pendingPath = fileName .. ".txt", fileName .. "_pending.txt"
        local json = util.TableToJSON(data)
        local compressed = json and util.Compress(json)
        if not compressed then return finish(false) end

        file.Write(pendingPath, compressed)

        if file.Read(pendingPath, "DATA") ~= compressed then return finish(false) end

        local map, name = SQL:Escape(mapName), SQL:Escape(info.Name)
        local steam, date = SQL:Escape(info.SteamID), SQL:Escape(info.Date or os_date("%Y-%m-%d %H:%M:%S"))
        local frames = SQL:Escape(util.TableToJSON(info.Frame))
        local fov = GetReplayFOV(info.FOV)
        local where = "map = " .. map .. " AND style = " .. style .. " AND mode = " .. mode

        local function saved()
            if file.Exists(fullPath, "DATA") then
                local version = 1

                while file.Exists(fileName .. "_v" .. version .. ".txt", "DATA") do version = version + 1 end
                local existing = file.Read(fullPath, "DATA")
                local backup = fileName .. "_v" .. version .. ".txt"

                if not existing then return finish(false) end

                file.Write(backup, existing)

                if file.Read(backup, "DATA") ~= existing then return finish(false) end
            end

            file.Write(fullPath, compressed)

            if file.Read(fullPath, "DATA") ~= compressed then return finish(false) end

            file.Delete(pendingPath)

            -- A newer WR owns another info table and must remain unsaved.
            info.Saved = true
            savedCount = savedCount + 1
            saveNext()
        end

        local function failed()
            finish(false)
        end
        SQL:Start("SELECT time FROM bhop_replays WHERE " .. where, function(rows)
            local query
            if rows and rows[1] then
                query = "UPDATE bhop_replays SET player = " .. name .. ", time = " .. info.Time ..
                    ", steam = " .. steam .. ", date = " .. date .. ", frame = " .. frames .. ", fov = " .. fov .. " WHERE " .. where
            else
                query = "INSERT INTO bhop_replays (map, player, time, style, mode, steam, date, frame, fov) VALUES (" ..
                    map .. ", " .. name .. ", " .. info.Time .. ", " .. style .. ", " .. mode .. ", " ..
                    steam .. ", " .. date .. ", " .. frames .. ", " .. fov .. ")"
            end
            SQL:Start(query, saved, failed)
        end, failed)
    end
    saveNext()
end

-----------------------------
-- Count Players
-----------------------------
function BOT:CountPlayers()
    local count = 0

    for d, b in pairs(self.Players) do 
        if d and b and Iv(d) and d:IsPlayer() then 
            count = count + 1
        else
            self.Players[d] = nil
        end
    end

    return count
end

-----------------------------
-- Get Multi-Style
-----------------------------
function BOT:GetMultiStyle()
	local normalStyle = TIMER:GetStyleID("Normal")

	-- BotPlayer is the authoritative replay assignment. Using it here avoids a
	-- short window where the entity's Style/Mode fields and replay key disagree.
	for bot, key in pairs(self.BotPlayer) do
		if Iv(bot) and bot:IsBot() and not bot.Temporary then
			local info = self.BotInfo[key]
			local style = info and info.Style or bot.Style
			local mode = info and info.Mode or bot.Mode or 1

			if style and (style ~= normalStyle or mode ~= 1) then
				return key, bot
			end
		end
	end

	-- Fallback for bots that have spawned but have not been assigned yet.
	for _, bot in pairs(player.GetBots()) do
		local style = bot.Style
		local mode = bot.Mode or 1

		if bot:IsBot() and style and (style ~= normalStyle or mode ~= 1) then
			return style .. "_" .. mode, bot
		end
	end

	return nil
end

-----------------------------
-- Bot Style Name
-----------------------------
function TIMER:StyleName(id)
	local data = self.StyleInfo[id]
	return data and data.displayName or "Unknown"
end

-----------------------------
-- Change Multi Bot
-----------------------------
function BOT:ChangeMultiBot(style, mode)
	style = tonumber(style)
	mode = tonumber(mode)

	if not style or not mode or not TIMER:IsValidStyle(style) then return "Invalid" end
	if style == TIMER:GetStyleID("Normal") and mode == 1 then return "Exclude" end

	local current, client = self:GetMultiStyle()
	if not current then return "None" end

	local key = style .. "_" .. mode
	if current == key then return "Same" end

	local info = self.BotInfo[key]
	local data = self.BotData[key]
	local frames = self.BotFrames[key]
	if not info or not data or not data[1] or not frames or frames < 1 then
		return "Error"
	end

	if not Iv(client) then return "NoBot" end

	-- A loaded replay is ready to use immediately. CompletedRun only describes
	-- whether that replay has reached its end during playback; requiring it here
	-- made each inactive replay impossible to select again.
	self.BotFrame[key] = 1
	self.PausedBots[key] = nil
	self.FrameOverrides[key] = nil
	self.BotDirection[key] = nil
	self.BotSpeed[key] = nil

	info.Start = nil
	info.Waiting = true
	info.BotCooldown = nil
	info.CompletedRun = nil

	client.style = style
	client.mode = mode
	client.Style = style
	client.Mode = mode
	client.ReplayKey = key

	self.BotPlayer[client] = key
	BOT:SetInfo(client, key, true)

	return "The replay is now replaying " .. (info.Name or "Unknown") .. "'s " .. TIMER:StyleName(style) .. " run."
end

-----------------------------
-- Replay Select Menu
-- Fix problem with "Replay hasn't completed a full run yet."
-----------------------------
UI:AddListener("replayselect", function(client, data)
	local mode = tonumber(data[1])
	local style = tonumber(data[2])
	if not mode or not style then
		UTIL:Print(client, "Replay", "Invalid replay selected.")
		return
	end

	local current = BOT:GetMultiStyle()
	local expectedKey = style .. "_" .. mode

	if current == expectedKey then 
		UTIL:Print(client, "Replay", "You're already watching that style.")
		return
	end

	local result = BOT:ChangeMultiBot(style, mode)

	if result == "None" then
		UTIL:Print(client, "Replay", "No Multi-Style Replay found.")
	elseif result == "Invalid" then
		UTIL:Print(client, "Replay", "Invalid style selected.")
	elseif result == "Exclude" then
		UTIL:Print(client, "Replay", "Normal style is excluded for this action.")
	elseif result == "Same" then
		UTIL:Print(client, "Replay", "Already showing that style.")
	elseif result == "NoBot" then
		UTIL:Print(client, "Replay", "Couldn't locate bot for replay.")
	elseif result == "Error" then
		UTIL:Print(client, "Replay", "That replay is not available. Try again.")
	elseif not result then
		UTIL:Print(client, "Replay", "The replay could not be changed. Try again.")
	else
		UTIL:Print(client, "Replay", result)
	end
end)

-----------------------------
-- Get Multi Bots
-----------------------------
function BOT:GetMultiBots()
	local tabStyles = {}
	for style, data in pairs(self.BotData) do 
		if style ~= TIMER:GetStyleID("Normal") then 
			local styleName = TIMER:StyleName(style)
			table.insert(tabStyles, styleName)
		end
	end

	return tabStyles
end

-----------------------------
-- Bot Exists?
-----------------------------
function BOT:Exists(replay)
    return self.BotFrame[replay] and self.BotFrames[replay] and self.BotInfo[replay].Start
end

-----------------------------
-- Notify players watching a replay bot
-----------------------------
function BOT:GetReplayWatchers(client)
    local watchers = {}

    for _, spectator in ipairs(player_GetHumans()) do
        local mode = spectator.SpectateType and TIMER.Modes[spectator.SpectateType] or spectator:GetObserverMode()
        local watching = spectator:GetObserverTarget() == client or spectator.SpectateTarget == client

        if watching and (mode == OBS_MODE_IN_EYE or mode == OBS_MODE_CHASE) then
            watchers[#watchers + 1] = spectator
        end
    end

    return watchers
end

function BOT:SendReplayJumps(client, recipients)
    if not Iv(client) then return end

    recipients = recipients or self:GetReplayWatchers(client)
    if istable(recipients) and #recipients == 0 then return end

    NETWORK:StartNetworkMessage(recipients, "UpdateSingleVar", client, "jumps", client.jumps or 0)
end

-----------------------------
-- Has Replay
-----------------------------
function BOT:HasReplay(replay)
    local info = self.BotInfo[replay]
    local data = self.BotData[replay]
    local frames = tonumber(self.BotFrames[replay]) or 0

    return info and (tonumber(info.Time) or 0) > 0 and frames > 0 and data and data[1] and data[1][1] ~= nil
end

-----------------------------
-- Get Replay Bounds
-----------------------------
function BOT:GetReplayBounds(replay)
    local info = self.BotInfo[replay]
    local data = self.BotData[replay]
    local totalFrames = math.min(tonumber(self.BotFrames[replay]) or 0, data and data[1] and #data[1] or 0)
    if not info or totalFrames < 1 then return end

    local startFrame = math.Clamp(math.floor(tonumber(info.Frame and info.Frame[1]) or 1), 1, totalFrames)
    local endFrame = math.Clamp(math.floor(tonumber(info.Frame and info.Frame[2]) or totalFrames), startFrame, totalFrames)
    return startFrame, endFrame, totalFrames
end

-----------------------------
-- Get Replay Frame Time
-----------------------------
function BOT:GetReplayFrameTime(replay, frame)
    local info = self.BotInfo[replay]
    local data = self.BotData[replay]
    local startFrame, endFrame, totalFrames = self:GetReplayBounds(replay)
    if not info or not data or not totalFrames then return 0 end

    frame = math.Clamp(math.floor(tonumber(frame) or 1), 1, totalFrames)

    local replayTime = math.max(tonumber(info.Time) or 0, 0)
    local times = data[15]
    local hasRecordedTime = times and (tonumber(times[endFrame]) or 0) > 0

    if hasRecordedTime then
        return math.Clamp(tonumber(times[frame]) or 0, 0, replayTime)
    end

    if frame <= startFrame or endFrame <= startFrame then return 0 end

    local progress = (frame - startFrame) / (endFrame - startFrame)
    return math.Clamp(progress * replayTime, 0, replayTime)
end

-----------------------------
-- Get Replay Frame From Time
-----------------------------
function BOT:GetReplayFrameFromTime(replay, seconds)
    local info = self.BotInfo[replay]
    local data = self.BotData[replay]
    local startFrame, endFrame = self:GetReplayBounds(replay)
    if not info or not data or not startFrame then return end

    local replayTime = math.max(tonumber(info.Time) or 0, 0)
    local target = math.Clamp(tonumber(seconds) or 0, 0, replayTime)
    local times = data[15]
    local hasRecordedTime = times and (tonumber(times[endFrame]) or 0) > 0

    if not hasRecordedTime then
        if replayTime <= 0 then return startFrame end
        return math.Clamp(math.floor(startFrame + ((endFrame - startFrame) * (target / replayTime)) + 0.5), startFrame, endFrame)
    end

    local low, high = startFrame, endFrame
    while low < high do 
        local middle = math.floor((low + high) / 2)
        local frameTime = tonumber(times[middle]) or 0

        if frameTime < target then
            low = middle + 1
        else
            high = middle
        end
    end

    local frame = low
    local previous = math.max(frame - 1, startFrame)
    local frameDiff = math.abs((tonumber(times[frame]) or 0) - target)
    local previousDiff = math.abs((tonumber(times[previous]) or 0) - target)

    return previousDiff < frameDiff and previous or frame
end

-----------------------------
-- Get Replay Rate
-----------------------------
function BOT:GetReplayRate(replay)
    local rate = tonumber(self.BotSpeed[replay]) or 1
    return rate ~= 0 and rate or 1
end

-----------------------------
-- Sync Replay Clock
-----------------------------
function BOT:SyncReplayClock(replay, frame, paused, recipients)
    local client = self:GetPlayer(replay)
    local info = self.BotInfo[replay]

    if not Iv(client) or not info or not self:HasReplay(replay) then
        if Iv(client) then
            NETWORK:StartNetworkMessage(recipients, "UpdateMultiVar", client, {"time", "finished", "replayelapsed", "speed", "status"}, {false, false, false, 1, true})
        end

        return 0
    end

    local startFrame, _, totalFrames = self:GetReplayBounds(replay)
    frame = math.Clamp(math.floor(tonumber(frame) or self.BotFrame[replay] or 1), 1, totalFrames)

    if paused == nil then
        paused = self.PausedBots[replay] or self.PausedBots[client] or false
    end

    local elapsed = self:GetReplayFrameTime(replay, frame)
    local rate = self:GetReplayRate(replay)
    local active = frame >= startFrame
    local finished = false
    local networkTime = active and elapsed or false

    if info.BotCooldown then
        elapsed = math.max(tonumber(info.Time) or elapsed, 0)
        networkTime = false
        finished = elapsed
    end

    info.Start = active and (ct() - elapsed) or nil

    NETWORK:StartNetworkMessage(recipients, "UpdateMultiVar", client, {"time", "finished", "replayelapsed", "speed", "status"}, {networkTime, finished, elapsed, rate, paused and true or false})

    return elapsed
end

-----------------------------
-- Set Replay Frame
-----------------------------
function BOT:SetReplayFrame(replay, frame)
    local info = self.BotInfo[replay]
    local _, _, totalFrames = self:GetReplayBounds(replay)
    if not info or not totalFrames then return end

    frame = math.Clamp(math.floor(tonumber(frame) or 1), 1, totalFrames)

    self.BotFrame[replay] = frame
    self.FrameOverrides[replay] = {frame = frame, ticks = 2}

    info.BotCooldown = nil
    info.CompletedRun = nil

    local client = self:GetPlayer(replay)
    local paused = self.PausedBots[replay] or (Iv(client) and self.PausedBots[client]) or false

    self:SyncReplayClock(replay, frame, paused)

    return frame
end

-----------------------------
-- Sync Replay Timer
-----------------------------
function BOT:SendReplayTimer(client, recipients)
    if not Iv(client) then return end

    local replay = self.BotPlayer[client]
    if not replay then return end

    self:SyncReplayClock(replay, self.BotFrame[replay], nil, recipients)
end

function BOT:ResetReplayStats(client, recipients)
    if not Iv(client) then return end

    Core.PlayerJumps[client] = 0
    client.jumps = 0
    client.strafes = 0
    client.sync = 0

    if SSJ and SSJ.ResetJumps then
        SSJ:ResetJumps(client)
    end

    self:SendReplayJumps(client, recipients)

    if TIMER and TIMER.SendSyncData then
        TIMER:SendSyncData(client, recipients)
    end
end

function BOT:NotifyRestart(replay, resetOnly)
    local client = self:GetPlayer(replay)
    local info = self.BotInfo[replay]
    if not (Iv(client) and info and info.Start and self:HasReplay(replay)) then return false end

    local watchers = self:GetReplayWatchers(client)
    local data = self.BotData[replay]
    local frame = math.floor(self.BotFrame[replay] or 1)
    local yaw = data and data[5] and data[5][frame] or 0

    self:ResetReplayStats(client, watchers)

    if Movement and Movement.ResetSpectatorInput then
        Movement:ResetSpectatorInput(client, yaw, watchers)
    end

    if resetOnly then
        self:SyncReplayClock(replay, frame, false)
        return
    end

    local hasValidTime = info.Time and info.Time > 0

    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "pb", hasValidTime and info.Time or nil)

    self:SendReplayTimer(client)

    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "style", info.Style)
    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "mode", info.Mode)
end

-----------------------------
-- Generate Notify
-----------------------------
function BOT:GenerateNotify(replay, varList)
    if not self.BotInfo[replay] or not self.BotInfo[replay].Start then return end 
    return {"Timer", true, self.BotInfo[replay].Start, self.BotInfo[replay].Name, self.BotInfo[replay].Time, ct(), varList}
end

-----------------------------
-- Get Players for Bot
-----------------------------
function BOT:GetPlayer(replayKey)
    local parts = string.Explode("_", replayKey)
    local style = tonumber(parts[1]) or 1
    local mode = tonumber(parts[2]) or 1

    for _, client in pairs(player.GetBots()) do 
        if Iv(client) and client.Style == style and (client.Mode or 1) == mode then
            return client
        end
    end

    return nil
end

-----------------------------
-- SteamID To Profile
-----------------------------
function BOT:SIDToProfile(sid)
    return util.SteamIDTo64(sid)
end

-----------------------------
-- Get Bot Info
-----------------------------
function BOT:GetInfo(replay)
    return self.BotInfo[replay]
end

-----------------------------
-- Set Info Data
-----------------------------
function BOT:SetInfoData(replay, varData)
    self.BotInfo[replay] = varData
end

-------------------------------------------------------------
-- Sets bot info and sends updated variables to all players
-------------------------------------------------------------
function BOT:SetInfo(client, replay, bSet)
    local info = self.BotInfo[replay]
    if not info then return false end 

    client:SetFOV(GetReplayFOV(info.FOV), 0)

    if info.Style then
        self:SetFramePosition(replay, 1)
    end

    local everyone = player.GetHumans()
    local hasValidTime = info.Start and info.Time and info.Time > 0
    local validName = info.Name and info.Name ~= ""

    NETWORK:StartNetworkMessage(everyone, "UpdateSingleVar", client, "pb", hasValidTime and info.Time or nil)
    NETWORK:StartNetworkMessage(everyone, "UpdateMultiVar", client, {"time", "finished", "replayelapsed", "speed", "status"}, {false, false, false, 1, true})
    NETWORK:StartNetworkMessage(everyone, "UpdateSingleVar", client, "name", validName and info.Name or "")
    NETWORK:StartNetworkMessage(everyone, "UpdateSingleVar", client, "style", info.Style or 0)
    NETWORK:StartNetworkMessage(everyone, "UpdateSingleVar", client, "mode", info.Mode or 1)
    NETWORK:StartNetworkMessage(everyone, "UpdateSingleVar", client, "steamid", info.SteamID or "")

    if bSet then
        info.Start = nil
        info.Waiting = true
        self.PausedBots[client] = nil
        client:SetRenderMode(self:HasReplay(replay) and RENDERMODE_NORMAL or RENDERMODE_NONE)
        self.Initialized = true
        self.BotPlayer[client] = replay
    end

    for _, spectator in ipairs(self:GetReplayWatchers(client)) do
        Achievements:CheckReplay(spectator, client)
    end
end

--------------------------------
-- Send all replay info
---------------------------------
function BOT:SendAllReplayInfo(client)
    if not Iv(client) then return end 

    -- Delay needed so player is ready to receive net vars
    if not Iv(client) then return end 

    for key, replay in pairs(self.BotPlayer) do
        local info = self.BotInfo[replay]
        if not info then continue end

        local hasValidTime = info.Time and info.Time > 0
        local validName = info.Name and info.Name ~= ""

        NETWORK:StartNetworkMessage(client, "UpdateSingleVar", key, "name", validName and info.Name or nil)
        NETWORK:StartNetworkMessage(client, "UpdateSingleVar", key, "pb", hasValidTime and info.Time or nil)
        NETWORK:StartNetworkMessage(client, "UpdateSingleVar", key, "style", info.Style or 0)
        NETWORK:StartNetworkMessage(client, "UpdateSingleVar", key, "mode", info.Mode or 1)
        NETWORK:StartNetworkMessage(client, "UpdateSingleVar", key, "steamid", info.SteamID or "")

        self:SendReplayTimer(key, client)
    end
end

-----------------------------
-- Set WR Position
-----------------------------
function BOT:SetWRPosition(replay)
    local client = self:GetPlayer(replay)
    if not Iv(client) then return end 

    local info = self.BotInfo[replay]
    if not info then
        return false
    end

    if info.Start then 
        local pos = TIMER:GetRecordID(info.Time, replay)
        self.PerStyle[replay] = pos
    end
end

-----------------------------
-- Set Frame Position
-----------------------------
function BOT:SetFramePosition(replay, frame)
    if Iv(self:GetPlayer(replay)) and self.BotFrame[replay] then 
        self:NotifyRestart(replay)

        if frame < self.BotFrames[replay] then 
            self.BotFrame[replay] = frame
        end
    end
end

-----------------------------
-- Get Frame Position
-----------------------------
function BOT:GetFramePosition(replay)
    if Iv(self:GetPlayer(replay)) and self.BotFrame[replay] and self.BotFrames[replay] then 
        return {math.floor(self.BotFrame[replay]), self.BotFrames[replay]}
    end

    return {0, 0}
end

-----------------------------
-- Segmented Strip From Frame
-----------------------------
function BOT:StripFromFrame(client, frame, startedFrame)
    local recording = self.Recording[client]
    if not recording then return end

    -- A new branch supersedes any unfinished angle bridge from the branch
    -- being discarded.
    if self.ReplayAngleBridges then
        self.ReplayAngleBridges[client] = nil
    end

    frame = math.max(math.floor(tonumber(frame) or 1), 1)
    self.Frame[client] = frame

    if startedFrame then
        self.StartedFrame[client] = math.min(math.max(math.floor(tonumber(startedFrame) or 1), 1), frame)
    end

    -- Recording is channel-major: recording[channel][frame]. Clear the tail
    -- of every channel so stale frames cannot survive a checkpoint rewind.
    for channel = 1, #recording do
        local frames = recording[channel]
        for i = frame, #frames do
            frames[i] = nil
        end
    end
end

-----------------------------
-- Segmented Replay Angle Bridge
-----------------------------
function BOT:BeginReplayAngleBridge(client, frame, angles, duration)
    if not self.Recording[client] or not angles then return false end

    local tickInterval = engine.TickInterval()
    local bridgeTime = tonumber(duration) or self.ReplayAngleBridgeTime or 0.05
    local durationFrames = math.max(math.ceil(math.max(bridgeTime, 0) / tickInterval), 1)

    self.ReplayAngleBridges = self.ReplayAngleBridges or {}
    self.ReplayAngleBridges[client] = {
        startFrame = math.max(math.floor(tonumber(frame) or 1), 1),
        durationFrames = durationFrames,
        startAngles = Angle(angles.p, angles.y, 0)
    }

    return true
end

function BOT:FinishReplayAngleBridge(client, endFrame)
    local bridges = self.ReplayAngleBridges
    local bridge = bridges and bridges[client]
    if not bridge then return false end

    local recording = self.Recording[client]
    if not recording or not recording[4] or not recording[5] then
        bridges[client] = nil
        return false
    end

    local startFrame = bridge.startFrame
    endFrame = math.max(math.floor(tonumber(endFrame) or ((self.Frame[client] or 1) - 1)), startFrame)

    local targetPitch = recording[4][endFrame]
    local targetYaw = recording[5][endFrame]

    if targetPitch == nil or targetYaw == nil then
        bridges[client] = nil
        return false
    end

    local frameCount = endFrame - startFrame
    if frameCount > 0 then
        local targetAngles = Angle(targetPitch, targetYaw, 0)

        -- Rewrite only the replay's angle channels. Positions, velocity and
        -- player input remain immediate while the bot gets a continuous turn
        -- from the checkpoint angle to the settled post-teleport angle.
        for currentFrame = startFrame, endFrame do
            local fraction = (currentFrame - startFrame) / frameCount
            local blended = LerpAngle(fraction, bridge.startAngles, targetAngles)

            recording[4][currentFrame] = blended.p
            recording[5][currentFrame] = blended.y
        end
    end

    bridges[client] = nil
    return true
end

function BOT:UpdateReplayAngleBridge(client, frame)
    local bridge = self.ReplayAngleBridges and self.ReplayAngleBridges[client]
    if not bridge then return end

    if frame >= bridge.startFrame + bridge.durationFrames then
        self:FinishReplayAngleBridge(client, frame)
    end
end

-----------------------------
-- Queue Segmented Strip
-----------------------------
function BOT:QueueStripFromFrame(client, frame, startedFrame, delay)
    if not self.Recording[client] then return false end

    local pending = self.PendingStrips[client]
    local sourceFrame = self.Frame[client] or 1

    if pending then
        -- A rapid second teleport supersedes the uncommitted temporary branch.
        -- Reuse its source slot so the next RecordFrame overwrites that branch;
        -- do not destructively strip on the teleport tick.
        sourceFrame = pending.sourceFrame
        self.Frame[client] = sourceFrame
    end

    self.PendingStrips[client] = {
        targetFrame = math.max(math.floor(tonumber(frame) or 1), 1),
        startedFrame = startedFrame,
        sourceFrame = sourceFrame,
        commitAt = ct() + math.max(tonumber(delay) or 0, 0)
    }

    return true
end

function BOT:HasPendingStrip(client)
    return self.PendingStrips[client] ~= nil
end

function BOT:PendingStripReady(client)
    local pending = self.PendingStrips[client]
    return pending and ct() >= pending.commitAt or false
end

-----------------------------
-- Commit Segmented Strip
-----------------------------
function BOT:CommitPendingStrip(client)
    local pending = self.PendingStrips[client]
    if not pending then return false end

    local recording = self.Recording[client]
    if not recording then
        self.PendingStrips[client] = nil
        return false
    end

    local sourceStart = pending.sourceFrame
    local sourceEnd = math.max((self.Frame[client] or sourceStart) - 1, sourceStart - 1)
    local branchLength = math.max(sourceEnd - sourceStart + 1, 0)
    local branch = { {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {} }

    -- Preserve everything recorded after the teleport while the destructive
    -- strip was delayed.
    for channel = 1, #branch do
        local source = recording[channel]
        if source then
            for offset = 0, branchLength - 1 do
                branch[channel][offset + 1] = source[sourceStart + offset]
            end
        end
    end

    self.PendingStrips[client] = nil
    self:StripFromFrame(client, pending.targetFrame, pending.startedFrame)

    -- Rebase the temporary post-teleport branch onto the checkpoint frame.
    for channel = 1, #branch do
        local target = recording[channel]
        for offset = 0, branchLength - 1 do
            target[pending.targetFrame + offset] = branch[channel][offset + 1]
        end
    end

    self.Frame[client] = pending.targetFrame + branchLength
    return true
end

-----------------------------
-- Get a Frame
-----------------------------
function BOT:GetFrame(client)
    return self.Frame[client] or 0 
end

-----------------------------
-- Get Recording Start Frame
-----------------------------
function BOT:GetStartedFrame(client)
    return self.StartedFrame[client] or 1
end

-----------------------------
-- Record Frame Bot
-----------------------------
function BOT:RecordFrame(client, data, angleOverride)
	local rec = BOT.Recording[client]
	if not rec then return end 
	local frame = BOT.Frame[client] or 0
	local origin = data:GetOrigin()
	local angles = angleOverride or data:GetAngles()

    -- Record Postion
	rec[1][frame] = origin[1]
	rec[2][frame] = origin[2]
	rec[3][frame] = origin[3]

    -- Record Angles
	rec[4][frame] = angles.p
	rec[5][frame] = angles[2]

    -- Once enough post-teleport samples exist, replace the queued/stale view
    -- commands with a shortest-path bridge between the two stable endpoints.
    BOT:UpdateReplayAngleBridge(client, frame)

    -- Record Buttons
	rec[6][frame] = data:GetButtons()
	rec[7][frame] = client:GetFlags()

    -- Record Stats
    rec[8][frame] = data:GetVelocity():Length2D()
	rec[9][frame] = client.lastBotGain or 0
    rec[10][frame] = (Core.PlayerJumps and Core.PlayerJumps[client]) or 0
    rec[11][frame] = client.normalCrouch and 1 or 0
    rec[13][frame] = client.strafes or 0
    rec[14][frame] = TIMER:GetSync(client) or 0

    local runTime = 0
    if client.running and client.startTick then
        runTime = TIMER:GetTime(client)
    end
    rec[15][frame] = math.max(runTime, 0)
    
    -- Last Landing
    local onGround = ba(client:GetFlags(), FL_ONGROUND) > 0
    if onGround and not client.wasReplayGround then 
        client.lastLandingFrame = frame
    end

    client.wasReplayGround = onGround

    -- Count Frames
	BOT.Frame[client] = frame + 1

    if not client.running or not client.startTick then return end

	local style = TIMER:GetStyle(client) or 1
	local mode = TIMER:GetMode(client) or 1
	local wrKey = style .. "_" .. mode
	local wrTime = BOT:GetClosestFrameTime(client, wrKey, origin)
    if wrTime == nil then return end

    -- WR Difference
    local lastWRTime = BOT.LastWRDiffSend[client]
    if lastWRTime == nil or ma(wrTime - lastWRTime) >= WR_DIFF_INTERVAL then
        BOT.LastWRDiffSend[client] = wrTime
        BOT:SendWRDiff(client)
    end
end

-- Bot has watchers
local function BotHasSpectators(bot)
    local humans = player_GetHumans()
    for i = 1, #humans do
        local human = humans[i]

        if human:GetObserverTarget() == bot then 
            return true
        end
    end

    return false
end

-----------------------------
-- Play Replay Frames
-----------------------------
function BOT:ReplayRecord(client, mv)
    local key = BOT.BotPlayer[client]
    if not key then return end 

    local info = BOT.BotInfo[key]

    -- No one watching?
    if not BotHasSpectators(client) then 
        if not BOT.PausedBots[client] then 
            BOT.PausedBots[client] = true

            client:SetRenderMode(RENDERMODE_NONE)
            BOT:SyncReplayClock(key, BOT.BotFrame[key], true)
        end

        return
    end 

    local position = BOT.BotFrame[key] or 1
    local frame = math.floor(position)
    local data = BOT.BotData[key]
    local max = tonumber(BOT.BotFrames[key]) or 0

    -- Empty bot slots use zero frames. Zero is truthy in Lua, so without this
    -- guard they repeatedly enter the completed replay cooldown.
    if not info or not BOT:HasReplay(key) then
        if info then
            info.Start = nil
            info.Waiting = true
            info.BotCooldown = nil
        end

        return
    end

    local trainerReset = false

    -- (Skip / Seek)
    if BOT.FrameOverrides and BOT.FrameOverrides[key] then 
        trainerReset = true
        local ov = BOT.FrameOverrides[key]
        frame = ov.frame or frame
        position = frame
        ov.ticks = (ov.ticks or 1) - 1
        if ov.ticks <= 0 then
            BOT.FrameOverrides[key] = nil
        end
    end

    local rate = BOT:GetReplayRate(key)
    local timescale = tonumber(info.Frame and info.Frame[3]) or 1
    if timescale <= 0 then timescale = 1 end

    -- Manual pause
    if BOT.PausedBots[key] then
        BOT.PausedBots[client] = true
        client:SetRenderMode(RENDERMODE_NORMAL)

        mv:SetOrigin(Vector(data[1][frame], data[2][frame], data[3][frame]))
        client:SetEyeAngles(Angle(data[4][frame], data[5][frame], 0))

        Movement:SampleReplayTrainers(client, data, frame, timescale, false, trainerReset)
        return
    end

    -- Resume after the replay was left unwatched.
    if BOT.PausedBots[client] then
        BOT.PausedBots[client] = nil
        client:SetRenderMode(RENDERMODE_NORMAL)
        BOT:SyncReplayClock(key, frame, false)
    end

    -- Restart
    if frame >= max and rate > 0 then
        if not info.BotCooldown then
            info.BotCooldown = ct()
            BOT:NotifyRestart(key, true)
        end

        -- Trim Time Cooldown
        local diff = ct() - info.BotCooldown
        if diff >= 4 then 
            BOT.BotFrame[key] = 1
            frame = 1
            info.Waiting = true
            info.BotCooldown = nil
            info.CompletedRun = true
            BOT:SyncReplayClock(key, frame, false)
        elseif diff >= 2 then
            frame = 1
        else
            frame = max
        end

        Movement:SampleReplayTrainers(client, data, frame, timescale, false, trainerReset)
        return
    end

    -- Restart mid-run
    local startFrame = BOT:GetReplayBounds(key)
    if frame < startFrame then info.Waiting = true end
    if rate > 0 and frame >= startFrame and info.Waiting then
        info.Start = ct()
        info.Waiting = nil
        BOT:NotifyRestart(key)
    end

    -- Apply angles
    mv:SetOrigin(Vector(data[1][frame], data[2][frame], data[3][frame]))
    client:SetEyeAngles(Angle(data[4][frame], data[5][frame], 0))

    -- Recorded input and run stats
    local buttons = data[6][frame] or 0

    -- Replay bots do not reach the normal player input monitor. Feed their
    -- recorded buttons/yaw into it so spectators receive the same Flow HUD.
    if Movement and Movement.MonitorInputValues then
        Movement:MonitorInputValues(client, buttons, data[5][frame] or 0)
    end

    Movement:SampleReplayTrainers(client, data, frame, timescale, rate > 0, trainerReset)

    local recordedJumps = data[10] and data[10][frame] or 0
    local recordedStrafes = data[13] and data[13][frame] or 0
    local recordedSync = data[14] and data[14][frame] or 0
    local previousJumps = client.jumps or 0
    local jumpsChanged = previousJumps ~= recordedJumps

    -- Jumps
    Core.PlayerJumps[client] = recordedJumps
    client.jumps = recordedJumps
    client.strafes = recordedStrafes
    client.sync = recordedSync

    -- Replay bots never trigger GM:OnPlayerJump, so drive their SSJ display
    -- when the recorded timer jump count advances.
    if recordedJumps > previousJumps and SSJ and SSJ.OnPlayerJump and client.SSJ then
        SSJ:OnPlayerJump(client)
    end

    if jumpsChanged then
        BOT:SendReplayJumps(client)
    end

    -- The recorded scale controls sampling; the user's rate controls the clock.
    -- At scale 0.5, normal playback consumes two samples per server tick.
    local nextFrame = position + rate / timescale

    if nextFrame > max then 
        BOT.BotFrame[key] = max
    elseif nextFrame < 1 then
        BOT.BotFrame[key] = 1
        BOT.BotSpeed[key] = 1
        BOT.PausedBots[key] = true
        BOT.PausedBots[client] = true
        BOT:SyncReplayClock(key, 1, true)
    else
        BOT.BotFrame[key] = nextFrame
    end
end

-- Button Recording
function BOT:ButtonRecord(client, data, frame)
    local rec = BOT.Recording[client]
    local bot = BOT.BotPlayer[client]

    -- Record Buttons
    if rec then 
        frame = frame or BOT.Frame[client] or 0
        rec[6][frame] = data:GetButtons()
        return
    end

    if bot then 
        data:ClearButtons()
        data:ClearMovement()

        local frame = math.floor(BOT.BotFrame[bot] or 1)
        local btn = BOT.BotData[bot][6][frame]

        if btn and client:GetMoveType() == MOVETYPE_NONE then 
            -- Replay weapons are visual; recorded attacks must not activate map entities.
            data:SetButtons(ba(btn, replayButtons))
        end
    end
end

-----------------------------
-- Get Closest Frame Time
-----------------------------
local function FindClosestReplayFrame(data, px, py, pz, firstFrame, lastFrame)
    local x, y, z = data[1], data[2], data[3]
    local closestFrame, bestDist

    for frame = firstFrame, lastFrame do
        local bx, by, bz = x[frame], y[frame], z[frame]
        if not (bx and by and bz) then continue end

        local dx, dy, dz = px - bx, py - by, pz - bz
        local distSqr = dx * dx + dy * dy + dz * dz

        if not bestDist or distSqr < bestDist then
            bestDist = distSqr
            closestFrame = frame
        end
    end

    return closestFrame, bestDist
end

function BOT:GetClosestFrameTime(client, key, position)
    if not Iv(client) then return end

    local data = self.BotData[key]
    local info = self.BotInfo[key]
    local infoTime = info and tonumber(info.Time) or 0
    if not data or not data[1] or not data[2] or not data[3] or infoTime <= 0 then return end

    local totalFrames = math.min(tonumber(self.BotFrames[key]) or 0, #data[1])
    if totalFrames < 1 then return end

    local startFrame = math.Clamp(math.floor(tonumber(info.Frame and info.Frame[1]) or 1), 1, totalFrames)
    local endFrame = math.Clamp(math.floor(tonumber(info.Frame and info.Frame[2]) or totalFrames), startFrame, totalFrames)
    local px, py, pz = (position or client:GetPos()):Unpack()

    self.WRProgress = self.WRProgress or {}
    local progress = self.WRProgress[client]
    local lastFrame = startFrame

    if progress and progress.key == key and progress.data == data then
        lastFrame = math.Clamp(tonumber(progress.frame) or startFrame, startFrame, endFrame)
    else
        progress = {key = key, frame = startFrame, data = data}
        self.WRProgress[client] = progress
    end

    local searchStart = math.max(startFrame, lastFrame - WR_SEARCH_BACK)
    local searchEnd = math.min(endFrame, lastFrame + WR_SEARCH_AHEAD)
    local closestFrame, bestDist = FindClosestReplayFrame(data, px, py, pz, searchStart, searchEnd)

    -- A large displacement normally means a replay teleport or a segmented
    -- rewind. Recover once against the complete timed path.
    if bestDist and bestDist > WR_TELEPORT_DIST_SQR and (searchStart > startFrame or searchEnd < endFrame) and (not progress.nextsearch or ct() >= progress.nextsearch) then
        progress.nextsearch = ct() + 0.5
        local fallbackFrame, fallbackDist = FindClosestReplayFrame(data, px, py, pz, startFrame, endFrame)
        if fallbackFrame and fallbackDist < bestDist then
            closestFrame, bestDist = fallbackFrame, fallbackDist
        end
    end

    if not closestFrame then return end

    progress.key = key
    progress.frame = closestFrame

    local wrTime = data[15] and tonumber(data[15][closestFrame])
    if wrTime == nil then
        local sampleCount = endFrame - startFrame + 1
        wrTime = (closestFrame - startFrame) * (infoTime / sampleCount)
    end

    return math.Clamp(wrTime, 0, infoTime), closestFrame
end

-----------------------------
-- Get All Landings Data
-----------------------------
function BOT:GetAllLandings(key)
    local data = self.BotData[key]
    if not data or not data[7] then
        return {}
    end

    local landings = {}

    -- Postion
    local x = data[1]
    local y = data[2]
    local z = data[3]

    -- Tracking
    local flags = data[7]
    local jumps = data[10]
    local crouch = data[11]
    local crouchboost = data[12]

    local lastPos
    local minDistanceSqr = 64 * 64

    for i = 1, #x - 1 do 
        if ba(flags[i] or 0, FL_ONGROUND) ~= 0 then 
            local pos = Vector(x[i], y[i], z[i])

            if not lastPos or lastPos:DistToSqr(pos) > minDistanceSqr then 
                table.insert(landings, {
                    pos = pos,
                    jump = jumps and jumps[i] or 0,
                    crouch = crouch and crouch[i] == 1,
                    crouchboost = crouchboost and crouchboost[i] == 1
                })

                lastPos = pos
            end
        end
    end

    return landings
end

-----------------------------
-- Get Full Path
-----------------------------
function BOT:GetFullPath(key)
    local data = self.BotData[key]
    if not data then return {} end

    local x, y, z = data[1], data[2], data[3]
    if not x or not y or not z then return {} end

    local path = {}
    local insert = table.insert
    local Vector = Vector

    local lastPos
    local lastDir

    local minDistSqr = 16 * 16
    local angleThreshold = 0.98

    for i = 1, #x, 3 do
        local pos = Vector(x[i], y[i], z[i])

        if not lastPos then
            insert(path, pos)
            lastPos = pos
            continue
        end

        local distSqr = lastPos:DistToSqr(pos)
        local dir = (pos - lastPos):GetNormalized()

        local shouldInsert = false
        if distSqr > minDistSqr then
            shouldInsert = true
        end

        if lastDir then
            local dot = dir:Dot(lastDir)
            if dot < angleThreshold then
                shouldInsert = true
            end
        end

        if shouldInsert then
            insert(path, pos)
            lastPos = pos
            lastDir = dir
        end
    end

    return path
end