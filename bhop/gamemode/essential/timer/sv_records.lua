--[[-------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential/timer/sv_records.lua
		desc: Handling all timer records and stats.
---------------------------------------------------------------------------]]

-- Math funcs
local fo, round, tonumber = string.format, math.Round, tonumber
local ipairs, pairs = ipairs, pairs
local Iv, abs = IsValid, math.abs
local clamp, table_insert = math.Clamp, table.insert

-- Colours
local white, DC, RD, TC = color_white, Color(105, 220, 5), Color(255, 0, 0), UTIL.Colour["Timer"]

-----------------------------
-- Record Blacklist
-----------------------------
TIMER.Blacklist = TIMER.Blacklist or {}
TIMER.BlacklistReady = TIMER.BlacklistReady or false

function TIMER:LoadBlacklist()
    self.BlacklistReady = false

    SQL:Start("SELECT steamid FROM bhop_blacklist", function(rows)
        if not rows then return end

        self.Blacklist = {}
        for _, row in ipairs(rows) do
            self.Blacklist[row.steamid] = true
        end

        self.BlacklistReady = true
    end)
end

function TIMER:IsBlacklisted(client)
    return self.Blacklist[client:SteamID()] == true
end

-----------------------------
--  World Record
-----------------------------
function TIMER:WorldRecord(client, time, wr, formattedTime, styleID, mode)
    local styleName, playerName, map = self:TranslateStyle(styleID), client:Name(), game.GetMap()
    local c = self.FinishCache and self.FinishCache[map] and self.FinishCache[map][styleID] and self.FinishCache[map][styleID][mode]

    if c then 
        c.wr = time
        c.owner = client:SteamID()
        c.ownerName = playerName
    end

    -- Full Style Name and Banner
    local fullStyleName = self:GetFullStateByStyleMode(styleID, mode)
    local values = {player = playerName, time = formattedTime, style = fullStyleName}
    local colours = {highlight = TC, difference = DC, normal = white}

    -- Difference Messages
    if wr and wr > 0 then
        local diff = time - wr
        local diffSign = diff < 0 and "-" or "+"
        local formattedDiff = self:GetFormatted(abs(diff))

        values.difference = diffSign .. formattedDiff
    end

    -- Build each language once; keep the WR banner without a chat prefix.
    local messages = {}
    for _, target in ipairs(player.GetHumans()) do
        local lang = LANG:GetPlayerLang(target)
        local finalMsg = messages[lang]
        if not finalMsg then
            local rainbowText = self:Rainbow(L("record_world_banner", target, values))
            finalMsg = self:ConcatTables(rainbowText, LANG:Chat("record_world_finish", target, values, colours))
            if values.difference then
                finalMsg = self:ConcatTables(finalMsg, LANG:Chat("record_world_difference", target, values, colours))
            end
            messages[lang] = finalMsg
        end
        UTIL:Print(target, false, unpack(finalMsg))
    end

    -- Play WR Sounds
    TIMER:Broadcast()
end

function TIMER:UpdateWROwner(map, style, mode, uid, time, oldUID)
    if oldUID and self.GlobalWRs[oldUID] and self.GlobalWRs[oldUID][style] and self.GlobalWRs[oldUID][style][mode] then
        self.GlobalWRs[oldUID][style][mode][map] = nil
    end
    self.GlobalWRs[uid] = self.GlobalWRs[uid] or {}
    self.GlobalWRs[uid][style] = self.GlobalWRs[uid][style] or {}
    self.GlobalWRs[uid][style][mode] = self.GlobalWRs[uid][style][mode] or {}
    self.GlobalWRs[uid][style][mode][map] = {Map = map, Time = time}

    for _, client in ipairs(player.GetHumans()) do
        local steamid = client:SteamID()
        if (steamid == uid or steamid == oldUID) and self:GetStyle(client) == style and self:GetMode(client) == mode then
            local records = self.GlobalWRs[steamid]
            records = records and records[style] and records[style][mode] or {}
            client.FirstPlaceTimes = records
            client.WRCount = table.Count(records)
            client:SetNWInt("WRs", client.WRCount)
        end
    end
end

