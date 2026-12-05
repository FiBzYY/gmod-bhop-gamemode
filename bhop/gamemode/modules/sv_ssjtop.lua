--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/sv_ssjtop.lua
		desc: tracks stuff for SSJ Top saves with MySQL.
---------------------------------------------------------------------------]]

SSJTop = SSJTop or {}
SSJTop.Cache = {}
SSJTop.Tracking = {}
SSJTop.Teleported = {}
SSJTop.DB = {}
SSJTop.InvalidRun = SSJTop.InvalidRun or {}
SSJTop.AirTicks = {}

-----------------------------
-- Cache
-----------------------------
local Iv = IsValid
local ents_FindByClass = ents.FindByClass
local util_TraceHull = util.TraceHull
local fl, round = math.floor, math.Round
local tick = engine.TickInterval()

SSJTop.PointBase = 100
SSJTop.MinimumSpeed = 630

function SSJTop:RecalculatePoints(style)
    local totals = {}
    self.PointLists = self.PointLists or {}
    for ssjType, styles in pairs(self.PointBoards or {}) do
        local board = {}
        for _, entry in pairs(styles[style] or {}) do board[#board + 1] = entry end
        table.sort(board, function(a, b)
            if a.speed == b.speed then return a.steamid < b.steamid end
            return a.speed > b.speed
        end)
        self.PointLists[ssjType] = self.PointLists[ssjType] or {}
        self.PointLists[ssjType][style] = board
        for place, entry in ipairs(board) do
            entry.placement = place
            entry.points = math.max(1, fl(self.PointBase / place))
            local total = totals[entry.steamid] or {points = 0, name = entry.name}
            totals[entry.steamid] = total
            total.points = total.points + entry.points
        end
    end
    self.Points = self.Points or {}
    self.Points[style] = totals
end

function SSJTop:LoadPoints(callback)
    if self.PointsReady then if callback then callback(true) end; return end
    self.PointCallbacks = self.PointCallbacks or {}
    if callback then self.PointCallbacks[#self.PointCallbacks + 1] = callback end
    if self.PointsLoading then return end
    self.PointsLoading = true

    local function finish(success)
        self.PointsLoading = nil
        self.PointsReady = success
        local callbacks = self.PointCallbacks
        self.PointCallbacks = {}
        for _, pending in ipairs(callbacks) do pending(success) end
    end

    SQL:Start(string.format([[SELECT steamid, type, style, MAX(name) AS name, MAX(jumpspeed) AS speed
        FROM ssjtop_records WHERE mode > 0 AND jumpspeed > %d AND type IN ('normal', 'duck')
        GROUP BY steamid, type, style]], self.MinimumSpeed), function(rows)
        self.PointBoards, self.PointLists, self.Points = {}, {}, {}
        local styles = {}
        for _, row in ipairs(rows or {}) do
            local style = tonumber(row.style)
            if style and TIMER:IsValidStyle(style) then
                self.PointBoards[row.type] = self.PointBoards[row.type] or {}
                self.PointBoards[row.type][style] = self.PointBoards[row.type][style] or {}
                self.PointBoards[row.type][style][row.steamid] = {steamid = row.steamid, name = row.name, speed = tonumber(row.speed)}
                styles[style] = true
            end
        end
        for style in pairs(styles) do self:RecalculatePoints(style) end
        finish(true)
    end, function() finish(false) end)
end

function SSJTop:UpdatePoints(steamid, name, ssjType, style, speed)
    self:LoadPoints(function(ready)
        if not ready then return end
        self.PointBoards[ssjType] = self.PointBoards[ssjType] or {}
        local styles = self.PointBoards[ssjType]
        styles[style] = styles[style] or {}
        local previous = styles[style][steamid]

        if not previous or speed > previous.speed then
            styles[style][steamid] = {steamid = steamid, name = name, speed = speed}
        end

        self:RecalculatePoints(style)
        TIMER:RefreshSSJPoints(style)
    end)
end

function SSJTop:GetRecordPoints(ssjType, style, steamid)
    local board = self.PointBoards and self.PointBoards[ssjType]
    local entry = board and board[style] and board[style][steamid]
    return entry and entry.points or 0, entry and entry.placement or 0
end

-- Jump one is prestrafe; entries two through six describe the five flights.
function SSJTop:GetRecordStats(row)
    local jumps = util.JSONToTable(row.jumpdata or "")
    jumps = istable(jumps) and jumps or {}
    local totalGain, totalStrafes, flights = 0, 0, 0
    local hasStrafes = #jumps >= 6

    for i = 2, math.min(#jumps, 6) do
        local jump = istable(jumps[i]) and jumps[i] or {}
        if tonumber(jump.gain) then totalGain = totalGain + tonumber(jump.gain); flights = flights + 1 end
        if tonumber(jump.strafes) then totalStrafes = totalStrafes + tonumber(jump.strafes)
        else hasStrafes = false end
    end

    local gain = flights > 0 and round(totalGain / flights, 2) or tonumber(row.gain)
    local strafes = hasStrafes and totalStrafes or (tonumber(row.strafes) or 0) > 0 and tonumber(row.strafes) or nil

    return jumps, gain, strafes
end

-----------------------------
-- Reset Run
-----------------------------
function SSJTop:ResetRun(client)
	SSJTop.InvalidRun[client] = nil
	SSJTop.Teleported[client] = nil
	SSJTop.Tracking[client] = nil
	SSJTop.AirTicks[client] = nil
end

hook.Add("OnPlayerHitGround", "SSJTop.AirTime", function(client)
	SSJTop.AirTicks[client] = nil
end)

hook.Add("PlayerDisconnected", "SSJTop.Cleanup", function(client)
	SSJTop:ResetRun(client)
end)

-----------------------------
-- Validate Move Type
-----------------------------
function SSJTop:ValidateMoveType(client, mv, cmd)
    if not Iv(client) or client:IsBot() then return end

    if not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK or TIMER:IsSegmentedMode(client) or SSJTop.Teleported[client] then
        SSJTop.InvalidRun[client] = true
    end

    -- trigger_push keeps applying base velocity after its single OnStartTouch.
    -- Catch boosts throughout the chain, including resets inside the trigger.
    if not SSJTop.InvalidRun[client] and client:GetBaseVelocity():LengthSqr() > 0 then
        SSJTop.InvalidRun[client] = true
    end

    -- Count simulated air ticks, independently of the course timer.
    local airTicks = SSJTop.AirTicks[client]
    if airTicks then
        airTicks = airTicks + 1
        SSJTop.AirTicks[client] = airTicks
        if airTicks * tick > 0.8 then SSJTop.InvalidRun[client] = true end
    end
end

-----------------------------
-- Trace Ground
-----------------------------
function TraceGround(client)
	return util_TraceHull({
		start  = client:GetPos(),
		endpos = client:GetPos() - Vector(0, 0, 2),
		mins = client:OBBMins(),
		maxs = client:OBBMaxs(),
		mask   = MASK_PLAYERSOLID,
		filter = client
	})
end

-----------------------------
-- Detect if player is standing on a slope
-----------------------------
function SSJTop:IsOnSlope(client)
	local tr = TraceGround(client)
	return tr and tr.Hit and tr.HitNormal.z < 0.99
end

-----------------------------
-- Record duck state for ssj duck checks
-----------------------------
function SSJTop:TrackDuckState(client, cmd)
	if Iv(client) and client:IsOnGround() then 
		SSJTop.Tracking[client] = client:Crouching()
	end
end

-----------------------------
-- Save SSJ
-----------------------------
function SSJTop:Save(client, jumpSpeed, ssjType, gain, strafes, map, mode, style, callback)
	if not IsValid(client) or not client:IsPlayer() then return false end
	if client:IsBot() or not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK then return false end
	if jumpSpeed <= self.MinimumSpeed then return false end
	if not ssjType or (ssjType ~= "duck" and ssjType ~= "normal") then return false end
	if SSJTop.InvalidRun[client] or SSJTop.Teleported[client] then return false end

	mode = tonumber(mode) or TIMER:GetMode(client)
	if mode <= 0 or TIMER:IsSegmentedMode(client) then return false end

	-- Main and bonus share one SSJ best per type/style.
	mode = 1

	local jumps = client.SSJ and client.SSJ.Jumps
	local jumpList = client.SSJ and client.SSJ.JumpList
	if not jumps or not jumpList or #jumps ~= 6 or #jumpList ~= 6 then return false end

	local sid = client:SteamID()
	local sid64 = client:SteamID64()
	local name = client:Nick()

	map = map or game.GetMap()
	style = tonumber(style) or TIMER:GetStyle(client)

	SSJTop.Cache[sid64] = SSJTop.Cache[sid64] or {}
	SSJTop.Cache[sid64][ssjType] = SSJTop.Cache[sid64][ssjType] or {}

	local currentBest = SSJTop.Cache[sid64][ssjType][style] or 0
	if jumpSpeed <= currentBest then return false end

	SSJTop.Cache[sid64][ssjType][style] = jumpSpeed
	SSJTop.Cache[sid64].name = client:Nick()

	local jumpdata = util.TableToJSON(client.SSJ.JumpList or {})

	local query = string.format([[INSERT INTO ssjtop_records (steamid, name, type, jumpspeed, gain, strafes, map, mode, style, jumpdata) VALUES (%s, %s, %s, %.3f, %.3f, %d, %s, %d, %d, %s)]],
		SQL:Escape(sid), SQL:Escape(name), SQL:Escape(ssjType), jumpSpeed,
		gain, strafes, SQL:Escape(map), mode, style, SQL:Escape(jumpdata)
	) .. SQL:Upsert("steamid, type, mode, style", [[
        gain = CASE WHEN VALUES(jumpspeed) > jumpspeed THEN VALUES(gain) ELSE gain END,
        strafes = CASE WHEN VALUES(jumpspeed) > jumpspeed THEN VALUES(strafes) ELSE strafes END,
        name = CASE WHEN VALUES(jumpspeed) > jumpspeed THEN VALUES(name) ELSE name END,
        map = CASE WHEN VALUES(jumpspeed) > jumpspeed THEN VALUES(map) ELSE map END,
        jumpdata = CASE WHEN VALUES(jumpspeed) > jumpspeed THEN VALUES(jumpdata) ELSE jumpdata END,
        date = CASE WHEN VALUES(jumpspeed) > jumpspeed THEN CURRENT_TIMESTAMP ELSE date END,
        jumpspeed = GREATEST(jumpspeed, VALUES(jumpspeed))]])

	SQL:Start(query, function(success)
		self:UpdatePoints(sid, name, ssjType, style, jumpSpeed)
        if ssjType == "normal" and style == 1 then
            TIMER:CachePlayerSSJ(sid, jumpSpeed, mode, jumpdata)
        end
		UI:SendToClient(false, "InvalidateSSJList", ssjType == "duck" and 2 or 1, style)
		if callback then callback() end
	end, function()
		if SSJTop.Cache[sid64][ssjType][style] == jumpSpeed then SSJTop.Cache[sid64][ssjType][style] = currentBest end
	end)

	return true
end

-----------------------------
-- Get Top Placement
-----------------------------
function SSJTop:GetPlacement(steamid, ssjtype, map, mode, style, jumpspeed, callback)
	style = tonumber(style) or 1

	local query = string.format([[SELECT steamid, MAX(jumpspeed) AS jumpspeed FROM ssjtop_records WHERE type = %s AND mode > 0 AND style = %d AND jumpspeed > %d GROUP BY steamid ORDER BY jumpspeed DESC, steamid ASC]], SQL:Escape(ssjtype), style, self.MinimumSpeed)
	SQL:Start(query, function(results)
		local total = results and #results or 0
		local rank = nil

		if results then 
			for i, row in ipairs(results) do 
				if row.steamid == steamid and tonumber(row.jumpspeed) == jumpspeed then
					rank = i
					break
				end
			end
		end

		local id = rank and (rank) or (total + 1)
		local totalDisplay = total
		if not rank then totalDisplay = totalDisplay + 1 end

		id = math.Clamp(id, 1, totalDisplay)

		callback(id, totalDisplay)
	end)
end

-----------------------------
-- Track SSJ
-----------------------------
function SSJTop:Track(client, velocity, jumpCount, gain, strafes)
	if not IsValid(client) then return end
	if jumpCount ~= 6 then return end

	local jumpSpeed = fl(velocity)
	if jumpSpeed <= self.MinimumSpeed then return end

	local mode = TIMER:GetMode(client)
	if mode <= 0 or SSJTop.InvalidRun[client] or SSJTop.Teleported[client] then return end

	local sid64 = client:SteamID64()
	local sid = client:SteamID()
	local playername = client:Nick()

	local wasDucking = SSJTop.Tracking[client] or false
	local ssjType = wasDucking and "duck" or "normal"
	local style = TIMER:GetStyle(client)
	local stylename = TIMER:TranslateStyle(style)
	local map = game.GetMap()

	-- Save and update cache
	SSJTop.Cache[sid64] = SSJTop.Cache[sid64] or {}
	SSJTop.Cache[sid64][ssjType] = SSJTop.Cache[sid64][ssjType] or {}

	local currentBest = SSJTop.Cache[sid64][ssjType][style] or 0
	if jumpSpeed <= currentBest then return end

	-- Try to save new SSJ
	local safeType = wasDucking and "duck" or "normal"
	SSJTop:Save(client, jumpSpeed, safeType, gain, strafes, map, mode, style, function()
		SSJTop:GetPlacement(sid, safeType, map, mode, style, jumpSpeed, function(id, total)
			TIMER:Print(nil, UTIL.Colour["Timer"], playername, color_white, " got a ", UTIL.Colour["Timer"], tostring(jumpSpeed), color_white, " SSJ (", UTIL.Colour["Timer"], ssjType, color_white, ") on the ", UTIL.Colour["Timer"], tostring(jumpCount), "th", color_white, " jump! on ", UTIL.Colour["Timer"], stylename, color_white, " placing ", UTIL.Colour["Timer"], "[#" .. id .. "/" .. total .. "]" )
		end)
	end)
end

-----------------------------
-- Load SSJTop
-----------------------------
function SSJTop:LoadSSJTop(client)
    if not IsValid(client) then return end

    local sid = client:SteamID()
    local sid64 = client:SteamID64()
    local query = string.format("SELECT * FROM ssjtop_records WHERE steamid = %s AND mode > 0 AND jumpspeed > %d", SQL:Escape(sid), self.MinimumSpeed)

    SQL:Start(query, function(results)
        if not Iv(client) then return end
        SSJTop.Cache[sid64] = SSJTop.Cache[sid64] or {}
        SSJTop.Cache[sid64].duck = SSJTop.Cache[sid64].duck or {}
        SSJTop.Cache[sid64].normal = SSJTop.Cache[sid64].normal or {}
        SSJTop.Cache[sid64].name = client:Nick()

        if not results or not istable(results) then return end

        for _, row in ipairs(results) do 
            local t = row.type
            local style = tonumber(row.style) or 1
            local speed = tonumber(row.jumpspeed) or 0

			-- Is it duck or normal?
            if t and (t == "duck" or t == "normal") then 
                SSJTop.Cache[sid64][t] = SSJTop.Cache[sid64][t] or {}
                SSJTop.Cache[sid64][t][style] = math.max(SSJTop.Cache[sid64][t][style] or 0, speed)
            end
        end
    end)
end

-----------------------------
-- SSJTop Calculate
-----------------------------
function SSJTop:SSJTopCalculate(client, jumpCount, curVel, gain, diffSpeed, sync, jumpDelta, isBot)
    -- The sixth entry must exist before Save serializes the jump list.
    -- Preserve stored keys: gain is efficiency percent, gainPct is speed gained.
    if jumpCount <= 6 then
	    client.SSJ.JumpList[jumpCount] = {speed = round(curVel or 0), gain = round(gain or 0, 2), gainPct = round(diffSpeed or 0), sync = round(sync or 0, 2), strafes = jumpCount > 1 and (client.strafesjump or 0) or 0}
    end

    if isBot then return end

    if TIMER:IsSegmentedMode(client) or SSJTop.Teleported[client] then
        SSJTop.InvalidRun[client] = true
    end

    if jumpCount == 1 and curVel > 290 then
        SSJTop.InvalidRun[client] = true
    end

    -- Six-jump speed is captured on takeoff, after five completed flights.
    SSJTop.AirTicks[client] = jumpCount < 6 and 0 or nil

    if jumpCount == 6 then
	    local totalGain, totalStrafes = 0, 0
	    for i = 2, 6 do
		    local jump = client.SSJ.JumpList[i]
		    totalGain = totalGain + (jump and jump.gain or 0)
		    totalStrafes = totalStrafes + (jump and jump.strafes or 0)
	    end
	    local avgGain = round(totalGain / 5, 2)

	    -- All six jumps must start on the same floored ground height.
	    local jumps = client.SSJ.Jumps
	    local firstJump = jumps and jumps[1]
	    local baseHeight = firstJump and tonumber(firstJump[2])

	    if not baseHeight then
		    SSJTop.InvalidRun[client] = true
	    else
		    baseHeight = fl(baseHeight)

		    for i = 2, 6 do
			    local jump = jumps[i]
			    local height = jump and tonumber(jump[2])

			    if not height or fl(height) ~= baseHeight then
				    SSJTop.InvalidRun[client] = true
				    break
			    end
		    end
	    end

	    SSJTop:Track(client, curVel, jumpCount, avgGain, totalStrafes)
    end 
end