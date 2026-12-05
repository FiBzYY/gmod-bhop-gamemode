--[[------------------------------------------------------------------------------
   Bunny Hop
        file by: fibzy

        file: sv_statistics.lua
        desc: Players personal statistics, loaded once and updated in memory.
---------------------------------------------------------------------------------]]

local round, fo, fl, Iv = math.Round, string.format, math.floor, IsValid
local pairs, ipairs, tonumber = pairs, ipairs, tonumber

TIMER.PlayerStats = TIMER.PlayerStats or {}
TIMER.PlayerStageWRs = TIMER.PlayerStageWRs or {}

local function Average(sum, count)
    return count > 0 and sum / count or 0
end

local function DateKey(date)
    local day, month, year, clock = tostring(date or ""):match("^(%d%d)/(%d%d)/(%d%d%d%d) (.+)$")
    return year and year .. month .. day .. clock or ""
end

function TIMER:GetPlayerStats(steamid)
    local stats = self.PlayerStats[steamid]
    if not stats then
        stats = {modes = {}, stagewrs = {}, mapplays = {}, completions = 0, playedmaps = 0, syncsum = 0, synccount = 0, gainsum = 0, gaincount = 0, playtime = 0, longjumps = {}}
        self.PlayerStats[steamid] = stats
    end

    return stats
end

function TIMER:GetPlayerStyleStats(steamid, style, mode)
    local stats = self:GetPlayerStats(steamid)
    stats.modes[mode] = stats.modes[mode] or {}
    local data = stats.modes[mode][style]

    if not data then
        data = {records = {}, count = 0, tiersum = 0, tiercount = 0, placements = 0, wrs = 0, wrtiersum = 0, wrtiercount = 0, groups = {}}
        stats.modes[mode][style] = data
    end

    return data
end

-- These contributions belong to one PB, not every completed run.
local function ApplyRecord(data, record, direction)
    data.count = data.count + direction
    data.placements = data.placements + record.placement * direction
    if record.tier > 0 then
        data.tiersum = data.tiersum + record.tier * direction
        data.tiercount = data.tiercount + direction
    end

    if record.wr then
        data.wrs = data.wrs + direction
        if record.tier > 0 then
            data.wrtiersum = data.wrtiersum + record.tier * direction
            data.wrtiercount = data.wrtiercount + direction
        end
    end

    local group = data.groups[record.tier]
    if not group then
        group = {count = 0, sum = 0, first = 0}
        data.groups[record.tier] = group
    end

    group.count = group.count + direction
    group.sum = group.sum + record.group * direction
    if record.group == 1 then group.first = group.first + direction end
end

function TIMER:CachePlayerStatsRecord(steamid, map, style, mode, time, info)
    local stats = self:GetPlayerStats(steamid)
    local data = self:GetPlayerStyleStats(steamid, style, mode)
    local record = data.records[map]
    if record and time >= record.time then return end

    if record then
        if record.sync then
            stats.syncsum = stats.syncsum - record.sync
            stats.synccount = stats.synccount - 1
        end
        if record.gain and record.gain > 0 then
            stats.gainsum = stats.gainsum - record.gain
            stats.gaincount = stats.gaincount - 1
        end
    else
        record = {}
        data.records[map] = record
    end

    record.time = time
    record.date = DateKey(info.date)
    record.sync = tonumber(info.sync)
    record.gain = tonumber(info.again)

    if record.sync then
        record.sync = round(record.sync, 2)
        stats.syncsum = stats.syncsum + record.sync
        stats.synccount = stats.synccount + 1
    end

    if record.gain and record.gain > 0 then
        stats.gainsum = stats.gainsum + record.gain
        stats.gaincount = stats.gaincount + 1
    end
    stats.recentwr = nil
end

