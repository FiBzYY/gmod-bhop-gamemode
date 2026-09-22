--[[---------------------------------------------------
	 Bunny Hop
		by: fibzy (www.steamcommunity.com/id/fibzy_)

		file: sv_timer.lua
		desc: Serverside Timer and for Bunny Hop.
------------------------------------------------------]]

-- List Cache
TIMER.WRs = {}
TIMER.TierCache = TIMER.TierCache or {}
TIMER.MapPlays = TIMER.MapPlays or {}
TIMER.FinishCache = TIMER.FinishCache or {}
TIMER.PendingRecords = TIMER.PendingRecords or {}
TIMER.TempWRCache = TIMER.TempWRCache or {}
TIMER.GlobalWRs = TIMER.GlobalWRs or {}
TIMER.RankCache = TIMER.RankCache or {}
TIMER.modes = {["Normal"] = 1, ["Bonus 1"] = 2, ["Bonus 2"] = 3, ["Bonus 3"] = 4}

-- Core Caches
local sq, Iv = sql.Query, IsValid
local tick, tickcount = engine.TickInterval(), engine.TickCount

-- Math funcs
local ct, tonumber, pairs, ipairs = RealTime, tonumber, pairs, ipairs
local fo, fl = string.format, math.floor
local insert, string_lower, groundtickbl = table.insert, string.lower, 15

-------------------------------------------------
-- Setup Jumps
-------------------------------------------------
function TIMER:SetJumps(client, jumpscount)
	Core.PlayerJumps[client] = jumpscount or 0
	client.jumps = Core.PlayerJumps[client]

	NETWORK:StartNetworkMessage(false, "UpdateMultiVar", client, {"jumps"}, {Core.PlayerJumps[client]})
end

function TIMER:ConcatTables(t1, t2)
    local result = {}
    for _, v in pairs(t1) do insert(result, v) end 
    for _, v in pairs(t2) do insert(result, v) end 

    return result
end

-----------------------------
--  Is the timer vaild?
-----------------------------
function TIMER:ValidTimer(client, zoneOrBonus)
    if not Iv(client) then return false end 

    local mode = self:GetMode(client)
    local absMode = math.abs(mode)

    local isBonus = absMode >= 2
    local isSegmented = mode < 0
    if isstring(zoneOrBonus) then 
        if zoneOrBonus == "bStart" or zoneOrBonus == "bEnd" or zoneOrBonus == "banticheat" then
            return isBonus
        elseif zoneOrBonus == "start" or zoneOrBonus == "end" or zoneOrBonus == "anticheat" then
            return not isBonus
        end
        return true
    end

    if zoneOrBonus == true then 
        return isBonus
    elseif zoneOrBonus == false then 
        return not isBonus
    end

    return mode ~= 0
end

-----------------------------
-- Can Start Run
-----------------------------
function TIMER:CanStartRun(client)
    if self.MapChanging then return false end
    if not client or not client:IsPlayer() then return false end 
    if not client:Alive() then return false end 

    if client:GetMoveType() ~= MOVETYPE_WALK then return false end 
    if client:Team() == TEAM_SPECTATOR then return false end 
    if client:GetObserverMode() ~= OBS_MODE_NONE then return false end 
    if client:IsBot() then return false end 

    return true 
end

-- Is it prespeed?
function TIMER:InPrespeedStyle(client)
	return TIMER:GetStyle(client) == 11
end

-- Is it Segmented?
function TIMER:IsSegmented(client)
    return tonumber(client.mode) and tonumber(client.mode) < 0
end

-- Is Segmented Mode?
function TIMER:IsSegmentedMode(client)
    local mode = client.mode
    return mode and mode < 0
end

-- Allow Jump to Start
function TIMER:AllowStartJump(client)
    return client:KeyDown(IN_JUMP)
end

-- Get Date
function TIMER:GetDate()
    return os.date("%d/%m/%Y %H:%M:%S")
end

-- Is Valid Style
function TIMER:IsValidStyle(style)
    return self.StyleInfo[style] ~= nil
