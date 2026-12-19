--[[--------------------------------------------------------------------------------
   Bunny Hop SQL Data
		file by: justa edited by fibzy (www.steamcommunity.com/id/just_adam)

		file: sv_database.lua
		desc: handles MySQL and SQLite data storage.
-----------------------------------------------------------------------------------]]

-- Neat
SQL = SQL or {}
SQL.UseSQLite = false -- true SQLite restart after changing this, useful for lan.

-- Retrys
SQL.retryCount = 0
SQL.maxRetries = 10
SQL.retryDelay = 10

-- Cache
local require, ipairs, pairs, tonumber = require, ipairs, pairs, tonumber
local Angle, Vector, gn, type = Angle, Vector, tonumber, type
local timer_Simple = timer.Simple
local string_Replace, string_Explode, table_insert, fo = string.Replace, string.Explode, table.insert, string.format
local DF = Color(255, 0, 0)

-- Load MySQL
if not SQL.UseSQLite then require("mysqloo") end

-----------------------------
-- Database connection
-----------------------------
 local database = {
    -- your host ip
    ip = "youriphere",

    -- your port (Default: 3306)
    port = 3306,

    -- your username and password
    username = "usernamehere",
    password = "CHANGE_THIS_PASSWORD",

    -- table name
    schema = "schemahere"
}

SQL.queries = {}
SQL.RunIDQueue = SQL.RunIDQueue or {}
SQL.RunIDReady = false
SQL.RunIDFailed = false
SQL.SchemaReady = false
SQL.SchemaFailed = false

