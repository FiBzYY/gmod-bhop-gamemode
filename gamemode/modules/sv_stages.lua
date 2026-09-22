--[[-----------------------------------------------
	 Bunny Hop
		by: fibzy (www.steamcommunity.com/id/fibzy_)

		file: sv_stages.lua
		desc: Serverside tick timer for stages.
        DOTO: Move to sv_stagerecords/sv_timerstages
-----------------------------------------------]]

-- Cache
local Iv, sq = IsValid, sql.SQLStr
local tick, tickcount = engine.TickInterval(), engine.TickCount
local fo, ma, clamp = string.format, math.abs, math.Clamp
local table_insert, ticksonground = table.insert, 15

-- Colours
local WHITE, DC, RD = color_white, Color(24, 102, 69), Color(255, 0, 0)

-- WR Stage Cache
TIMER.WRStageCache = TIMER.WRStageCache or {}

-- Stage WRs
TIMER.StageWRs = TIMER.StageWRs or {}

-- Stage Finish Cache
TIMER.StageFinishCache = {}

---------------------------------------------------
-- Stage Runtime State
---------------------------------------------------
function TIMER:HasStageZones()
    local runtime = Zones and Zones.Runtime
    return runtime and runtime.maxStage and runtime.maxStage > 0
end

function TIMER:SetStageStart(client, active)
    active = active and true or false

    if client.StageStart == active and client:GetNWBool("StageStart", false) == active then return end

    client.StageStart = active
    client:SetNWBool("StageStart", active)

    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "StageStart", active)
end

function TIMER:ResetStageRun(client)
    if not Iv(client) then return end

    local hadState = client.stagestartTick or client.StageStart or (client.stageID or 0) > 0 or (client.lastStageID or 0) > 0 or (client.stageTime or 0) ~= 0 or (client.stageDiff or 0) ~= 0

    client.stagestartTick = nil
    client.stagestartOffset = nil
    client.stagefinished = {}
    client.stagerecords = {}
    client.stageZoneID = nil
    client.stageID = 0
    client.lastStageID = 0
    client.stageTime = 0
    client.stageDiff = 0

    self:SetStageStart(client, false)

    if hadState then
        NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"stageID", "lastStageID", "stageTime", "stageDiff"}, {0, 0, 0, 0})
    end
end

function TIMER:GetStageCheckpointState(client, currentTick)
    if not self:HasStageZones() then return end
    if not client.running or client.finished then return end
    if not client.stagestartTick or not client.stageID then return end
    if client:GetNWBool("inPractice", false) then return end

    local elapsed = self:GetTickTime(client.stagestartTick, client.stagestartOffset, currentTick or tickcount(), 0, self:GetTimeScale(client))
    if not elapsed or elapsed < 0 then return end

    return {
        id = client.stageID,
        time = elapsed,
        finished = table.Copy(client.stagefinished or {}),
        lastID = client.lastStageID or 0,
        lastTime = client.stageTime or 0,
        lastDiff = client.stageDiff or 0
    }
end

function TIMER:RestoreStageCheckpoint(client, state)
    local maxStage = self:HasStageZones() and (Zones.Runtime.maxStage + 1) or 0
    local stageID = state and tonumber(state.id)
    local elapsed = state and tonumber(state.time)

    if not client.running or client.finished or client:GetNWBool("inPractice", false) or
        not stageID or stageID < 1 or stageID > maxStage or not elapsed or elapsed < 0 then
        self:ResetStageRun(client)
        return false
    end

    client.stagestartTick = tickcount() - (elapsed / (tick * self:GetTimeScale(client)))
    client.stagestartOffset = 0
    client.stagefinished = table.Copy(state.finished or {})
    client.stagefinished[stageID] = false
    client.stagerecords = client.stagerecords or {}
    client.stageZoneID = nil
    client.stageID = stageID
    client.lastStageID = tonumber(state.lastID) or 0
    client.stageTime = tonumber(state.lastTime) or 0
    client.stageDiff = tonumber(state.lastDiff) or 0

    self:SetStageStart(client, false)

    NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"stageID", "lastStageID", "stageTime", "stageDiff"}, {client.stageID, client.lastStageID, client.stageTime, client.stageDiff})

    return true
