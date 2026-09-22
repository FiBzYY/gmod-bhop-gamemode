--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/sv_ssjtop.lua
		desc: tracks stuff for LJ Top saves with MySQL
		DOTO: Fix InvalidRun bools redo them
		DOTO: LJTop need to be fixed still allows cheated records.
---------------------------------------------------------------------------]]

LJTop = LJTop or {}
LJTop.Cache = {}
LJTop.Tracking = {}
LJTop.Teleported = {}
LJTop.DB = {}
LJTop.InvalidRun = LJTop.InvalidRun or {}
LJTop = LJTop or {}
LJTop.WasPushed = LJTop.WasPushed or {}

-----------------------------
-- Cache
-----------------------------
local Iv = IsValid
local ents_FindByClass = ents.FindByClass
local util_TraceHull = util.TraceHull

-----------------------------
-- Save LJ
-----------------------------
function LJTop:Save(client, ljDist, ljType, gain, strafes, map, mode, style, sync, ljdata)
	if not IsValid(client) or not client:IsPlayer() then return false end
	if not ljType then return false end

	local sid = client:SteamID()
	local sid64 = client:SteamID64()
	local name = SQL:Escape(client:Nick())

	map = map or game.GetMap()

	sync = tonumber(sync) or 0
	mode = tonumber(mode) or TIMER:GetMode(client)
	style = tonumber(style) or TIMER:GetStyle(client)

	LJTop.Cache[sid64] = LJTop.Cache[sid64] or {}
	LJTop.Cache[sid64][ljType] = LJTop.Cache[sid64][ljType] or {}

	local currentBest = LJTop.Cache[sid64][ljType][style] or 0
	if ljDist <= currentBest then return false end

	LJTop.Cache[sid64][ljType][style] = ljDist
	LJTop.Cache[sid64].name = client:Nick()

	ljdata = ljdata or "[]"

	local query = string.format([[INSERT INTO ljtop_records (steamid, name, type, distance, gain, strafes, map, mode, style, sync, ljdata) VALUES (%s, %s, %s, %.3f, %.3f, %d, %s, %d, %d, %.2f, %s) ON DUPLICATE KEY UPDATE distance = GREATEST(distance, VALUES(distance)), gain = VALUES(gain), strafes = VALUES(strafes), name = VALUES(name), date = CURRENT_TIMESTAMP, sync = VALUES(sync), ljdata = VALUES(ljdata)]],
		SQLStr(sid), SQLStr(name), SQLStr(ljType), ljDist, gain, strafes,
		SQLStr(map), mode, style, sync, SQLStr(ljdata)
	)

    local record = {steamid = sid, name = client:Nick(), type = ljType, distance = ljDist,
        gain = gain, strafes = strafes, map = map, mode = mode, style = style,
        sync = sync, ljdata = ljdata, date = os.date("%Y-%m-%d %H:%M:%S")}
    SQL:Start(query, function()
        TIMER:CachePlayerLongJump(record)
    end)

	return true
end

-----------------------------
-- Get Top Placement
-----------------------------
function LJTop:GetPlacement(steamid, ljType, map, mode, style, ljDist, callback)
	mode = tonumber(mode) or 1
	style = tonumber(style) or 1
	ljDist = tonumber(ljDist) or 0

	local query = string.format([[SELECT steamid, distance FROM ljtop_records WHERE type = %s AND mode = %d AND style = %d ORDER BY distance DESC]], SQLStr(ljType), mode, style)
	SQL:Start(query, function(results)
		local total = results and #results or 0
		local rank = nil

		if results then 
			for i, row in ipairs(results) do 
				local dist = tonumber(row.distance) or 0
				if row.steamid == steamid and math.abs(dist - ljDist) < 0.01 then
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
-- Track LJ
-----------------------------
function LJTop:Track(client, velocity, ljDist, gain, strafes, ljType, sync, ljIndex)
	if not IsValid(client) or not client:Alive() then return end
	if ljDist < 210 then return end

	if self.WasPushed[client] then 
		self.WasPushed[client] = nil
		return
	end

	local sid64 = client:SteamID64()
	local sid = client:SteamID()
	local style = TIMER:GetStyle(client)
	local stylename = TIMER:TranslateStyle(style)
	local mode = TIMER:GetMode(client)
	local map = game.GetMap()
	local playername = client:Nick()
	local currentBest = LJTop.Cache[sid64] and LJTop.Cache[sid64][ljType] and LJTop.Cache[sid64][ljType][style] or 0

	if ljDist <= currentBest then return end

	local ljdata = util.TableToJSON(client.LJList and client.LJList[ljIndex] or {})
	if LJTop:Save(client, ljDist, ljType, gain, strafes, map, mode, style, sync, ljdata) then 
		LJTop:GetPlacement(sid, ljType, map, mode, style, ljDist, function(id, total)
			local distVal = tostring(math.Round(tonumber(ljDist) or 0, 1))
			local typeStr = "[" .. tostring(ljType) .. "]"
			local rankStr = "[#" .. tostring(id or "?") .. "/" .. tostring(total or "?") .. "]"

			TIMER:Print(nil, UTIL.Colour["Timer"], playername, color_white, " hit a ", UTIL.Colour["Timer"], distVal, color_white, " units ", color_white, UTIL.Colour["Timer"], typeStr, color_white, " on ", UTIL.Colour["Timer"], stylename,  color_white, " placing ", UTIL.Colour["Timer"], rankStr )
		end)
	end
end

-----------------------------
-- LJTop LoadScores
-----------------------------
function LJTop:LoadLJTop(client)
    if not IsValid(client) then return end

    local sid = client:SteamID()
    local sid64 = client:SteamID64()

    local query = string.format("SELECT * FROM ljtop_records WHERE steamid = '%s'", sid)
    SQL:Start(query, function(results)
        LJTop.Cache[sid64] = LJTop.Cache[sid64] or {}
        LJTop.Cache[sid64].lj = LJTop.Cache[sid64].lj or {}
        LJTop.Cache[sid64].name = client:Nick()

        if not results or not istable(results) then return end

        for _, row in ipairs(results) do 
            local t = row.type
            local style = tonumber(row.style) or 1
            local dist = tonumber(row.distance) or 0

            if t and t ~= "" then
                LJTop.Cache[sid64][t] = LJTop.Cache[sid64][t] or {}
                LJTop.Cache[sid64][t][style] = math.max(LJTop.Cache[sid64][t][style] or 0, dist)
            end
        end
    end)
end