end

-----------------------------
--  Get Style ID by Name
-----------------------------
function TIMER:GetStyleID(name)
	if not name then return nil end 
	name = string_lower(name)

	for id, styleData in ipairs(self.StyleInfo) do
		for _, alias in ipairs(styleData.commands) do
			if alias == name then 
				return id
			end
		end
	end

	return nil
end

-----------------------------
--  Wipe All Timer Data
-----------------------------
function TIMER:ClearTimerData(client)
    client.time = false
    client.finished = false

    if self.ResetStageRun then
        self:ResetStageRun(client)
    end
end

-----------------------------
--  Timer Reset Stats
-----------------------------
function TIMER:ResetRunVars(client)
    self:SetJumps(client, 0)

    client.topspeed = 0
    client.strafes = 0
    client.maxgain = 0
    client.timergain = 0
    client.crouchboosts = 0
    client.keypresses = 0

    NETWORK:StartNetworkMessage(false, "UpdateMultiVar", client, {"keypresses"}, {0})
end

-----------------------------
--  Sync Timer Network
-----------------------------
function TIMER:SyncRunVars(client)
    NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time", "finished", "InStartZone"}, {client.time or false, client.finished or false, client.InStartZone or false})
end

function TIMER:IsPractice(client)
    return client:GetNWBool("inPractice", false)
end

-- Is it prespeed?
function TIMER:InPrespeedStyle(client)
	return TIMER:GetStyle(client) == 11
end

-----------------------------
--  Disable the Timer
-----------------------------
function TIMER:Disable(client)
    client.time = false 
    client.startOffset = nil
    client.startTick = nil
    client.finished = false 
    client.InStartZone = false 
    client.blockStartJump = true

    if self.ResetStageRun then
        self:ResetStageRun(client)
    end

    -- Disable Resets
    self:ResetRunVars(client)
    self:SyncRunVars(client)

    self:DebugMsg("TIMER:Disable", "info", "Timer Disabled")

    return true
end

-----------------------------
--  No Clip
-----------------------------
function TIMER:NoClip(client)
    client:SetNWBool("inPractice", true)
    client.hasLandedInStart = false
    client.groundTicks = 0
    client.InStartZone = false
    client.spawnedOutside = true

    NETWORK:StartNetworkMessage(client, "Sync", client, 0, 0, 0)

    if self:IsSegmentedMode(client) then 
        client.segmentNoclip = true

        if self.ResetStageRun then
            self:ResetStageRun(client)
        end

        self:SyncRunVars(client)
        return
    end

    if client.running or client.finished or client.startTick then
        self:Disable(client)
    elseif self.ResetStageRun then
        self:ResetStageRun(client)
    end
end

-----------------------------
--  Can Start Timer
-----------------------------
function TIMER:CanStartCSS(client, isJumpStart)
    if client.instantCSSStart then 
        client.instantCSSStart = false
        return true
    end

    local first = client.firstGroundTick
    if not first or first < 0 then return false end

    if isJumpStart then return true end
    if client:GetVelocity():Length2D() < Core.ZoneSpeedCap then return 0 end
    if TIMER:InPrespeedStyle(client) then return 0 end

    local ticks = tickcount() - first
    local required = fl(0.5 / tick)

    return ticks >= required
end