-- Refresh only this leaderboard. A PB can change other players' placements;
-- a WR also changes their groups. Equal times share a placement, but one owns WR.
function TIMER:RefreshPlayerStats(map, style, mode)
    local c = self.FinishCache[map] and self.FinishCache[map][style] and self.FinishCache[map][style][mode]
    if not c or not c.wr then return end

    local placements = {}
    for index, time in ipairs(c.times) do
        if not placements[time] then placements[time] = index end
    end

    local tier = self:GetMapTier(map)
    for steamid, time in pairs(c.timesByUID) do
        local stats = self:GetPlayerStats(steamid)
        local data = self:GetPlayerStyleStats(steamid, style, mode)
        local record = data.records[map]

        if record then
            if record.placement then ApplyRecord(data, record, -1) end
            if record.wr or c.owner == steamid then stats.recentwr = nil end

            record.tier = tier
            record.placement = placements[time]
            record.group = PLAYER:FindGroup(time, c.wr, tier)
            record.wr = c.owner == steamid

            ApplyRecord(data, record, 1)
        end
    end
end

function TIMER:UpdatePlayerCompletions(steamid, map, count)
    local stats = self:GetPlayerStats(steamid)
    local previous = stats.mapplays[map]

    if previous == nil then stats.playedmaps = stats.playedmaps + 1 end
    stats.completions = stats.completions + count - (previous or 0)
    stats.mapplays[map] = count
    if not stats.mostplayed or count > stats.mostcount or count == stats.mostcount and map < stats.mostplayed then
        stats.mostplayed, stats.mostcount = map, count
    end
end

function TIMER:ResetPlayerRecordStats()
    self.PlayerStatsReady = false
    self.PlayerRecordStatsReady = false

    for _, stats in pairs(self.PlayerStats) do
        stats.modes = {}
        stats.syncsum, stats.synccount = 0, 0
        stats.gainsum, stats.gaincount = 0, 0
        stats.mapplays, stats.completions, stats.playedmaps = {}, 0, 0
        stats.mostplayed, stats.mostcount, stats.recentwr = nil, nil, nil
    end
end

function TIMER:BuildPlayerRecordStats()
    if self.PlayerRecordStatsReady or not self.FinishCacheReady or not self.MapTiersReady then return end

    for map, styles in pairs(self.FinishCache) do
        for style, modes in pairs(styles) do
            for mode in pairs(modes) do self:RefreshPlayerStats(map, style, mode) end
        end
    end

    for map, players in pairs(self.CompletionCache) do
        for steamid in pairs(players) do
            self:UpdatePlayerCompletions(steamid, map, self:GetPlayerCompletions(map, steamid))
        end
    end

    for map, players in pairs(self.MapPlays or {}) do
        for steamid in pairs(players) do
            self:UpdatePlayerCompletions(steamid, map, self:GetPlayerCompletions(map, steamid))
        end
    end

    self.PlayerRecordStatsReady = true
    self:PublishPlayerStats()
end

function TIMER:PublishPlayerStats()
    if not self.PlayerRecordStatsReady or not self.PlayerStatsDataReady or not Admin.LevelsReady then return end
    self.PlayerStatsReady = true

    for _, client in ipairs(player.GetHumans()) do
        Achievements:CheckMaps(client)
        Achievements:CheckWRHolder(client)

        if client.profilepending then
            local data = client.profilepending
            client.profilepending = nil
            NETWORK:SendPlayerProfile(client, data)
        end

        if client.topinfopending then
            local data = client.topinfopending
            client.topinfopending = nil
            NETWORK:SendPlayerTopInfo(client, data)
        end
    end
end

function TIMER:CachePlayerStageWR(map, style, mode, stage, steamid, time)
    self.PlayerStageWRs[map] = self.PlayerStageWRs[map] or {}
    self.PlayerStageWRs[map][style] = self.PlayerStageWRs[map][style] or {}
    self.PlayerStageWRs[map][style][mode] = self.PlayerStageWRs[map][style][mode] or {}

    local stages = self.PlayerStageWRs[map][style][mode]
    local previous = stages[stage]

    if previous and time >= previous.time then return end

    if previous then
        local old = self:GetPlayerStats(previous.owner).stagewrs
        old[mode][style] = old[mode][style] - 1
    end

    local counts = self:GetPlayerStats(steamid).stagewrs

    counts[mode] = counts[mode] or {}
    counts[mode][style] = (counts[mode][style] or 0) + 1
    stages[stage] = {owner = steamid, time = time}