end

---------------------------------------------------
-- Start Stage
---------------------------------------------------
function TIMER:StartStage(client, stageID, startTick, startOffset)
    -- Block checks
    if not self:ValidTimer(client) then return false end
    if not self:HasStageZones() then return false end
    if not client.running then return false end
    if client:IsBot() then return false end
    if client:GetNWBool("inPractice", false) then return false end

    client.stagefinished = client.stagefinished or {}
    stageID = tonumber(stageID) or 1

    -- Sequential enforcement
    if stageID > 1 then
        if not client.stagefinished[stageID - 1] then 
            return false
        end
    end

    -- Start timer for this stage
    client.stagestartTick = startTick or tickcount()
    client.stagestartOffset = startOffset or 0
    client.stagefinished[stageID] = false

    -- Track current stage
    client.stageID = stageID

    -- Network stageID
    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "stageID", stageID)

    return true
end

---------------------------------------------------
-- Stage Reset
---------------------------------------------------
function TIMER:StageReset(client, stageID)
    -- Block checks
    if not self:ValidTimer(client) then return end
    if (client.groundTicks or 0) < ticksonground then return end

    -- stageID
    if stageID then 
        if client.stagefinished then client.stagefinished[stageID] = false end

        if client.stageID == stageID then
            client.stagestartTick = nil
            client.stagestartOffset = nil
        end
    else
        self:ResetStageRun(client)
    end
end

---------------------------------------------------
-- Stop Stage
---------------------------------------------------
function TIMER:StageStop(client, stageID, endTick, endOffset)
    if not self:ValidTimer(client) then return false end
    if not client.running then return false end
    if client:IsBot() then return false end
    if client:GetNWBool("inPractice", false) then return false end

    stageID = tonumber(stageID)
    if not stageID or client.stageID ~= stageID then return false end
    if not client.stagestartTick then return false end
    if client.stagefinished and client.stagefinished[stageID] then return false end

    -- Must stop them in sequential order as well
    if stageID > 1 and not client.stagefinished[stageID - 1] then 
        return false
    end

    local diff = self:GetTickTime(client.stagestartTick, client.stagestartOffset, endTick or tickcount(), endOffset or 0, self:GetTimeScale(client))
    if not diff or diff < 0 then return false end

    client.stagefinished[stageID] = diff
    client.stagestartTick = nil
    client.stagestartOffset = nil

    self:StageFinished(client, diff, stageID)

    client.lastStageID = stageID
    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "lastStageID", stageID)

    return true
end

function TIMER:StageBoundary(client, stageID, boundaryTick, boundaryOffset)
    if not client.running or client.finished or client:GetNWBool("inPractice", false) then return false end

    client.stageZoneID = stageID
    self:SetStageStart(client, true)

    if not self:StageStop(client, stageID, boundaryTick, boundaryOffset) then return false end

    return self:StartStage(client, stageID + 1, boundaryTick, boundaryOffset)
end

function TIMER:LeaveStageZone(client, stageID)
    if client.stageZoneID ~= stageID then return end

    client.stageZoneID = nil
    self:SetStageStart(client, false)
end

function TIMER:FinishStageRun(client, endTick, endOffset)
    client.stageZoneID = nil
    self:SetStageStart(client, false)

    if not self:HasStageZones() then return false end

    local finalStage = Zones.Runtime.maxStage + 1
    if client.stageID ~= finalStage then return false end

    return self:StageStop(client, finalStage, endTick, endOffset)
end

