--[[-------------------------------------------------------------------------
    Bunny Hop
        file by: fibzy
        file: modules/sv_ljtop.lua
        desc: Saves completed LJStats attempts and serves longjump records.
---------------------------------------------------------------------------]]

LJTop = LJTop or {}
LJTop.Cache = {}
LJTop.Boards = {}
LJTop.Ready = false
LJTop.Loading = false
LJTop.Callbacks = {}
LJTop.MinimumDistance = 220

local round, format = math.Round, string.format

local jumpTypes = {Longjump = "LongJump", Dropjump = "DropJump", Upjump = "UpJump", Ladderjump = "LadderJump", Weirdjump = "WeirdJump", Countjump = "CountJump", Bhopjump = "BhopJump", Surfjump = "SurfJump"}
local measurements = {"distance", "pre", "maxspeed", "gain", "loss", "sync", "height", "heightdelta", "trajectory"}

local function finite(value)
    return isnumber(value) and value == value and value > -math.huge and value < math.huge
end

-----------------------------
-- Confirmed records and global boards
-----------------------------
function LJTop:CacheRecord(record)
    record.mode, record.style = tonumber(record.mode), tonumber(record.style)
    record.distance, record.gain = tonumber(record.distance), tonumber(record.gain) or 0
    record.sync, record.strafes = tonumber(record.sync) or 0, tonumber(record.strafes) or 0
    if not table.HasValue(TIMER.LJTypes, record.type) or not TIMER:IsValidStyle(record.style) then return false end
    if not record.mode or record.mode <= 0 or not finite(record.distance) or record.distance < self.MinimumDistance then return false end
    record.distance = round(record.distance, 3)

    local player = self.Cache[record.steamid] or {}
    self.Cache[record.steamid] = player
    player[record.type] = player[record.type] or {}
    local modes = player[record.type]
    modes[record.mode] = modes[record.mode] or {}
    local styles = modes[record.mode]
    if styles[record.style] and styles[record.style].distance >= record.distance then return false end

    styles[record.style] = record
    if self.Boards[record.type] then self.Boards[record.type][record.style] = nil end
    return true
end