end

function TIMER:CachePlayerLongJump(row)
    if row.type ~= "LongJump" then return end

    local stats = self:GetPlayerStats(row.steamid)
    local mode, style = tonumber(row.mode), tonumber(row.style)
    row.distance, row.sync = tonumber(row.distance) or 0, tonumber(row.sync) or 0
    stats.longjumps[mode] = stats.longjumps[mode] or {}

    local previous = stats.longjumps[mode][style]
    if previous and previous.distance >= row.distance then return end
    stats.longjumps[mode][style] = row

    stats.ljsync = nil
    for _, styles in pairs(stats.longjumps) do
        for _, record in pairs(styles) do
            if not stats.ljsync or record.sync > stats.ljsync.sync then stats.ljsync = record end
        end
    end
end

function TIMER:CachePlayerSSJ(steamid, speed, mode, data)
    local stats = self:GetPlayerStats(steamid)
    if stats.ssj and (speed < stats.ssj.speed or speed == stats.ssj.speed and mode >= stats.ssj.mode) then return end
    stats.ssj = {speed = speed, mode = mode, data = data}
end

-- Extra profile sources load once. Record rows and completion counts arrive
-- through the existing finish-cache load, so there is no second bhop_times scan.
function TIMER:BuildPlayerStats()
    if self.PlayerStatsLoading or self.PlayerStatsDataReady then return end
    self.PlayerStatsLoading = true
    self.PlayerStatsReady = false
    local loaded = 0

    local function finish()
        loaded = loaded + 1
        if loaded ~= 4 then return end
        self.PlayerStatsLoading = false
        self.PlayerStatsDataReady = true
        self:PublishPlayerStats()
    end

    local date = SQL.UseSQLite and "strftime('%Y/%m/%d', lastplayed)" or "DATE_FORMAT(lastplayed, '%Y/%m/%d')"
    SQL:Start("SELECT steamid, playtime, " .. date .. " AS lastplayed FROM bhop_playtime", function(rows)
        if not rows then return end
        for _, row in ipairs(rows) do
            local stats = self:GetPlayerStats(row.steamid)
            stats.playtime = tonumber(row.playtime) or 0
            stats.lastplayed = row.lastplayed
        end
        self.PlayerStatsPlaytimeReady = true
        local pending = self.PlayerStatsPlaytimePending or {}
        self.PlayerStatsPlaytimePending = nil
        for _, session in ipairs(pending) do self:SavePlayerPlaytime(session[1], session[2], session[3]) end
        finish()
    end)

    SQL:Start([[SELECT steamid, name, type, distance, gain, strafes, map, mode, style, date, sync, ljdata
        FROM ljtop_records WHERE type = 'LongJump']], function(rows)
        if not rows then return end
        for _, row in ipairs(rows) do self:CachePlayerLongJump(row) end
        finish()
    end)

    SQL:Start([[SELECT steamid, jumpspeed, mode, jumpdata FROM ssjtop_records
        WHERE style = 1 AND type = 'normal' AND mode > 0]], function(rows)
        if not rows then return end
        for _, row in ipairs(rows) do
            self:CachePlayerSSJ(row.steamid, tonumber(row.jumpspeed) or 0, tonumber(row.mode), row.jumpdata)
        end
        finish()
    end)

    SQL:Start([[SELECT t.uid, t.map, t.style, t.mode, t.stage, t.time FROM bhop_stagetimes AS t
        WHERE t.time > 0 AND t.id = (SELECT r.id FROM bhop_stagetimes AS r
            WHERE r.map = t.map AND r.style = t.style AND r.mode = t.mode AND r.stage = t.stage AND r.time > 0
            ORDER BY r.time ASC, r.id ASC LIMIT 1)]], function(rows)
        if not rows then return end
        for _, row in ipairs(rows) do
            self:CachePlayerStageWR(row.map, tonumber(row.style), tonumber(row.mode), tonumber(row.stage), row.uid, tonumber(row.time))
        end
        finish()
    end)
