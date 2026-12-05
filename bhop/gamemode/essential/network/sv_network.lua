--[[-------------------------------------------------------------------
	 Bunny Hop
		file by: fibzy (www.steamcommunity.com/id/fibzy_)

		file: sv_network.lua
		desc:  Handles serverside timer networking and for Bunny Hop.
----------------------------------------------------------------------]]

-- Math funcs
local tonumber, pairs, ipairs = tonumber, pairs, ipairs
local fo, fl, round = string.format, math.floor, math.Round
local Iv, table_insert = IsValid, table.insert

local function sq(str)
    return SQL:Escape(str)
end

function NETWORK:CanRequest(client, id, delay)
    if not Iv(client) then return false end
    client.requesttimes = client.requesttimes or {}
    local now = CurTime()
    if (client.requesttimes[id] or 0) > now then return false end
    client.requesttimes[id] = now + (delay or 0.25)
    return true
end

function NETWORK:InvalidateWRCache(map)
    self.WRVersions = self.WRVersions or {}
    self.WRVersions[map] = (self.WRVersions[map] or 0) + 1
    if self.WRCache then self.WRCache[map] = nil end
end

-----------------------------
--  Toggle zone editior
-----------------------------
NETWORK:GetNetworkMessage("ZEdit", function(client, args)
    if not Iv(client) or not Admin:HasAccessLevel(client, "zoner") then return end
    local action = args[1] 
    local zoneType = args[2] 
    if not table.HasValue(Zones.Types, zoneType) then return end

    if action == "toggle" then
        if Zones.Editor[client] then
            Zones:CancelSet(client, true)
            UTIL:Notify(client, GR, "Zones", "Zone editor closed.")
        else
            Zones:StartSet(client, zoneType)
            UTIL:Notify(client, DF, "Zones", "Zone editor started.")
        end
    end
end)

-----------------------------
--  Send zones to admins
-----------------------------
NETWORK:GetNetworkMessage("admin.zones", function(client, args)
    if not Iv(client) or not Admin:HasAccessLevel(client, "zoner") then return end
    local action = args[1] 
    local data = args[2] 

    if action ~= "newzone" or not istable(data) then return end

    local zoneType = data[1] 
    local startPos = data[2] 
    local endPos = data[3] 
    local mins = data[4] 
    local maxs = data[5] 
    local option = tonumber(data[6]) or 1

    if not table.HasValue(Zones.Types, zoneType) then return end
    if not isvector(startPos) or not isvector(endPos) or not isvector(mins) or not isvector(maxs) then return end
    if option ~= option or option < 1 or option > 65535 or option ~= fl(option) then return end
    for i = 1, 3 do
        for _, pos in ipairs({startPos, endPos, mins, maxs}) do
            if pos[i] ~= pos[i] or math.abs(pos[i]) == math.huge then return end
        end
        if mins[i] >= maxs[i] then return end
    end

    -- Stage separately
    if zoneType == "stage" then 
        Zones.Editor[client] = {Start = startPos, End = endPos, Type = zoneType, Min = mins, Max = maxs, Active = true, StageID = option}
    else
        Zones.Editor[client] = {Start = startPos, End = endPos, Type = zoneType, Min = mins, Max = maxs, Active = true, BonusID = option}
    end

    Zones:FinishSet(client)
end)

-----------------------------
--  Place a polygon zone
-----------------------------
NETWORK:GetNetworkMessage("admin.polygon", function(client, args)
    if not Iv(client) or not Admin:HasAccessLevel(client, "zoner") or not NETWORK:CanRequest(client, "admin.polygon", 1) then return end
    if not istable(args) then return end
    local zoneType, points, bottom, top, option = args[1], args[2], args[3], args[4], tonumber(args[5]) or 1
    if not table.HasValue(Zones.Types, zoneType) then return end
    if not isnumber(bottom) or not isnumber(top) or bottom ~= bottom or top ~= top
        or math.abs(bottom) > 3.402823466e38 or math.abs(top) > 3.402823466e38 or top <= bottom then return end
    if option ~= option or option < 1 or option > 65535 or option ~= fl(option) then return end

    local polygon, err = Zones:BuildPolygon(points)
    if not polygon then
        UTIL:Print(client, "Admin", err)
        return
    end

    local mins, maxs = Vector(polygon.minx, polygon.miny, bottom), Vector(polygon.maxx, polygon.maxy, top)
    for i = 1, 3 do
        if mins[i] >= maxs[i] then return end
    end
    local editor = {Start = mins, End = maxs, Min = mins, Max = maxs, Type = zoneType, Active = true, Polygon = polygon}
    if zoneType == "stage" then
        editor.StageID = option
    elseif zoneType == "tpzonestart" or zoneType == "tpzoneend" then
        editor.TPID = option
    else
        editor.BonusID = option
    end
    Zones.Editor[client] = editor
    Zones:FinishSet(client)
end)

-----------------------------
--  Cancel placement
-----------------------------
NETWORK:GetNetworkMessage("CancelZonePlacement", function(client)
    if not Iv(client) or not Admin:HasAccessLevel(client, "zoner") then return end
    Zones:CancelSet(client, true)
end)

-----------------------------
--  Remove a zone
-----------------------------
NETWORK:GetNetworkMessage("admin.removezone", function(client, zoneID)
	if not Iv(client) or not Admin:HasAccessLevel(client, "zoner") then return end
	local id = isnumber(zoneID) and zoneID or tonumber(zoneID[1])

	if not id or not Zones:RemoveZone(id) then
		UTIL:Notify(client, DR, "Zones", "Invalid Zone ID.")
		return
	end

	Zones:Reload(client)
	UTIL:Notify(client, DF, "Zones", "Zone ID " .. id .. " removed.")
end)