-----------------------------
--  Reset Timer
-----------------------------
function TIMER:Reset(client, zone, prev, cur, wasInside)
    if not zone then
        if self.ResetStageRun then
            self:ResetStageRun(client)
        end
        return
    end

    if client.finishedRun then return end
    if not client.running and not client.time then 
        if self:CanStartCSS(client, true) and self:AllowStartJump(client) then 
            -- Leaving spectator can immediately retrigger the start zone. Consume
            -- that one trigger before mutating any timer or replay state.
            if self:IsSegmentedMode(client) and client.segmentAwaitingResume then
                client.segmentAwaitingResume = nil
                return
            end

            client.instantCSSStart = false

            self:ResetStatistics(client) 
            self:ResetRunVars(client) 
            self:SyncRunVars(client)

            local frac = self:IntersectAABB(prev, cur, zone.min, zone.max, wasInside)

            client.startTick = tickcount()
            client.startOffset = (frac or 0) * tick
            client.running = true
            client.finished = false
            client.canResumeSegmentRun = nil
            client.fjtArmed = true

            self:AddMaxTrys(client)

            if not client.spawnedOutside and self:CanStartCSS(client, false) then 
                client:SetNWBool("inPractice", false)
            end

            if self.ResetStageRun then
                self:ResetStageRun(client)
                self:StartStage(client, 1, client.startTick, client.startOffset)
            end

            NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"InStartZone", "time", "maxtrys"}, {false, -client.startOffset * self:GetTimeScale(client), client.maxtrys})
            NETWORK:StartNetworkMessage(client, "ZoneExitSound", zone_sounds)

            BOT:MarkRunStart(client)
        end
    end
end

-----------------------------
--  Start Touch Timer
-----------------------------
function TIMER:StartTouch(client)
    client.inStartZone = true
    client.hasLandedInStart = false
    client.badStart = false

    if not self:InPrespeedStyle(client) and client.spawnedOutside then 
        client:SetNWBool("inPractice", true)

        if self.ResetStageRun then
            self:ResetStageRun(client)
        end

        NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time"}, {false})
        return 
    end

    if not self:InPrespeedStyle(client) and not client.spawnedOutside and self:CanStartCSS(client, false) then 
        client:SetNWBool("inPractice", false)
    end

    if client.finished or client.running then 
        if self:CanStartCSS(client, false) then 
            client.instantCSSStart = false
            client.running = false
            client.finished = false
            client.spawnedOutside = false
            client.canResumeSegmentRun = nil

            if self.ResetStageRun then
                self:ResetStageRun(client)
            end

            if not self:IsSegmentedMode(client) and not client.segmentAwaitingResume then
                BOT:StartRecording(client)
            end

            NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"InStartZone", "time", "finished"}, {true, false, false})
        end
    end
end

-----------------------------
--  Start End Touch Timer
-----------------------------
function TIMER:StartEndTouch(client, startFrac)
    if not client:GetNWBool("inPractice", false) and not client.blockStart then 
        if client.spawnedOutside and (client.airTicks or 0) > 0 then 
            client:SetNWBool("inPractice", true)

            if self.ResetStageRun then
                self:ResetStageRun(client)
            end

            NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time"}, {false})

            return 
        end

        if client.spawnedOutside then 
            client:SetNWBool("inPractice", true)

            if self.ResetStageRun then
                self:ResetStageRun(client)
            end

            NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time"}, {false})

            return 
        end

        if client.badStart then 
            return 
        end

        FJT:LeftZone(client)
    end

    if client.spawnedOutside then 
        client:SetNWBool("inPractice", true)

        if self.ResetStageRun then
            self:ResetStageRun(client)
        end

        NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time"}, {false})

        return 
    end

    if client.running then return end
    if client:GetNWBool("inPractice", false) then return end

    if client.finished then 
        if not self:CanStartCSS(client, false) then return end
        if not self:AllowStartJump(client) then return end
    end

    client.startTick = tickcount()
    client.startOffset = (startFrac or 0) * tick
    client.running = true
    client.finished = false
    client.canResumeSegmentRun = nil

    if self.ResetStageRun then
        self:ResetStageRun(client)
        self:StartStage(client, 1, client.startTick, client.startOffset)
    end
            
    -- Reset Vars
    self:ResetStatistics(client) 
    self:ResetRunVars(client) 
    self:SyncRunVars(client)
    self:AddMaxTrys(client)

    -- Mark the absolute frame where this run begins. The finished replay is
    -- sliced later, so segmented checkpoint frame numbers are never renumbered.
    BOT:MarkRunStart(client)

    NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time", "maxtrys"}, {-client.startOffset * self:GetTimeScale(client), client.maxtrys})
    NETWORK:StartNetworkMessage(client, "ZoneExitSound", zone_sounds)
