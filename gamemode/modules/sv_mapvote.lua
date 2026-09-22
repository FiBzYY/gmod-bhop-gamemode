--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: Gravious edited by fibzy

		file: modules/sv_mapvote.lua
		desc: Map voting full system for menu and voting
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
    MapVoteList = {0, 0, 0, 0, 0, 0, 0},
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
                        GSV:Print(client, "AFK detected but your run is over ", UTIL.Colour["Server"], "3 minutes", color_white, " — you won't be moved to spectator.")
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

            GSV:Print(client,"You were moved to spectator for being ", UTIL.Colour["Server"], "AFK", color_white, " too long.")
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
            GSV:Print(nil, UTIL.Colour["Server"], "5 minutes remaining! ", color_white, "Starting map vote soon.")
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
function MV:Start()
    MV.Ended = false
    if MV.VotePossible then return end 

    MV.VotePossible = true 
    MV.Selections = {} 

    MV.MapEnd = ct() + 30
    SetGlobalFloat("timeleft", MV.MapEnd)

    local RTVSend = {}
    local RTVRNG = false 

    if RTVRNG then
        won = MV:RandomMap(1, 5)
    elseif max == 0 then
        won = 6 
    end

    local RTVTempList = {}
    for map, voters in pairs(MV.Nominations) do 
        local nCount = #voters
        RTVTempList[nCount] = RTVTempList[nCount] or {}
        table_insert(RTVTempList[nCount], map)
    end

    local Added = 0
    for i = #RTVTempList, 1, -1 do 
        local slot = RTVTempList[i]
        if slot then 
            for _, map in ipairs(slot) do 
                if Added >= 5 then break end 

                table_insert(MV.Selections, map)
                Added = Added + 1
            end

            if Added >= 5 then break end
        end
    end

    -- Add random maps if not enough nominations --
    if Added < 5 and #MV.MapList > 0 then 
        local indices = {} 
        for i = 1, #MV.MapList do table_insert(indices, i) end 
        Shuffle(indices)

        for _, index in ipairs(indices) do 
            if Added >= 5 then break end 
            local data = MV.MapList[index]
            if not table.HasValue(MV.Selections, data[1]) and data[1] ~= game.GetMap() then 
                table_insert(MV.Selections, data[1])
                Added = Added + 1
            end
        end
    end

    local mapsToSend = {}

    for _, map in ipairs(MV.Selections) do 
        local data = MV:GetMapData(map) 
        local entry = {
            name = data.name or map,
            votes = data.votes or 0
        }

        if map ~= "extend" and map ~= "random" and map ~= "leastplayed" then 
            entry.tier = data.tier or 1
            entry.plays = data.plays or 0
        else
            entry.tier = "—"
            entry.plays = "—"
        end

        table_insert(mapsToSend, entry)
    end

    -- Add "No Vote" option first
    table_insert(MV.Selections, 1, "novote")
    table_insert(mapsToSend, 1, {name = "No Vote", votes = 0})

    -- Add Extend, Random, Least Played
    table_insert(MV.Selections, "extend") 
    table_insert(mapsToSend, {name = "Extend the current map", votes = 0})

    table_insert(MV.Selections, "random")
    table_insert(mapsToSend, {name = "Go to a randomly selected map", votes = 0})

    table_insert(MV.Selections, "leastplayed")
    table_insert(mapsToSend, {name = "Go to the least played map", votes = 0})

    MV.MapVoteList = {}
    for i = 1, #MV.Selections do 
        MV.MapVoteList[i] = 0
    end

    GSV:Print(nil, "A vote to change map has started, choose your maps!")

    UI:SendToClient(false, "MapVote", "started", mapsToSend, 30) 

    -- Autovote for nominated maps
    for _, ply in ipairs(player.GetHumans()) do 
        if ply.NominatedMap then
            for i, sel in ipairs(MV.Selections) do 
                if sel == ply.NominatedMap then
                    MV:ReceiveVote(ply, i)
                    break
                end
            end
        end
    end

    -- Vote end
    MV:CreateTimer("EndVote", 30, function()
        if not MV.VIPTriggered then MV:EndVote() end
    end)
end

