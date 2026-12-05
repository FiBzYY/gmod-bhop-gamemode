--[[------------------------------------------------------------------------
    Bunny Hop
        file by: fibzy

        file: modules/sv_achievements.lua
        desc: Saved achievements and server-wide unlock messages.
---------------------------------------------------------------------------]]

Achievements = Achievements or {}

Achievements.Developers = {
    ["STEAM_0:1:48688711"] = true
}

Achievements.Rarities = {
    common = {name = "Common", colour = Color(130, 200, 130)},
    rare = {name = "Rare", colour = Color(100, 160, 255)}
}

-- Keep IDs permanent: names, descriptions and rarity can change without losing unlocks.
Achievements.Definitions = {
    meet_dev = {
        name = "Meet the dev",
        description = "Play with the gamemode developer.",
        rarity = "rare"
    },

    studied_to_perfection = {
        name = "Studied to Perfection",
        description = "Watch another player's replay.",
        rarity = "common"
    },

    better_and_better = {
        name = "Better and better!",
        description = "Beat your previously set personal best.",
        rarity = "common"
    },

    sign_my_profile = {
        name = "Can you Sign my profile?",
        description = "Play with the Normal main-course world record holder for the current map.",
        rarity = "rare"
    },

    done = {
        name = "Done!",
        description = "Complete 1 ranked map on Normal.",
        rarity = "common", maps = 1
    },

    getting_the_hang = {
        name = "Getting the hang of it",
        description = "Complete 50 ranked maps on Normal.",
        rarity = "common", maps = 50
    },

    mapster = {
        name = "Mapster",
        description = "Complete 200 ranked maps on Normal.",
        rarity = "rare", maps = 200
    },

    completionist = {
        name = "Completionist",
        description = "Complete 500 ranked maps on Normal.",
        rarity = "rare", maps = 500
    },

    boing_boing_boing = {
        name = "Boing Boing Boing",
        description = "Jump 1000 times.",
        rarity = "common"
    }
}

local insert = SQL.UseSQLite and "INSERT OR IGNORE INTO " or "INSERT IGNORE INTO "
local mapMilestones = {"done", "getting_the_hang", "mapster", "completionist"}

local function GetJumpState(client)
    if not client.achievementjumpstate then
        client.achievementjumpstate = {steamid = client:SteamID(), count = 0, saved = 0}
    end

    return client.achievementjumpstate
end

local function FinishJumpSave(state, success)
    local callbacks = state.callbacks or {}
    state.callbacks = nil
    for _, callback in ipairs(callbacks) do callback(success) end
end

-----------------------------
-- Unlock announcement
-----------------------------
function Achievements:Broadcast(client, id)
    local definition = self.Definitions[id]
    local rarity = self.Rarities[definition.rarity] or self.Rarities.common

    local function announce(percentage)
        if not IsValid(client) then return end

        local message = {UTIL:GetVIPNameText(client), " got a new achievement! "}
        message = TIMER:ConcatTables(message, TIMER:Rainbow(definition.name))
        message = TIMER:ConcatTables(message, {color_white, " [", rarity.colour, rarity.name, color_white, "] - ", definition.description, percentage or ""})

        UTIL:Print(nil, "Timer", unpack(message))
    end

    -- Include historical players and new arrivals without counting either twice.
    SQL:Start([[SELECT
        (SELECT COUNT(*) FROM bhop_achievements WHERE achievement = ]] .. SQL:Escape(id) .. [[) AS unlocked,
        (SELECT COUNT(*) FROM (
            SELECT steamid FROM bhop_playtime
            UNION SELECT steamid FROM bhop_achievement_players
        ) AS population) AS players]], function(rows)
        local stats = rows and rows[1]
        local players = stats and tonumber(stats.players) or 0
        local unlocked = stats and tonumber(stats.unlocked) or 0
        local percentage = players > 0 and string.format(" (%.1f%% of players got this.)", unlocked / players * 100) or nil
        announce(percentage)
    end, function()
        -- The unlock is already saved; a count failure must not claim a false percentage.
        announce()
    end)
end