end

-----------------------------
--  Stop Timer
-----------------------------
function TIMER:Stop(client, endFrac)
    if not client.running then return end
    if not client.startTick then return end

    local endTick = tickcount()
    local endOffset = (endFrac or 0) * tick
    local final = self:GetTickTime(client.startTick, client.startOffset, endTick, endOffset, self:GetTimeScale(client))
    if not final or final < 0 then return end

    if self.FinishStageRun then
        self:FinishStageRun(client, endTick, endOffset)
    end

    client.finished = final
    client.running = false
    client.finishedRun = true
    client.maxtrys = 0

    NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time", "finished", "maxtrys"}, {false, final, 0})

    BOT:StopRecording(client, final, client.record)
    self:Finish(client, final)
end

-----------------------------
--  Process Zone
-----------------------------
function TIMER:ProcessZone(client, zone, prev, cur, mins, maxs, ground, isStart)
    if not zone then return end

    local min = zone.min - maxs
    local max = zone.max - mins

    local wasInside = prev:WithinAABox(min, max)
    local nowInside = cur:WithinAABox(min, max)
    local hitFrac

    -- Normal inside-state transition
    if wasInside ~= nowInside then
        local frac = self:IntersectAABB(prev, cur, min, max, wasInside)

        if frac then
            if isStart and wasInside and not nowInside then
                hitFrac = frac

            elseif not isStart and not wasInside and nowInside then
                hitFrac = frac
            end
        end

    -- High-speed end-zone pass-through:
    -- outside, but the swept segment crossed the zone.
    -- DOTO: Rework the edgecase better like CS:S
    elseif not isStart and not wasInside and not nowInside then
        local frac = self:IntersectAABB(prev, cur, min, max, false)

        if frac then
            local hitPos = LerpVector(frac, prev, cur)

            local tr = util.TraceHull({
                start = prev,
                endpos = hitPos,
                mins = mins,
                maxs = maxs,
                filter = client,
                mask = MASK_PLAYERSOLID
            })

            if not tr.Hit then
                hitFrac = frac
            end
        end
    end

    -- Start zone
    if isStart then
        if nowInside then 
            TIMER:StartTouch(client)
        else
            client.inStartZone = false
        end

        -- Reset after finish
        if nowInside then
            if client.finishedRun and TIMER:CanStartCSS(client, false) then 
                client.finishedRun = false
                client.finished = false
                client.running = false
            end
        end

        -- Entering start
        if not wasInside and nowInside then 
            if client.spawnedOutside and (client.airTicks or 0) > 0 then 
                client.blockStart = true
                client:SetNWBool("inPractice", true)

                if self.ResetStageRun then
                    self:ResetStageRun(client)
                end

                NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time"}, {false})

                return
            end
        end

        -- Properly entered start
        if nowInside then 
            if client.spawnedOutside and ground >= 5 then 
                client.spawnedOutside = false
                client.blockStart = false

                NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"InStartZone"}, {true})
            end
        end

        -- Reset
        if nowInside then
            self:Reset(client, zone, prev, cur, wasInside)
        end
    end

    return hitFrac
end

-----------------------------
--  Process Stage Zone
-----------------------------
function TIMER:ProcessStageZone(client, zone, prev, cur, mins, maxs, currentTick)
    if not zone or not self.StageBoundary then return end

    local min = zone.min - maxs
    local max = zone.max - mins

    local wasInside = prev:WithinAABox(min, max)
    local nowInside = cur:WithinAABox(min, max)
    local enterFrac

    if not wasInside then
        enterFrac = self:IntersectAABB(prev, cur, min, max, false)
    end

    local entered = not wasInside and (nowInside or enterFrac ~= nil)

    if entered then
        self:StageBoundary(client, zone.stageID, currentTick, (enterFrac or 0) * tick)
    elseif nowInside then
        -- Touch fallback for players whose first runtime sample was already in the zone.
        self:StageBoundary(client, zone.stageID, currentTick, 0)
    end

    if (wasInside and not nowInside) or (entered and not nowInside) then
        self:LeaveStageZone(client, zone.stageID)
    end