-----------------------------
-- Send zone cache
-----------------------------
NETWORK:GetNetworkMessage("admin.getzones", function(client)
	if not Iv(client) or not Admin:HasAccessLevel(client, "zoner") then return end

	Zones:SendZoneCache(client)
end)

-----------------------------
-- RTV Callback
-----------------------------
NETWORK:GetNetworkMessage("VoteCallback", function(client, vote)
	if istable(vote) then 
		vote = vote[1] 
	end

	if not isnumber(vote) then return end 

	MV:ReceiveVote(client, vote)
end)

-----------------------------
-- Drop weapon
-----------------------------
NETWORK:GetNetworkMessage("drop_weapon", function(client)
    if Iv(client) and client:Alive() then 
        local wep = client:GetActiveWeapon()
        if Iv(wep) then 
            client:DropWeapon(wep)
        end
    end
end)

-----------------------------
-- Menu Request Top
-----------------------------
UI:AddListener("RequestTop", function(client, data)
    if not NETWORK:CanRequest(client, "RequestTop") then return end
    local mode, style, page = tonumber(data[1]) or 1, tonumber(data[2]) or 1, tonumber(data[3]) or 1
    if not TIMER:IsValidStyle(style) or mode ~= fl(mode) or mode == 0 or math.abs(mode) > 127 then return end
    if page ~= page or page < 1 or page > 1000000 then return end
    page = fl(page)
    local perPage = 50

    TIMER:BuildLeaderboard(mode, style, function(leaderboard)
        if not Iv(client) then return end
        local total = #leaderboard
        if total == 0 then 
            UI:SendToClient(client, "TopList", {}, 0, page)
            return
        end

        local startIndex = (page - 1) * perPage + 1
        local endIndex = math.min(startIndex + perPage - 1, total)

        local displayList = {}
        for i = startIndex, endIndex do 
            local e = leaderboard[i]
            if e then 
                table_insert(displayList, {name = e.name, steamid = e.steamid, points = e.points, style = style, placement = e.placement, rank = e.rankID, rankName = e.rankName, rankColor = e.rankColor, completions = e.completions or 0})
            end
        end
        UI:SendToClient(client, "TopList", displayList, total, page)
    end)
end)

-----------------------------
-- Menu Top Info Request
-----------------------------
function NETWORK:SendPlayerTopInfo(client, data)
    if not Iv(client) then return end
    if not TIMER.PlayerStatsReady then
        client.topinfopending = data
        return
    end

    local mode = tonumber(data[1]) or 1
    local style = tonumber(data[2]) or 1
    local steamID = data[3]
    if not steamID or steamID == "" then
        steamID = client:SteamID()
    end

    local results = {}
    local done, needed = 0, 0
    local collecting = true

    local function sendInfo()
        if collecting or done ~= needed or not Iv(client) then return end
        local avgMapComp = (results.completed > 0 and results.totalMaps > 0) and round((results.completed / results.totalMaps) * 100) .. "%" or "0%"
        local highestCompletion = {results.mostPlayedCount or 0, results.mostPlayed or "N/A"}

        UI:SendToClient(client, "GetTopInfo", results.completed or 0, highestCompletion, results.wrsObtained or 0, results.lastWRMap or "None", avgMapComp, results.avgTier or 0, results.avgPlacement or 0, results.avgWRTier or 0, results.mapsLeft or 0, results.completed or 0)
    end

    local function wrap(fn)
        needed = needed + 1
        return function(...)
            fn(...)
            done = done + 1
            sendInfo()
        end
    end

    -- Wrap each request
    TIMER:GetMapsLeft(steamID, style, wrap(function(mapsLeft, completed, totalMaps)
        results.mapsLeft, results.completed, results.totalMaps = mapsLeft, completed, totalMaps
    end), mode)

    TIMER:GetHighestCompletedTier(steamID, style, wrap(function(highestTier, tierMap)
        results.highestTier, results.tierMap = highestTier, tierMap
    end), mode)

    TIMER:GetAverageTier(steamID, style, mode, wrap(function(avgTier)
        results.avgTier = avgTier
    end))

    TIMER:GetAverageWRTier(steamID, style, mode, wrap(function(avgWRTier)
        results.avgWRTier = avgWRTier
    end))

    TIMER:GetWRCount(steamID, style, mode, wrap(function(wrsObtained)
        results.wrsObtained = wrsObtained
    end))

    TIMER:GetAveragePlacement(steamID, style, mode, wrap(function(avgPlacement)
        results.avgPlacement = avgPlacement
    end))

    TIMER:GetMostPlayedMapAndCount(steamID, wrap(function(map, count)
        results.mostPlayed, results.mostPlayedCount = map, count
    end))

    TIMER:GetLastWRMap(steamID, wrap(function(lastWRMap)
        results.lastWRMap = lastWRMap
    end))

    collecting = false
    sendInfo()
end

UI:AddListener("RequestTopInformation", function(client, data)
    if not NETWORK:CanRequest(client, "RequestTopInformation", 1) then return end
    NETWORK:SendPlayerTopInfo(client, data)
end)

-----------------------------
-- Cached menu pages
-----------------------------
local menuVersion = 0
local menuColumns = {
    mapsleft = {"map", "tier"},
    personalrecords = {"map", "tier", "time"},
    worldrecords = {"map", "tier", "time"},
    players = {"name", "steamid"}
}