-----------------------------
--  Get Placement
-----------------------------
function TIMER:GetPlacement(c, time)
    local rank = 0
    if c and c.times then 
        for _, t in ipairs(c.times) do 
            if time > t then 
                rank = rank + 1
            else
                break
            end
        end
    end

    return rank + 1
end

function TIMER:RefreshPersonalBestPlacements(styleID, mode)
    local map = game.GetMap()
    local c = self.FinishCache and self.FinishCache[map] and self.FinishCache[map][styleID] and self.FinishCache[map][styleID][mode]
    if not c then return end

    for _, client in ipairs(player.GetHumans()) do
        if not Iv(client) then continue end
        if self:GetStyle(client) ~= styleID or self:GetMode(client) ~= mode then continue end

        local record = c.timesByUID[client:SteamID()] or 0
        local rank = record > 0 and self:GetPlacement(c, record) or 0

        client.record = record
        client.Placement = rank

        client:SetNWFloat("Record", record)
        client:SetNWInt("Placement", rank)

        client.personalbest = client.personalbest or {}
        client.personalbest[mode] = client.personalbest[mode] or {}

        local previous = client.personalbest[mode][styleID]
        if previous and previous[1] == rank and previous[2] == record then continue end

        client.personalbest[mode][styleID] = {rank, record}
        NETWORK:StartNetworkMessage(false, "UpdateSingleVar", client, "personalbest", client.personalbest)
    end
end

function TIMER:GetPlayerCompletions(map, steamID)
    local saved = self.CompletionCache and self.CompletionCache[map] and self.CompletionCache[map][steamID] or 0
    local pending = self.MapPlays and self.MapPlays[map] and self.MapPlays[map][steamID] or 0

    return saved + pending
end

function TIMER:GetMapCompletions(map)
    local total = 0
    for _, count in pairs(self.CompletionCache and self.CompletionCache[map] or {}) do
        total = total + count
    end

    for _, count in pairs(self.MapPlays and self.MapPlays[map] or {}) do
        total = total + count
    end

    return total
end

-------------------------------------------------
-- Player lookup, loaded with the record caches
-------------------------------------------------
function TIMER:BuildPlayerLookup()
    self.PlayerLookupReady = false
    local changes = {}
    self.PlayerLookupChanges = changes

    SQL:Start([[SELECT uid, MIN(player) AS player FROM bhop_times GROUP BY uid]], function(rows)
        if not rows or self.PlayerLookupChanges ~= changes then return end

        local players = {}
        for _, row in ipairs(rows) do
            if row.uid then players[row.uid] = row.player or "Unknown" end
        end
        for uid, name in pairs(changes) do players[uid] = name end

        self.PlayerLookup = players
        self.PlayerLookupChanges = nil
        self.PlayerLookupReady = true

        NETWORK:InvalidateMenuCache()
    end)
end