end

-----------------------------
--  Timer RunTime
-----------------------------
function TIMER:RunTime(client, mv, cmd)
    if client.loadpending or not self:CanStartRun(client) then
        client.prevPos = nil
        return
    end

    local prev = client.prevPos
    local cur = mv:GetOrigin()

    client.prevPos = cur

    if not prev then return end

    local wasOnGround = client.wasOnGround
    local onGround = client:IsOnGround()
    local ground = client.groundTicks or 0

    client.wasOnGround = onGround

    if not wasOnGround and onGround then 
        client.firstGroundTick = tickcount()
    end

    if not onGround then 
        client.firstGroundTick = -1
    end

    local runtime = Zones.Runtime
    local mode = self:GetMode(client)
    local absMode = math.abs(mode)

    local startZone
    local endZone

    if absMode >= 2 then 
        local bonusID = absMode - 1

        startZone = runtime.bStart[bonusID]
        endZone = runtime.bEnd[bonusID]
    else 
        startZone = runtime.start
        endZone = runtime["end"]
    end

    local mins = client:OBBMins()
    local maxs = client:OBBMaxs()

    local startFrac = self:ProcessZone(client, startZone, prev, cur, mins, maxs, ground, true)
    local endFrac = self:ProcessZone(client, endZone, prev, cur, mins, maxs, ground, false)

    if startFrac then
        self:StartEndTouch(client, startFrac)
    end

    local stages = runtime.stages
    if stages and runtime.maxStage and runtime.maxStage > 0 then
        local currentTick = tickcount()

        for stageID = 1, runtime.maxStage do
            self:ProcessStageZone(client, stages[stageID], prev, cur, mins, maxs, currentTick)
        end
    end

    if endFrac then
        self:Stop(client, endFrac)
    end
end

-----------------------------
--  AABB Check
-----------------------------
function TIMER:IntersectAABB(startPos, endPos, min, max, wasInside)
    local dir = endPos - startPos

    local tmin = 0
    local tmax = 1

    for i = 1, 3 do 
        local s = startPos[i]
        local d = dir[i]

        if d == 0 then 
            if s < min[i] or s > max[i] then
                return nil
            end
        else 
            local inv = 1 / d
            local t1 = (min[i] - s) * inv
            local t2 = (max[i] - s) * inv

            if t1 > t2 then t1, t2 = t2, t1 end

            if t1 > tmin then tmin = t1 end
            if t2 < tmax then tmax = t2 end

            if tmin > tmax then return nil end
        end
    end

    if wasInside then 
        return (tmax >= 0 and tmax <= 1) and tmax or nil
    else
        return (tmin >= 0 and tmin <= 1) and tmin or nil
    end
end

-------------------------------------------------
-- Get map WR
-------------------------------------------------
function TIMER:GetMapWRInfo(_, map, mode, style, callback)
    local c = TIMER.FinishCache and TIMER.FinishCache[map] and TIMER.FinishCache[map][style] and TIMER.FinishCache[map][style][mode]

    if c and c.wr then 
        callback(c.wr)
    else
        callback(0)
    end
end

-----------------------------
-- Update WRs
-----------------------------
function TIMER:UpdateWRs(players)
    players = players or player.GetHumans()
    players = istable(players) and players or {players}

    local map = game.GetMap()
    local mapCache = self.FinishCache[map] or {}

    local wrs = {}
    for styleID, modes in pairs(mapCache) do 
        if not self:IsValidStyle(styleID) then continue end

        for mode, data in pairs(modes) do 
            local wr, owner = data.wr, data.owner

            if wr and owner then 
                wrs[mode] = wrs[mode] or {}
                wrs[mode][styleID] = {name = data.ownerName, time = wr}
            end
        end
    end

    for i = 1, #players do 
        local client = players[i]
        if Iv(client) then 
            NETWORK:StartNetworkMessage(client, "UpdateWR", wrs)
        end
    end
end