function LJTop:LoadRecords(callback)
    if self.Ready then
        if callback then callback(true) end
        return
    end

    if callback then self.Callbacks[#self.Callbacks + 1] = callback end
    if self.Loading then return end
    self.Loading = true

    local function finish(ready)
        self.Ready, self.Loading = ready, false
        local callbacks = self.Callbacks
        self.Callbacks = {}
        for _, pending in ipairs(callbacks) do pending(ready) end
    end

    SQL:Start(format([[SELECT steamid, name, type, distance, gain, strafes, map, mode, style, sync, date
        FROM ljtop_records WHERE mode > 0 AND distance >= %d]], self.MinimumDistance), function(records)
        for _, record in ipairs(records or {}) do self:CacheRecord(record) end
        finish(true)
    end, function() finish(false) end)
end

function LJTop:LoadLJTop(client)
    if IsValid(client) and not client:IsBot() then self:LoadRecords() end
end

function LJTop:GetBoard(jumpType, style)
    self.Boards[jumpType] = self.Boards[jumpType] or {}
    if self.Boards[jumpType][style] then return self.Boards[jumpType][style] end

    -- The menu shows each player's best across maps and positive modes.
    -- Keep the winning mode so details address that exact database record.
    local board = {}
    for _, types in pairs(self.Cache) do
        local best
        for _, styles in pairs(types[jumpType] or {}) do
            local record = styles[style]
            if record and (not best or record.distance > best.distance or
                record.distance == best.distance and record.mode < best.mode) then
                best = record
            end
        end
        if best then board[#board + 1] = best end
    end

    table.sort(board, function(a, b)
        if a.distance == b.distance then return a.steamid < b.steamid end
        return a.distance > b.distance
    end)
    self.Boards[jumpType][style] = board
    return board
end

-----------------------------
-- Save the server's completed attempt
-----------------------------
function LJTop:Track(client, jump)
    if not IsValid(client) or client:IsBot() or not client:Alive() then return end
    if jump.invalid or jump.ticks < 2 or jump.mode <= 0 or TIMER:IsSegmentedMode(client) then return end
    if jump.mode ~= TIMER:GetMode(client) or jump.style ~= TIMER:GetStyle(client) then return end
    if not TIMER:IsValidStyle(jump.style) then return end

    -- Off-height longjumps have their own existing boards. Do not fold
    -- off-height countjumps, bhops or ladder jumps into normal records.
    if jump.offheight and jump.kind ~= "Longjump" then return end
    local jumpType = jumpTypes[jump.label]
    if not jumpType then return end

    for _, key in ipairs(measurements) do
        if not finite(jump[key]) then return end
    end
    if jump.distance < self.MinimumDistance or jump.sync < 0 or jump.sync > 100 then return end

    local record = {steamid = client:SteamID(), name = client:Nick(), type = jumpType,
        distance = round(jump.distance, 3), gain = round(jump.gain - jump.loss, 3),
        strafes = #jump.rows, map = game.GetMap(), mode = jump.mode, style = jump.style,
        sync = round(jump.sync, 2)}
    local details = {version = 1, kind = jump.kind, pre = jump.pre, maxspeed = jump.maxspeed,
        height = jump.height, heightdelta = jump.heightdelta, trajectory = jump.trajectory,
        ticks = jump.ticks, gain = jump.gain, loss = jump.loss, rows = jump.rows,
        sync = {}, gainPct = {}, speed = {}}

    -- Profiles still consume the original parallel arrays.
    for i, row in ipairs(jump.rows) do
        details.sync[i] = row.ticks > 0 and round(row.synced / row.ticks * 100, 2) or 0
        details.gainPct[i] = round(row.gain - row.loss, 2)
        details.speed[i] = round(row.speed, 2)
    end

    self:Save(record, util.TableToJSON(details))
end

function LJTop:Save(record, details)
    if not details or not finite(record.distance) or record.distance < self.MinimumDistance then return end

    self:LoadRecords(function(ready)
        if not ready then return end
        local types = self.Cache[record.steamid]
        local modes = types and types[record.type]
        local styles = modes and modes[record.mode]
        local best = styles and styles[record.style]
        if best and best.distance >= record.distance then return end

        local query = format([[INSERT INTO ljtop_records
            (steamid, name, type, distance, gain, strafes, map, mode, style, sync, ljdata)
            VALUES (%s, %s, %s, %.3f, %.3f, %d, %s, %d, %d, %.2f, %s)]],
            SQL:Escape(record.steamid), SQL:Escape(record.name), SQL:Escape(record.type),
            record.distance, record.gain, record.strafes, SQL:Escape(record.map),
            record.mode, record.style, record.sync, SQL:Escape(details)) ..
            SQL:Upsert("steamid, type, mode, style", [[
                name = CASE WHEN VALUES(distance) > distance THEN VALUES(name) ELSE name END,
                gain = CASE WHEN VALUES(distance) > distance THEN VALUES(gain) ELSE gain END,
                strafes = CASE WHEN VALUES(distance) > distance THEN VALUES(strafes) ELSE strafes END,
                map = CASE WHEN VALUES(distance) > distance THEN VALUES(map) ELSE map END,
                sync = CASE WHEN VALUES(distance) > distance THEN VALUES(sync) ELSE sync END,
                ljdata = CASE WHEN VALUES(distance) > distance THEN VALUES(ljdata) ELSE ljdata END,
                date = CASE WHEN VALUES(distance) > distance THEN CURRENT_TIMESTAMP ELSE date END,
                distance = GREATEST(distance, VALUES(distance))]])

        SQL:Start(query, function()
            record.date = os.date("%Y-%m-%d %H:%M:%S")
            if not self:CacheRecord(record) then return end

            local stats = table.Copy(record)
            stats.ljdata = details
            TIMER:CachePlayerLongJump(stats)
            UI:SendToClient(false, "InvalidateLJList", record.type, record.style)

            local board = self:GetBoard(record.type, record.style)
            for place, entry in ipairs(board) do
                if entry.steamid == record.steamid then
                    if entry ~= record then return end
                    TIMER:Print(nil, UTIL.Colour["Timer"], record.name, color_white, " hit a ",
                        UTIL.Colour["Timer"], tostring(record.distance), color_white, " units [" .. record.type .. "] on ",
                        UTIL.Colour["Timer"], TIMER:TranslateStyle(record.style), color_white, " placing ",
                        UTIL.Colour["Timer"], "[#" .. place .. "/" .. #board .. "]")
                    return
                end
            end
        end)
    end)
end

-----------------------------
-- New and legacy saved breakdowns
-----------------------------
function LJTop:GetRecordStats(record)
    local details = util.JSONToTable(record.ljdata or "")
    local rows = {}
    if not istable(details) then return rows end

    if istable(details.rows) then
        for i, row in ipairs(details.rows) do
            if i > 50 then break end
            if not istable(row) then return {} end
            local ticks = tonumber(row.ticks) or 0
            rows[i] = {speed = round(tonumber(row.speed) or 0, 2),
                gainPct = round((tonumber(row.gain) or 0) - (tonumber(row.loss) or 0), 2),
                sync = ticks > 0 and round((tonumber(row.synced) or 0) / ticks * 100, 2) or 0}
        end
    elseif istable(details.sync) and istable(details.gainPct) and istable(details.speed) then
        for i = 1, math.min(#details.sync, 50) do
            rows[i] = {sync = tonumber(details.sync[i]) or 0,
                gainPct = tonumber(details.gainPct[i]) or 0, speed = tonumber(details.speed[i]) or 0}
        end
    end

    return rows
end