-----------------------------
-- Award once per account
-----------------------------
function Achievements:Award(client, id)
    if not IsValid(client) or client:IsBot() or not self.Definitions[id] then return false end
    if not client.achievements then
        client.achievementwaiting = client.achievementwaiting or {}
        client.achievementwaiting[id] = true
        return false
    end

    if client.achievements[id] or client.achievementpending[id] then return false end

    client.achievementpending[id] = true
    local query = insert .. "bhop_achievements (steamid, achievement, unlocked, map) VALUES (" .. SQL:Escape(client:SteamID()) .. ", " .. SQL:Escape(id) .. ", " .. os.time() .. ", " .. SQL:Escape(game.GetMap()) .. ")"

    SQL:Start(query, function(_, _, affected)
        if not IsValid(client) then return end

        client.achievementpending[id] = nil
        client.achievements[id] = true

        -- A duplicate from another join/server does not earn a second announcement.
        if affected == 1 then self:Broadcast(client, id) end
    end, function()
        if IsValid(client) then client.achievementpending[id] = nil end
    end)

    return true
end

-----------------------------
-- Meet the developer
-----------------------------
function Achievements:CheckDeveloper(client)
    if self.Developers[client:SteamID()] then
        for _, target in ipairs(player.GetHumans()) do
            if target ~= client then self:Award(target, "meet_dev") end
        end
        return
    end

    for _, target in ipairs(player.GetHumans()) do
        if target.achievements and self.Developers[target:SteamID()] then
            self:Award(client, "meet_dev")
            return
        end
    end
end

-----------------------------
-- Saved map milestones
-----------------------------
function Achievements:CheckMaps(client)
    if not client.achievements or not TIMER.PlayerRecordStatsReady or not TIMER.MapTiersReady then return end

    local stats = TIMER:GetPlayerStyleStats(client:SteamID(), TIMER:GetStyleID("Normal"), 1)
    local count = 0
    for map in pairs(stats.records) do
        if TIMER:GetMapTier(map) > 0 then count = count + 1 end
    end

    for _, id in ipairs(mapMilestones) do
        if count >= self.Definitions[id].maps then self:Award(client, id) end
    end
end

-----------------------------
-- Meet the current map's WR holder
-----------------------------
function Achievements:CheckWRHolder(client)
    if not TIMER.FinishCacheReady then return end

    local styles = TIMER.FinishCache[game.GetMap()]
    local modes = styles and styles[TIMER:GetStyleID("Normal")]
    local record = modes and modes[1]
    local holder = record and record.owner and UTIL:FindBySteamID(record.owner)
    if not IsValid(holder) or holder:IsBot() or holder.loadpending then return end

    if client == holder then
        for _, target in ipairs(player.GetHumans()) do
            if target ~= holder and not target.loadpending then self:Award(target, "sign_my_profile") end
        end
    else
        self:Award(client, "sign_my_profile")
    end
end

-----------------------------
-- Confirmed record save and replay target
-----------------------------
function Achievements:OnRecord(client, map, style, mode, previous, time)
    if mode <= 0 then return end

    if previous and previous > 0 and time < previous then self:Award(client, "better_and_better") end
    self:CheckMaps(client)

    if map == game.GetMap() and style == TIMER:GetStyleID("Normal") and mode == 1 then
        self:CheckWRHolder(client)
    end
end

function Achievements:CheckReplay(client, target)
    if not IsValid(client) or client:IsBot() then return end
    local mode = client:GetObserverMode()
    if mode ~= OBS_MODE_IN_EYE and mode ~= OBS_MODE_CHASE then return end

    target = target or client:GetObserverTarget()
    if not IsValid(target) or not target:IsBot() then return end
    local key = BOT.BotPlayer[target]
    local info = key and BOT.BotInfo[key]
    if not info or not info.SteamID or info.SteamID == "" or info.SteamID == client:SteamID() or not BOT:HasReplay(key) then return end

    self:Award(client, "studied_to_perfection")
end

