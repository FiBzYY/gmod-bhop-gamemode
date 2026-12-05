--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/sv_mapvote.lua
		desc: map voting full system for menu and voting.
---------------------------------------------------------------------------]]

GSV = GSV or {}

-- Cache funcs
local ct, ceil, table_insert = CurTime, math.ceil, table.insert
local ipairs, pairs, tostring = ipairs, pairs, tostring
local fl, mmax = math.floor, math.max

-----------------------------
-- Server Messages
-----------------------------
function GSV:Print(target, ...)
    SVPrint("Server", target, ...) 
end

-----------------------------
-- Map Vote Table
-----------------------------
MV = MV or {
    VotePossible = false,
    DefaultExtend = 15,
    Extends = 0, Nominations = {},
    MapLength = 1800,
    MapInit = ct(), MapEnd = 0,
    MapVotes = 0,
    MapVoteList = {},
    MapListVersion = 1,
    MapChangeSeconds = "10",
    CachedMaps = {},
    MapList = {}
}

MV.PendingMaps = MV.PendingMaps or {}

-----------------------------
-- Cache
-----------------------------
local NofColor = UTIL.Colour["Server"]

local function Broadcast(id, values)
    for _, client in ipairs(player.GetHumans()) do
        GSV:Print(client, LANG:Chat(id, client, values, {highlight = NofColor}))
    end
end

local voteTimer = "MV_EndVoteTimer"
local voteOptions = {
    novote = "mapvote_option_novote",
    extend = "mapvote_option_extend",
    random = "mapvote_option_random",
    leastplayed = "mapvote_option_leastplayed"
}
local extraOptions = {"extend", "random", "leastplayed"}

local function GetVoteName(map, client)
    if voteOptions[map] then
        return L(voteOptions[map], client)
    end

    local name = string.gsub(map, "^bhop_", "")
    name = string.gsub(name, "_", " ")

    return (string.gsub(name, "%S+", function(word)
        if word == "kz" or word == "lj" then return string.upper(word) end
        return string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2)
    end))
end

-----------------------------
-- AFK Settings
-----------------------------
local afkMinutes = 2 
local afkSpecMinutes = 2 
local adminBypass = false 
local adminNotify = true 

-----------------------------
-- Is Immune?
-----------------------------
local function IsImmune(client)
    return adminBypass and Admin and Admin.CanAccess and Admin:CanAccess(client, Admin.Level.Moderator)
end

-----------------------------
-- Set AFK Bool
-----------------------------
function MV:SetAFK(client, afk)
    client.MV.Away = afk
    client:SetNWBool("afk", afk)
end

-----------------------------
-- Check AFK
-----------------------------
function MV:CheckAFK()
    for _, ply in ipairs(player.GetHumans()) do
        local idleTime = ct() - ply.MV.LastActivity
        if not ply.MV.Away and not IsImmune(ply) and idleTime > (afkMinutes * 60) then
            MV:SetAFK(ply, true)
        end
    end

    MV:CheckVotes()
end

-----------------------------
-- Spectator AFK Player
-----------------------------
function MV:HandleAFK()
    for _, client in ipairs(player.GetHumans()) do 
        if not client.MV then continue end

        local idleTime = ct() - (client.MV.LastActivity or ct())

        if client.MV.Away and not IsImmune(client) and idleTime > (afkSpecMinutes * 60) then 
            if client.Spectating then continue end

            -- Check if player is mid-run
            local inPractice = client:GetNWBool("inPractice", false)
            local hasTimer = client.running and client.startTick and not client.finished and not inPractice

            if hasTimer then 
                local runTime = TIMER:GetTime(client)

                -- If run > 3 mins
                if runTime > 180 then 
                    -- Optional: notify once so they know why they weren't moved
                    if not client.AFKProtected then 
                        client.AFKProtected = true
                        GSV:Print(client, LANG:Chat("mapvote_afk_protected", client, nil, {highlight = NofColor}))
                    end

                    continue
                end
            end

            -- AFK
            client.AFKProtected = nil -- reset flag
            client.Spectating = true
            client:SetNWInt("Spectating", 1)

            TIMER:Reset(client)
            GAMEMODE:PlayerSpawnAsSpectator(client)
            TIMER:ToggleSpectate(client)

            if IsValid(client) then 
                TIMER:Checks(client)
            end

            GSV:Print(client, LANG:Chat("mapvote_afk_spectator", client, nil, {highlight = NofColor}))
        end
    end
end

-----------------------------
-- AFK Controller
-----------------------------
local function AFKController()
    MV:CheckAFK()
    MV:HandleAFK()
