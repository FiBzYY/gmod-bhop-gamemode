--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: sv_ranking.lua
		desc: This is the ranking file.
---------------------------------------------------------------------------]]

-- Math funcs
local math_floor, round, mx = math.floor, math.Round, math.max
local pairs, ipairs, tonumber, Iv = pairs, ipairs, tonumber, IsValid
local mmin, table_insert = math.min, table.insert

-------------------------------------------------
-- WR popularity multiplier
-------------------------------------------------
function PLAYER:GetWRMultiplier(totalPlayers)
    totalPlayers = mx(math_floor(tonumber(totalPlayers) or 0), 0)
    if totalPlayers <= 1 then return 1 end

    local steps = math_floor(totalPlayers / TIMER.WRPlayersPerStep)
    return mmin(TIMER.WRBaseMultiplier + steps * TIMER.WRMultiplierStep, TIMER.WRMultiplierCap)
end

-------------------------------------------------
-- Find Groups
-------------------------------------------------
function PLAYER:FindGroup(playerTime, wrTime, tier)
    local ratio = playerTime / wrTime
    local thresholds = TIMER.GroupThresholds[tier] or TIMER.GroupThresholds[1]

    for g, th in ipairs(thresholds) do 
        if ratio <= th then return g end
    end

    return #thresholds + 1
end

-------------------------------------------------
-- Calculate Map Points
-------------------------------------------------
function PLAYER:CalculateMapPoints(tier, wrTime, playerTime, totalPlayers, isWROwner, includeBreakdown)
    tier = tonumber(tier) or 1

    if tier == TIMER.KZTier then return 0 end

    wrTime = tonumber(wrTime)
    playerTime = tonumber(playerTime)
    totalPlayers = mx(math_floor(tonumber(totalPlayers) or 0), 0)
    isWROwner = isWROwner == true

    if not playerTime or playerTime <= 0 then return 0 end
    if not wrTime or wrTime <= 0 then wrTime = playerTime end

    local base = TIMER.TierPoints[tier] or 100

    TIMER:DebugMsg("CalcPoints", "info", "tier:", tier, "wr:", wrTime, "time:", playerTime, "players:", totalPlayers, "owner:", isWROwner)

    local group = self:FindGroup(playerTime, wrTime, tier)
    local groupMultiplier = TIMER.GroupScores[group] or 1.0
    local wrMultiplier = isWROwner and self:GetWRMultiplier(totalPlayers) or 1.0
    local groupPoints = round(base * groupMultiplier, 2)
    local mapPoints = round(groupPoints * wrMultiplier)
    if not includeBreakdown then return mapPoints end

    local thresholds = TIMER.GroupThresholds[tier] or TIMER.GroupThresholds[1]

    return mapPoints, {
        tier = tier,
        base = base,
        wrTime = wrTime,
        playerTime = playerTime,
        ratio = playerTime / wrTime,
        group = group,
        lowerThreshold = group > 1 and thresholds[group - 1] or nil,
        upperThreshold = thresholds[group],
        groupMultiplier = groupMultiplier,
        wrMultiplier = wrMultiplier,
        isWR = isWROwner,
        totalPlayers = totalPlayers,
        groupPoints = groupPoints,
        totalPoints = mapPoints
    }
end

-----------------------------
-- Calculate Points By UID
-----------------------------
function PLAYER:CalculatePointsByUID(uid, mode, style, callback)
    TIMER:BuildLeaderboard(mode, style, function(board)
        local entry = TIMER:GetLeaderboardLookup(mode, style, board)[uid]
        callback(entry and entry.points or 0)
    end)
end