-----------------------------
-- Cumulative jumps, saved in batches
-----------------------------
function Achievements:SaveJumps(state, callback)
    if not state then
        if callback then callback(true) end
        return
    end

    if callback then
        state.callbacks = state.callbacks or {}
        table.insert(state.callbacks, callback)
    end

    if state.failed then return FinishJumpSave(state, false) end
    state.flush = true
    if not state.loaded or state.saving then return end

    state.flush = nil
    if state.count <= state.saved then return FinishJumpSave(state, true) end

    local count = state.count
    state.saving = count
    local query = "INSERT INTO bhop_achievement_progress (steamid, achievement, progress) VALUES (" ..
        SQL:Escape(state.steamid) .. ", 'boing_boing_boing', " .. count .. ")" ..
        SQL:Upsert("steamid, achievement", "progress = GREATEST(progress, VALUES(progress))")

    SQL:Start(query, function()
        state.saving = nil
        state.saved = count
        if state.flush then return self:SaveJumps(state) end
        FinishJumpSave(state, true)
    end, function()
        state.saving = nil
        state.flush = nil
        FinishJumpSave(state, false)
    end)
end

function Achievements:AddJumps(client, count)
    if not IsValid(client) or client:IsBot() or TIMER.MapChanging or count <= 0 then return end
    if client.achievements and client.achievements.boing_boing_boing then return end

    local state = GetJumpState(client)
    state.count = math.min(state.count + count, 1000)

    if not state.loaded then
        if client.achievements and not state.failed then self:Load(client) end
        return
    end

    if state.count - (state.saving or state.saved) >= 100 or state.count >= 1000 then self:SaveJumps(state) end
    if state.count >= 1000 then self:Award(client, "boing_boing_boing") end
end

function Achievements:SaveAll(callback)
    local players = player.GetHumans()
    local remaining, saved = #players, true
    if remaining == 0 then
        if callback then callback(true) end
        return
    end

    for _, client in ipairs(players) do
        local state = client.achievementjumpstate
        if state and not state.loaded then self:Load(client) end
        self:SaveJumps(client.achievementjumpstate, function(success)
            if not success then saved = false end
            remaining = remaining - 1
            if remaining == 0 and callback then callback(saved) end
        end)
    end
end

-----------------------------
-- Join state
-----------------------------
function Achievements:Load(client)
    if not IsValid(client) or client:IsBot() or client.achievementloading then return end
    local state = GetJumpState(client)
    if client.achievements and state.loaded then return end
    client.achievementloading = true
    state.failed = nil

    local steamid = SQL:Escape(client:SteamID())
    local function failed()
        state.failed = true
        FinishJumpSave(state, false)
        if IsValid(client) then client.achievementloading = nil end
    end

    SQL:Start(insert .. "bhop_achievement_players (steamid, firstseen) VALUES (" .. steamid .. ", " .. os.time() .. ")", function()
        SQL:Start("SELECT achievement, 1 AS earned, 0 AS progress FROM bhop_achievements WHERE steamid = " .. steamid ..
            " UNION ALL SELECT achievement, 0 AS earned, progress FROM bhop_achievement_progress WHERE steamid = " .. steamid, function(rows)
            local unlocked = {}
            for _, row in ipairs(rows or {}) do
                if tonumber(row.earned) == 1 then
                    unlocked[row.achievement] = true
                elseif row.achievement == "boing_boing_boing" then
                    state.saved = math.Clamp(tonumber(row.progress) or 0, 0, 1000)
                end
            end

            -- Jumps made while SQL was loading still belong to this session.
            state.count = math.min(state.count + state.saved, 1000)
            state.loaded = true

            if state.flush or not IsValid(client) or state.count - state.saved >= 100 or state.count >= 1000 then self:SaveJumps(state) end
            if not IsValid(client) then return end

            client.achievementloading = nil
            client.achievements = unlocked
            client.achievementpending = {}

            self:CheckDeveloper(client)
            self:CheckMaps(client)
            self:CheckWRHolder(client)
            self:CheckReplay(client)

            if state.count >= 1000 then self:Award(client, "boing_boing_boing") end

            local waiting = client.achievementwaiting or {}
            client.achievementwaiting = nil
            for id in pairs(waiting) do self:Award(client, id) end
        end, failed)
    end, failed)
end

-- Normal map changes wait for SaveAll through MV:PrepareMapChange.
hook.Add("ShutDown", "Achievements.SaveProgress", function()
    Achievements:SaveAll()
end)