-- Fresh installs only. Existing tables are left alone and handled by migrations below.
local SQLTables = {
    {
        name = "bhop_achievement_players",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_achievement_players` (
            `steamid` VARCHAR(32) NOT NULL,
            `firstseen` INT UNSIGNED NOT NULL,
            PRIMARY KEY (`steamid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_achievement_progress",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_achievement_progress` (
            `steamid` VARCHAR(32) NOT NULL,
            `achievement` VARCHAR(64) NOT NULL,
            `progress` INT UNSIGNED NOT NULL DEFAULT 0,
            PRIMARY KEY (`steamid`, `achievement`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_achievements",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_achievements` (
            `steamid` VARCHAR(32) NOT NULL,
            `achievement` VARCHAR(64) NOT NULL,
            `unlocked` INT UNSIGNED NOT NULL,
            `map` VARCHAR(128) NOT NULL,
            PRIMARY KEY (`steamid`, `achievement`),
            KEY `idx_achievement` (`achievement`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_admins",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_admins` (
            `steam` VARCHAR(32) NOT NULL,
            `rank` VARCHAR(32) NOT NULL DEFAULT 'user',
            PRIMARY KEY (`steam`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_bans",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_bans` (
            `steamid` VARCHAR(32) NOT NULL,
            `reason` TEXT,
            `admin` TEXT,
            `ban_time` INT DEFAULT NULL,
            `unban_time` INT DEFAULT NULL,
            `ban_date` INT NOT NULL DEFAULT 0,
            PRIMARY KEY (`steamid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_blacklist",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_blacklist` (
            `steamid` VARCHAR(32) NOT NULL,
            PRIMARY KEY (`steamid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_map",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_map` (
            `map` VARCHAR(128) NOT NULL,
            `plays` INT NOT NULL DEFAULT 0,
            `options` INT DEFAULT NULL,
            `tier` INT DEFAULT 0,
            PRIMARY KEY (`map`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_mapplays",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_mapplays` (
            `uid` VARCHAR(32) NOT NULL,
            `map` VARCHAR(128) NOT NULL,
            `completions` INT NOT NULL DEFAULT 0,
            PRIMARY KEY (`uid`, `map`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_maprequest",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_maprequest` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `steamid` VARCHAR(32) DEFAULT NULL,
            `name` VARCHAR(100) DEFAULT NULL,
            `mapname` VARCHAR(100) DEFAULT NULL,
            `requestdate` DATETIME DEFAULT NULL,
            PRIMARY KEY (`id`),
            KEY `idx_requester_map` (`steamid`, `mapname`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_notifications",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_notifications` (
            `uid` VARCHAR(64) DEFAULT NULL,
            `map` VARCHAR(128) DEFAULT NULL,
            `name` VARCHAR(255) DEFAULT NULL,
            `style` INT DEFAULT NULL,
            `mode` INT DEFAULT NULL,
            `difference` FLOAT DEFAULT NULL,
            `date` INT DEFAULT NULL,
            `time` FLOAT DEFAULT NULL,
            KEY `idx_notification_uid` (`uid`),
            KEY `idx_notification_date` (`date`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_paint",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_paint` (
            `steamid64` VARCHAR(32) NOT NULL,
            `map` VARCHAR(128) NOT NULL,
            `points` MEDIUMTEXT NOT NULL,
            PRIMARY KEY (`steamid64`, `map`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_playtime",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_playtime` (
            `steamid` VARCHAR(32) NOT NULL,
            `playtime` BIGINT NOT NULL DEFAULT 0,
            `lastplayed` DATETIME DEFAULT NULL,
            PRIMARY KEY (`steamid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_replays",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_replays` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `map` VARCHAR(128) NOT NULL,
            `player` TEXT,
            `time` DECIMAL(10,4) NOT NULL,
            `style` INT NOT NULL,
            `mode` INT NOT NULL DEFAULT 1,
            `steam` VARCHAR(32) NOT NULL,
            `date` TEXT NOT NULL,
            `frame` LONGTEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
            `fov` FLOAT NOT NULL DEFAULT 100,
            PRIMARY KEY (`id`),
            KEY `idx_replay` (`map`, `style`, `mode`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_reports",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_reports` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `steamid` VARCHAR(32) NOT NULL,
            `name` VARCHAR(100) NOT NULL,
            `message` TEXT NOT NULL,
            `map` VARCHAR(100) NOT NULL,
            `server` VARCHAR(150) NOT NULL,
            `date` INT NOT NULL,
            `status` INT NOT NULL DEFAULT 0,
            `type` INT NOT NULL DEFAULT 0,
            `target_steamid` VARCHAR(32) DEFAULT NULL,
            PRIMARY KEY (`id`),
            KEY `idx_report_date` (`date`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_runid_counter",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_runid_counter` (
            `id` TINYINT UNSIGNED NOT NULL,
            `runid` BIGINT UNSIGNED NOT NULL,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_settings",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_settings` (
            `steamid64` VARCHAR(32) NOT NULL,
            `setting` VARCHAR(64) NOT NULL,
            `value` VARCHAR(255) NOT NULL,
            PRIMARY KEY (`steamid64`, `setting`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_stagetimes",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_stagetimes` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `uid` VARCHAR(32) NOT NULL,
            `player` VARCHAR(64) NOT NULL,
            `map` VARCHAR(128) NOT NULL,
            `style` INT NOT NULL,
            `mode` TINYINT NOT NULL DEFAULT 1,
            `stage` INT NOT NULL DEFAULT 1,
            `time` DOUBLE NOT NULL DEFAULT 0,
            `tier` TINYINT DEFAULT NULL,
            `points` INT NOT NULL DEFAULT 0,
            `jumps` INT NOT NULL DEFAULT 0,
            `strafes` INT NOT NULL DEFAULT 0,
            `tspeed` FLOAT DEFAULT NULL,
            `sync` FLOAT DEFAULT NULL,
            `again` FLOAT DEFAULT NULL,
            `date` TEXT,
            `data` TEXT,
            PRIMARY KEY (`id`),
            UNIQUE KEY `map_uid_style_mode_stage` (`map`, `uid`, `style`, `mode`, `stage`),
            KEY `idx_stage_uid` (`uid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_times",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_times` (
            `tmp_id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `uid` VARCHAR(32) NOT NULL,
            `player` TEXT,
            `map` VARCHAR(128) NOT NULL,
            `style` INT NOT NULL,
            `mode` TINYINT NOT NULL DEFAULT 1,
            `time` DOUBLE NOT NULL,
            `data` TEXT,
            `date` TEXT,
            `tier` TINYINT DEFAULT NULL,
            `points` INT NOT NULL DEFAULT 0,
            `jumps` INT NOT NULL DEFAULT 0,
            `strafes` INT NOT NULL DEFAULT 0,
            `tspeed` FLOAT DEFAULT NULL,
            `sync` FLOAT DEFAULT NULL,
            `again` FLOAT DEFAULT NULL,
            `crouchboosts` INT NOT NULL DEFAULT 0,
            `runid` BIGINT UNSIGNED DEFAULT NULL,
            PRIMARY KEY (`tmp_id`),
            UNIQUE KEY `uniq_record` (`uid`, `map`, `style`, `mode`),
            KEY `idx_style_mode_map` (`style`, `mode`, `map`),
            KEY `idx_uid` (`uid`),
            KEY `idx_map` (`map`),
            KEY `runid` (`runid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_vips",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_vips` (
            `steamid` VARCHAR(32) NOT NULL,
            `level` INT NOT NULL DEFAULT 0,
            `tag` VARCHAR(255) DEFAULT NULL,
            `name` VARCHAR(255) DEFAULT NULL,
            `chat` VARCHAR(255) DEFAULT NULL,
            `expires` INT NOT NULL DEFAULT 0,
            PRIMARY KEY (`steamid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_whitelist",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_whitelist` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `steamid` VARCHAR(32) NOT NULL,
            `name` VARCHAR(64) NOT NULL DEFAULT 'Unknown',
            PRIMARY KEY (`id`),
            UNIQUE KEY `uniq_whitelist_steamid` (`steamid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "bhop_zones",
        query = [[CREATE TABLE IF NOT EXISTS `bhop_zones` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `name` VARCHAR(32) DEFAULT NULL,
            `pos1` TEXT,
            `pos2` TEXT,
            `points` MEDIUMTEXT,
            `map` VARCHAR(128) DEFAULT NULL,
            `bonusid` INT NOT NULL DEFAULT 0,
            `stageid` INT NOT NULL DEFAULT 1,
            `tpid` INT NOT NULL DEFAULT 1,
            PRIMARY KEY (`id`),
            KEY `idx_zone_map` (`map`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "jac_log",
        query = [[CREATE TABLE IF NOT EXISTS `jac_log` (
            `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
            `steamid` VARCHAR(255) DEFAULT NULL,
            `name` TEXT,
            `ip` TEXT,
            `detectionid` TEXT,
            `data` TEXT,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "ljtop_records",
        query = [[CREATE TABLE IF NOT EXISTS `ljtop_records` (
            `steamid` VARCHAR(32) NOT NULL,
            `name` VARCHAR(64) NOT NULL,
            `type` VARCHAR(12) NOT NULL,
            `distance` FLOAT NOT NULL DEFAULT 0,
            `gain` FLOAT DEFAULT 0,
            `strafes` INT DEFAULT 0,
            `map` VARCHAR(64) DEFAULT NULL,
            `mode` TINYINT NOT NULL DEFAULT 1,
            `style` TINYINT NOT NULL DEFAULT 1,
            `date` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            `sync` DECIMAL(20,6) DEFAULT NULL,
            `ljdata` TEXT,
            PRIMARY KEY (`steamid`, `type`, `mode`, `style`),
            KEY `idx_ljtop` (`type`, `mode`, `style`, `distance`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    },
    {
        name = "ssjtop_records",
        query = [[CREATE TABLE IF NOT EXISTS `ssjtop_records` (
            `steamid` VARCHAR(32) NOT NULL,
            `name` VARCHAR(64) NOT NULL,
            `type` VARCHAR(16) NOT NULL,
            `jumpspeed` FLOAT NOT NULL DEFAULT 0,
            `gain` FLOAT DEFAULT 0,
            `strafes` INT DEFAULT 0,
            `map` VARCHAR(64) NOT NULL,
            `mode` TINYINT NOT NULL DEFAULT 1,
            `style` TINYINT NOT NULL DEFAULT 1,
            `date` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            `jumpdata` TEXT,
            PRIMARY KEY (`steamid`, `type`, `mode`, `style`),
            KEY `idx_ssjtop` (`type`, `mode`, `style`, `jumpspeed`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci]]
    }
}

local db = db or false
local backend = SQL.UseSQLite and "SQLite" or "MySQL"

local function sq(str)
    return SQL:Escape(str)
end

-- Only converts our constant table definitions, never queries containing player data.
local function SQLiteSchema(definition)
    local query = definition.query
    local indexes = {}
    local autoID = query:match("`([%w_]+)` INT UNSIGNED NOT NULL AUTO_INCREMENT")

    query = query:gsub(" ENGINE=InnoDB.*$", "")
    query = query:gsub(" CHARACTER SET utf8mb4 COLLATE utf8mb4_bin", "")
    query = query:gsub(" ON UPDATE CURRENT_TIMESTAMP", "")
    query = query:gsub(" INT UNSIGNED NOT NULL AUTO_INCREMENT", " INTEGER PRIMARY KEY AUTOINCREMENT")
    query = query:gsub(" UNSIGNED", "")

    if autoID then
        query = query:gsub(",%s*PRIMARY KEY %(`" .. autoID .. "`%)", "")
    end

    query = query:gsub("UNIQUE KEY `[%w_]+` (%b())", "UNIQUE %1")
    query = query:gsub(",%s*KEY `([%w_]+)` (%b())", function(name, columns)
        -- The run ID migration creates this index after adding a missing column.
        if definition.name ~= "bhop_times" or name ~= "runid" then
            indexes[#indexes + 1] = "CREATE INDEX IF NOT EXISTS `" .. definition.name .. "_" .. name ..
                "` ON `" .. definition.name .. "` " .. columns
        end
        return ""
    end)

    return query, indexes
end

-- Pass only an update clause written in code; escape values in the INSERT separately.
function SQL:Upsert(keys, updates)
    if not self.UseSQLite then return " ON DUPLICATE KEY UPDATE " .. updates end

    updates = updates:gsub("VALUES%(([%w_]+)%)", "excluded.%1")
    updates = updates:gsub("GREATEST%(", "MAX("):gsub("LEAST%(", "MIN(")

    return " ON CONFLICT (" .. keys .. ") DO UPDATE SET " .. updates
end

local function RunCallback(callback, ...)
    if not callback then return end

    local args = {...}
    local count = select("#", ...)
    local ok, err = xpcall(function()
        callback(unpack(args, 1, count))
    end, debug.traceback)

    if ok then return end

    UTIL:Notify(DF, backend, "A database callback failed.")
    UTIL:Notify(DF, backend, err)
end

local sqliteCallbacks = {}

local function SQLiteCallback(callback, ...)
    if not callback then return end
    sqliteCallbacks[#sqliteCallbacks + 1] = {callback = callback, args = {...}, count = select("#", ...)}
end

if SQL.UseSQLite then
    -- Keep callbacks deferred like MySQLOO, including recursive cache-save chains.
    hook.Add("Think", "SQLCallbacks", function()
        if #sqliteCallbacks == 0 then return end

        local callbacks = sqliteCallbacks
        sqliteCallbacks = {}
        for i = 1, #callbacks do
            local item = callbacks[i]
            RunCallback(item.callback, unpack(item.args, 1, item.count))
        end
    end)
end

local function RunQuery(query, callback, errorCallback)
    if SQL.UseSQLite then
        local data = sql.QueryTyped(query)
        if data == false then
            local err = sql.LastError()
            UTIL:Notify(DF, backend, "Query (" .. query .. ") encountered error: " .. err)
            SQLiteCallback(errorCallback, err)
            return
        end

        local lastInsert, affectedRows = 0, 0
        local operation = query:match("^%s*(%a+)")
        operation = operation and operation:upper()
        if callback and (operation == "INSERT" or operation == "REPLACE" or operation == "UPDATE" or operation == "DELETE") then
            -- Capture these before another query or callback changes the connection state.
            local info = sql.QueryTyped("SELECT last_insert_rowid() AS id, changes() AS affected")[1]
            affectedRows = tonumber(info.affected) or 0
            if affectedRows > 0 and (operation == "INSERT" or operation == "REPLACE") then
                lastInsert = tonumber(info.id) or 0
            end
        end

        SQLiteCallback(callback, data, lastInsert, affectedRows)
        return
    end

    local q = db:query(query)

    function q:onSuccess(data)
        local lastInsert = q.lastInsert and q:lastInsert() or 0
        local affectedRows = q.affectedRows and q:affectedRows() or 0
        RunCallback(callback, data, tonumber(lastInsert) or 0, tonumber(affectedRows) or 0)
    end

    function q:onError(err)
        UTIL:Notify(DF, "MySQL", "Query (" .. query .. ") encountered error: " .. err)
        RunCallback(errorCallback, err)
    end

    q:start()
end

-----------------------------
-- Connect to DB
-----------------------------
function Connect()
	if (db) then return end

    local function setup()
        SQL:LoadSQLTables(function(ready)
            if not ready then return end

            SQL:SetupReplayFOV(function(ready)
                if not ready then return end

                SQL:SetupZonePoints(function(ready)
                    if not ready then return end
                    SQL:SetupRunIDs(function()
                        SQL.SchemaReady = true
                        SQL:FlushQueries()
                    end)
                end)
            end)
        end)
    end

    if SQL.UseSQLite then
        UTIL:Notify(DF, backend, "Using local database garrysmod/sv.db.")
        setup()
        return
    end

	db = mysqloo.connect(database.ip, database.username, database.password, database.schema, database.port)

	-- We connected successfully
	function db:onConnected()
		UTIL:Notify(DF, "MySQL", "Connected successfully to database.")

        db:setCharacterSet("utf8mb4")
		db.successful = true
        SQL.retryCount = 0
        SQL.SchemaReady = false

        setup()
	end

	-- We didn't connect successfully 
	function db:onConnectionFailed(err)
		SQL.retryCount = SQL.retryCount + 1
		if SQL.retryCount > SQL.maxRetries then
			UTIL:Notify(DF, "SQL", "Exceeded retry limit, giving up.")
			return
		end
		db = false
		timer_Simple(SQL.retryDelay, Connect)
	end

	db:connect()
end

-- Main SQL
function SQL:Start(query, callback, errorCallback)
    if self.SchemaFailed then
        RunCallback(errorCallback, "Database schema setup failed.")
        return
    end

    -- No connection or schema yet? Store it and wait.
    if not self.SchemaReady or not self.UseSQLite and (not db or not db.successful) then
        table_insert(self.queries, {query, callback, errorCallback})
        return
    end

    RunQuery(query, callback, errorCallback)
end

function SQL:FlushQueries()
    local queued = self.queries
    self.queries = {}

    for i = 1, #queued do
        self:Start(queued[i][1], queued[i][2], queued[i][3])
    end
end

function SQL:FailQueries(err)
    local queued = self.queries
    self.queries = {}

    for i = 1, #queued do
        RunCallback(queued[i][3], err)
    end
end

function SQL:LoadSQLTables(callback)
    self.SchemaFailed = false

    local index = 0

    local function createNext()
        index = index + 1

        local definition = SQLTables[index]
        if not definition then
            UTIL:Notify(DF, backend, "Database tables are ready.")
            RunCallback(callback, true)
            return
        end

        local function failed(err)
            SQL.SchemaFailed = true
            UTIL:Notify(DF, backend, "Could not set up table " .. definition.name .. ".")
            SQL:FailQueries(err)
            RunCallback(callback, false, err)
        end

        if not self.UseSQLite then
            RunQuery(definition.query, createNext, failed)
            return
        end

        local query, indexes = SQLiteSchema(definition)
        local position = 0
        local function createIndex()
            position = position + 1
            if not indexes[position] then return createNext() end
            RunQuery(indexes[position], createIndex, failed)
        end

        RunQuery(query, createIndex, failed)
    end

    createNext()
end

function SQL:SetupZonePoints(callback)
    local function ready()
        RunCallback(callback, true)
    end

    local function failed(err)
        self.SchemaFailed = true
        UTIL:Notify(DF, backend, "Could not set up polygon zones.")
        self:FailQueries(err)
        RunCallback(callback, false, err)
    end

    local query = self.UseSQLite and "PRAGMA table_info(bhop_zones)" or "SHOW COLUMNS FROM bhop_zones LIKE 'points'"
    RunQuery(query, function(columns)
        for _, column in ipairs(columns or {}) do
            if (column.name or column.Field) == "points" then return ready() end
        end
        RunQuery("ALTER TABLE bhop_zones ADD COLUMN points MEDIUMTEXT", ready, failed)
    end, failed)
end

function SQL:SetupReplayFOV(callback)
    local function ready()
        RunCallback(callback, true)
    end

    local function failed(err)
        self.SchemaFailed = true
        UTIL:Notify(DF, backend, "Could not set up replay FOV.")
        self:FailQueries(err)
        RunCallback(callback, false, err)
    end

    local query = self.UseSQLite and "PRAGMA table_info(bhop_replays)" or "SHOW COLUMNS FROM bhop_replays LIKE 'fov'"
    RunQuery(query, function(columns)
        for _, column in ipairs(columns or {}) do
            if (column.name or column.Field) == "fov" then return ready() end
        end

        RunQuery("ALTER TABLE bhop_replays ADD COLUMN fov FLOAT NOT NULL DEFAULT 100", ready, failed)
    end, failed)
end

local function FinishRunIDSetup(ready, callback)
    SQL.RunIDReady = ready
    SQL.RunIDFailed = not ready

    local queue = SQL.RunIDQueue
    SQL.RunIDQueue = {}

    for i = 1, #queue do
        if ready then
            SQL:NextRunID(queue[i])
        else
            RunCallback(queue[i], nil)
        end
    end

    RunCallback(callback, ready)
end

function SQL:SetupRunIDs(callback)
    self.RunIDReady = false
    self.RunIDFailed = false

    local function failed()
        UTIL:Notify(DF, backend, "Run ID setup failed; records will save without a run ID until the next restart.")
        FinishRunIDSetup(false, callback)
    end

    if self.UseSQLite then
        local function setupCounter()
            RunQuery("CREATE INDEX IF NOT EXISTS bhop_times_runid ON bhop_times (runid)", function()
                RunQuery([[INSERT INTO bhop_runid_counter (id, runid)
                    SELECT 1, COALESCE(MAX(runid), 0) FROM bhop_times WHERE 1 = 1]] ..
                    self:Upsert("id", "runid = GREATEST(runid, VALUES(runid))"), function()
                    FinishRunIDSetup(true, callback)
                end, failed)
            end, failed)
        end

        RunQuery("PRAGMA table_info(bhop_times)", function(columns)
            for _, column in ipairs(columns) do
                if column.name == "runid" then return setupCounter() end
            end

            RunQuery("ALTER TABLE bhop_times ADD COLUMN runid BIGINT DEFAULT NULL", setupCounter, failed)
        end, failed)
        return
    end

    local function setupCounter()
        RunQuery([[CREATE TABLE IF NOT EXISTS bhop_runid_counter (
            id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
            runid BIGINT UNSIGNED NOT NULL
        )]], function()
            RunQuery([[INSERT INTO bhop_runid_counter (id, runid)
                SELECT 1, COALESCE(MAX(runid), 0) FROM bhop_times
                ON DUPLICATE KEY UPDATE runid = GREATEST(runid, VALUES(runid))]], function()
                FinishRunIDSetup(true, callback)
            end, failed)
        end, failed)
    end

    local function setupIndex()
        RunQuery("SHOW INDEX FROM bhop_times WHERE Column_name = 'runid'", function(indexes)
            if indexes and indexes[1] then
                setupCounter()
                return
            end

            RunQuery("ALTER TABLE bhop_times ADD INDEX runid (runid)", setupCounter, failed)
        end, failed)
    end

    RunQuery("SHOW COLUMNS FROM bhop_times LIKE 'runid'", function(columns)
        if columns and columns[1] then
            setupIndex()
            return
        end

        RunQuery("ALTER TABLE bhop_times ADD COLUMN runid BIGINT UNSIGNED NULL", setupIndex, failed)
    end, failed)
end

function SQL:NextRunID(callback)
    if self.RunIDFailed then
        RunCallback(callback, nil)
        return
    end

    if not self.RunIDReady then
        table_insert(self.RunIDQueue, callback)
        return
    end

    if self.UseSQLite then
        -- SQLite executes synchronously: read this increment before deferring any callbacks.
        local result = sql.QueryTyped("UPDATE bhop_runid_counter SET runid = runid + 1 WHERE id = 1")
        if result ~= false then result = sql.QueryTyped("SELECT runid FROM bhop_runid_counter WHERE id = 1") end
        if result == false then
            UTIL:Notify(DF, backend, "Could not allocate a run ID: " .. sql.LastError())
            SQLiteCallback(callback, nil)
            return
        end

        local runID = result[1] and tonumber(result[1].runid)
        SQLiteCallback(callback, runID and runID > 0 and runID or nil)
        return
    end

    self:Start("UPDATE bhop_runid_counter SET runid = LAST_INSERT_ID(runid + 1) WHERE id = 1", function(_, runID)
        runID = tonumber(runID)
        RunCallback(callback, runID and runID > 0 and runID or nil)
    end, function()
        RunCallback(callback, nil)
    end)
end

-----------------------------
-- Escapes
-----------------------------
function SQL:Escape(str)
    str = tostring(str)
    if self.UseSQLite then return sql.SQLStr(str) end
    if db and db:status() == mysqloo.DATABASE_CONNECTED then return "'" .. db:escape(str) .. "'" end

    -- Queries can be built before MySQLOO connects; hex literals need no connection escaping.
    local hex = str:gsub(".", function(char) return fo("%02X", string.byte(char)) end)
    return "CONVERT(X'" .. hex .. "' USING utf8mb4)"
end

-----------------------------
-- To Vector
-----------------------------
local function ToVec(str)
	str = string_Replace(str, " ", ",")
  
    local v = string_Explode(",", str)
    if #v == 3 then
        return Vector(gn(v[1]), gn(v[2]), gn(v[3]))
    else
        return Vector(0, 0, 0)
    end
end

-----------------------------
-- To Angle
-----------------------------
local function ToAng(str)
    local a = string_Explode(",", str)
    if #a == 3 then
        return Angle(gn(a[1]), gn(a[2]), gn(a[3]))
    else
        return Angle(0, 0, 0)
    end
end

-----------------------------
-- Load Zones
-----------------------------
function SQL:LoadZones(callback)
    if Zones.Loaded then
        if callback then callback(true) end
        return
    end

    local map = game.GetMap()
    local mapName = SQL:Escape(map)
    local query = "SELECT id, name, pos1, pos2, points, bonusid, stageid, tpid FROM bhop_zones WHERE map = " .. mapName

    SQL:Start(query, function(zones)
        if not zones then
            if callback then callback(false) end
            return
        end

        local cache, ids = {}, {}

        for _, data in ipairs(zones) do 
            local id = tonumber(data.id)
            local zoneType = tostring(data.name or "")
            local pos1, pos2 = ToVec(data.pos1), ToVec(data.pos2)
            local bonusid = tonumber(data.bonusid) or 0
            local stageid = tonumber(data.stageid) or nil
            local tpid = tonumber(data.tpid) or 1
            local polygon, polygonError
            local hasPolygon = isstring(data.points) and data.points ~= ""

            if hasPolygon then polygon, polygonError = Zones:BuildPolygon(util.JSONToTable(data.points)) end
            if polygon and pos1 and pos2 then
                local bottom, top = math.min(pos1[3], pos2[3]), math.max(pos1[3], pos2[3])
                if bottom ~= bottom or top ~= top or math.abs(bottom) == math.huge or math.abs(top) == math.huge or top <= bottom then
                    polygon, polygonError = nil, "Invalid polygon height."
                else
                    pos1 = Vector(polygon.minx, polygon.miny, bottom)
                    pos2 = Vector(polygon.maxx, polygon.maxy, top)
                end
            end

            if id and zoneType ~= "" and pos1 and pos2 and (not hasPolygon or polygon) then
                cache[id] = {Type = zoneType, P1 = pos1, P2 = pos2, Points = polygon and polygon.points, Polygon = polygon, BonusID = bonusid, StageID = stageid, TPID = tpid}
                ids[id] = id
            else
                UTIL:Notify(DF, "Zones", "Invalid zone data received from SQL for ID " .. tostring(id) .. (polygonError and ": " .. polygonError or ""))
            end
        end

        Zones.Cache = cache
        Zones.DatabaseIDs = ids
        Zones.Loaded = true

        if callback then callback(true) end
    end, function()
        if callback then callback(false) end
    end)
end

-----------------------------
-- Cache zone edits until map change
-----------------------------
local multiZones = {anticheat = true, banticheat = true, nanticheat = true, helper = true}

function Zones:SaveZoneToDatabase(editor, callback)
    if not self.Loaded or not editor or not isstring(editor.Type) or editor.Type == "" or not isvector(editor.Min) or not isvector(editor.Max) then
        if callback then callback(false) end
        return
    end

    local bonusID = tonumber(editor.BonusID) or 1
    local stageID = tonumber(editor.StageID) or 1
    local id

    if not multiZones[editor.Type] then
        local field
        if editor.Type == "stage" then
            field = "StageID"
        elseif editor.Type == "bStart" or editor.Type == "bEnd" then
            field = "BonusID"
        elseif editor.Type == "tpzonestart" or editor.Type == "tpzoneend" then
            field = "TPID"
        end
        local option = field and (tonumber(editor[field]) or 1)
        local matches = {}
        for zoneID, zone in pairs(self.Cache) do
            if zone.Type == editor.Type then
                -- Ordinary zones ignore the editor's previous bonus/stage option.
                local same = not field or (tonumber(zone[field]) or 1) == option
                if same then
                    matches[#matches + 1] = zoneID
                    local savedID = self.DatabaseIDs[zoneID]
                    local currentID = id and self.DatabaseIDs[id]
                    if not id or savedID and (not currentID or savedID < currentID) then
                        id = zoneID
                    end
                end
            end
        end

        -- Keep the original database ID when a previous edit made a duplicate.
        for _, zoneID in ipairs(matches) do
            if zoneID ~= id then self:RemoveZone(zoneID) end
        end
    end

    if not id then
        -- Session IDs cannot collide with database IDs from other maps.
        self.NextID = self.NextID - 1
        id = self.NextID
    end

    local previous = self.Cache[id]
    local min, max = editor.Min, editor.Max
    local zone = {
        Type = editor.Type,
        P1 = Vector(min[1], min[2], min[3]),
        P2 = Vector(max[1], max[2], max[3]),
        Points = editor.Polygon and editor.Polygon.points,
        Polygon = editor.Polygon,
        BonusID = previous and previous.BonusID or bonusID,
        StageID = previous and previous.StageID or stageID,
        TPID = previous and previous.TPID or tonumber(editor.TPID) or 1
    }

    self.Cache[id] = zone
    self.Pending[id] = zone
    if callback then callback(true) end
end

function Zones:RemoveZone(id)
    if not self.Loaded or not self.Cache[id] then return false end

    self.Cache[id] = nil
    self.Pending[id] = false
    return true
end

-----------------------------
-- Persist pending zones before changing map
-----------------------------
function Zones:WriteCacheToDB(callback)
    if not self.Loaded or self.Saving then
        if callback then callback(false) end
        return
    end

    self.Saving = true
    local map = SQL:Escape(game.GetMap())

    local function finish(success)
        self.Saving = nil
        if callback then callback(success) end
    end

    local function saveNext()
        local id, zone = next(self.Pending)
        if not id then return finish(true) end

        local databaseID = self.DatabaseIDs[id]
        local query

        if zone == false then
            if not databaseID then
                self.Pending[id] = nil
                return saveNext()
            end
            query = fo("DELETE FROM bhop_zones WHERE map = %s AND id = %d", map, databaseID)
        else
            local name = SQL:Escape(zone.Type)
            local min = SQL:Escape(util.TypeToString(zone.P1))
            local max = SQL:Escape(util.TypeToString(zone.P2))
            local points = zone.Points and SQL:Escape(util.TableToJSON(zone.Points)) or "NULL"
            local bonusID, stageID, tpID = zone.BonusID or 1, zone.StageID or 1, zone.TPID or 1

            if databaseID then
                query = fo("UPDATE bhop_zones SET name = %s, pos1 = %s, pos2 = %s, points = %s, bonusid = %d, stageid = %d, tpid = %d WHERE map = %s AND id = %d", name, min, max, points, bonusID, stageID, tpID, map, databaseID)
            else
                query = fo("INSERT INTO bhop_zones (map, name, pos1, pos2, points, bonusid, stageid, tpid) VALUES (%s, %s, %s, %s, %s, %d, %d, %d)", map, name, min, max, points, bonusID, stageID, tpID)
            end
        end

        SQL:Start(query, function(_, insertID)
            if zone == false then
                self.DatabaseIDs[id] = nil
            elseif not databaseID then
                insertID = tonumber(insertID)
                if not insertID or insertID <= 0 then return finish(false) end
                self.DatabaseIDs[id] = insertID
            end

            -- A later edit or removal must survive this query's callback.
            if self.Pending[id] == zone then self.Pending[id] = nil end
            saveNext()
        end, function()
            finish(false)
        end)
    end

    saveNext()
end

---------------------------------------------------------
-- Persist completed runs immediately
-- DOTO: Move table int to sv_timer.lua
---------------------------------------------------------
TIMER.RecordSaveQueues = TIMER.RecordSaveQueues or {}
TIMER.RecordSaveActive = TIMER.RecordSaveActive or {}

function TIMER:BuildRecordSnapshot(rec)
    if not rec or not rec.best or not rec.info then return end

    local info = rec.info

    return {
        steamid = info.steamid,
        player = info.player,
        map = info.map,
        style = tonumber(info.style) or 1,
        mode = tonumber(info.mode) or 1,
        time = tonumber(rec.best) or 0,
        tier = tonumber(info.tier) or 0,
        date = info.date or TIMER:GetDate(),
        jumps = tonumber(info.jumps) or 0,
        strafes = tonumber(info.strafes) or 0,
        tspeed = tonumber(info.tspeed) or 0,
        sync = tonumber(info.sync) or 0,
        again = tonumber(info.again) or 0,
        points = tonumber(info.points) or 0,
        crouchboosts = tonumber(info.crouchboosts) or 0,
        steam64 = info.steam64
    }
end

local function BuildRecordQuery(record, runID)
    if not runID then
        return fo([[INSERT INTO bhop_times
            (uid, player, map, style, mode, time, tier, date, jumps, strafes, tspeed, sync, again, points, crouchboosts)
            VALUES (%s, %s, %s, %d, %d, %.8f, %d, %s, %d, %d, %.3f, %.2f, %.2f, %d, %d)]],
            sq(record.steamid), sq(record.player), sq(record.map), record.style, record.mode,
            record.time, record.tier, sq(record.date), record.jumps, record.strafes,
            record.tspeed, record.sync, record.again, record.points, record.crouchboosts) ..
            SQL:Upsert("uid, map, style, mode", [[player = VALUES(player), time = VALUES(time), tier = VALUES(tier), date = VALUES(date),
                jumps = VALUES(jumps), strafes = VALUES(strafes), tspeed = VALUES(tspeed),
                sync = VALUES(sync), again = VALUES(again), points = VALUES(points), crouchboosts = VALUES(crouchboosts)]])
    end

    return fo([[INSERT INTO bhop_times
        (uid, player, map, style, mode, time, tier, date, jumps, strafes, tspeed, sync, again, points, crouchboosts, runid)
        VALUES (%s, %s, %s, %d, %d, %.8f, %d, %s, %d, %d, %.3f, %.2f, %.2f, %d, %d, %s)]],
        sq(record.steamid), sq(record.player), sq(record.map), record.style, record.mode,
        record.time, record.tier, sq(record.date), record.jumps, record.strafes,
        record.tspeed, record.sync, record.again, record.points, record.crouchboosts,
        tostring(runID)) ..
        SQL:Upsert("uid, map, style, mode", [[player = VALUES(player), time = VALUES(time), tier = VALUES(tier), date = VALUES(date),
            jumps = VALUES(jumps), strafes = VALUES(strafes), tspeed = VALUES(tspeed),
            sync = VALUES(sync), again = VALUES(again), points = VALUES(points),
            crouchboosts = VALUES(crouchboosts), runid = VALUES(runid)]])
end

function TIMER:ProcessRecordSave(key)
    if self.RecordSaveActive[key] then return end

    local queue = self.RecordSaveQueues[key]
    local item = queue and queue[1]
    if not item then
        self.RecordSaveQueues[key] = nil
        return
    end

    self.RecordSaveActive[key] = true

    local function finish(success, runID, err)
        table.remove(queue, 1)
        self.RecordSaveActive[key] = nil

        RunCallback(item.callback, success, runID, item.record, err)

        if queue[1] then
            self:ProcessRecordSave(key)
        else
            self.RecordSaveQueues[key] = nil
        end

        if self.MapPointsPending and not next(self.RecordSaveQueues) then
            self:WriteMapPointsToDB()
        end
    end

    SQL:NextRunID(function(runID)
        SQL:Start(BuildRecordQuery(item.record, runID), function()
            finish(true, runID)
        end, function(err)
            finish(false, runID, err)
        end)
    end)
end

function TIMER:PersistRecord(record, callback)
    if not record or not record.steamid or not record.map or record.time <= 0 then
        RunCallback(callback, false, nil, record, "invalid record")
        return
    end

    local key = record.steamid .. "_" .. record.map .. "_" .. record.style .. "_" .. record.mode

    self.RecordSaveQueues[key] = self.RecordSaveQueues[key] or {}
    table_insert(self.RecordSaveQueues[key], {record = record, callback = callback})
    self:ProcessRecordSave(key)
end

function TIMER:SavePendingRecord(rec, callback)
    if not rec or not rec.best or not rec.info then return RunCallback(callback, false) end
    if rec.persistedBest == rec.best then return RunCallback(callback, true) end

    rec.savecallbacks = rec.savecallbacks or {}
    if callback then table_insert(rec.savecallbacks, {best = rec.best, callback = callback}) end
    if rec.queuedBest == rec.best then return end

    local record = self:BuildRecordSnapshot(rec)
    if not record then return end

    rec.queuedBest = record.time

    self:PersistRecord(record, function(success, runID, savedRecord, err)
        if success then
            rec.persistedBest = savedRecord.time
        elseif rec.queuedBest == savedRecord.time then
            rec.queuedBest = nil
        end

        if rec.queuedBest == savedRecord.time then
            rec.queuedBest = nil
        end

        local callbacks = rec.savecallbacks
        for i = #callbacks, 1, -1 do
            local pending = callbacks[i]
            if pending.best == savedRecord.time then
                table.remove(callbacks, i)
                RunCallback(pending.callback, success, runID, savedRecord, err)
            end
        end
    end)
end

---------------------------------------------------------
-- Flush anything still pending and save map completions
---------------------------------------------------------
function TIMER:WriteMapPointsToDB(callback)
    self.MapPointCallbacks = self.MapPointCallbacks or {}
    if callback then table_insert(self.MapPointCallbacks, callback) end
    if self.MapPointsSaving then return end

    -- A queued PB may still write its original points; flush after it completes.
    if next(self.RecordSaveQueues or {}) then
        self.MapPointsPending = true
        return
    end
    self.MapPointsPending = nil
    self.MapPointsSaving = true

    local function finish(success)
        self.MapPointsSaving = nil
        local callbacks = self.MapPointCallbacks
        self.MapPointCallbacks = {}
        for _, pending in ipairs(callbacks) do RunCallback(pending, success) end
    end

    local function saveNext()
        if next(self.RecordSaveQueues or {}) then
            self.MapPointsSaving = nil
            self.MapPointsPending = true
            return
        end

        local key, target = next(self.PendingMapPoints or {})
        if not target then return finish(true) end

        local map, style, mode = target.map, target.style, target.mode
        local c = self.FinishCache and self.FinishCache[map] and self.FinishCache[map][style] and self.FinishCache[map][style][mode]
        if not c or not c.wr or not c.timesByUID or not next(c.timesByUID) then
            self.PendingMapPoints[key] = nil
            return saveNext()
        end

        local tier = self:GetMapTier(map)
        local totalPlayers = c.totalPlayers or table.Count(c.timesByUID)
        local pointCases, steamIDs = {}, {}
        for uid, time in pairs(c.timesByUID) do
            local points = PLAYER:CalculateMapPoints(tier, c.wr, time, totalPlayers, c.owner == uid)
            table_insert(pointCases, "WHEN " .. sq(uid) .. " THEN " .. points)
            table_insert(steamIDs, sq(uid))
        end

        local query = fo([[UPDATE bhop_times SET points = CASE uid %s ELSE points END, tier = %d WHERE map = %s AND style = %d AND mode = %d AND uid IN (%s)]],
            table.concat(pointCases, " "), tier, sq(map), style, mode, table.concat(steamIDs, ","))
        SQL:Start(query, function()
            if self.PendingMapPoints[key] == target then self.PendingMapPoints[key] = nil end
            saveNext()
        end, function()
            finish(false)
        end)
    end

    saveNext()
end

function TIMER:WriteCacheToDB(callback)
    self.RecordFlushCallbacks = self.RecordFlushCallbacks or {}

    if callback then table_insert(self.RecordFlushCallbacks, callback) end
    if self.RecordsFlushing then return end

    self.RecordsFlushing = true

    local records, completions = {}, {}

    for _, rec in pairs(self.PendingRecords or {}) do
        if rec.best ~= rec.persistedBest then table_insert(records, rec) end
    end

    for map, players in pairs(self.MapPlays or {}) do
        for steamid, count in pairs(players) do
            if count > 0 then table_insert(completions, {map = map, steamid = steamid, count = count}) end
        end
    end

    local remaining, saved = #records + #completions, true

    local function complete(success)
        if success == false then saved = false end
        remaining = remaining - 1

        if remaining > 0 then return end

        self.RecordsFlushing = nil

        if saved then
            for _, rec in pairs(self.PendingRecords or {}) do
                if rec.best ~= rec.persistedBest then return self:WriteCacheToDB() end
            end
            for _, players in pairs(self.MapPlays or {}) do
                for _, count in pairs(players) do
                    if count > 0 then return self:WriteCacheToDB() end
                end
            end
        end

        local callbacks = self.RecordFlushCallbacks

        self.RecordFlushCallbacks = {}

        for _, pending in ipairs(callbacks) do RunCallback(pending, saved) end
    end

    if remaining == 0 then return complete(true) end

    for _, rec in ipairs(records) do self:SavePendingRecord(rec, complete) end

    for _, item in ipairs(completions) do
        local map, steamid, count = item.map, item.steamid, item.count
        local query = fo([[INSERT INTO bhop_mapplays (uid, map, completions) VALUES (%s, %s, %d)]], sq(steamid), sq(map), count) ..
            SQL:Upsert("uid, map", "completions = completions + VALUES(completions)")
        SQL:Start(query, function()
            self.CompletionCache = self.CompletionCache or {}
            self.CompletionCache[map] = self.CompletionCache[map] or {}
            self.CompletionCache[map][steamid] = (self.CompletionCache[map][steamid] or 0) + count
            local players = self.MapPlays[map]
            if players then
                local left = (players[steamid] or 0) - count
                players[steamid] = left > 0 and left or nil
                if not next(players) then self.MapPlays[map] = nil end
            end
            complete(true)
        end, function() complete(false) end)
    end
end

-----------------------------
-- Set Map Tier
-----------------------------
function TIMER:SetMapTier(tier)
    tier = string.lower(tostring(tier)) == "kz" and self.KZTier or tonumber(tier)

    if not tier or tier ~= self.KZTier and (tier < 0 or tier > 9 or tier % 1 ~= 0) then return false end
    local mapName = game.GetMap()

    tier = self:ResolveMapTier(mapName, tier)
    self.MapTiers = self.MapTiers or {}
    self.TierCache = self.TierCache or {}
    self.MapTiers[mapName] = tier
    self.TierCache[mapName] = tier
    NETWORK:InvalidateMenuCache()

    MV.PendingMaps[mapName] = tier

    if MV.MapCacheReady then
        local data = MV.CachedMaps[mapName] or {name = mapName, plays = 0}
        data.tier = tier
        MV.CachedMaps[mapName] = data
        MV:CacheMapList()
    end

    self:CompleteRecalculation(mapName)
    NETWORK:StartNetworkMessage(false, "MapTierSync", tier)

    return tier
end

-----------------------------
-- Get Map Tier
-----------------------------
function TIMER:GetMapTier(map, callback)
    map = map or game.GetMap()
    -- Record tiers can contain old defaults; use the map's saved tier only.
    local tier = self:ResolveMapTier(map, self.MapTiers and self.MapTiers[map])
    if callback then callback(tier) end

    return tier
end

-----------------------------
-- Load Map Tiers
-----------------------------
function TIMER:LoadMapTiers(callback)
    self.MapTiersReady = false
    self.MapTiers = {}

    -- Use the same duplicate-row resolution as the map-vote cache.
    SQL:Start([[SELECT map, MAX(tier) AS tier FROM bhop_map GROUP BY map]], function(rows)
        if not rows then return end
        for _, row in ipairs(rows) do 
            local map = row.map
            local tier = self:ResolveMapTier(map, row.tier)

            self.MapTiers[map] = tier
        end

        for map, tier in pairs(MV.PendingMaps) do
            self.MapTiers[map] = tier ~= false and self:ResolveMapTier(map, tier) or nil
        end

        self.MapTiersReady = true
        self:BuildPlayerRecordStats()

        if self.FinishCacheReady then
            local requests = self.LeaderboardPending or {}

            self.LeaderboardPending = nil

            for _, request in ipairs(requests) do
                self:BuildLeaderboard(request[1], request[2], request[3], request[4])
            end
        end

        NETWORK:InvalidateMenuCache()
        if callback then callback() end
    end)
end

-----------------------------------
-- Request a new map to add for UI
-----------------------------------
function TIMER:CleanFulfilledRequests()
    SQL:Start("SELECT mapname FROM bhop_maprequest", function(results)
        if not results or #results == 0 then return end 

        local files = file.Find("maps/*.bsp", "GAME")
        local existingMaps = {}

        -- Cache the current map files
        for _, f in ipairs(files) do 
            existingMaps[string.gsub(f:lower(), "%.bsp$", "")] = true 
        end

        for _, row in ipairs(results) do 
            local map = string.lower(tostring(row.mapname or ""))

            if existingMaps[map] then
                -- Delete from SQL if it now exists on server
                local deleteQuery = fo("DELETE FROM bhop_maprequest WHERE mapname = %s", sq(map))

                SQL:Start(deleteQuery, function()
                    print("Removed request for already-installed map: " .. map)
                end)
            end
        end
    end)
end

------------------------------------
-- Load requests from SQL and store
------------------------------------
function TIMER:LoadRequestList(callback)
	if self._loadingRequestList then return end

	self._loadingRequestList = true 
	self.RequestList = {}
	self.HasRequestList = false 

    local timestamp = SQL.UseSQLite and "strftime('%s', requestdate)" or "UNIX_TIMESTAMP(requestdate)"
	SQL:Start("SELECT mapname, name, " .. timestamp .. " AS timestamp FROM bhop_maprequest ORDER BY requestdate DESC LIMIT 100", function(results)
		self._loadingRequestList = false

		if not results or #results == 0 then 
			self.HasRequestList = true 
			if callback then callback() end
			return
		end

		local seen = {}
		for _, data in ipairs(results) do 
			local mapName = tostring(data.mapname or "unknown_map")
			local mapKey = string.lower(mapName)
			local player = tostring(data.name or "unknown")
			local date = tonumber(data.timestamp) or 1

			if not seen[mapKey] then 
				seen[mapKey] = true 
				table_insert(self.RequestList, {name = mapName, player = player, date = date})
			end
		end

		self.HasRequestList = true 
		if callback then callback() end
	end)
end

-----------------------------
-- Send Request List
-----------------------------
function TIMER:SendRequestList(client)
	if not self.HasRequestList then 
		self:LoadRequestList(function()
			if IsValid(client) then 
				NETWORK:StartNetworkMessage(client, "RequestList", unpack(self.RequestList))
			end
		end)
	else
		NETWORK:StartNetworkMessage(client, "RequestList", unpack(self.RequestList))
	end
end

-- Finally connect database
Connect()