---------------------------------------------------
-- Build Stage Finish Cache
---------------------------------------------------
function TIMER:BuildStageFinishCache()
    local map = game.GetMap()

    self.StageFinishCache = self.StageFinishCache or {}
    self.StageFinishCache[map] = {}

    local query = fo([[SELECT uid, player, style, mode, stage, time FROM bhop_stagetimes WHERE map = %s AND time > 0 ORDER BY time ASC, id ASC]], sq(map))
    SQL:Start(query, function(rows)
        if not rows then return end

        for _, row in ipairs(rows) do 
            local style = tonumber(row.style)
            local mode = tonumber(row.mode)
            local stage = tonumber(row.stage)
            local time = tonumber(row.time)
            local uid = row.uid
            local pname = row.player or "Unknown"

            self.StageFinishCache[map][style] = self.StageFinishCache[map][style] or {}
            self.StageFinishCache[map][style][mode] = self.StageFinishCache[map][style][mode] or {}

            local c = self.StageFinishCache[map][style][mode][stage] or {
                wr = nil,
                times = {},
                timesByUID = {},
                namesByUID = {},
                owner = nil,
                totalPlayers = 0
            }

            self.StageFinishCache[map][style][mode][stage] = c

            -- Store time
            table_insert(c.times, time)

            -- Best per uid
            if not c.timesByUID[uid] or time < c.timesByUID[uid] then
                c.timesByUID[uid] = time
                c.namesByUID[uid] = pname
            end

            -- World Record check
            if not c.wr or time < c.wr then
                c.wr = time
                c.owner = uid
            end
        end

        -- Finalize caches sort count
        for _, styles in pairs(self.StageFinishCache[map]) do 
            for _, modes in pairs(styles) do 
                for _, stages in pairs(modes) do 
                    table.sort(stages.times)
                    local distinct = {}
                    for uid in pairs(stages.timesByUID) do 
                        distinct[uid] = true
                    end
                    stages.totalPlayers = table.Count(distinct)
                end
            end
        end
    end)
end

---------------------------------------------------
-- WR / total / rank lookup for stages
---------------------------------------------------
function TIMER:GetStageFinishDataCached(map, style, mode, stage, time, callback)
    local c = self.StageFinishCache and self.StageFinishCache[map] and self.StageFinishCache[map][style] and self.StageFinishCache[map][style][mode] and self.StageFinishCache[map][style][mode][stage]
    if not c then 
        callback(0, 0, 0)
        return
    end

    local wr = c.wr or 0
    local total = c.totalPlayers or 0
    local rank = 0

    if c.times then 
        for i = 1, #c.times do 
            if c.times[i] < time then 
                rank = rank + 1
            else
                break
            end
        end
    end

    callback(wr, total, rank)
end

---------------------------------------------------
-- Stage World Record
---------------------------------------------------
local function StageWorldRecord(self, client, time, prevWR, contime, styleID, mode, stageID)
    local styleName = self:TranslateStyle(styleID) or "Unknown"
    local prefix = self:TranslateMode(mode)
    if prefix ~= "" then prefix = prefix .. " " end

    local banner = self:Rainbow("New " .. prefix .. styleName .." Stage " .. stageID .." World Record! ")
    local diffTxt = {}

    -- Previous WR?
    if prevWR and prevWR > 0 then 
        local d = time - prevWR
        local sign = (d < 0) and "-" or "+"
        local pretty = self:GetFormatted(ma(d))

        table_insert(diffTxt, WHITE)
        table_insert(diffTxt, " (")
        table_insert(diffTxt, DC)
        table_insert(diffTxt, "WR ".. sign .. pretty)
        table_insert(diffTxt, WHITE)
        table_insert(diffTxt, ")")
    end

    local msg = TIMER:ConcatTables(banner, { UTIL.Colour["Timer"], client:Name() or "Unknown Player", WHITE, " beat the stage in ", UTIL.Colour["Timer"], contime, WHITE})

    if #diffTxt > 0 then 
        msg = TIMER:ConcatTables(msg, diffTxt)
    end

    -- Message
    if SETTING:Get(client, "stagemsg") then
        UTIL:Print(nil, false, unpack(msg))
    end