end
timer.Create("AFKTimer", 10, 0, AFKController)

-----------------------------
-- Get AFK Player
-----------------------------
function MV:GetAFK()
    local tab = {}

    for _,ply in ipairs(player.GetHumans()) do 
        if ply.MV.Away then 
            table_insert(tab, ply)
        end
    end

    return #tab
end

-----------------------------
-- Recount RTV Votes
-----------------------------
function MV:RecountVotes(exclude)
    local active, votes = 0, 0

    for _, client in ipairs(player.GetHumans()) do
        if client ~= exclude and not (client.MV and client.MV.Away) then
            active = active + 1

            if client.Rocked then
                votes = votes + 1
            end
        end
    end

    self.MapVotes = votes
    self.Required = mmax(ceil(active * (2 / 3)), 1)

    return self.MapVotes, self.Required
end

-----------------------------
-- Send Time Left on Map & Auto Vote Trigger
-----------------------------
function MV:SendTimeLeft()
    if not MV.MapEnd then return end 

    local timeLeft = mmax(0, MV.MapEnd - ct())
    local intTime = fl(timeLeft)

    -- Only update global var once per second
    if intTime ~= self.LastTimeLeft then
        self.LastTimeLeft = intTime
        SetGlobalFloat("timeleft", MV.MapEnd)

        -- Vote at 5 minutes remaining
        if intTime == (5 * 60) and not MV.VotePossible then 
            Broadcast("mapvote_five_minutes")
        end
    end
end

-----------------------------
-- Map Vote Load
-----------------------------
function MV:Load()
    MV.MapInit = ct() 
    MV.MapEnd = MV.MapInit + MV.MapLength
    MV.PlayCountSaved = nil

    MV:LoadData()
    MV:InitRandom()

    SetGlobalFloat("timeleft", MV.MapEnd) 

    timer.Create("MV_TimeLeftUpdater", 20, 0, function()
        MV:SendTimeLeft()
    end)

    -- Fallback vote at map end
    timer.Create("RTV_MapCountdown", MV.MapLength, 1, function()
        if not MV.VotePossible then
            MV:Start()
        end
    end)
end

-----------------------------
-- Shuffle Random Maps
-----------------------------
local function Shuffle(tbl)
	for i = #tbl, 2, -1 do 
		local j = math.random(i)
		tbl[i], tbl[j] = tbl[j], tbl[i] 
	end
	return tbl
end

-----------------------------
-- Start Vote
-----------------------------
function MV:BuildVoteEntry(index, client)
    local map = self.Selections[index]
    local entry = {name = GetVoteName(map, client), votes = self.MapVoteList[index] or 0}
    if not voteOptions[map] then
        local data = self:GetMapData(map)
        entry.tier, entry.plays = data.tier, data.plays
    end

    return entry
end