end

function TIMER:SavePlayerPlaytime(steamid, seconds, lastplayed)
    if not self.PlayerStatsPlaytimeReady then
        self.PlayerStatsPlaytimePending = self.PlayerStatsPlaytimePending or {}
        table.insert(self.PlayerStatsPlaytimePending, {steamid, seconds, lastplayed})
        return
    end

    local stats = self:GetPlayerStats(steamid)
    stats.playtime = stats.playtime + seconds
    stats.lastplayed = lastplayed
    SQL:Start(fo([[INSERT INTO bhop_playtime (steamid, playtime, lastplayed) VALUES (%s, %d, CURRENT_TIMESTAMP)]], SQL:Escape(steamid), seconds) .. SQL:Upsert("steamid", "playtime = playtime + VALUES(playtime), lastplayed = CURRENT_TIMESTAMP"))
end

function PLAYER:PlayTimeLeave(client)
    if not Iv(client) or client:IsBot() or client.playtimesaved then return end
    client.playtimesaved = true
    TIMER:SavePlayerPlaytime(client:SteamID(), fl(client:TimeConnected() or 0), os.date("%Y/%m/%d"))
end

----------------------------------------------
-- Profile getters: memory only, callbacks retained for existing callers.
----------------------------------------------
function TIMER:GetHighestCompletedTier(steamid, style, callback, mode)
    local data = self:GetPlayerStyleStats(steamid, style, mode or 1)
    local highest, map = nil, "unknown"
    for name, record in pairs(data.records) do
        if record.tier and (not highest or record.tier > highest) then highest, map = record.tier, name end
    end
    callback(highest or 0, map)
end

function TIMER:GetAverageTier(steamid, style, mode, callback)
    local data = self:GetPlayerStyleStats(steamid, style, mode)
    callback(Average(data.tiersum, data.tiercount))
end

function TIMER:GetAverageWRTier(steamid, style, mode, callback)
    local data = self:GetPlayerStyleStats(steamid, style, mode)
    callback(Average(data.wrtiersum, data.wrtiercount))
end

function TIMER:GetAveragePlayerWRTier(steamid, style, mode, callback)
    self:GetAverageWRTier(steamid, style, mode, callback)
end

function TIMER:GetWRCount(steamid, style, mode, callback)
    callback(self:GetPlayerStyleStats(steamid, style, mode).wrs)
end

function TIMER:GetStageWRCount(steamid, style, mode, callback)
    local counts = self:GetPlayerStats(steamid).stagewrs
    callback(counts[mode] and counts[mode][style] or 0)
end

function TIMER:GetLastWRMap(steamid, callback)
    local stats = self:GetPlayerStats(steamid)

    if not stats.recentwr then
        local latest
        stats.recentwr = {0, "-", 0}
        for _, styles in pairs(stats.modes) do
            for style, data in pairs(styles) do
                for map, record in pairs(data.records) do
                    if record.wr and (not latest or record.date > latest) then
                        latest = record.date
                        stats.recentwr = {style, map, record.time}
                    end
                end
            end
        end
    end

    callback(stats.recentwr)
end

function TIMER:GetAveragePlacement(steamid, style, mode, callback)
    local data = self:GetPlayerStyleStats(steamid, style, mode)
    callback(Average(data.placements, data.count))
end

function PLAYER:UserGetMapsCompletedCount(steamid, style, mode, callback)
    callback(TIMER:GetPlayerStyleStats(steamid, style, mode).count)
end

function TIMER:GetMapsLeft(steamid, style, callback, mode)
    local data = self:GetPlayerStyleStats(steamid, style, mode or 1)
    local total, completed = 0, 0
    for map in pairs(self.MapTiers or {}) do
        total = total + 1
        if data.records[map] then completed = completed + 1 end
    end
    callback(math.max(total - completed, 0), completed, total)
end

function TIMER:GetMostPlayedMapAndCount(steamid, callback)
    local stats = self:GetPlayerStats(steamid)
    callback(stats.mostplayed or "unknown", stats.mostcount or 0)
