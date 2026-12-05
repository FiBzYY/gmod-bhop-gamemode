--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: niflheimrx edited by fibzy

		file: modules/sv_setspawn.lua
		desc: custom set spawn points support for zones.
---------------------------------------------------------------------------]]

SETSPAWN = SETSPAWN or {} 
SETSPAWN.Points = SETSPAWN.Points or {}

-- DOTO: add them to mysql instead
SETSPAWN.File = "setspawnmaplist.txt" 

local TC, abs = UTIL.Colour["Timer"], math.abs

-----------------------------
-- Is valid spawnable spot?
-----------------------------
function SETSPAWN:IsValidSpot(client)
	return client:Team() ~= TEAM_SPECTATOR and client:IsOnGround()
end

-----------------------------
-- Save all setspawns to file
-----------------------------
function SETSPAWN:Save()
	local data = util.TableToJSON(self.Points, true)
	if data then
		file.Write(self.File, data)
	end
end

-----------------------------
-- Load setspawns from file
-----------------------------
function SETSPAWN:Load()
	if not file.Exists(self.File, "DATA") then return end
	local data = file.Read(self.File, "DATA")
	self.Points = data and util.JSONToTable(data) or {}
end

-----------------------------
-- Get Spawn ID
-----------------------------
function SETSPAWN:GetSpawnID(client)
    local mode = client.mode or TIMER:GetMode(client) or 1
    local absMode = abs(mode)
    local isBonus = absMode >= 2
    return isBonus and (absMode - 1) or 0
end

-----------------------------
-- Set spawn point for this player
-----------------------------
function SETSPAWN:Set(client)
	local steamID, map = client:SteamID(), game.GetMap()
	local spawnID = self:GetSpawnID(client)

	self.Points[map] = self.Points[map] or {}
	self.Points[map][steamID] = self.Points[map][steamID] or {}

	local pos, ang = client:GetPos(), client:EyeAngles()
	self.Points[map][steamID][spawnID] = {pos, ang}
	self:Save() 

	TIMER:Print(client, "Your ", TC, "spawn point", color_white, " has been successfully updated.")
end

-----------------------------
-- Remove a saved spawn
-----------------------------
function SETSPAWN:Remove(client)
	local steamID, map = client:SteamID(), game.GetMap()
	local spawnID = self:GetSpawnID(client)

	if self.Points[map] and self.Points[map][steamID] then 
		self.Points[map][steamID][spawnID] = nil 

		if table.IsEmpty(self.Points[map][steamID]) then 
			self.Points[map][steamID] = nil 
		end
		if table.IsEmpty(self.Points[map]) then 
			self.Points[map] = nil 
		end

		self:Save() 
	    TIMER:Print(client, "You have successfully removed your ", TC, "spawn point", color_white, ".")
	else
	    TIMER:Print(client, "You have no ", TC, "spawn points", color_white, ".")
	end
end