function NETWORK:InvalidateMenuCache(mode, style, steamid, playersChanged)
    menuVersion = menuVersion + 1
    for _, client in ipairs(player.GetHumans()) do
        for id, cache in pairs(client.menucache or {}) do
            if not mode or id == "players" and playersChanged or id ~= "players" and
                cache.mode == mode and cache.style == style and (id == "worldrecords" or client:SteamID() == steamid) then
                client.menucache[id] = nil
            end
        end
    end
    self:StartNetworkMessage(false, "menucache_invalidate", mode, style, steamid, playersChanged)
end

local function SendMenuPage(client, id, args)
    local request = tonumber(args[7]) or 0
    if id == "players" and not TIMER.PlayerLookupReady or
        id ~= "players" and (not TIMER.FinishCacheReady or not TIMER.MapTiersReady) then
        return NETWORK:StartNetworkMessage(client, id .. "_loading", request)
    end

    local mode, style = tonumber(args[1]) or 1, tonumber(args[2]) or 1
    local page = math.Clamp(fl(tonumber(args[3]) or 1), 1, 1000000)
    local search = string.lower(string.sub(tostring(args[4] or ""), 1, 128))
    local column = menuColumns[id][tonumber(args[5]) or 0] or (id == "players" and "name" or "tier")
    local descending = args[6] == true

    -- One query result per menu and player; later pages only slice this list.
    client.menucache = client.menucache or {}
    local cache = client.menucache[id]
    if not cache or cache.mode ~= mode or cache.style ~= style or
        cache.search ~= search or cache.column ~= column or cache.descending ~= descending then
        local rows = {}
        local steamid = client:SteamID()
        if id == "players" then
            for uid, name in pairs(TIMER.PlayerLookup) do
                rows[#rows + 1] = {name = name, steamid = uid}
            end
        else
            for map, tier in pairs(TIMER.MapTiers) do
                local styles = TIMER.FinishCache[map]
                local modes = styles and styles[style]
                local record = modes and modes[mode]
                local time = record and record.timesByUID[steamid]
                if id == "mapsleft" and not time then
                    rows[#rows + 1] = {map = map, tier = tier}
                elseif id == "personalrecords" and time then
                    rows[#rows + 1] = {map = map, tier = tier, time = time}
                elseif id == "worldrecords" and record and record.owner == steamid then
                    rows[#rows + 1] = {map = map, tier = tier, time = record.wr}
                end
            end
        end

        if search ~= "" then
            local filtered = {}
            for _, row in ipairs(rows) do
                for _, value in pairs(row) do
                    if string.find(string.lower(tostring(value)), search, 1, true) then
                        filtered[#filtered + 1] = row
                        break
                    end
                end
            end
            rows = filtered
        end

        table.sort(rows, function(a, b)
            local av, bv = a[column], b[column]
            if isstring(av) then av, bv = string.lower(av), string.lower(bv) end
            if av == bv then return (a.map or a.steamid) < (b.map or b.steamid) end
            if descending then return av > bv end
            return av < bv
        end)

        cache = {version = menuVersion, mode = mode, style = style, search = search,
            column = column, descending = descending, rows = rows}
        client.menucache[id] = cache
    end

    local rows = {}
    local first = (page - 1) * 50 + 1
    for index = first, math.min(first + 49, #cache.rows) do
        rows[#rows + 1] = cache.rows[index]
    end
    NETWORK:StartNetworkMessage(client, id .. "_get", rows, #cache.rows, page, request, cache.version)
end

for id in pairs(menuColumns) do
    NETWORK:GetNetworkMessage(id, function(client, args)
        SendMenuPage(client, id, args)
    end)
end

local function FormatRecord(row, map)
    local dateStr = row.date or "01/01/1970 00:00:00"
    local day, month, year, hour, min, sec = string.match(dateStr, "(%d+)/(%d+)/(%d+) (%d+):(%d+):(%d+)")
    local timestamp = os.time({day = tonumber(day) or 1, month = tonumber(month) or 1, year = tonumber(year) or 1970, hour = tonumber(hour) or 0, min = tonumber(min) or 0, sec = tonumber(sec) or 0})
    return {name = row.player or "Unknown", steamid = row.uid or "N/A", time = tonumber(row.time) or 0, map = map, jumps = tonumber(row.jumps) or 0, strafes = tonumber(row.strafes) or 0, tspeed = tonumber(row.tspeed) or 0, points = tonumber(row.points) or 0, date = timestamp, again = tonumber(row.again) or 0, crouchboosts = tonumber(row.crouchboosts) or 0, sync = tonumber(row.sync) or 0, completions = tonumber(row.completions) or 0}
end

local function SendWRPage(client, results, page, map, mode, style, details)
    if not Iv(client) then return end

    if details then
        for place, row in ipairs(results) do
            if row.uid == details.steamid then
                return UI:SendToClient(client, "RecordStatistics", details.request, FormatRecord(row, map), FormatRecord(results[1], map), place, map, mode, style, TIMER:GetMapTier(map))
            end
        end

        UI:SendToClient(client, "RecordStatistics", details.request, false)
        UTIL:Print(client, "Notification", "This record is no longer available.")
        return
    end

    local perPage, offset = 50, (page - 1) * 50
    local total = #results
    local paged = {}

    for i = offset + 1, math.min(offset + perPage, total) do
        local row = results[i]
        if row then table_insert(paged, FormatRecord(row, map)) end
    end

    UI:SendToClient(client, "WRList", paged, total, page, map, mode, style)
end

local function RequestWRPage(client, mode, style, page, map, details)
    NETWORK.WRCache = NETWORK.WRCache or {}
    NETWORK.WRVersions = NETWORK.WRVersions or {}
    local version = NETWORK.WRVersions[map] or 0
    NETWORK.WRCache[map] = NETWORK.WRCache[map] or {}
    local mapCache = NETWORK.WRCache[map]
    local key = mode .. "_" .. style
    local cache = mapCache[key]

    if cache and cache.results then
        return SendWRPage(client, cache.results, page, map, mode, style, details)
    end

    local request = {client = client, page = page, details = details}
    if cache then
        for _, pending in ipairs(cache.waiting) do
            if pending.client == client and (pending.details ~= nil) == (details ~= nil) then
                pending.page = page
                pending.details = details
                return
            end
        end
        cache.waiting[#cache.waiting + 1] = request
        return
    end

    cache = {waiting = {request}}
    mapCache[key] = cache

    local query = fo([[SELECT t.player, t.uid, t.time, t.jumps, t.strafes, t.tspeed, t.points, t.date, t.again, t.sync, t.crouchboosts, COALESCE(m.completions, 0) AS completions FROM bhop_times t LEFT JOIN bhop_mapplays m ON m.uid = t.uid AND m.map = %s WHERE t.map = %s AND t.mode = %d AND t.style = %d ORDER BY t.time ASC]], sq(map), sq(map), mode, style)
    SQL:Start(query, function(results)
        if version ~= (NETWORK.WRVersions[map] or 0) then
            for _, pending in ipairs(cache.waiting) do
                if Iv(pending.client) then RequestWRPage(pending.client, mode, style, pending.page, map, pending.details) end
            end

            return
        end

        results = results or {}

        local finish = TIMER.FinishCache and TIMER.FinishCache[map] and TIMER.FinishCache[map][style] and TIMER.FinishCache[map][style][mode]
        local wrTime = finish and finish.wr
        local totalPlayers = finish and (finish.totalPlayers or table.Count(finish.timesByUID or {})) or 0
        local tier = TIMER:GetMapTier(map)

        -- SQL points can be stale after the WR changes. Always build the
        -- displayed value from the current WR, owner and placement count.
        if wrTime and wrTime > 0 then
            for _, row in ipairs(results) do
                local uid = tostring(row.uid or "")
                local time = tonumber(row.time)
                local completions = TIMER.GetPlayerCompletions and TIMER:GetPlayerCompletions(map, uid) or tonumber(row.completions) or 0

                if time and time > 0 then
                    row.points = PLAYER:CalculateMapPoints(tier, wrTime, time, totalPlayers, finish.owner == uid)
                    row.completions = completions
                end
            end
        end

        -- Pending records are the live authority for this server session. A
        -- persisted pending PB can already exist in SQL, so replace by UID
        -- instead of comparing rounded database times.
        local pendingByUID = {}
        for _, rec in pairs(TIMER.PendingRecords or {}) do
            local info = rec.info
            local best = tonumber(rec.best)
            local uid = info and tostring(info.steamid or "") or ""

            if info and uid ~= "" and best and best > 0 and info.map == map and tonumber(info.style) == style and tonumber(info.mode) == mode then
                local current = pendingByUID[uid]
                if not current or best < current.best then
                    pendingByUID[uid] = {info = info, best = best}
                end
            end
        end

        for i = #results, 1, -1 do
            local uid = tostring(results[i].uid or "")
            if pendingByUID[uid] then
                table.remove(results, i)
            end
        end

        for uid, pending in pairs(pendingByUID) do
            local info = pending.info
            local time = pending.best
            local liveWR = wrTime or time
            local completions = TIMER.GetPlayerCompletions and TIMER:GetPlayerCompletions(map, uid) or 0
            local livePoints = PLAYER:CalculateMapPoints(tier, liveWR, time, totalPlayers, finish and finish.owner == uid)

            table_insert(results, {
                player = info.player or "Unknown",
                uid = uid,
                time = time,
                jumps = info.jumps or 0,
                strafes = info.strafes or 0,
                tspeed = info.tspeed or 0,
                sync = info.sync or 0,
                points = livePoints,
                date = info.date or os.date("%d/%m/%Y %H:%M:%S"),
                again = info.again or 0,
                crouchboosts = info.crouchboosts or 0,
                completions = completions
            })
        end

        -- Resort leaderboard
        table.sort(results, function(a, b)
            return (tonumber(a.time) or math.huge) < (tonumber(b.time) or math.huge)
        end)

        cache.results = results
        local waiting = cache.waiting
        cache.waiting = nil
        for _, pending in ipairs(waiting) do SendWRPage(pending.client, results, pending.page, map, mode, style, pending.details) end
    end, function()
        if mapCache[key] == cache then mapCache[key] = nil end
        for _, pending in ipairs(cache.waiting) do
            if Iv(pending.client) then UTIL:Print(pending.client, "Notification", "Records could not be loaded. Please retry.") end
        end
    end)
end

UI:AddListener("RequestWR", function(client, data)
    local mode, style = tonumber(data[1]) or 1, tonumber(data[2]) or 1
    local page = tonumber(data[3]) or 1
    local map = data[4] or game.GetMap()

    if not TIMER:IsValidStyle(style) or mode ~= fl(mode) or mode == 0 or math.abs(mode) > 127 then return end
    if page ~= page or page < 1 or page > 1000000 then return end
    if not isstring(map) or #map > 128 then return end
    if map ~= game.GetMap() and not (TIMER.FinishCache and TIMER.FinishCache[map]) and not (TIMER.MapTiers and TIMER.MapTiers[map]) then return end

    -- A row click requests one record and its WR comparison instead of a page.
    local details
    if data[5] ~= nil then
        local steamid, request = data[5], tonumber(data[6])
        if not isstring(steamid) or not string.match(steamid, "^STEAM_%d:%d:%d+$") then return end
        if not request or request ~= request or request < 1 or request > 2147483647 or request ~= fl(request) then return end
        details = {steamid = steamid, request = request}
    end

    RequestWRPage(client, mode, style, fl(page), map, details)
end)

-----------------------------
-- Menu World Records Request Averages
-- DOTO: Cache query
-----------------------------
UI:AddListener("RequestAverages", function(client, data)
    local request = tonumber(data[4]) or 0
    if not NETWORK:CanRequest(client, "RequestAverages", 0.5) then
        return UI:SendToClient(client, "RetrieveAverages", false, false, false, request)
    end

    local mode = tonumber(data[1]) or 1
    local style = tonumber(data[2]) or 1
    local steamid = data[3] or client:SteamID()
    local avg_gain, avg_sync, avg_completions = 0, 0, 0

    local query = fo([[SELECT AVG(again) AS avg_gain, AVG(sync) AS avg_sync, AVG(completions) AS avg_completions FROM (SELECT t.again, t.sync, IFNULL(m.completions, 0) as completions FROM bhop_times AS t LEFT JOIN bhop_mapplays AS m ON t.uid = m.uid AND t.map = m.map WHERE t.uid = %s AND t.mode = %d AND t.style = %d) as sub]], sq(steamid), mode, style)
    SQL:Start(query, function(result)
        if not Iv(client) then return end
        if result and result[1] then 
            avg_gain = tonumber(result[1].avg_gain) or 0
            avg_sync = tonumber(result[1].avg_sync) or 0
            avg_completions = tonumber(result[1].avg_completions) or 0
        end

        UI:SendToClient(client, "RetrieveAverages", avg_gain, avg_sync, avg_completions, request)
    end)
end)

-----------------------------
-- SSJTop Menu Networking
-----------------------------
UI:AddListener("RequestSSJTop", function(client, data)
    local ssjtype, style = tonumber(data[1]), tonumber(data[2])
    local page = tonumber(data[3]) or 1
    local map, request = data[4] or game.GetMap(), data[5]

    if (ssjtype ~= 1 and ssjtype ~= 2) or not TIMER:IsValidStyle(style) then return end
    if page < 1 or page ~= math.floor(page) or not isnumber(request) then return end

    SSJTop:LoadPoints(function(ready)
        if not Iv(client) then return end
        local styles = ready and SSJTop.PointLists[ssjtype == 2 and "duck" or "normal"]
        local board = styles and styles[style] or {}
        local list = {}
        for i = (page - 1) * 50 + 1, math.min(page * 50, #board) do
            local entry = board[i]
            list[#list + 1] = {name = entry.name or "Unknown", steamid = entry.steamid, speed = entry.speed}
        end

        UI:SendToClient(client, "SSJTopList", list, #board, page, map, ssjtype, style, request)
    end)
end)

-----------------------------
--  Request SSJ Stats
-----------------------------
local function RequestSSJStats(client, data)
    if not Iv(client) then return end

    local ssjtype, style = tonumber(data[1]), tonumber(data[2])
    local steamid, request = data[3], data[4]

    if (ssjtype ~= 1 and ssjtype ~= 2) or not TIMER:IsValidStyle(style) then return end
    if not isstring(steamid) or not string.match(steamid, "^STEAM_%d:%d:%d+$") then return end
    if not isnumber(request) then return end

    -- Keep only the latest selection while one query is running.
    if client.ssjstatspending then client.ssjstatsqueued = data; return end

    client.ssjstatspending = true

    local function finish(record)
        if not Iv(client) then return end

        UI:SendToClient(client, "RetrieveSSJStats", ssjtype, style, record and 1 or 0, record or {}, steamid, request)
        client.ssjstatspending = nil

        local queued = client.ssjstatsqueued

        client.ssjstatsqueued = nil
        if queued then RequestSSJStats(client, queued) end
    end

    SSJTop:LoadPoints(function(ready)
        if not Iv(client) then return end
        if not ready then finish(); return end
        local typeName = ssjtype == 2 and "duck" or "normal"
        local query = fo([[SELECT name, jumpspeed, gain, strafes, date, jumpdata, map FROM ssjtop_records
            WHERE steamid = %s AND style = %d AND type = %s AND mode > 0 AND jumpspeed > %d
            ORDER BY jumpspeed DESC, mode ASC LIMIT 1]], sq(steamid), style, sq(typeName), SSJTop.MinimumSpeed)
        SQL:Start(query, function(rows)
            local row = rows and rows[1]
            if not row then finish(); return end
            local jumps, gain, strafes = SSJTop:GetRecordStats(row)
            local points, placement = SSJTop:GetRecordPoints(typeName, style, steamid)
            finish({name = row.name, steamid = steamid, speed = tonumber(row.jumpspeed),
                gain = gain, strafes = strafes, date = row.date, map = row.map,
                jumpList = jumps, points = points, placement = placement})
        end, function() finish() end)
    end)
end
UI:AddListener("RequestSSJStats", RequestSSJStats)

-----------------------------
-- LJTop Menu Networking
-----------------------------
UI:AddListener("RequestLJTop", function(client, data)
    if not Iv(client) then return end
    local jumpType, style = tonumber(data[1]), tonumber(data[2])
    local page = tonumber(data[3]) or 1
    local map, request = game.GetMap(), data[5]
    local typeName = TIMER:GetLJTypeName(jumpType)

    if not typeName or not TIMER:IsValidStyle(style) then return end
    if page < 1 or page > 100000 or page ~= math.floor(page) or not isnumber(request) then return end
    client.ljlistrequest = request

    LJTop:LoadRecords(function(ready)
        if not Iv(client) or client.ljlistrequest ~= request then return end
        local board = ready and LJTop:GetBoard(typeName, style) or {}
        local list = {}
        for i = (page - 1) * 50 + 1, math.min(page * 50, #board) do
            list[#list + 1] = board[i]
        end

        UI:SendToClient(client, "LJTopList", list, #board, page, map, jumpType, style, request, ready)
    end)
end)

-----------------------------
-- Exact LJ record breakdown
-----------------------------
local function RequestLJStats(client, data)
    if not Iv(client) then return end
    local steamid, typeName = data[1], data[2]
    local style, mode, request = tonumber(data[3]), tonumber(data[4]), data[5]

    if not isstring(steamid) or not string.match(steamid, "^STEAM_%d:%d:%d+$") then return end
    if not table.HasValue(TIMER.LJTypes, typeName) or not TIMER:IsValidStyle(style) then return end
    if not mode or mode < 1 or mode > 127 or mode ~= math.floor(mode) or not isnumber(request) then return end
    if client.ljstatspending then client.ljstatsqueued = data; return end
    client.ljstatspending = true

    local function finish(record)
        if not Iv(client) then return end
        local jumps = record and LJTop:GetRecordStats(record) or {}
        if record then
            record.ljdata = nil
            record.mode, record.style = mode, style
            record.distance, record.sync = tonumber(record.distance) or 0, tonumber(record.sync) or 0
            record.gain, record.strafes = tonumber(record.gain) or 0, tonumber(record.strafes) or 0
        end
        UI:SendToClient(client, "RetrieveLJStats", typeName, style, record and 1 or 0,
            jumps, steamid, record or {}, request, mode)
        client.ljstatspending = nil

        local queued = client.ljstatsqueued
        client.ljstatsqueued = nil
        if queued then RequestLJStats(client, queued) end
    end

    local query = fo([[SELECT steamid, name, type, distance, gain, strafes, sync, date, map, mode, style, ljdata
        FROM ljtop_records WHERE steamid = %s AND type = %s AND style = %d AND mode = %d AND distance >= %d LIMIT 1]],
        sq(steamid), sq(typeName), style, mode, LJTop.MinimumDistance)
    SQL:Start(query, function(records)
        finish(records and records[1])
    end, function() finish() end)
end

UI:AddListener("RequestLJStats", RequestLJStats)

-----------------------------
-- Menu Network Get Tier
-----------------------------
UI:AddListener("GetTier", function(client, data)
	local map = tostring(data[1])
	TIMER:GetMapTier(map, function(tier) 
		UI:SendToClient(client, "RetrieveTier", tier or 0)
	end)
end)

-----------------------------
-- Menu Request Modes For Map
-- DOTO: Cache query
-----------------------------
UI:AddListener("RequestModesForMap", function(client, data)
	local map = SQL:Escape(tostring(data[1]))
	local response = {}

	local query = fo([[SELECT DISTINCT style, mode FROM bhop_times WHERE map = %s]], map)

	SQL:Start(query, function(results) 
		for _, row in ipairs(results or {}) do 
			local style = tonumber(row.style) or 1
			local mode = tonumber(row.mode) or 1

			table_insert(response, {style = style, mode = mode})
		end

		UI:SendToClient(client, "ModesForMaps", map, response)
	end)
end)

-----------------------------
-- Request Rank Postion
-----------------------------
UI:AddListener("RequestRank", function(client, data)
    PLAYER:GetRankData(client, function(rankData)
        if not rankData then return end 

        -- send back to client
        UI:SendToClient(client, "RankData", {
            name = client:Name(),
            points = rankData.points,
            placement = rankData.placement,
            total = #rankData.leaderboard,
            nextName = rankData.leaderboard[rankData.placement - 1] and rankData.leaderboard[rankData.placement - 1].name or "None",
            nextPoints = rankData.leaderboard[rankData.placement - 1] and rankData.leaderboard[rankData.placement - 1].points or 0
        })
    end)
end)

-----------------------------
-- Menu Network Commands 
-----------------------------
NETWORK:GetNetworkMessage("commandslist", function(client, data)
    local list = {}

    for name, meta in pairs(Command.Metadata) do
        table_insert(list, {
            command = meta.Aliases[1],
            commands = table.concat(meta.Aliases, ", "),
            description = Command:GetDescription(name, meta, client)
        })
    end

    -- Sort alphabetically by first alias
    table.sort(list, function(a, b)
        return string.lower(a.command) < string.lower(b.command)
    end)

    NETWORK:StartNetworkMessage(client, "commandslist_get", unpack(list))
end)

-----------------------------
-- Network user map request from UI
-----------------------------
NETWORK:GetNetworkMessage("GetRequestList", function(client)
    if not Iv(client) then return end 
    TIMER:SendRequestList(client)
end)

-----------------------------
-- Request Profile Network
-----------------------------
function NETWORK:SendPlayerProfile(client, data)
    if not Iv(client) then return end
    if not TIMER.PlayerStatsReady or not TIMER.RankCacheReady then
        client.profilepending = data
        return
    end

    local steamid = tostring(data[1])
    local style = tonumber(data[2]) or 1
    local mode = tonumber(data[3]) or 1
    local tier = tonumber(data[4]) or 1

    local profile = {} 
    local done, needed = 0, 0
    local collecting = true

    local function sendProfile()
        if not collecting and done == needed and Iv(client) then
            UI:SendToClient(client, "ProfileRequest", profile)
        end
    end

    local function wrap(fn)
        needed = needed + 1
        return function(...)
            fn(...)
            done = done + 1
            sendProfile()
        end
    end

    TIMER:BaseProfile(steamid, wrap(function(base)
        table.Merge(profile, base)
    end))

    TIMER:GetAdminRank(steamid, wrap(function(role)
        profile.role = role
    end))

    TIMER:GetAverageSync(steamid, wrap(function(avgSync)
        profile.sync = fo("%.2f%%", avgSync)
    end))

    TIMER:GetWRCount(steamid, style, mode, wrap(function(wrCount)
        profile.wrs = wrCount
    end))

    TIMER:GetStageWRCount(steamid, style, mode, wrap(function(wrStageCount)
        profile.stagewrs = wrStageCount
    end))

    TIMER:GetLastWRMap(steamid, wrap(function(lastWR)
        profile.recentwr = lastWR
    end))

    TIMER:GetLastPlayed(steamid, wrap(function(lastPlayed)
        profile.lastplayed = lastPlayed
    end))

    TIMER:GetTotalCompletions(steamid, wrap(function(totalComps)
        profile.completions = totalComps
    end))

    TIMER:GetMostPlayedMapAndTier(steamid, style, wrap(function(mapplayed, t)
        profile.mapplayed = mapplayed or "unknown"
        profile.tier = t or 0
    end))

    TIMER:GetMapsLeft(steamid, style, wrap(function(mapsLeft, mapsPlayed, totalMaps)
        profile.mapsleft = mapsLeft
        profile.mapsplayed = mapsPlayed
    end), mode)

    TIMER:GetAverageTier(steamid, style, mode, wrap(function(avgTier)
        profile.avgtier = round(avgTier, 4)
    end))

    TIMER:GetAveragePlayerWRTier(steamid, style, mode, wrap(function(avg)
        profile.wrtier = round(avg, 4)
    end))

    TIMER:GetBestLongJumpRecord(steamid, wrap(function(ljRecord)
        profile.longjump = ljRecord and ljRecord.distance or 0
        profile.ljsync = round(tonumber(ljRecord and ljRecord.sync) or 0, 2)
        local ljData = ljRecord and ljRecord.ljdata
        if isstring(ljData) then ljData = util.JSONToTable(ljData) end
        profile.ljdata = istable(ljData) and ljData or {}
    end))

    TIMER:GetGroup1Times(steamid, style, mode, tier, wrap(function(group1count)
        profile.group1 = group1count or 0
    end))

    TIMER:GetPlayTime(steamid, wrap(function(playtime)
        profile.timeplayed = playtime or 0
    end))

    TIMER:GetAverageCompletions(steamid, wrap(function(avgComps)
        profile.avgcompletions = round(avgComps, 2)
    end))

    TIMER:GetAveragePlacement(steamid, style, mode, wrap(function(avgPlacement)
        profile.avgplace = round(avgPlacement, 4)
    end))

    TIMER:GetAvgGain(steamid, wrap(function(avgGain)
        profile.gain = round(avgGain, 2)
    end))

    TIMER:GetHighestSSJ(steamid, wrap(function(jumpSpeed, ssjData)
        profile.highssj = jumpSpeed
        profile.ssjdata = ssjData or {}
    end))

    TIMER:GetAverageGroupPlacement(steamid, style, mode, tier, wrap(function(avgGroupPlacement)
        profile.groupplace = round(avgGroupPlacement, 4)
    end))

    local leaderboard = TIMER.RankCache[mode] and TIMER.RankCache[mode][style] or {}
    local entry = TIMER:GetLeaderboardLookup(mode, style, leaderboard)[steamid]
    profile.points = entry and entry.points or 0
    profile.rankPlacement = entry and entry.placement or 0
    profile.rank = entry and entry.rankName or "Unranked"

    collecting = false
    sendProfile()
end

UI:AddListener("RequestProfile", function(client, data)
    if not NETWORK:CanRequest(client, "RequestProfile", 1) then return end
    NETWORK:SendPlayerProfile(client, data)
end)

-----------------------------
-- Request Player WRs Network
-----------------------------
UI:AddListener("RequestPlayerWRs", function(client, data)
    if not NETWORK:CanRequest(client, "RequestPlayerWRs", 0.5) then return end
    if not TIMER.FinishCacheReady or not TIMER.MapTiersReady then return end
    local steamid = data[1]
    local mode = tonumber(data[2]) or 1
    local style = tonumber(data[3]) or 1

    if not steamid then return end

    local wrs = {}
    for map, styles in pairs(TIMER.FinishCache) do
        local c = styles[style] and styles[style][mode]
        if c and c.owner == steamid and c.wr and c.wr > 0 then
            local tier = TIMER:GetMapTier(map)
            local totalPlayers = c.totalPlayers or table.Count(c.timesByUID)
            table_insert(wrs, {
                map = map,
                points = PLAYER:CalculateMapPoints(tier, c.wr, c.wr, totalPlayers, true),
                time = c.wr
            })
        end
    end

    table.sort(wrs, function(a, b)
        if a.time == b.time then return a.map < b.map end
        return a.time < b.time
    end)
    UI:SendToClient(client, "ReceivePlayerWRs", unpack(wrs))
end)

local function FormatSettingVector(value)
    return fo("%g, %g, %g", value:Unpack())
end

-- Settings Table
local function GetServerSettings()
    return {
        {name = "Air Accelerate", value = Movement.AirAccelerate},
        {name = "Accelerate", value = Movement.Accelerate},
        {name = "Gain", value = Movement.Gain},
        {name = "SideMove & ForwardMove", value = fo("%g / %g", Movement.SideMove, Movement.ForwardMove)},
        {name = "Jump Height", value = Movement.JumpHeight},
        {name = "Gravity", value = Movement.Gravity},
        {name = "Friction", value = Movement.Friction},
        {name = "Stop Speed", value = Movement.StopSpeed},
        {name = "Non Jump Velocity", value = Movement.NonJumpVelocityGmod},
        {name = "Walk Speed", value = Movement.WalkSpeed},
        {name = "Duck Walk Speed", value = Movement.DuckWalkSpeed},
        {name = "Duck Speed Time", value = Movement.DuckSpeed},
        {name = "UnDuck Speed Time", value = Movement.UnDuckSpeed},
        {name = "Max Speed", value = Movement.MaxSpeed},
        {name = "Max Velocity", value = Movement.MaxVelocity},
        {name = "Step Size", value = Movement.StepSize},
        {name = "Landing Height", value = Movement.LandingHeight},
        {name = "Min Standable Z Normal", value = Movement.MinStandableZNrm},
        {name = "Zone Speed Cap", value = Movement.ZoneSpeedCap},
        {name = "Hull Bounds Min", value = FormatSettingVector(Movement.HullMin)},
        {name = "Hull Bounds Max", value = FormatSettingVector(Movement.HullMax)},
        {name = "Hull Bounds Duck", value = FormatSettingVector(Movement.HullDuck)},
        {name = "Hull Bounds Stand", value = FormatSettingVector(Movement.HullStand)},
        {name = "View Position Duck", value = FormatSettingVector(Movement.ViewDuck)},
        {name = "View Position Stand", value = FormatSettingVector(Movement.ViewStand)},
        {name = "RNGFix", value = Movement.RNGFix}
    }
end

-------------------------------
-- Server Settings Networking
-------------------------------
NETWORK:GetNetworkMessage("serversettings", function(client, args)
    NETWORK:StartNetworkMessage(client, "serversettings_get", unpack(GetServerSettings()))
end)

-----------------------------
-- Get Report List Network
-----------------------------
NETWORK:GetNetworkMessage("GetReportList", function(client)
    TIMER:SendReportList(client)
end)

-----------------------------
-- Update Report Status
-----------------------------
NETWORK:GetNetworkMessage("UpdateReportStatus", function(client, data)
    local reportID = tonumber(data[1])
    local status = tonumber(data[2])

    if not reportID or not status then return end

    TIMER:UpdateReportStatus(client, reportID, status)
end)

-----------------------------
-- Delete a Report
-----------------------------
NETWORK:GetNetworkMessage("DeleteReport", function(client, data)
    local reportID = tonumber(data[1])

    if not reportID then return end

    TIMER:DeleteReport(client, reportID)
end)

-----------------------------
-- UpJump Network
-----------------------------
NETWORK:GetNetworkMessage("bhop_upjump_noclip", function(client, args)
	local val = args[1] and true or false 

	client.upjump_noclip = val
	NETWORK:StartNetworkMessage(client, "UpdateSingleVar", client, "upjump_noclip", val)
end)

-----------------------------
-- Landing Network
-----------------------------
NETWORK:GetNetworkMessage("bhop_landing_mode", function(client, args)
    local mode = args[1]

	client.landing_mode = mode
	NETWORK:StartNetworkMessage(client, "UpdateSingleVar", client, "landing_mode", mode)
end)

-----------------------------
-- Smooth Noclip Network
-----------------------------
NETWORK:GetNetworkMessage("bhop_smoothnoclip", function(client, args)
	local val = args[1] and true or false 

	client.smoothnoclip = val
	NETWORK:StartNetworkMessage(client, "UpdateSingleVar", client, "smoothnoclip", val)
end)

-----------------------------
-- Soundscape Mute
-----------------------------
NETWORK:GetNetworkMessage("justa_soundscape_mode", function(client, args)
    local mode = args[1]

    client.soundscapeMode = mode
    client:SetPData("soundscapeMode", mode)

    TIMER:ApplySoundscape(client, mode)
end)

-----------------------------
-- Recent WRs
-----------------------------
NETWORK:GetNetworkMessage("RequestRecentRecords", function(client, data)
    local request = tonumber(data[4]) or 0
    if not NETWORK:CanRequest(client, "RequestRecentRecords", 0.5) then
        return NETWORK:StartNetworkMessage(client, "RecentRecords", false, request)
    end

    local style = tonumber(data[1]) or 0
    local mainOnly = data[2] == true
    local wrsOnly = data[3] == true
    if style ~= 0 and not TIMER:IsValidStyle(style) then return end

    local query = [[SELECT t.player, t.map, t.style, t.mode, t.time, t.date FROM bhop_times t]]

    local where = {}

    if mainOnly then 
        table_insert(where, "ABS(t.mode) = 1")
    end

    if style > 0 then 
        table_insert(where, "t.style = " .. style)
    end

    if wrsOnly then
        table_insert(where, "NOT EXISTS (SELECT 1 FROM bhop_times wr WHERE wr.map = t.map AND wr.style = t.style AND wr.mode = t.mode AND wr.time < t.time)")
    end

    if #where > 0 then 
        query = query .. " WHERE " .. table.concat(where, " AND ")
    end

    local date = SQL.UseSQLite and "substr(t.date, 7, 4) || substr(t.date, 4, 2) || substr(t.date, 1, 2) || substr(t.date, 12)" or "STR_TO_DATE(t.date, '%d/%m/%Y %H:%i:%s')"
    query = query .. " ORDER BY " .. date .. " DESC LIMIT 100"

    SQL:Start(query, function(rows)
        if not Iv(client) then return end
        NETWORK:StartNetworkMessage(client, "RecentRecords", rows or {}, request)
    end)
end)