-------------------------------------------------
-- Build Finish Cache for all maps
-- Caches WRs/PBs, player points and profile record contributions
-------------------------------------------------
function TIMER:BuildFinishCache(callback)
    self:ResetPlayerRecordStats()
    self.FinishCacheReady = false
    self.RankCacheReady = false
    self.LeaderboardCache = {}
    self.LeaderboardLookup = {}
    self.RankCache = {}

    for map in pairs(NETWORK.WRCache or {}) do NETWORK:InvalidateWRCache(map) end

    self.FinishCache = {}
    local finishCache = self.FinishCache
    self.TierCache = {}
    self.CompletionCache = {}
    self:BuildPlayerLookup()

    SQL:Start([[SELECT t.map, t.uid, t.player, t.style, t.mode, t.time, t.tier, t.sync, t.again, t.date
        FROM bhop_times AS t
        WHERE t.time > 0
        ORDER BY t.time ASC, t.tmp_id ASC]], function(rows)
        if not rows or self.FinishCache ~= finishCache then return end

        self.PlayerLookup = self.PlayerLookup or {}
        for _, row in ipairs(rows) do 
            local style, mode = tonumber(row.style), tonumber(row.mode)
            local name, uid = row.player, row.uid
            local time, tier, map = tonumber(row.time), tonumber(row.tier), row.map

            if not map or not style or not mode or not uid or not time then continue end

            -- Names are already in these rows; rank builds need no UID query.
            self.PlayerLookup[uid] = self.PlayerLookup[uid] or name or "Unknown"

            -- Init map/style
            self.FinishCache[map] = self.FinishCache[map] or {}
            self.FinishCache[map][style] = self.FinishCache[map][style] or {}

            -- Init mode cache
            local c = self.FinishCache[map][style][mode]
            if not c then 
                c = {wr = nil, timesByUID = {}, times = {}, owner = nil, totalPlayers = 0}
                self.FinishCache[map][style][mode] = c
            end

            -- Tier Cache
            self.TierCache[map] = self:ResolveMapTier(map, tier)

            -- PB per player
            if not c.timesByUID[uid] or time < c.timesByUID[uid] then 
                c.timesByUID[uid] = time
                self:CachePlayerStatsRecord(uid, map, style, mode, time, row)
            end

            -- WR
            if not c.wr or time < c.wr then 
                c.wr = time
                c.owner = uid
                c.ownerName = name
            end
        end

        -- A rebuild must retain PBs which have not finished saving yet.
        for _, rec in pairs(self.PendingRecords or {}) do
            local info = rec.info
            if not rec.best or not info then continue end
            local map, style, mode, uid = info.map, info.style, info.mode, info.steamid
            finishCache[map] = finishCache[map] or {}
            finishCache[map][style] = finishCache[map][style] or {}
            local c = finishCache[map][style][mode]
            if not c then
                c = {wr = nil, timesByUID = {}, times = {}, owner = nil, totalPlayers = 0}
                finishCache[map][style][mode] = c
            end
            if not c.timesByUID[uid] or rec.best < c.timesByUID[uid] then
                c.timesByUID[uid] = rec.best
                self:CachePlayerStatsRecord(uid, map, style, mode, rec.best, info)
            end
            if not c.wr or rec.best < c.wr then
                c.wr, c.owner, c.ownerName = rec.best, uid, info.player
            end
        end

        -- Finalize
        for map, styles in pairs(self.FinishCache) do 
            for style, modes in pairs(styles) do 
                for mode, c in pairs(modes) do 
                    c.times = {}

                    for _, pb in pairs(c.timesByUID) do 
                        table_insert(c.times, pb)
                    end

                    table.sort(c.times)
                    c.totalPlayers = table.Count(c.timesByUID)
                end
            end
        end

        -- Include saved completions even when the player's PB has been removed.
        SQL:Start("SELECT map, uid, completions FROM bhop_mapplays", function(completions)
            if not completions or self.FinishCache ~= finishCache then return end
            for _, row in ipairs(completions) do
                self.CompletionCache[row.map] = self.CompletionCache[row.map] or {}
                self.CompletionCache[row.map][row.uid] = tonumber(row.completions) or 0
            end

            self.FinishCacheReady = true
            self:BuildPlayerRecordStats()

            for _, client in ipairs(player.GetHumans()) do
                if client.maplistpending then MV:SendMapList(client) end
            end

            if self.MapTiersReady then
                local requests = self.LeaderboardPending or {}
                self.LeaderboardPending = nil
                for _, request in ipairs(requests) do
                    self:BuildLeaderboard(request[1], request[2], request[3], request[4])
                end
            end

            NETWORK:InvalidateMenuCache()
            if callback then callback() end
        end)
    end)
end

-------------------------------------------------
-- Build Global WR Cache
-------------------------------------------------
function TIMER:BuildGlobalWRCache(callback)
    self.GlobalWRCacheReady = false
    self.GlobalWRs = {}

    local wrQuery = [[SELECT t1.uid, t1.map, t1.style, t1.mode, t1.time FROM bhop_times AS t1 WHERE t1.tmp_id = (SELECT t2.tmp_id FROM bhop_times AS t2 WHERE t2.map = t1.map AND t2.style = t1.style AND t2.mode = t1.mode AND t2.time > 0 ORDER BY t2.time ASC, t2.tmp_id ASC LIMIT 1)]]

    SQL:Start(wrQuery, function(rows)
        if not rows then return end
        for _, row in ipairs(rows) do 
            local uid = row.uid
            local style, mode = tonumber(row.style), tonumber(row.mode)

            self.GlobalWRs[uid] = self.GlobalWRs[uid] or {}
            self.GlobalWRs[uid][style] = self.GlobalWRs[uid][style] or {}
            self.GlobalWRs[uid][style][mode] = self.GlobalWRs[uid][style][mode] or {}
            self.GlobalWRs[uid][style][mode][row.map] = {Map = row.map, Time = tonumber(row.time)}
        end

        self.GlobalWRCacheReady = true
        if callback then callback() end
    end)