end

---------------------------------------------------
-- Stage Finished
---------------------------------------------------
function TIMER:StageFinished(client, time, stageID)
    local map = game.GetMap()
    local styleID = self:GetStyle(client)
    local mode = self:GetMode(client)
    local styName = self:TranslateStyle(styleID)
    local prefix = self:TranslateMode(mode)
    if prefix ~= "" then prefix = prefix .. " " end

    client.stagerecords = client.stagerecords or {}

    self.StageFinishCache = self.StageFinishCache or {}
    self.StageFinishCache[map] = self.StageFinishCache[map] or {}
    self.StageFinishCache[map][styleID] = self.StageFinishCache[map][styleID] or {}
    self.StageFinishCache[map][styleID][mode] = self.StageFinishCache[map][styleID][mode] or {}

    local c = self.StageFinishCache[map][styleID][mode][stageID]
    if not c then 
        c = {
            wr = nil,
            times = {},
            timesByUID = {},
            namesByUID = {},
            owner = nil,
            totalPlayers = 0
        }
        self.StageFinishCache[map][styleID][mode][stageID] = c
    end

    local hadRecord = c.timesByUID[client:SteamID()] or 0
    local previousWR = c.wr or 0
    local improved  = (hadRecord == 0) or (time < hadRecord)
    local diff = (hadRecord ~= 0) and (time - hadRecord) or nil
    local diffHUD = (hadRecord ~= 0) and (time - hadRecord) or time
    local slowerTxt = diff and ((diff < 0 and "-" or "+") .. self:GetFormatted(ma(diff))) or nil
    local slowerCol = diff and (diff < 0 and DC or RD) or WHITE
    local prettyTime = self:GetFormatted(time)

    client.stageTime = time
    client.stageDiff = diffHUD or 0

    -- Sync to HUD
    NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"stageID", "stageTime", "stageDiff"}, {stageID, client.stageTime, client.stageDiff})

    if self:IsBlacklisted(client) then
        if SETTING:Get(client, "stagemsg") then
            self:Print(client, UTIL.Colour["Timer"], "You", WHITE, " beat ", UTIL.Colour["Timer"], "Stage " .. tostring(stageID), WHITE, " in ", UTIL.Colour["Timer"], prettyTime)
            self:Print(client, L("record_blacklist_unsaved", client))
        end
        return
    end

    if improved then 
        client.stagerecords[stageID] = time
        client:SetNWFloat("StageRecord_" .. stageID, time)
        self:UpdateStageCache(map, styleID, mode, stageID, client:SteamID(), time, client:Name())
    end

    -- Fetch from cache
    self:GetStageFinishDataCached(map, styleID, mode, stageID, time, function(_, total, rank)
        local id = clamp(rank + 1, 1, math.max(total, 1))

        if improved and (previousWR == 0 or time < previousWR) then
            StageWorldRecord(self, client, time, previousWR, prettyTime, styleID, mode, stageID)
        end

        if improved and SETTING:Get(client, "stagemsg") then 
            local shared = { UTIL.Colour["Timer"], client:Name(), WHITE, " beat ", UTIL.Colour["Timer"], "Stage " .. tostring(stageID), WHITE, " in ", UTIL.Colour["Timer"], prettyTime, WHITE, " on ", UTIL.Colour["Timer"], prefix .. styName, WHITE, " placing ", UTIL.Colour["Timer"], "[#" .. id .. "/" .. total .. "]" }
            if slowerTxt and hadRecord ~= 0 then 
                table_insert(shared, WHITE)
                table_insert(shared, " (")
                table_insert(shared, slowerCol)
                table_insert(shared, slowerTxt)
                table_insert(shared, WHITE)
                table_insert(shared, ")")
            end

            self:Print(nil, unpack(shared))
        end

        -- Personal improvement message
        if (hadRecord ~= 0) and diff and diff > 0 and SETTING:Get(client, "stagemsg") then 
            self:Print(client, UTIL.Colour["Timer"], "You", WHITE, " beat ", UTIL.Colour["Timer"], "Stage " .. tostring(stageID), WHITE, " in ", UTIL.Colour["Timer"], prettyTime)
        end
    end)