end

function TIMER:GetMostPlayedMapAndTier(steamid, style, callback)
    local stats = self:GetPlayerStats(steamid)
    local map = stats.mostplayed

    -- Completion counts are recorded per map across all styles and modes.
    callback(map or "unknown", map and self:GetMapTier(map) or 0)
end

function TIMER:GetMapWR(map, mode, style, callback)
    local c = self.FinishCache[map] and self.FinishCache[map][style] and self.FinishCache[map][style][mode]
    if callback then callback(c and c.wr or 0) end
end

function TIMER:BaseProfile(steamid, callback)
    local client = UTIL:FindBySteamID(steamid)
    local name = Iv(client) and client:Name() or self.PlayerLookup and self.PlayerLookup[steamid] or "Unknown"

    callback({steamid = steamid, steamid64 = util.SteamIDTo64(steamid), name = name})
end

function TIMER:GetAdminRank(steamid, callback)
    callback(Admin.Owners[steamid] and "owner" or Admin.Levels[steamid] or "Player")
end

function TIMER:GetAverageSync(steamid, callback)
    local stats = self:GetPlayerStats(steamid)
    callback(Average(stats.syncsum, stats.synccount))
end

function TIMER:GetAvgGain(steamid, callback)
    if not steamid then
        if callback then callback(0) end
        return
    end

    local stats = self:GetPlayerStats(steamid)
    callback(Average(stats.gainsum, stats.gaincount))
end

function TIMER:GetLastPlayed(steamid, callback)
    local client = UTIL:FindBySteamID(steamid)
    callback(Iv(client) and os.date("%Y/%m/%d") or self:GetPlayerStats(steamid).lastplayed or "N/A")
end

function TIMER:GetPlayTime(steamid, callback)
    local playtime = self:GetPlayerStats(steamid).playtime
    local client = UTIL:FindBySteamID(steamid)
    if Iv(client) and not client.playtimesaved then playtime = playtime + fl(client:TimeConnected()) end

    callback(fo("%d hrs %d mins on record", fl(playtime / 3600), fl((playtime % 3600) / 60)))
end

function TIMER:GetTotalCompletions(steamid, callback)
    callback(self:GetPlayerStats(steamid).completions)
end

function TIMER:GetAverageCompletions(steamid, callback)
    local stats = self:GetPlayerStats(steamid)
    callback(Average(stats.completions, stats.playedmaps))
end

function TIMER:GetGroup1Times(steamid, style, mode, tier, callback)
    local group = self:GetPlayerStyleStats(steamid, style, mode).groups[tier]
    callback(group and group.first or 0)
end

function TIMER:GetAverageGroupPlacement(steamid, style, mode, tier, callback)
    local group = self:GetPlayerStyleStats(steamid, style, mode).groups[tier]
    callback(group and Average(group.sum, group.count) or 0)
end

function TIMER:GetBestLongJumpRecord(steamid, callback)
    local best

    -- Profiles use Normal LongJump PBs across the main and bonus courses.
    for mode, styles in pairs(self:GetPlayerStats(steamid).longjumps) do
        local record = styles[1]
        if mode > 0 and record and record.type == "LongJump" and (not best or record.distance > best.distance) then
            best = record
        end
    end

    callback(best)
end

function TIMER:GetLJTopRecord(steamid, callback)
    if not steamid then
        if callback then callback(0, {}) end
        return
    end

    local record = self:GetPlayerStats(steamid).ljsync
    local data = record and record.ljdata

    if isstring(data) then data = util.JSONToTable(data) end
    if callback then callback(record and record.sync or 0, istable(data) and data or {}) end
end

function TIMER:GetHighestSSJ(steamid, callback)
    if not steamid then
        if callback then callback(0, {}) end
        return
    end

    local record = self:GetPlayerStats(steamid).ssj
    local data = record and record.data

    if isstring(data) then data = util.JSONToTable(data) end
    if callback then callback(record and record.speed or 0, istable(data) and data or {}) end
end