end

-------------------------------------------------
-- Finish Timer
-------------------------------------------------
function TIMER:Finish(client, time)
    local isPractice, map = client:GetNWBool("inPractice", false), game.GetMap()
    local isBlacklisted = self:IsBlacklisted(client)
    local styleID, mode = self:GetStyle(client), self:GetMode(client)
    local fullStyleName, playerName = self:GetFullStateByStyleMode(styleID, mode), client:Name()

    local record = client.record or 0
    local isFirstTime = (record == 0)

    local diff = not isFirstTime and (time - record) or nil
    local improved = diff and diff < 0
    local tied = diff and diff == 0
    local slower = diff and diff > 0
    local shouldSave = isFirstTime or improved

    local diff = not isFirstTime and time - record or nil
    local slowerText  = diff and ((diff < 0 and "-" or "+") .. self:GetFormatted(abs(diff))) or nil
    local slowerColor = diff and (diff < 0 and DC or RD) or white
    local formattedTime = self:GetFormatted(time)
    local values = {player = playerName, time = formattedTime, style = fullStyleName, difference = slowerText}
    local colours = {highlight = TC, difference = slowerColor, normal = white}

    if isPractice or isBlacklisted then
        local message = LANG:Chat("record_finish_self", client, values, colours)
        if slowerText then
            message = self:ConcatTables(message, LANG:Chat("record_difference", client, values, colours))
        end

        self:Print(client, message)
        self:Print(client, L(isBlacklisted and "record_blacklist_unsaved" or "record_checkpoint_unsaved", client))

        return
    end

    -- Every valid completion counts, even when the PB stays unchanged.
    self:AddScore(client)
    self:AddPlays(client)

    -- Grab old WR from Cache
    local c = self.FinishCache and self.FinishCache[map] and self.FinishCache[map][styleID] and self.FinishCache[map][styleID][mode]
    local oldWR = (c and c.wr) or 0
    local total = c and (c.totalPlayers or 0) or 0
    local rank = 0
    local id = self:GetPlacement(c, time)

    local totalRecordsDisplay = total
    if isFirstTime then 
        totalRecordsDisplay = total + 1
    end

    id = clamp(id, 1, totalRecordsDisplay)

    -- WR Check with old WR
    local isWR = time < oldWR or oldWR == 0
    if isWR then 
        local oldWRUID = c and c.owner or nil
        self:UpdateWROwner(map, styleID, mode, client:SteamID(), time, oldWRUID)

        if oldWRUID and oldWRUID ~= client:SteamID() then 
            local target = UTIL:FindBySteamID(oldWRUID)

            -- If they’re offline, queue a WR notification
            if not Iv(target) or target.loadpending then
                self.PendingWRNotifs = self.PendingWRNotifs or {}
                table_insert(self.PendingWRNotifs, {
                    uid = oldWRUID,
                    map = map,
                    name = client:Name(),
                    style = styleID,
                    mode = mode,
                    difference = abs(oldWR - time),
                    date = os.time(),
                    time = time
                })
            end
        end

        -- Broadcast WR now
        self:WorldRecord(client, time, oldWR, formattedTime, styleID, mode)

        -- Update cached WR after broadcast
        if c then 
            c.wr = time
            c.owner = client:SteamID()
            c.ownerName = client:Name()
        end
    end

    -- Save record into cache
    if shouldSave then 
        client.record = time
        client:SetNWFloat("Record", client.record)

        self:AddRecord(client, time, isWR, oldWR, record)
    end

    -- Bad Sounds
    if not isFirstTime and not improved then 
        NETWORK:StartNetworkMessage(client, "BadImprovement")
    end

    -- Announce first time and improved records
    if isFirstTime or improved then
        values.placement = "[#" .. id .. "/" .. totalRecordsDisplay .. "]"
        local messages = {}
        for _, target in ipairs(player.GetHumans()) do
            local lang = LANG:GetPlayerLang(target)
            local sharedMsg = messages[lang]
            if not sharedMsg then
                sharedMsg = LANG:Chat("record_finish_ranked", target, values, colours)
                if not isFirstTime and slowerText then
                    sharedMsg = self:ConcatTables(sharedMsg, LANG:Chat("record_difference", target, values, colours))
                end
                messages[lang] = sharedMsg
            end
            self:Print(target, sharedMsg)
        end
    end

    -- Announce slower runs
    if not isFirstTime and (slower or tied) then
        local message = LANG:Chat("record_finish_self", client, values, colours)
        self:Print(client, self:ConcatTables(message, LANG:Chat("record_difference", client, values, colours)))

        for _, sp in ipairs(player.GetHumans()) do
            if sp ~= client and Iv(sp) and sp:GetObserverTarget() == client then
                local message = LANG:Chat("record_finish_player", sp, values, colours)
                self:Print(sp, self:ConcatTables(message, LANG:Chat("record_difference", sp, values, colours)))
            end
        end
    end