end

---------------------------------------------------
-- Add Stage Record
---------------------------------------------------
function TIMER:UpdateStageCache(map, style, mode, stage, steamid, time, name)
    self.StageFinishCache = self.StageFinishCache or {}
    self.StageFinishCache[map] = self.StageFinishCache[map] or {}
    self.StageFinishCache[map][style] = self.StageFinishCache[map][style] or {}
    self.StageFinishCache[map][style][mode] = self.StageFinishCache[map][style][mode] or {}

    local c = self.StageFinishCache[map][style][mode][stage] or {
        wr = nil,
        timesByUID = {},
        namesByUID = {},
        times = {},
        owner = nil,
        totalPlayers = 0
    }
    self.StageFinishCache[map][style][mode][stage] = c

    local oldTime = c.timesByUID[steamid]
    if oldTime and time >= oldTime then return end

    -- Remove old PB if exists
    if oldTime and oldTime ~= time then 
        for i, t in ipairs(c.times) do 
            if t == oldTime then
                table.remove(c.times, i)
                break
            end
        end
    end

    -- Insert new PB and name
    c.timesByUID[steamid] = time
    c.namesByUID[steamid] = name or "Unknown"

    table_insert(c.times, time)
    table.sort(c.times)

    -- Update WR and UID
    if not c.wr or time < c.wr then
        c.wr = time
        c.owner = steamid
    end

    -- Update total players
    local distinct = {}
    for uid in pairs(c.timesByUID) do 
        distinct[uid] = true
    end
    c.totalPlayers = table.Count(distinct)

    self.PendingStageRecords = self.PendingStageRecords or {}

    local key = map .. "_" .. style .. "_" .. mode .. "_" .. stage .. "_" .. steamid
    self.PendingStageRecords[key] = {map = map, style = style, mode = mode, stage = stage, steamid = steamid, time = time, name = name or "Unknown", date = self:GetDate()}
    self:CachePlayerStageWR(map, style, mode, stage, c.owner, c.wr)
end

---------------------------------------------------
-- Write Stage Cache To DB
---------------------------------------------------
function TIMER:WriteStageCacheToDB(callback)
    self.StageSaveCallbacks = self.StageSaveCallbacks or {}

    if callback then table_insert(self.StageSaveCallbacks, callback) end
    if self.StagesSaving then return end

    self.StagesSaving = true

    local function finish(success)
        self.StagesSaving = nil
        local callbacks = self.StageSaveCallbacks
        self.StageSaveCallbacks = {}
        for _, pending in ipairs(callbacks) do pending(success) end
    end

    local function saveNext()
        local key, rec = next(self.PendingStageRecords or {})

        if not rec then return finish(true) end

        local query = fo([[INSERT INTO bhop_stagetimes (uid, player, map, style, mode, stage, time, date)
            VALUES (%s, %s, %s, %d, %d, %d, %.8f, %s) ON DUPLICATE KEY UPDATE
            player = IF(VALUES(time) < time, VALUES(player), player),
            date = IF(VALUES(time) < time, VALUES(date), date), time = LEAST(time, VALUES(time))]],
            sq(rec.steamid), sq(rec.name), sq(rec.map), rec.style, rec.mode, rec.stage, rec.time, sq(rec.date))
        SQL:Start(query, function()
            if self.PendingStageRecords[key] == rec then self.PendingStageRecords[key] = nil end
            saveNext()
        end, function() finish(false) end)
    end
    saveNext()
end