-----------------------------
-- Build Leaderboards
-----------------------------
local function SortLeaderboard(board)
    table.sort(board, function(a, b)
        if a.points == b.points then return a.steamid < b.steamid end
        return a.points > b.points
    end)

    local entries = {}

    for i, entry in ipairs(board) do
        entries[entry.steamid] = entry
        local rankID, rankName, rankColor = TIMER:GetRankByPlacement(i, #board, entry.points)
        entry.placement = i
        entry.rankID = rankID
        entry.rankName = rankName
        entry.rankColor = rankColor
    end

    return entries
end

function TIMER:GetLeaderboardLookup(mode, style, board)
    local key = mode .. "_" .. style

    self.LeaderboardLookup = self.LeaderboardLookup or {}

    local cached = self.LeaderboardLookup[key]

    if not cached or cached.board ~= board then
        local entries = {}
        for _, entry in ipairs(board) do entries[entry.steamid] = entry end
        cached = {board = board, entries = entries}
        self.LeaderboardLookup[key] = cached
    end

    return cached.entries
end

function TIMER:BuildLeaderboard(mode, style, callback, errorCallback)
    if mode == 1 and SSJTop and not SSJTop.PointsReady then
        SSJTop:LoadPoints(function(ready)
            if ready then self:BuildLeaderboard(mode, style, callback, errorCallback)
            elseif errorCallback then errorCallback() else callback({}) end
        end)
        return
    end

    local cacheKey = mode .. "_" .. style

    if TIMER.LeaderboardCache and TIMER.LeaderboardCache[cacheKey] then
        callback(TIMER.LeaderboardCache[cacheKey])
        return
    end

    if not self.FinishCacheReady or not self.MapTiersReady then
        self.LeaderboardPending = self.LeaderboardPending or {}
        table_insert(self.LeaderboardPending, {mode, style, callback, errorCallback})
        return
    end

    local leaderboard, entries = {}, {}

    for map, styles in pairs(self.FinishCache) do
        local c = styles[style] and styles[style][mode]
        if c and c.wr and c.timesByUID then
            local tier = self:GetMapTier(map)
            local totalPlayers = c.totalPlayers or table.Count(c.timesByUID)
            if tier == self.KZTier then self:RecalculateMapPoints(map, style, mode) end
            c.pointsByUID = {}

            for uid, time in pairs(c.timesByUID) do
                local points = PLAYER:CalculateMapPoints(tier, c.wr, time, totalPlayers, c.owner == uid)
                c.pointsByUID[uid] = points

                local entry = entries[uid]
                if not entry then
                    entry = {steamid = uid, name = self.PlayerLookup and self.PlayerLookup[uid] or "Unknown", points = 0, completions = 0}
                    entries[uid] = entry
                    table_insert(leaderboard, entry)
                end

                entry.points = entry.points + points
                entry.completions = entry.completions + 1

                local key = uid .. "_" .. map .. "_" .. style .. "_" .. mode
                local pending = self.PendingRecords and self.PendingRecords[key]

                if pending and pending.info then
                    pending.info.points = points
                    pending.info.tier = tier
                end
            end
        end
    end

    if mode == 1 then
        for uid, award in pairs(SSJTop and SSJTop.Points and SSJTop.Points[style] or {}) do
            local entry = entries[uid]
            if not entry then
                entry = {steamid = uid, name = self.PlayerLookup and self.PlayerLookup[uid] or award.name or "Unknown", points = 0, completions = 0}
                entries[uid] = entry
                table_insert(leaderboard, entry)
            end
            entry.ssjpoints = award.points
            entry.points = entry.points + award.points
        end
    end

    local lookup = SortLeaderboard(leaderboard)

    self.LeaderboardLookup = self.LeaderboardLookup or {}
    self.LeaderboardLookup[cacheKey] = {board = leaderboard, entries = lookup}
    self.LeaderboardCache = self.LeaderboardCache or {}
    self.LeaderboardCache[cacheKey] = leaderboard

    if not self.RankCacheLoading then
        self.RankCache = self.RankCache or {}
        self.RankCache[mode] = self.RankCache[mode] or {}
        self.RankCache[mode][style] = leaderboard
    end

    callback(leaderboard)
end

-----------------------------
-- Refresh One Leaderboard
-----------------------------
function TIMER:PublishLeaderboard(mode, style, board)
    local cacheKey = mode .. "_" .. style
    local entries = SortLeaderboard(board)
    self.LeaderboardLookup = self.LeaderboardLookup or {}
    self.LeaderboardLookup[cacheKey] = {board = board, entries = entries}

    self.LeaderboardCache = self.LeaderboardCache or {}
    self.LeaderboardCache[cacheKey] = board
    self.RankCache = self.RankCache or {}
    self.RankCache[mode] = self.RankCache[mode] or {}
    self.RankCache[mode][style] = board

    for _, client in ipairs(player.GetHumans()) do
        if not Iv(client) or client.loadpending then continue end

        local entry = entries[client:SteamID()]
        local points = entry and entry.points or 0
        local previousPoints = client.points and client.points[mode] and client.points[mode][style]
        local previousRank = client.brank and client.brank[mode] and client.brank[mode][style]
        local rankChanged = entry and (not previousRank or previousRank.placement ~= entry.placement or previousRank.rankID ~= entry.rankID or previousRank.rankName ~= entry.rankName) or not entry and previousRank ~= nil
        if previousPoints == points and not rankChanged then continue end

        client.points = client.points or {}
        client.points[mode] = client.points[mode] or {}
        client.points[mode][style] = points

        client.brank = client.brank or {}
        client.brank[mode] = client.brank[mode] or {}

        client.brank[mode][style] = entry and {
            placement = entry.placement,
            rankID = entry.rankID,
            rankName = entry.rankName,
            rankColor = entry.rankColor,
            points = entry.points
        } or nil

        NETWORK:StartNetworkMessage(false, "UpdateMultiVar", client, {"points", "brank"}, {client.points, client.brank})
    end
end

function TIMER:RefreshSSJPoints(style)
    local board = self.RankCache and self.RankCache[1] and self.RankCache[1][style]

    if not board then
        return self:BuildLeaderboard(1, style, function(result) self:PublishLeaderboard(1, style, result) end)
    end

    local entries = self:GetLeaderboardLookup(1, style, board)

    for uid, award in pairs(SSJTop.Points[style] or {}) do
        local entry = entries[uid]

        if not entry then
            entry = {steamid = uid, name = award.name or "Unknown", points = 0, completions = 0}
            entries[uid] = entry
            table_insert(board, entry)
        end

        entry.points = entry.points - (entry.ssjpoints or 0) + award.points
        entry.ssjpoints = award.points
    end

    self:PublishLeaderboard(1, style, board)
end

function TIMER:RefreshLeaderboard(mode, style, uid, name, recalculateAll, map)
    local cacheKey = mode .. "_" .. style

    local leaderboard = self.RankCache and self.RankCache[mode] and self.RankCache[mode][style] or self.LeaderboardCache and self.LeaderboardCache[cacheKey]
    local function publish(board) self:PublishLeaderboard(mode, style, board) end

    map = map or game.GetMap()
    local c = self.FinishCache and self.FinishCache[map] and self.FinishCache[map][style] and self.FinishCache[map][style][mode]
    if not c or not c.wr or not c.timesByUID then return end

    if not leaderboard or not c.pointsByUID then
        self.LeaderboardCache = self.LeaderboardCache or {}
        self.LeaderboardCache[cacheKey] = nil
        self:BuildLeaderboard(mode, style, publish)
        return
    end

    local entries = self:GetLeaderboardLookup(mode, style, leaderboard)
    if entries[uid] then entries[uid].name = name or entries[uid].name end

    local tier = self:GetMapTier(map)
    local totalPlayers = c.totalPlayers or table.Count(c.timesByUID)

    local function update(steamid, time)
        local points = PLAYER:CalculateMapPoints(tier, c.wr, time, totalPlayers, c.owner == steamid)
        local entry = entries[steamid]
        if not entry then
            entry = {steamid = steamid, name = self.PlayerLookup and self.PlayerLookup[steamid] or "Unknown", points = 0, completions = 0}
            entries[steamid] = entry
            table_insert(leaderboard, entry)
        end

        if steamid == uid then entry.name = name or entry.name end

        -- Other maps contributions have not changed when this map gets a WR.
        if c.pointsByUID[steamid] == nil then entry.completions = (entry.completions or 0) + 1 end
        entry.points = entry.points + points - (c.pointsByUID[steamid] or 0)
        c.pointsByUID[steamid] = points

        local key = steamid .. "_" .. map .. "_" .. style .. "_" .. mode
        local pending = self.PendingRecords and self.PendingRecords[key]
        if pending and pending.info then
            pending.info.points = points
            pending.info.tier = tier
        end
    end

    if recalculateAll then
        for steamid, time in pairs(c.timesByUID) do update(steamid, time) end
    elseif uid and c.timesByUID[uid] then
        update(uid, c.timesByUID[uid])
    end

    publish(leaderboard)
end

-----------------------------
-- Build Global Rank Cache
-----------------------------
function TIMER:BuildGlobalRankCache(callback)
    if SSJTop and not SSJTop.PointsReady then
        SSJTop:LoadPoints(function(ready)
            if ready then self:BuildGlobalRankCache(callback)
            elseif callback then callback(false) end
        end)
        return
    end

    if not self.FinishCacheReady then
        if callback then callback(false) end
        return
    end

    self.RankCacheCallbacks = self.RankCacheCallbacks or {}

    if callback then table_insert(self.RankCacheCallbacks, callback) end
    if self.RankCacheLoading then return end

    self.RankCacheLoading = true
    self.RankCacheReady = false

    local finishCache = self.FinishCache
    local rankCache = {}
    local totalCombinations = 0
    local completed = 0
    local failed = false

    local modes = {}
    for _, mode in pairs(self.modes or {}) do
        modes[mode], modes[-mode] = true, true
    end
    for _, styles in pairs(finishCache) do
        for _, records in pairs(styles) do
            for mode in pairs(records) do modes[mode] = true end
        end
    end

    for mode in pairs(modes) do
        for style in pairs(self.StyleInfo or {}) do
            totalCombinations = totalCombinations + 1
        end
    end

    local function finish()
        if not self.FinishCacheReady or self.FinishCache ~= finishCache then
            failed = true
            self.LeaderboardCache = {}
            self.LeaderboardLookup = {}
        end

        self.RankCacheLoading = false
        self.RankCacheReady = not failed

        if not failed then
            -- Publish only after every mode and style has finished loading.
            self.RankCache = rankCache
            self:PublishPlayerStats()

            for _, client in ipairs(player.GetAll()) do
                if not Iv(client) or client.loadpending then continue end

                PLAYER:ApplyRankFromCache(client)
                NETWORK:StartNetworkMessage(false, "UpdateMultiVar", client, {"points", "brank"}, {client.points, client.brank})
            end
        end

        local callbacks = self.RankCacheCallbacks
        self.RankCacheCallbacks = {}

        for _, pending in ipairs(callbacks) do
            pending(not failed)
        end
    end

    if totalCombinations == 0 then
        finish()
        return
    end

    local function complete(mode, style, board)
        if board then
            rankCache[mode] = rankCache[mode] or {}
            rankCache[mode][style] = board
        else
            failed = true
        end

        completed = completed + 1
        if completed == totalCombinations then finish() end
    end

    for mode in pairs(modes) do
        for style in pairs(self.StyleInfo or {}) do
            self:BuildLeaderboard(mode, style, function(board)
                complete(mode, style, board)
            end, function()
                complete(mode, style)
            end)
        end
    end
end

-----------------------------
-- Build Rank Line
-----------------------------
function PLAYER:BuildRankLine(client, leaderboard, placement, myPoints)
    local myData = leaderboard[placement]
    if not myData then return "No data." end

    -- Find next player
    local above = leaderboard[placement - 1]
    local nextName = "N/A"
    local nextPoints = 0

    if above then 
        nextName = above.name or UTIL:GetPlayerName(above.steamid)
        nextPoints = above.points or 0
    end

    -- Needed points to beat
    local needed = 0
    if above then
        needed = mx(0, nextPoints - myPoints)
    end

    local line = client:Name() .. " - " .. string.Comma(myPoints)
    if above then 
        line = line .. " Need " .. string.Comma(needed) .. " till Next Rank (" .. nextName .. ")"
    else
        line = line .. " You are #1 already, chill mate"
    end

    return line
end

-----------------------------
-- Get Rank Data
-----------------------------
function PLAYER:GetRankData(client, callback)
    if not Iv(client) then return end
    local mode, style = TIMER:GetMode(client), TIMER:GetStyle(client)

    TIMER:BuildLeaderboard(mode, style, function(board)
        if not Iv(client) then return end
        local entry = TIMER:GetLeaderboardLookup(mode, style, board)[client:SteamID()]
        callback(entry and {leaderboard = board, placement = entry.placement, points = entry.points} or nil)
    end)
end

--------------------------------------
-- Apply Ranks From Cache
-- Apply cached rank data to a player
--------------------------------------
function PLAYER:ApplyRankFromCache(client)
    if not Iv(client) then return end
    local sid = client:SteamID()

    client.points = {}
    client.brank = {}

    for mode, styles in pairs(TIMER.RankCache or {}) do 
        client.points[mode] = {}
        client.brank[mode] = {}
        for style, leaderboard in pairs(styles) do 
            local entry = TIMER:GetLeaderboardLookup(mode, style, leaderboard)[sid]
            if entry then
                client.points[mode][style] = entry.points
                client.brank[mode][style] = {placement = entry.placement, rankID = entry.rankID, rankName = entry.rankName, rankColor = entry.rankColor, points = entry.points}
            end
        end
    end
end

--------------------------------
-- Load Player Points And Ranks
--------------------------------
function PLAYER:LoadPlayerPointsAndRanks(client, callback)
    if not Iv(client) then return end

    if TIMER.RankCacheReady then
        self:ApplyRankFromCache(client)
        NETWORK:StartNetworkMessage(false, "UpdateMultiVar", client, {"points", "brank"}, {client.points, client.brank})
        if callback then callback(true) end
        return
    end

    TIMER:BuildGlobalRankCache(function(ready)
        -- The completed build already applies and sends ranks to connected players.
        if Iv(client) and callback then callback(ready) end
    end)
end