end

-----------------------------
-- Point Breakdown
-----------------------------
function TIMER:PrintPointBreakdown(client, data)
    if not Iv(client) or not data then return end

    local threshold
    if data.upperThreshold then
        if data.lowerThreshold then
            threshold = L("points_ratio_range", client, {lower = fo("%.2f", data.lowerThreshold), upper = fo("%.2f", data.upperThreshold)})
        else
            threshold = L("points_ratio_upper", client, {upper = fo("%.2f", data.upperThreshold)})
        end
    else
        threshold = L("points_ratio_lower", client, {lower = fo("%.2f", data.lowerThreshold or 0)})
    end

    local colours = {highlight = TC, normal = white}

    self:Print(client, LANG:Chat("points_group", client, {
        tier = data.tier,
        base = data.base,
        ratio = fo("%.3fx", data.ratio),
        group = data.group,
        threshold = threshold,
        multiplier = fo("%.2f", data.groupMultiplier)
    }, colours))

    self:Print(client, LANG:Chat("points_total", client, {
        groupPoints = fo("%.2f", data.groupPoints),
        owner = L(data.isWR and "points_wr_owner" or "points_not_wr_owner", client),
        players = data.totalPlayers,
        multiplier = fo("%.2f", data.wrMultiplier),
        total = data.totalPoints
    }, colours))
end

-----------------------------
--  Add Plays
-----------------------------
function TIMER:AddPlays(client)
    if not Iv(client) then return end

    local steamid, map = client:SteamID(), game.GetMap()

    NETWORK:InvalidateWRCache(map)

    self.MapPlays = self.MapPlays or {}
    self.MapPlays[map] = self.MapPlays[map] or {}
    self.MapPlays[map][steamid] = (self.MapPlays[map][steamid] or 0) + 1
    self:UpdatePlayerCompletions(steamid, map, self:GetPlayerCompletions(map, steamid))

    local completions = self:GetMapCompletions(map)

    for _, target in ipairs(player.GetHumans()) do
        if target.maplistready then
            NETWORK:StartNetworkMessage(target, "MapCompletion", map, completions)
        end
    end
end

-----------------------------
--  Add Trys
-----------------------------
function TIMER:AddMaxTrys(client)
    if not Iv(client) then return end
    client.maxtrys = (client.maxtrys or 0) + 1
end

-----------------------------
--  Add Score
-----------------------------
function TIMER:AddScore(client)
	client:AddFrags(1)
end

-----------------------------
-- Save Record Stats
-----------------------------
function TIMER:SaveRecordStats(client, topSpeed)
    if not Iv(client) then return end 

    local steamid, map = client:SteamID(), game.GetMap()
    local style, mode = self:GetStyle(client), self:GetMode(client)
    local key = steamid .. "_" .. map .. "_" .. style .. "_" .. mode

    if not self.PendingRecords or not self.PendingRecords[key] then return end 

    local rec = self.PendingRecords[key]

    rec.info.jumps = self:GetJumps(client)
    rec.info.strafes = tonumber(client.strafes) or 0
    rec.info.tspeed = tonumber(topSpeed) or 0
    rec.info.sync = self:GetFinishingSync(client)
    rec.info.again = round(client.timergain or 0, 2)
    rec.info.crouchboosts = client.crouchboosts or 0

    self:CachePlayerStatsRecord(steamid, map, style, mode, rec.best, rec.info)
    self:RefreshPlayerStats(map, style, mode)