function MV:GetLeastPlayedMap()
    local lowMap, lowPlays = nil, math.huge
    for _, data in ipairs(MV.MapList) do 
        local name  = data[1]
        local plays = tonumber(data[4]) or 0
        if name ~= "novote" and name ~= "extend" and name ~= "random" then 
            if plays < lowPlays then 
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
    if MV.Ended then return end
    MV.Ended = true
    MV.VIPTriggered = nil 

    if MV.CancelVote then 
        MV.VotePossible = false
        return MV:ResetVote("Yes", 2, false, "VoteCancelled")
    end

    local max, candidates = 0, {}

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
        SetGlobalFloat("timeleft", MV.DefaultExtend * 60)

        GSV:Print(nil, color_white, "Everyone picked", NofColor, " No Vote", color_white, ", Extending map!")
        GSV:Print(nil, color_white, "The map has been extended by ", NofColor, tostring(MV.DefaultExtend), color_white, " minutes.")

        return MV:ResetVote(nil, 1, true, nil, true)
    end

    -- Determine winner
    local win
    if max == 0 then 
        win = 6
    elseif #candidates > 1 then 
        win = candidates[math.random(#candidates)]
        local tied = {}
        for _, idx in ipairs(candidates) do tied[#tied + 1] = MV.Selections[idx] end
        GSV:Print(nil, color_white, "Tie detected between ", NofColor, table.concat(tied, ", "), color_white, ". Randomly selecting ", NofColor, MV.Selections[win], color_white, "!")
    else
        win = candidates[1] or MV:RandomMap(1, #MV.Selections)
    end

    local map = MV.Selections[win]
    if type(map) ~= "string" then return end

    if map == "extend" then 
        SetGlobalFloat("timeleft", MV.DefaultExtend * 60)

        GSV:Print(nil, NofColor, "Extend the current map", color_white, " wins with ", NofColor, tostring(max), color_white, " votes!")
        GSV:Print(nil, color_white, "The map has been extended by ", NofColor, tostring(MV.DefaultExtend), color_white, " minutes.")

        return MV:ResetVote(nil, 1, true, nil, true)
    end

    if map == "random" then 
        local nextMap = MV.MapList[MV:RandomMap(1, #MV.MapList)][1]
        SetGlobalFloat("timeleft", MV.DefaultExtend * 60)
        GSV:Print(nil, color_white, "Random vote wins! Changing to ", NofColor, nextMap, color_white, ".")
        return self:PrepareMapChange(nextMap)
    end

    if map == "leastplayed" then 
        local lowMap, plays = MV:GetLeastPlayedMap()
        if lowMap then
            SetGlobalFloat("timeleft", MV.DefaultExtend * 60)
            GSV:Print(nil, color_white, "Least Played vote wins! Changing to ", NofColor, lowMap, color_white, " (", tostring(plays), " plays).")
            return self:PrepareMapChange(lowMap)
        end
    end

    GSV:Print(nil, NofColor, map, color_white, " wins with ", NofColor, tostring(max), color_white, " vote" .. (max == 1 and "" or "s") .. ".")
    GSV:Print(nil, color_white, "Changing map to ", NofColor, map, color_white," in ", MV.MapChangeSeconds, " seconds.")

    if not MV:IsAvailable(map) then 
        GSV:Print(nil, color_white, "The map ", NofColor, map, color_white, " is not available on the server so it can't be played right now.")

        local nextMap = MV.MapList[MV:RandomMap(1, #MV.MapList)][1]
        SetGlobalFloat("timeleft", MV.DefaultExtend * 60)
        GSV:Print(nil, color_white, "Random vote wins! Changing to ", NofColor, nextMap, color_white, ".")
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

    timer.Simple(delay or 10, function()
        -- Stop accepting new run samples during the final save, after the countdown.
        TIMER.MapChanging = true
        local steps = {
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
                GSV:Print(nil, color_white, "Map change cancelled: data could not be saved. Pending saves were kept for retry.")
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
    if cancel == "Yes" then MV.CancelVote = nil end 

    MV.VotePossible = false
    MV.Selections = {}
    if nominate then MV.Nominations = {} end

    MV.MapInit = ct()
    MV.MapEnd = MV.MapInit + (mult * MV.DefaultExtend * 60)
    MV.MapVotes = 0
    MV.MapVoteList = {0, 0, 0, 0, 0, 0, 0}

    if extend then MV.Extends = MV.Extends + 1 end 

    for _, p in ipairs(player.GetHumans()) do 
        p.Rocked = nil
        p.MapVote = nil
        p.MapVoteID = nil
        p.Voted = nil

        if nominate then 
            p.NominatedMap = nil 
        end 
    end

    timer.Create("RTV_MapCountdown", mult * MV.DefaultExtend * 60, 1, function() MV:Start() end) 

    if message then 
        GSV:Print(nil, message)
    end
end

-------------------------------------------------
-- Revote
-------------------------------------------------
function MV:SendRevoteMenu(client)
    -- If no vote active, bail early
    if not self.VotePossible then 
        PLAYER:Print(client, "There is no active ", SERVER, "vote", color_white, " to revote.")
        return
    end

    local RTVSend = {}

    -- Build map info to send
    for _, map in ipairs(self.Selections) do
        local data = self:GetMapData(map)
        local info = {name  = data and data.name or map, votes = data and data.votes or 0}

        if map == "extend" then 
            info.name = "Extend the current map"
        elseif map == "random" then 
            info.name = "Go to a randomly selected map"
        elseif map == "novote" then 
            info.name = "No Vote"
        else
            info.tier  = data and data.tier or 1
            info.plays = data and data.plays or 0
        end

        table_insert(RTVSend, info)
    end

    -- Push UI to client
    UI:SendToClient(client, "MapVote", "revote", RTVSend)
end

-----------------------------
-- Create Timer
-----------------------------
function MV:CreateTimer(name, delay, func)
    timer.Create(name, delay, 1, func)
end

-----------------------------
-- Vote
-----------------------------
function MV:Vote(client)
    local rtvLimit = tonumber(client.RTVLimit or 0) 

    if rtvLimit > 0 and ct() - rtvLimit < 60 then 
        local delta = ct() - rtvLimit
        local remaining = ceil(60 - delta)

        return PLAYER:Print(client, color_white, "Please wait for ", NofColor, tostring(remaining), color_white, " seconds before voting again.")
    elseif client.Rocked then
        return PLAYER:Print(client, color_white, "You have already voted to change the map.")
    elseif MV.VotePossible then
        return PLAYER:Print(client, color_white, "A map vote has already started. You cannot vote right now.")
    end

    client.RTVLimit = ct() 
    client.Rocked = true 

    local votes, required = self:RecountVotes()
    local voteds = mmax(required - votes, 0)

    local votesLeftText = tostring(voteds)
    local votesWord = voteds == 1 and " vote" or " votes"

    GSV:Print(nil, NofColor, client:Name(), color_white, " wants a map change. (", NofColor, votesLeftText, color_white, votesWord, " required",  color_white, ")")

    if votes >= required and votes > 0 then 
        self:Start()
    end
end

-----------------------------
-- Revoke
-----------------------------
function MV:Revoke(client)
    if MV.VotePossible then 
        return PLAYER:Print(client, color_white, "A map vote has already started. You cannot vote right now.")
    end

    if client.Rocked then 
        client.Rocked = false 

        local votes, required = self:RecountVotes()
        local voteds = mmax(required - votes, 0)
        local numberText = tostring(voteds)
        local votesWord = voteds == 1 and " vote" or " votes"

        return GSV:Print(nil, NofColor, client:Name(), color_white, " has revoked their map vote. (", NofColor, numberText, color_white, votesWord .. " required)")
    else
        PLAYER:Print(client, color_white, "You can not revoke your vote because you have not rocked the vote yet.")
    end
end

-----------------------------
-- Nominate
-----------------------------
function MV:Nominate(client, map) 
    -- Block nominating the current map
    if map == game.GetMap() then 
        return PLAYER:Print(client, color_white, "You cannot nominate the current map ", NofColor, map, color_white, ".")
    end

    if client.NominatedMap == map then 
        return PLAYER:Print(client, color_white, "You have already nominated ", NofColor, map, color_white, "!")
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
        return PLAYER:Print(client, color_white, "You have already nominated ", NofColor, map, color_white, "!")
    end

    -- Insert new nomination
    table_insert(MV.Nominations[map], client) 

    local oldMap = client.NominatedMap
    client.NominatedMap = map 

    -- Notify
    if oldMap then 
        GSV:Print(nil, NofColor, client:Name(), color_white, " changed their nomination from ", NofColor, oldMap, color_white, " to ", NofColor, map, color_white, ".")
    else
        GSV:Print(nil, NofColor, client:Name(), color_white, " has nominated ", NofColor, map, color_white, " to be played next.")
    end
end

-----------------------------
-- Receive Map Vote
-----------------------------
function MV:ReceiveVote(client, votedIndex)
    if not MV.VotePossible or not votedIndex then return end 
    if votedIndex < 1 or votedIndex > #MV.Selections then return end 

    local oldIndex = client.RTVLastVote
    if oldIndex == votedIndex then return end 

    local nAdd = (client.IsVIP and client.VIPLevel and client.VIPLevel >= Admin.Level.Elevated) and 1 or 1

    -- Add vote to new map
    MV.MapVoteList[votedIndex] = (MV.MapVoteList[votedIndex] or 0) + nAdd

    -- Subtract from old map if needed
    if oldIndex and MV.MapVoteList[oldIndex] then 
        MV.MapVoteList[oldIndex] = MV.MapVoteList[oldIndex] - nAdd
        if MV.MapVoteList[oldIndex] < 0 then 
            MV.MapVoteList[oldIndex] = 0
        end
    end

    -- Store current vote --
    client.RTVLastVote = votedIndex

    -- Build vote info --
    local name = MV.Selections[votedIndex]
    local data = MV:GetMapData(name) 

    local mapInfo = {name = data and data.name or name, votes = MV.MapVoteList[votedIndex] or 0}

    if name == "extend" then 
        mapInfo.name = "Extend the current map"
    elseif name == "random" then 
        mapInfo.name = "Go to a randomly selected map"
    elseif name == "leastplayed" then
        mapInfo.name = "Go to the least played map"
    elseif name == "novote" then 
        mapInfo.name = "No Vote"
    else
        mapInfo.tier = data and data.tier or 1 
        mapInfo.plays = data and data.plays or 0 
    end

    -- Build old vote info if changed --
    local oldInfo = nil 
    if oldIndex and oldIndex ~= votedIndex then 
        local oldName = MV.Selections[oldIndex]
        local oldData = MV:GetMapData(oldName)

        oldInfo = {name = oldData and oldData.name or oldName, votes = MV.MapVoteList[oldIndex] or 0}

        if oldName == "extend" then 
            oldInfo.name = "Extend the current map"
        elseif oldName == "random" then 
            oldInfo.name = "Go to a randomly selected map"
        elseif oldName == "leastplayed" then
            oldInfo.name = "Go to the least played map"
        elseif oldName == "novote" then 
            oldInfo.name = "No Vote"
        else
            oldInfo.tier = oldData and oldData.tier or 1
            oldInfo.plays = oldData and oldData.plays or 0
        end
    end

    -- Update vote UI
    UI:SendToClient(false, "MapVote", "update", votedIndex, mapInfo, oldInfo and {oldIndex, oldInfo} or nil)

    -- Check if all players have voted to end early
    local totalEligible = 0
    local totalVoted = 0

    for _, v in ipairs(player.GetAll()) do
        if IsValid(v) and not v:IsBot() and not v.ChatMuted then 
            totalEligible = totalEligible + 1
            if v.RTVLastVote then
                totalVoted = totalVoted + 1
            end
        end
    end

    -- Everyone voted? End vote early
    if totalVoted >= totalEligible and totalEligible > 0 then 
        timer.Remove("MV_EndVoteTimer")
        UI:SendToClient(false, "MapVote", "ended")
        MV:EndVote()
    end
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
            table_insert(Voted, p:Name())
        else
            table_insert(NotVoted, p:Name())
        end
    end

    local _, required = self:RecountVotes()

    PLAYER:Print(client, NofColor, tostring(required), color_white, " votes needed to change maps.")
    PLAYER:Print(client, color_white, "Voted (", NofColor, tostring(#Voted), color_white, "): ", UTIL.Colour["Timer"], #Voted > 0 and table.concat(Voted, ", ") or "None")
    PLAYER:Print(client, color_white, "Haven't voted (", NofColor, tostring(#NotVoted), color_white, "): ", NofColor, #NotVoted > 0 and table.concat(NotVoted, ", ") or "None")
end

-----------------------------
-- Check Votes
-----------------------------
function MV:CheckVotes()
	for _, client in ipairs(player.GetHumans()) do 
		if client.MV.Away and client.Rocked then 
			client.Rocked = false 

			PLAYER:Print(client, color_white, "Your vote was removed because you are AFK.")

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
    local voteWord = voteds == 1 and "vote" or "votes"

    PLAYER:Print(client, color_white, "There is ", NofColor, voteds, color_white, " ", NofColor, voteWord, color_white, " needed to change maps.")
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
        return PLAYER:Print(client, color_white, "You must be an admin to do this.")
    end

    self:AdminExtend(amount)
    PLAYER:Print(client, color_white, "Map extended by ", NofColor, tostring(amount), color_white, " minutes.")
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
    for _, data in ipairs(MV.MapList) do 
        if data[1] == map then 
            return true
        end
    end
    return false
end

-----------------------------
-- Get Map Data
-----------------------------
function MV:GetMapData(map)
    for _, data in ipairs(MV.MapList) do 
        if data[1] == map then 
            return {name = data[1], votes = 0, tier = tonumber(data[3]) or 0, plays = tonumber(data[4]) or 0}
        end
    end

    return {name = map, votes = 0, tier = 0, plays = 0}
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
            SQL:Start("INSERT INTO bhop_map (map, tier, plays) SELECT " .. escaped .. ", " .. tier .. ", 0 FROM bhop_map WHERE map = " .. escaped .. " HAVING COUNT(*) = 0", function()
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

        SQL:Start("INSERT INTO bhop_map (map, plays) SELECT " .. escaped .. ", 0 FROM bhop_map WHERE map = " .. escaped .. " HAVING COUNT(*) = 0", function()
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
    for mapName, data in pairs(self.CachedMaps) do
        voteList[#voteList + 1] = {mapName, data.plays, data.tier, data.plays}
        if data.tier > 0 or data.tier == TIMER.KZTier then list[#list + 1] = data end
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