function MV:Start()
    if self.VotePossible or self.ChangePending or TIMER.MapChanging then return end

    self.Ended = false
    self.CancelVote = nil
    self.VIPTriggered = nil
    self.VotePossible = true
    self.Selections = {"novote"}
    self.MapVoteList = {}
    self.MapEnd = ct() + 30

    SetGlobalFloat("timeleft", self.MapEnd)

    timer.Remove("RTV_MapCountdown")
    timer.Remove("EndVote") -- Clean up the old timer name on Lua refresh.
    timer.Remove(voteTimer)

    local clients = player.GetHumans()
    for _, client in ipairs(clients) do client.RTVLastVote = nil end

    local nominations, selected = {}, {}
    local currentMap = game.GetMap()
    for map, voters in pairs(self.Nominations) do
        local count = 0
        for _, client in ipairs(voters) do
            if IsValid(client) and client.NominatedMap == map then count = count + 1 end
        end

        if count > 0 and map ~= currentMap and self:MapExists(map) then
            nominations[#nominations + 1] = {name = map, votes = count}
        end
    end

    table.sort(nominations, function(a, b)
        if a.votes == b.votes then return a.name < b.name end
        return a.votes > b.votes
    end)

    local added = 0
    for _, nomination in ipairs(nominations) do
        if added == 5 then break end
        self.Selections[#self.Selections + 1] = nomination.name
        selected[nomination.name] = true
        added = added + 1
    end

    if added < 5 then
        local indices = {}
        for index = 1, #self.MapList do indices[index] = index end
        Shuffle(indices)

        for _, index in ipairs(indices) do
            if added == 5 then break end
            local map = self.MapList[index][1]
            if map ~= currentMap and not selected[map] then
                self.Selections[#self.Selections + 1] = map
                selected[map] = true
                added = added + 1
            end
        end
    end

    for _, option in ipairs(extraOptions) do
        self.Selections[#self.Selections + 1] = option
    end
    for index = 1, #self.Selections do self.MapVoteList[index] = 0 end

    Broadcast("mapvote_started")
    for _, client in ipairs(clients) do
        local entries = {}
        for index = 1, #self.Selections do entries[index] = self:BuildVoteEntry(index, client) end
        UI:SendToClient(client, "MapVote", "started", entries, 30)
    end

    -- Install this before nominations can finish the vote early.
    timer.Create(voteTimer, 30, 1, function() self:EndVote() end)

    for _, client in ipairs(clients) do
        if self.Ended then break end
        if client.NominatedMap then
            for index, map in ipairs(self.Selections) do
                if map == client.NominatedMap then
                    self:ReceiveVote(client, index)
                    break
                end
            end
        end
    end
end

function MV:GetLeastPlayedMap()
    local currentMap = game.GetMap()
    local lowMap, lowPlays

    for _, data in ipairs(MV.MapList) do
        local name = data[1]
        local plays = tonumber(data[4]) or 0
        if name ~= currentMap and not voteOptions[name] then
            if not lowPlays or plays < lowPlays then
                lowMap, lowPlays = name, plays
            end
        end
    end

    return lowMap, lowPlays
end

-----------------------------
-- End Vote
-----------------------------
function MV:EndVote()
    if not self.VotePossible or self.Ended then return end

    self.Ended = true
    self.VIPTriggered = nil

    timer.Remove(voteTimer)

    UI:SendToClient(false, "MapVote", "ended")

    if MV.CancelVote then 
        MV.VotePossible = false
        return MV:ResetVote("Yes", 2, false, "mapvote_cancelled")
    end

    -- Find max excluding novote
    local max, candidates = 0, {}
    for i = 1, #MV.MapVoteList do
        local sel, count = MV.Selections[i], MV.MapVoteList[i]
        if sel ~= "novote" then
            if count > max then max = count end
        end
    end

    -- Collect candidates that matched max
    for i = 1, #MV.MapVoteList do 
        local sel, count = MV.Selections[i], MV.MapVoteList[i]
        if sel ~= "novote" and count == max and max > 0 then
            candidates[#candidates + 1] = i
        end
    end

    -- Everyone picked novote or didn’t vote at all
    if max == 0 or #candidates == 0 then 
        -- Extend map so people on runs don't get griefed
        Broadcast("mapvote_no_votes")
        Broadcast("mapvote_extended", {minutes = MV.DefaultExtend})

        return MV:ResetVote(nil, 1, true, nil, true)
    end

    -- Determine winner
    local win
    if #candidates > 1 then
        win = candidates[math.random(#candidates)]
        for _, client in ipairs(player.GetHumans()) do
            local tied = {}
            for _, idx in ipairs(candidates) do
                tied[#tied + 1] = GetVoteName(MV.Selections[idx], client)
            end

            GSV:Print(client, LANG:Chat("mapvote_tie", client, {maps = table.concat(tied, ", "), winner = GetVoteName(MV.Selections[win], client)}, {highlight = NofColor}))
        end
    else
        win = candidates[1]
    end

    local map = MV.Selections[win]
    if type(map) ~= "string" then return end

    if map == "extend" then
        Broadcast(max == 1 and "mapvote_extend_wins_one" or "mapvote_extend_wins", {votes = max})
        Broadcast("mapvote_extended", {minutes = MV.DefaultExtend})

        return MV:ResetVote(nil, 1, true, nil, true)
    end

    if map == "random" then 
        if #self.MapList == 0 then return self:ResetVote(nil, 1, true, nil, true) end
        local nextMap = self.MapList[self:RandomMap(1, #self.MapList)][1]
        Broadcast("mapvote_random_wins", {map = nextMap})
        return self:PrepareMapChange(nextMap)
    end

    if map == "leastplayed" then
        local lowMap, plays = MV:GetLeastPlayedMap()
        if not lowMap then
            Broadcast("mapvote_leastplayed_empty")
            return MV:ResetVote(nil, 1, true, nil, true)
        end

        Broadcast("mapvote_leastplayed_wins", {map = lowMap, plays = plays})
        return self:PrepareMapChange(lowMap)
    end

    Broadcast(max == 1 and "mapvote_winner_one" or "mapvote_winner", {map = map, votes = max})
    Broadcast("mapvote_changing", {map = map, seconds = MV.MapChangeSeconds})

    if not MV:IsAvailable(map) then 
        Broadcast("mapvote_unavailable", {map = map})

        if #self.MapList == 0 then return self:ResetVote(nil, 1, true, nil, true) end
        local nextMap = self.MapList[self:RandomMap(1, #self.MapList)][1]
        Broadcast("mapvote_random_wins", {map = nextMap})
        return self:PrepareMapChange(nextMap)
    end

    self:PrepareMapChange(map)
end

-----------------------------
-- Prepare Map Change Saves
-----------------------------
function MV:PrepareMapChange(nextMap, delay)
    if self.ChangePending or TIMER.MapChanging then return end
    self.ChangePending = true
    delay = delay or 10
    self.MapEnd = ct() + delay
    SetGlobalFloat("timeleft", self.MapEnd)

    timer.Simple(delay, function()
        -- Stop accepting new run samples during the final save, after the countdown.
        TIMER.MapChanging = true
        local steps = {
            function(done) Achievements:SaveAll(done) end,
            function(done) TIMER:WriteCacheToDB(done) end,
            function(done) TIMER:WriteStageCacheToDB(done) end,
            function(done) BOT:SaveData(done) end,
            function(done) self:AddTotalPlays(done) end,
            function(done) Zones:WriteCacheToDB(done) end,
            function(done) TIMER:WriteNotificationsToDB(done) end,
            function(done) TIMER:WriteMapPointsToDB(done) end
        }
        local index = 0
        local function save(success)
            if success == false then
                TIMER.MapChanging = nil
                self.ChangePending = nil
                for _, client in ipairs(player.GetHumans()) do client.prevPos = nil end
                self:ResetVote(nil, 1, false)
                Broadcast("mapvote_save_failed")
                return
            end
            index = index + 1
            if steps[index] then return steps[index](save) end
            if next(Zones.Pending or {}) then return Zones:WriteCacheToDB(save) end
            game.ConsoleCommand("changelevel " .. nextMap .. "\n")
        end
        save(true)
    end)
end

-----------------------------
-- Reset Vote
-----------------------------
function MV:ResetVote(cancel, mult, extend, message, nominate)
    mult = mult or 1

    timer.Remove(voteTimer)
    timer.Remove("EndVote")

    if not self.Ended then UI:SendToClient(false, "MapVote", "ended") end

    self.CancelVote = nil
    self.VIPTriggered = nil
    self.Ended = true
    self.VotePossible = false
    self.Selections = {}
    self.MapVoteList = {}
    self.MapVotes = 0
    if nominate then self.Nominations = {} end

    self.MapInit = ct()
    self.MapEnd = self.MapInit + mult * self.DefaultExtend * 60

    SetGlobalFloat("timeleft", self.MapEnd)

    if extend then self.Extends = self.Extends + 1 end
    for _, client in ipairs(player.GetHumans()) do
        client.Rocked = nil
        client.RTVLastVote = nil
        if nominate then client.NominatedMap = nil end
    end

    timer.Create("RTV_MapCountdown", mult * self.DefaultExtend * 60, 1, function() self:Start() end)
    if message then Broadcast(message) end
end

-----------------------------
-- Reopen the current ballot
-----------------------------
function MV:SendRevoteMenu(client)
    if not self.VotePossible or self.Ended then
        PLAYER:Print(client, LANG:Chat("mapvote_no_active", client, nil, {highlight = NofColor}))
        return
    end

    local entries = {}
    for index = 1, #self.Selections do entries[index] = self:BuildVoteEntry(index, client) end
    UI:SendToClient(client, "MapVote", "revote", entries, mmax(0, self.MapEnd - ct()))
end

-----------------------------
-- Vote
-----------------------------
function MV:Vote(client)
    local rtvLimit = tonumber(client.RTVLimit or 0) 

    if rtvLimit > 0 and ct() - rtvLimit < 60 then 
        local delta = ct() - rtvLimit
        local remaining = ceil(60 - delta)

        return PLAYER:Print(client, LANG:Chat("mapvote_cooldown", client, {seconds = remaining}, {highlight = NofColor}))
    elseif client.Rocked then
        return PLAYER:Print(client, L("mapvote_already_voted", client))
    elseif MV.VotePossible then
        return PLAYER:Print(client, L("mapvote_already_started", client))
    end

    client.RTVLimit = ct() 
    client.Rocked = true 

    local votes, required = self:RecountVotes()
    local voteds = mmax(required - votes, 0)

    Broadcast(voteds == 1 and "mapvote_rocked_one" or "mapvote_rocked", {player = UTIL:GetVIPNameText(client), votes = voteds})

    if votes >= required and votes > 0 then 
        self:Start()
    end
end

-----------------------------
-- Revoke
-----------------------------
function MV:Revoke(client)
    if MV.VotePossible then 
        return PLAYER:Print(client, L("mapvote_already_started", client))
    end

    if client.Rocked then 
        client.Rocked = false 

        local votes, required = self:RecountVotes()
        local voteds = mmax(required - votes, 0)

        return Broadcast(voteds == 1 and "mapvote_revoked_one" or "mapvote_revoked", {player = UTIL:GetVIPNameText(client), votes = voteds})
    else
        PLAYER:Print(client, L("mapvote_revoke_missing", client))
    end
end

-----------------------------
-- Nominate
-----------------------------
function MV:Nominate(client, map) 
    -- Block nominating the current map
    if map == game.GetMap() then 
        return PLAYER:Print(client, LANG:Chat("mapvote_nominate_current", client, {map = map}, {highlight = NofColor}))
    end

    if client.NominatedMap == map then 
        return PLAYER:Print(client, LANG:Chat("mapvote_nominate_duplicate", client, {map = map}, {highlight = NofColor}))
    end

    -- Remove previous nomination if it's different
    if client.NominatedMap and MV.Nominations[client.NominatedMap] then 
        for i, v in ipairs(MV.Nominations[client.NominatedMap]) do 
            if v == client then 
                table.remove(MV.Nominations[client.NominatedMap], i)
                break
            end
        end

        if #MV.Nominations[client.NominatedMap] == 0 then 
            MV.Nominations[client.NominatedMap] = nil 
        end
    end

    MV.Nominations[map] = MV.Nominations[map] or {} 

    if table.HasValue(MV.Nominations[map], client) then 
        return PLAYER:Print(client, LANG:Chat("mapvote_nominate_duplicate", client, {map = map}, {highlight = NofColor}))
    end

    -- Insert new nomination
    table_insert(MV.Nominations[map], client) 

    local oldMap = client.NominatedMap
    client.NominatedMap = map 

    -- Notify
    if oldMap then 
        Broadcast("mapvote_nomination_changed", {player = UTIL:GetVIPNameText(client), oldmap = oldMap, map = map})
    else
        Broadcast("mapvote_nominated", {player = UTIL:GetVIPNameText(client), map = map})
    end
end

-----------------------------
-- Receive Map Vote
-----------------------------
function MV:CheckVoteEnd(exclude)
    if not self.VotePossible or self.Ended then return end
    local eligible, voted = 0, 0
    for _, client in ipairs(player.GetHumans()) do
        if client ~= exclude and not client.ChatMuted then
            eligible = eligible + 1
            if client.RTVLastVote then voted = voted + 1 end
        end
    end

    if eligible > 0 and voted == eligible then self:EndVote() end
end

function MV:ReceiveVote(client, index)
    if not self.VotePossible or self.Ended or not IsValid(client) or client:IsBot() then return end
    if not isnumber(index) or index ~= fl(index) or not self.Selections[index] then return end

    local previous = client.RTVLastVote
    if previous == index then return end

    self.MapVoteList[index] = self.MapVoteList[index] + 1
    if previous and self.MapVoteList[previous] then
        self.MapVoteList[previous] = mmax(0, self.MapVoteList[previous] - 1)
    end

    client.RTVLastVote = index

    for _, target in ipairs(player.GetHumans()) do
        local old = previous and {previous, self:BuildVoteEntry(previous, target)} or nil
        UI:SendToClient(target, "MapVote", "update", index, self:BuildVoteEntry(index, target), old)
    end

    self:CheckVoteEnd()
end

function MV:RemovePlayer(client)
    local map = client.NominatedMap
    local nominations = map and self.Nominations[map]

    if nominations then
        for index = #nominations, 1, -1 do
            if nominations[index] == client then table.remove(nominations, index) end
        end
        if #nominations == 0 then self.Nominations[map] = nil end
    end

    client.NominatedMap = nil

    local index = client.RTVLastVote
    client.RTVLastVote = nil
    if not self.VotePossible or self.Ended then return end
    if index and self.MapVoteList[index] then
        self.MapVoteList[index] = mmax(0, self.MapVoteList[index] - 1)
        for _, target in ipairs(player.GetHumans()) do
            if target ~= client then
                UI:SendToClient(target, "MapVote", "update", index, self:BuildVoteEntry(index, target))
            end
        end
    end

    self:CheckVoteEnd(client)
end

-----------------------------
-- Is Map Available?
-----------------------------
function MV:IsAvailable(map)
    return file.Exists("maps/" .. map .. ".bsp", "GAME")
end

-----------------------------
-- Who's Left to Vote
-----------------------------
function MV:Who(client)
    local Voted, NotVoted = {}, {} 

    for _, p in ipairs(player.GetHumans()) do 
        if p.Rocked then 
            table_insert(Voted, UTIL:GetVIPNameText(p))
        else
            table_insert(NotVoted, UTIL:GetVIPNameText(p))
        end
    end

    local _, required = self:RecountVotes()

    PLAYER:Print(client, LANG:Chat(required == 1 and "mapvote_required_one" or "mapvote_required", client, {votes = required}, {highlight = NofColor}))
    PLAYER:Print(client, LANG:Chat("mapvote_who_voted", client, {count = #Voted, players = #Voted > 0 and table.concat(Voted, ", ") or L("mapvote_none", client)}, {highlight = NofColor, players = UTIL.Colour["Timer"]}))
    PLAYER:Print(client, LANG:Chat("mapvote_who_not_voted", client, {count = #NotVoted, players = #NotVoted > 0 and table.concat(NotVoted, ", ") or L("mapvote_none", client)}, {highlight = NofColor}))
end

-----------------------------
-- Check Votes
-----------------------------
function MV:CheckVotes()
	for _, client in ipairs(player.GetHumans()) do 
		if client.MV.Away and client.Rocked then 
			client.Rocked = false 

			PLAYER:Print(client, L("mapvote_afk_removed", client))
		end
	end

	local votes, required = self:RecountVotes()
	if votes <= 0 then return end 

	if votes >= required then 
		self:Start()
	end
end

-----------------------------
-- Check
-----------------------------
function MV:Check(client)
    local votes, required = self:RecountVotes()
    local voteds = mmax(required - votes, 0)

    PLAYER:Print(client, LANG:Chat(voteds == 1 and "mapvote_remaining_one" or "mapvote_remaining", client, {votes = voteds}, {highlight = NofColor}))
end

-----------------------------
-- Admin Extend Map
-----------------------------
function MV:AdminExtend(seconds)
    seconds = tonumber(seconds) or MV.DefaultExtend * 60 
    local minutes = fl(seconds / 60) 

    MV.MapEnd = MV.MapEnd + seconds
    SetGlobalFloat("timeleft", MV.MapEnd)

    if timer.Exists("RTV_MapCountdown") then 
        timer.Adjust("RTV_MapCountdown", MV.MapEnd - ct(), 1, function()
            MV:Start()
        end)
    end
end

-----------------------------
-- This is still used for admin commands
-----------------------------
function MV:ForceExtend(client, amount)
    if not Admin:HasAccessLevel(client, "admin") then 
        return PLAYER:Print(client, L("mapvote_admin_only", client))
    end

    self:AdminExtend(amount)

    PLAYER:Print(client, LANG:Chat("mapvote_admin_extended", client, {minutes = amount}, {highlight = NofColor}))
end

-----------------------------
-- Load Vote Data
-----------------------------
function MV:LoadData()
    file.CreateDir("rtv/")

    -- Map List --
    if not file.Exists("rtv/settings.txt", "DATA") then
        file.Write("rtv/settings.txt", tostring(MV.MapListVersion))
    else
        local data = file.Read("rtv/settings.txt", "DATA")
        MV.MapListVersion = tonumber(data)
    end
end

-----------------------------
-- Update Map List Version
-----------------------------
function MV:UpdateMapListVersion()
    MV.MapListVersion = MV.MapListVersion + 1
    file.Write("rtv/settings.txt", tostring(MV.MapListVersion))
end

-----------------------------
-- Map Exists?
-----------------------------
function MV:MapExists(map)
    return self.CachedMaps[map] ~= nil
end

-----------------------------
-- Find Map by Full or Partial Name
-----------------------------
function MV:FindMap(query, installed)
    if type(query) ~= "string" then return end

    query = string.lower(string.Trim(query))
    query = string.gsub(query, "%.bsp$", "")
    query = string.gsub(query, "[%s_]+", "_")
    local search = string.gsub(query, "^bhop_", "")
    if search == "" then return end

    -- Admin changes can use any installed map; nominations use the map cache.
    local maps = installed and (file.Find("maps/*.bsp", "GAME") or {}) or self.CachedMaps
    local best, bestRank, bestLength

    for key, value in pairs(maps) do
        local map = installed and string.gsub(value, "%.bsp$", "") or key
        local name = string.gsub(string.lower(map), "^bhop_", "")
        name = string.gsub(name, "_+", "_")
        local position = string.find(name, search, 1, true)
        local rank

        if string.lower(map) == query then
            rank = 0
        elseif name == search then
            rank = 1
        elseif position == 1 then
            rank = 2
        elseif position then
            rank = 3
        end

        if rank then
            local length = #name
            if not best or rank < bestRank or (rank == bestRank and (length < bestLength or (length == bestLength and map < best))) then
                if installed or self:IsAvailable(map) then
                    best, bestRank, bestLength = map, rank, length
                end
            end
        end
    end

    return best
end

-----------------------------
-- Get Map Data
-----------------------------
function MV:GetMapData(map)
    local data = self.CachedMaps[map]
    if not data then return {name = map, votes = 0, tier = 0, plays = 0} end

    local plays = data.plays
    if map == game.GetMap() and not self.PlayCountSaved then plays = plays + 1 end
    return {name = map, votes = 0, tier = data.tier, plays = plays}
end

-----------------------------
-- Init Random Time
-----------------------------
function MV:InitRandom()
	math.randomseed(os.time() + (engine.TickCount() or 0))
	self.RandomInit = true
end

-----------------------------
-- Then use this without seeding again
-----------------------------
function MV:RandomMap(up, down)
	if not self.RandomInit then 
		self:InitRandom()
	end
	return math.random(up, down)
end

--------------------------------------------------------------
-- Save map edits and count this play when changing maps
--------------------------------------------------------------
function MV:AddTotalPlays(callback)
    if self.MapsSaving then
        if callback then callback(false) end
        return
    end

    self.MapsSaving = true

    local mapName = game.GetMap()
    local removed = self.PendingMaps[mapName] == false
    local pending, failed = 1, false

    local function saved(success)
        if success == false then failed = true end
        pending = pending - 1
        if pending == 0 then
            self.MapsSaving = nil
            if callback then callback(not failed and not next(self.PendingMaps)) end
        end
    end

    for map, tier in pairs(self.PendingMaps) do
        local escaped = SQL:Escape(map)

        pending = pending + 1

        local function complete()
            if map == mapName and tier == false then self.PlayCountSaved = true end
            if self.PendingMaps[map] == tier then self.PendingMaps[map] = nil end
            saved(true)
        end

        local function failed()
            saved(false)
        end

        if tier == false then
            SQL:Start("DELETE FROM bhop_map WHERE map = " .. escaped, complete, failed)
        else
            -- Legacy tables may lack the map key: only insert when no row exists.
            SQL:Start("INSERT INTO bhop_map (map, tier, plays) SELECT " .. escaped .. ", " .. tier .. ", 0 FROM (SELECT 1) AS seed LEFT JOIN bhop_map AS maps ON maps.map = " .. escaped .. " WHERE maps.map IS NULL", function()
                SQL:Start("UPDATE bhop_map SET tier = " .. tier .. " WHERE map = " .. escaped, complete, failed)
            end, failed)
        end
    end

    if not removed and not self.PlayCountSaved then
        pending = pending + 1

        local escaped = SQL:Escape(mapName)
        local function failed()
            saved(false)
        end

        SQL:Start("INSERT INTO bhop_map (map, tier, plays) SELECT " .. escaped .. ", " .. TIMER:GetMapTier(mapName) .. ", 0 FROM (SELECT 1) AS seed LEFT JOIN bhop_map AS maps ON maps.map = " .. escaped .. " WHERE maps.map IS NULL", function()
            SQL:Start("UPDATE bhop_map SET plays = COALESCE(plays, 0) + 1 WHERE map = " .. escaped, function()
                self.PlayCountSaved = true
                local data = self.CachedMaps[mapName]
                if data and self.MapCacheReady then
                    data.plays = data.plays + 1
                    self:CacheMapList()
                end
                saved(true)
            end, failed)
        end, failed)
    end

    saved(true)
end

-----------------------------
-- Build voting data and menu pages from memory
-----------------------------
local function SendMapPage(client)
    local transfer = client.maplisttransfer
    local page = MV.MapListPages[transfer.page]
    local maps = {}

    for index, map in ipairs(page.maps) do
        maps[index] = {name = map.name, tier = map.tier, plays = map.plays, completions = TIMER:GetMapCompletions(map.name)}
    end

    local encoded = NETWORK:Encode({revision = page.revision, page = page.page, pages = page.pages, total = page.total, maps = maps})
    if transfer.page == #MV.MapListPages then
        client.maplistrevision = transfer.revision
        client.maplisttransfer = nil
    end

    NETWORK:StartEncodedNetworkMessage(client, "MapList", encoded)
end

function MV:CacheMapList()
    local list, voteList = {}, {}
    local currentMap = game.GetMap()

    for mapName, data in pairs(self.CachedMaps) do
        -- Include this visit now; AddTotalPlays persists it once when we leave.
        if mapName == currentMap and not self.PlayCountSaved then
            data = {name = data.name, plays = data.plays + 1, tier = data.tier}
        end

        voteList[#voteList + 1] = {mapName, data.plays, data.tier, data.plays}
        if data.tier >= 0 or data.tier == TIMER.KZTier then list[#list + 1] = data end
    end

    self.MapList = voteList
    table.sort(list, function(a, b) return a.name < b.name end)

    self.MapListRevision = (self.MapListRevision or 0) + 1
    self.MapListPages = {}

    local pages = math.max(1, math.ceil(#list / 200))
    for page = 1, pages do
        local maps = {}
        for index = (page - 1) * 200 + 1, math.min(page * 200, #list) do
            maps[#maps + 1] = list[index]
        end

        self.MapListPages[page] = {revision = self.MapListRevision, page = page, pages = pages, total = #list, maps = maps}
    end

    -- Tier edits/removals must also update clients which already have a list.
    if self.MapCacheReady then
        for _, client in ipairs(player.GetHumans()) do
            if client.maplistready then self:SendMapList(client) end
        end
    end
end

-----------------------------
-- Load map rows once at startup
-----------------------------
function MV:BuildMapCache()
    local maps = {}
    self.MapCacheReady = false
    self.CachedMaps = maps
    self.MapListPages = nil

    -- Old schemas can contain duplicate maps with plays=1 and a NULL tier.
    -- Keep the largest saved counter and a saved tier, independent of row order.
    SQL:Start("SELECT map, MAX(plays) AS plays, MAX(tier) AS tier FROM bhop_map GROUP BY map", function(results)
        if not results or self.CachedMaps ~= maps then return end

        for _, row in ipairs(results) do 
            local mapName = tostring(row.map)
            local tier = TIMER:ResolveMapTier(mapName, row.tier)

            maps[mapName] = {name = mapName, plays = tonumber(row.plays) or 0, tier = tier}
            if tier == TIMER.KZTier and tonumber(row.tier) ~= tier and self.PendingMaps[mapName] == nil then
                self.PendingMaps[mapName] = tier
            end
        end

        -- Preserve edits made while the startup query was still loading.
        for mapName, tier in pairs(self.PendingMaps) do
            if tier == false then
                maps[mapName] = nil
            else
                maps[mapName] = maps[mapName] or {name = mapName, plays = 0}
                maps[mapName].tier = TIMER:ResolveMapTier(mapName, tier)
            end
        end

        self:CacheMapList()
        self.MapCacheReady = true

        for _, client in ipairs(player.GetAll()) do
            if client.maplistready or client.maplistpending then self:SendMapList(client) end
        end
    end)
end

-------------------------------------
-- Start a cached list once the client's Lua is ready
-------------------------------------
function MV:SendMapList(client)
    if not IsValid(client) or client:IsBot() then return end

    if not self.MapCacheReady or not TIMER.FinishCacheReady or not client.maplistready then
        client.maplistpending = true
        return
    end

    client.maplistpending = nil
    if client.maplistrevision == self.MapListRevision then return end

    local transfer = client.maplisttransfer
    if transfer and transfer.revision == self.MapListRevision then return end

    client.maplisttransfer = {revision = self.MapListRevision, page = 1}

    SendMapPage(client)
end

NETWORK:GetNetworkMessage("GetMapList", function(client, args)
    if not IsValid(client) or client:IsBot() then return end

    -- Acknowledge the decoded page before sending another; no polling hook.
    if args[1] then
        local transfer = client.maplisttransfer
        if not MV.MapCacheReady or not transfer then return end
        if args[1] ~= MV.MapListRevision or args[1] ~= transfer.revision or args[2] ~= transfer.page then return end
        transfer.page = transfer.page + 1
        SendMapPage(client)

        return
    end

    local time = ct()
    if client.maplistnext and client.maplistnext > time then return end

    client.maplistnext = time + 2
    client.maplistready = true
    MV:SendMapList(client)
end)