end

-----------------------------
-- Handle Post Record
-----------------------------
function TIMER:HandlePostRecord(client, time, oldTime, map, mode, styleID, tier, isWR, oldWR, popularityChanged, previousPB)
    self:DebugMsg("HandlePostRecord", "info", "START", client:Name(), "time:", time, "old:", oldTime)

    -- Record Completion
    self:DebugMsg("HandlePostRecord", "info", "Calling RecordCompletion")
    self:RecordCompletion(client, time, oldTime, isWR)

    -- Save Record Stats
    self:DebugMsg("HandlePostRecord", "info", "Saving stats", "topspeed:", client.topspeed)
    self:SaveRecordStats(client, client.topspeed or 0)

    -- Calculate and assign points immediately
    local c = self.FinishCache and self.FinishCache[map] and self.FinishCache[map][styleID] and self.FinishCache[map][styleID][mode]

    if not c then
        self:DebugMsg("HandlePostRecord", "error", "FinishCache missing!", map, styleID, mode)
    else
        self:DebugMsg("HandlePostRecord", "success", "FinishCache found")

        if not c.wr then
            self:DebugMsg("HandlePostRecord", "error", "WR missing in cache")
        else
            self:DebugMsg("HandlePostRecord", "info", "WR value:", c.wr)
        end
    end

    local wrTime = c and c.wr or time

    if wrTime then 
        local steamID = client:SteamID()
        local totalPlayers = c and (c.totalPlayers or table.Count(c.timesByUID or {})) or 1
        local isWROwner = c and c.owner == steamID or false

        -- Calculate points
        local points = PLAYER:CalculateMapPoints(tier, wrTime, time, totalPlayers, isWROwner)

        self:DebugMsg("HandlePostRecord", "success", "Points calculated:", "tier:", tier, "wr:", wrTime, "time:", time, "players:", totalPlayers, "owner:", isWROwner, "points:", points)

        local key = steamID .. "_" .. map .. "_" .. styleID .. "_" .. mode

        if self.PendingRecords and self.PendingRecords[key] then
            self:DebugMsg("HandlePostRecord", "info", "Updating PendingRecords", key)

            self.PendingRecords[key].info.points = points

            -- Apply rank changes from memory before the asynchronous record save.
            self:RefreshLeaderboard(mode, styleID, steamID, client:Name(), isWR or popularityChanged, map)
            self:RecalculateMapPoints(map, styleID, mode)

            -- Any open leaderboard can still contain the previous SQL row.
            -- Clear only this map, mode and style so page one is requested
            -- again from the live FinishCache and PendingRecords state.
            UI:SendToClient(false, "InvalidateWRList", map, mode, styleID)

            self:SavePendingRecord(self.PendingRecords[key], function(success, runID, record, err)
                if not success then
                    self:DebugMsg("HandlePostRecord", "error", "Record save failed:", err or "unknown")
                    return
                end

                if Iv(client) then
                    client.runid = runID
                    Achievements:OnRecord(client, map, styleID, mode, previousPB, time)
                end

                if isWR then
                    record.runid = runID
                    record.oldWR = oldWR
                    self:PostDiscordWR(record)
                end
            end)
        else
            self:DebugMsg("HandlePostRecord", "error", "PendingRecords missing for key", key)
        end

    else
        self:DebugMsg("HandlePostRecord", "error", "Skipping points calc (invalid WR or cache)")
    end

    self:DebugMsg("HandlePostRecord", "info", "END")
end

-------------------------------------------------
-- Live AddRecord - No MySQL
-------------------------------------------------
function TIMER:AddRecord(client, time, isWR, oldWR, previousPB)
    if self:IsBlacklisted(client) then return end

    self:DebugMsg("AddRecord", "info", "START", client:Name(), "time:", time)

    local styleID = client.style or TIMER:GetStyle(client) or 1
    local mode = client.mode or TIMER:GetMode(client) or 1
    local steamid, map = client:SteamID(), game.GetMap()
    local playerName, currentDate = client:Name(), TIMER:GetDate()
    local tier = self:GetMapTier(map)

    self.TierCache = self.TierCache or {}
    self.TierCache[map] = tier

    if client:GetNWBool("inPractice", false) then 
        self:DebugMsg("AddRecord", "info", "Skipped (practice mode)")
        return 
    end 

    -- Key
    local key = steamid .. "_" .. map .. "_" .. styleID .. "_" .. mode
    self.PendingRecords = self.PendingRecords or {}
    local rec = self.PendingRecords[key] or {
        best = nil,
        runs = 0,
        info = {steamid = steamid, steam64 = client:SteamID64(), player = playerName, map = map, style = styleID, mode = mode, date = currentDate, tier = tier, points = 0}
    }

    self.PendingRecords[key] = rec

    rec.info.steam64 = client:SteamID64()
    rec.info.player = playerName
    rec.info.date = currentDate
    rec.info.tier = tier

    rec.runs = rec.runs + 1
    local oldTime = rec.best

    self:DebugMsg("AddRecord", "info", "Run count:", rec.runs, "Old PB:", oldTime)

    -- Update PB
    local isPB = (not oldTime or time < oldTime)

    if isPB then
        rec.best = time
        self:DebugMsg("AddRecord", "success", "New PB:", time)
    else
        self:DebugMsg("AddRecord", "info", "Not PB, still processing")
    end

    -- Update Finish cache post record
    self.FinishCache = self.FinishCache or {}
    self.FinishCache[map] = self.FinishCache[map] or {}
    self.FinishCache[map][styleID] = self.FinishCache[map][styleID] or {}
    self.FinishCache[map][styleID][mode] = self.FinishCache[map][styleID][mode] or {wr = nil, timesByUID = {}, times = {}, owner = nil, ownerName = nil, totalPlayers = 0}

    -- Grab reference
    local c = self.FinishCache[map][styleID][mode]
    local oldWRMultiplier = PLAYER:GetWRMultiplier(c.totalPlayers or table.Count(c.timesByUID or {}))

    -- Update PB cache
    if isPB then 
        c.timesByUID[steamid] = time
    end

    -- Rebuild times
    c.times = {}
    for _, pb in pairs(c.timesByUID) do 
        table_insert(c.times, pb)
    end

    table.sort(c.times)
    c.totalPlayers = table.Count(c.timesByUID)
    local popularityChanged = oldWRMultiplier ~= PLAYER:GetWRMultiplier(c.totalPlayers)

    -- WR update
    if isPB and (not c.wr or time < c.wr) then 
        c.wr = time
        c.owner = steamid
        c.ownerName = playerName
        self:DebugMsg("AddRecord", "success", "New WR:", time)
    end

    self.PlayerLookup = self.PlayerLookup or {}
    local nameChanged = self.PlayerLookup[steamid] ~= playerName
    self.PlayerLookup[steamid] = playerName
    if self.PlayerLookupChanges then self.PlayerLookupChanges[steamid] = playerName end
    if isPB or nameChanged then NETWORK:InvalidateMenuCache(mode, styleID, steamid, nameChanged) end

    self:DebugMsg("AddRecord", "info", "Cache WR now:", c.wr)
    self:DebugMsg("AddRecord", "info", "Calling HandlePostRecord")
    self:HandlePostRecord(client, time, oldTime, map, mode, styleID, tier, isWR, oldWR, popularityChanged, previousPB)

    self:DebugMsg("AddRecord", "info", "END")
end

-------------------------------------------------
--  Record Completion cache
-------------------------------------------------
function TIMER:RecordCompletion(client, time, oldTime, isWR)
    if not Iv(client) then return end 

    local map, steamID = game.GetMap(), client:SteamID()
    local name, date = client:Name(), self:GetDate()
    local styleID, mode = self:GetStyle(client), self:GetMode(client)

    self:DebugMsg("RecordCompletion", "info", "Start:", steamID, map, "style:", styleID, "mode:", mode, "time:", time, "old:", oldTime)

    self:DebugMsg("RecordCompletion", "info", "Score + Plays updated")

    -- Ensure cache exists
    self.FinishCache = self.FinishCache or {}
    self.FinishCache[map] = self.FinishCache[map] or {}
    self.FinishCache[map][styleID] = self.FinishCache[map][styleID] or {}
    self.FinishCache[map][styleID][mode] = self.FinishCache[map][styleID][mode] or {wr = nil, timesByUID = {}, times = {}, owner = nil, ownerName = nil, totalPlayers = 0}

    local c = self.FinishCache[map][styleID][mode]

    self:DebugMsg("RecordCompletion", "info", "Updated totals")
    self:DebugMsg("RecordCompletion", "info", "Inserted into styleData cache")

    self:RefreshPersonalBestPlacements(styleID, mode)
    self:DebugMsg("RecordCompletion", "info", "Scoreboard placements synced")

    self:DebugMsg("RecordCompletion", "info", "Recalculated initial")

    if isWR then self:UpdateWRs(player.GetHumans()) end
    self:DebugMsg("RecordCompletion", "info", "Updated WRs")

    self:SendRecordsToAll(nil, styleID, mode)

    self:DebugMsg("RecordCompletion", "info", "End")
end

-------------------------------------------------
-- Queue point persistence for one map leaderboard
-------------------------------------------------
function TIMER:RecalculateMapPoints(map, styleID, mode, callback)
    NETWORK:InvalidateWRCache(map)

    local c = self.FinishCache and self.FinishCache[map] and self.FinishCache[map][styleID] and self.FinishCache[map][styleID][mode]
    if not c or not c.wr or not c.timesByUID then
        if callback then callback(false) end
        return
    end

    self.PendingMapPoints = self.PendingMapPoints or {}
    local key = map .. "_" .. styleID .. "_" .. mode

    -- Replace the marker so an in-flight save cannot clear a newer finish.
    self.PendingMapPoints[key] = {map = map, style = styleID, mode = mode}

    if callback then callback(true) end
end

-------------------------------------------------
-- Complete Recalculation
-------------------------------------------------
function TIMER:CompleteRecalculation(targetMap)
    local targets = {}

    for map, styles in pairs(self.FinishCache or {}) do
        if targetMap and map ~= targetMap then continue end

        for styleID, modes in pairs(styles) do
            for mode in pairs(modes) do
                table_insert(targets, {map, styleID, mode})
            end
        end
    end

    if #targets == 0 then return end

    local index = 0
    local function calculateNext()
        index = index + 1
        local target = targets[index]

        if not target then
            self.LeaderboardCache = {}
            self.LeaderboardLookup = {}
            self.RankCache = {}
            self.RankCacheReady = false
            self:BuildGlobalRankCache()

            return
        end

        local map, styleID, mode = target[1], target[2], target[3]
        self:RefreshPlayerStats(map, styleID, mode)

        UI:SendToClient(false, "InvalidateWRList", map, mode, styleID)

        self:RecalculateMapPoints(map, styleID, mode, calculateNext)
    end

    calculateNext()
end

-------------------------------------------
-- Send Records To All for Live Placement
-------------------------------------------
function TIMER:SendRecordsToAll(client, onlyStyle, onlyMode)
    local map = game.GetMap()
    local mapCache = self.FinishCache[map] or {}

    if not onlyStyle then NETWORK:StartNetworkMessage(client, "SendAllRecords", {}) end

    local function send(style, mode, times)
        times = times or {}
        for first = 1, math.max(#times, 1), 512 do
            local page = {}
            for i = first, math.min(first + 511, #times) do page[#page + 1] = times[i] end

            NETWORK:StartNetworkMessage(client, "RecordPage", style, mode, first, page)
        end
    end

    if onlyStyle then
        local c = mapCache[onlyStyle] and mapCache[onlyStyle][onlyMode]
        send(onlyStyle, onlyMode, c and c.times)

        return
    end

    for styleID, modes in pairs(mapCache) do 
        if not self:IsValidStyle(styleID) then continue end

        for mode, data in pairs(modes) do 
            local times = data.times
            if not times or #times == 0 then continue end

            send(styleID, mode, times)
        end
    end
end