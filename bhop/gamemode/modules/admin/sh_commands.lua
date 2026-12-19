--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: justa

		file: modules/admin/sh_commands.lua
		desc: Admin module written by justa for all admin commands
---------------------------------------------------------------------------]]

-----------------------------
-- CATEGORY: PLAYER MANAGEMENT
-----------------------------
local CATEGORY = "Player Management"

-----------------------------
-- Add Whitelist
-----------------------------
function AddWhitelist(client, target_id)
	if table.HasValue(Admin.whitelist, target_id) then 
		return Admin:Print(client, "That steamid is already on the whitelist.")
	end 

	SQL:Start("INSERT INTO bhop_whitelist(steamid) VALUES('"..target_id.."')")

	Admin:Print(false, AC, UTIL:GetVIPNameText(client), CW, " added ", AC, target_id, CW, " to the whitelist.")
	table.insert(Admin.whitelist, target_id)
end

addwhitelist = Admin:RegisterCommand(AddWhitelist, "Add to the whitelist", {"addwhitelist", "add"}, "manager")
addwhitelist:SetHelpText("Adds a player to the whitelist")
addwhitelist:SetArguments({
	{id = "target_id", typ = "steamid"}
})
addwhitelist:SetCategory(CATEGORY)

-----------------------------
-- Remove Whitelisted
-----------------------------
function DelWhitelist(client, target_id)
	if !table.HasValue(Admin.whitelist, target_id) then 
		return Admin:Print(client, "That steamid is not on the whitelist.")
	end 

	if target_id == "STEAM_0:1:48688711" then 
		return Admin:Print(client, "Nice try lad xdd")
	end 

	local target_rank = Admin.Levels[target_id] or "user"
	local client_rank = Admin:GetUserRank(client).id

	if table.KeyFromValue(AccessTree, target_rank) >= table.KeyFromValue(AccessTree, client_rank) then
		return Admin:Print(client, "You can't remove someone with equal or higher rank from the whitelist.")
	end

	SQL:Start("DELETE FROM bhop_whitelist WHERE steamid = '"..target_id.."'")

	Admin:Print(false, AC, UTIL:GetVIPNameText(client), CW, " removed ", AC, target_id, CW, " from the whitelist.")

	table.RemoveByValue(Admin.whitelist, target_id)
end

delwhitelist = Admin:RegisterCommand(DelWhitelist, "Delete from the whitelist", {"delwhitelist", "del"}, "manager")
delwhitelist:SetHelpText("Deletes a player from the whitelist")
delwhitelist:SetArguments({
	{id = "target_id", typ = "steamid"}
})
delwhitelist:SetCategory(CATEGORY)

-----------------------------
-- Record Blacklist
-----------------------------
local blacklistPending = {}

local function SetBlacklist(client, target, blacklisted)
	local steamid = target
	if not isstring(steamid) then
		if not IsValid(target) or not target:IsPlayer() or target:IsBot() then
			return Admin:Print(client, "Select a valid player.")
		end
		steamid = target:SteamID()
	end

	steamid = string.upper(string.Trim(steamid))
	if #steamid > 32 or not string.match(steamid, "^STEAM_[01]:[01]:%d+$") then
		return Admin:Print(client, "Enter a valid SteamID, for example STEAM_0:1:12345.")
	end
	steamid = string.gsub(steamid, "^STEAM_1:", "STEAM_0:")

	if not TIMER.BlacklistReady or not Admin.LevelsReady then
		return Admin:Print(client, "The record blacklist or admin ranks are still loading. Please retry.")
	end

	target = util.FindPlayer(steamid)
	local rank = Admin.Owners[steamid] and "owner" or Admin.Levels[steamid] or "user"
	if IsValid(target) then rank = Admin:GetUserRank(target).id end
	if Admin:GetRankLevel(rank) >= Admin:GetRankLevel(Admin:GetUserRank(client).id) then
		return Admin:Print(client, "You can't change the record blacklist for someone with equal or higher rank.")
	end

	if blacklistPending[steamid] then
		return Admin:Print(client, "A blacklist change for that SteamID is still saving. Please retry.")
	end

	if (TIMER.Blacklist[steamid] == true) == blacklisted then
		return Admin:Print(client, blacklisted and "That SteamID is already on the record blacklist." or "That SteamID is not on the record blacklist.")
	end

	local query
	if blacklisted then
		query = "REPLACE INTO bhop_blacklist (steamid) VALUES (" .. SQL:Escape(steamid) .. ")"
	else
		query = "DELETE FROM bhop_blacklist WHERE steamid = " .. SQL:Escape(steamid)
	end

	local name = UTIL:GetVIPNameText(client)
	blacklistPending[steamid] = true

	SQL:Start(query, function()
		blacklistPending[steamid] = nil
		TIMER.Blacklist[steamid] = blacklisted or nil

		Admin:Print(false, AC, name, CW, blacklisted and " added " or " removed ", AC, steamid, CW, blacklisted and " to the record blacklist." or " from the record blacklist.")
	end, function()
		blacklistPending[steamid] = nil
		if IsValid(client) then
			Admin:Print(client, "The record blacklist could not be saved. Please retry.")
		end
	end)
end

local blacklistplayer = Admin:RegisterCommand(function(client, target)
	SetBlacklist(client, target, true)
end, "Blacklist Player", {"blacklist", "blacklistplayer"}, "admin")
blacklistplayer:SetHelpText("Prevents a player from setting map or stage records.")
blacklistplayer:SetArguments({
	{id = "target", typ = "player", disallow_multi = true}
})
blacklistplayer:SetCategory(CATEGORY)

local blacklistid = Admin:RegisterCommand(function(client, steamid)
	SetBlacklist(client, steamid, true)
end, "Blacklist SteamID", {"blacklistid"}, "admin")
blacklistid:SetHelpText("Prevents a SteamID from setting map or stage records, including while offline.")
blacklistid:SetArguments({
	{id = "steamid", typ = "steamid"}
})
blacklistid:SetCategory(CATEGORY)

local unblacklistplayer = Admin:RegisterCommand(function(client, target)
	SetBlacklist(client, target, false)
end, "Unblacklist Player", {"unblacklist", "unblacklistplayer"}, "admin")
unblacklistplayer:SetHelpText("Allows a player to set map and stage records again.")
unblacklistplayer:SetArguments({
	{id = "target", typ = "player", disallow_multi = true}
})
unblacklistplayer:SetCategory(CATEGORY)

local unblacklistid = Admin:RegisterCommand(function(client, steamid)
	SetBlacklist(client, steamid, false)
end, "Unblacklist SteamID", {"unblacklistid"}, "admin")
unblacklistid:SetHelpText("Removes a SteamID from the record blacklist.")
unblacklistid:SetArguments({
	{id = "steamid", typ = "steamid"}
})
unblacklistid:SetCategory(CATEGORY)

-----------------------------
-- Player moderation
-----------------------------
local function CanModerate(client, target)
	if not IsValid(target) or not target:IsPlayer() or target:IsBot() then
		Admin:Print(client, "Select a valid player.")
		return false
	end

	if IsValid(client) and not Admin:CanTarget(client, target) then
		Admin:Print(client, "You can't target someone with equal or higher rank.")
		return false
	end

	return true
end

-----------------------------
-- Gagging a player
-----------------------------
function GagPlayer(client, target, time, save)
	if not CanModerate(client, target) then return end

	-- Already gagged?
	if target.gagged then 
		return Admin:Print(client, "This person is already gagged!")
	end

	-- Gag em
	target.gagged = true
	target:SetNWBool("AdminGag", true)

	if (time ~= 0) then 
		local identifier = target:SteamID64() .. "_gag"
		timer.Create(identifier, (time * 60), 1, function()
			if IsValid(target) and target.gagged then 
				UngagPlayer(Admin:GetConsole(), target)
			end
		end)
	end

	local extra = (time == 0) and {""} or {"for ", AC, tostring(time), CW, " minutes"}
	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " gagged player ", AC, UTIL:GetVIPNameText(target), CW, " ", unpack(extra)}
	Admin:Print(false, unpack(sreason))
end

gagplayer = Admin:RegisterCommand(GagPlayer, "Gag Player", {"gag"}, "zoner")
gagplayer:SetHelpText("This command gags a player.")
gagplayer:SetArguments({
	{id = "target", typ = "player", allow_same = true},
	{id = "minutes", typ = "integer", min = 0, max = 100, default = 0}
})
gagplayer:SetCategory(CATEGORY)

-----------------------------
-- Gagging a player Permanently
-----------------------------
function PGagPlayer(client, target)
	if not CanModerate(client, target) then return end

	if target.gagged then 
		return Admin:Print(client, "This person is already gagged!")
	end

	-- Gag
	target.gagged = true
	target:SetNWBool("AdminGag", true)
	target:SetPData("is_gagged", 1)

	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " permanently gagged player ", AC, UTIL:GetVIPNameText(target)}
	Admin:Print(false, unpack(sreason))
end

pgagplayer = Admin:RegisterCommand(PGagPlayer, "Permanently Gag Player", {"pgag"}, "admin")
pgagplayer:SetHelpText("This command permanently gags a player. (re-enables on rejoin)")
pgagplayer:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})
pgagplayer:SetCategory(CATEGORY)

-----------------------------
-- UnGagging a player
-----------------------------
function UngagPlayer(client, target)
	if not CanModerate(client, target) then return end

	if not target.gagged then 
		return Admin:Print(client, "This person isn't gagged!")
	end

	-- UnGag
	target.gagged = false
	target:SetNWBool("AdminGag", false)
	target:SetPData("is_gagged", 0)

	local identifier = target:SteamID64() .. "_gag"
	if timer.Exists(identifier) then 
		timer.Remove(identifier)
	end

	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " ungagged player ", AC, UTIL:GetVIPNameText(target), CW}
	Admin:Print(false, unpack(sreason))
end

ungagplayer = Admin:RegisterCommand(UngagPlayer, "Ungag Player", {"ungag"}, "zoner")
ungagplayer:SetHelpText("This command ungags a player.")
ungagplayer:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})
ungagplayer:SetCategory(CATEGORY)

-----------------------------
-- Mute a player
-----------------------------
function MutePlayer(client, target, time)
	if not CanModerate(client, target) then return end

	if target.muted then 
		return Admin:Print(client, "This person is already muted!")
	end

	target.muted = true
	target:SetNWBool("AdminMute", true)

	if (time ~= 0) then 
		local identifier = target:SteamID64() .. "_mute"
		timer.Create(identifier, (time * 60), 1, function()
			if (target) and IsValid(target) and (target.muted) then 
				UnmutePlayer(Admin:GetConsole(), target)
			end
		end)
	end

	local extra = (time == 0) and {""} or {"for ", AC, tostring(time), CW, " minutes"}
	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " muted player ", AC, UTIL:GetVIPNameText(target), CW, " ", unpack(extra)}
	Admin:Print(false, unpack(sreason))
end

muted = Admin:RegisterCommand(MutePlayer, "Mute Player", {"mute"}, "zoner")
muted:SetHelpText("This command mutes a player.")
muted:SetArguments({
	{id = "target", typ = "player", allow_same = true},
	{id = "minutes", typ = "integer", min = 0, max = 100, default = 0}
})
muted:SetCategory(CATEGORY)

-----------------------------
-- Mute a player Permanently
-----------------------------
function PMutePlayer(client, target)
	if not CanModerate(client, target) then return end

	if target.muted then 
		return Admin:Print(client, "This person is already muted!")
	end

	target.muted = true
	target:SetNWBool("AdminMute", true)
	target:SetPData("is_muted", 1)

	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " permanently muted player ", AC, UTIL:GetVIPNameText(target)}
	Admin:Print(false, unpack(sreason))
end

pmuted = Admin:RegisterCommand(PMutePlayer, "Permanently Mute Player", {"pmute"}, "admin")
pmuted:SetHelpText("This command permanently mutes a player.")
pmuted:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})
pmuted:SetCategory(CATEGORY)

-----------------------------
-- Unmute a player
-----------------------------
function UnmutePlayer(client, target)
	if not CanModerate(client, target) then return end

	if not target.muted then 
		return Admin:Print(client, "This person isn't muted!")
	end

	target.muted = false
	target:SetNWBool("AdminMute", false)
	target:SetPData("is_muted", 0)

	local identifier = target:SteamID64() .. "_mute"
	if timer.Exists(identifier) then 
		timer.Remove(identifier)
	end

	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " unmuted player ", AC, UTIL:GetVIPNameText(target), CW}
	Admin:Print(false, unpack(sreason))
end
unmuted = Admin:RegisterCommand(UnmutePlayer, "Unmute Player", {"unmute"}, "zoner")
unmuted:SetHelpText("This command ungags a player.")
unmuted:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})
unmuted:SetCategory(CATEGORY)

-----------------------------
-- When a player disconnects, remove timers, alert admins
-----------------------------
hook.Add("PlayerDisconnected", "admin.checks", function(pl)
	local gag_identifier = pl:SteamID64() .. "_gag"
	local mute_identifier = pl:SteamID64() .. "_mute"

	-- Do they exist..?
	if timer.Exists(gag_identifier) then
		timer.Remove(gag_identifier)
		Admin:Print(false, "Alert, player ", AC, UTIL:GetVIPNameText(pl), CW, " left the server with a gag present.")
	end 

	if timer.Exists(mute_identifier) then 
		timer.Remove(mute_identifier)
		Admin:Print(false, "Alert, player ", AC, UTIL:GetVIPNameText(pl), CW, " left the server with a mute present.")
	end 
end)

-----------------------------
-- Stop them talking, sneaky buggers
-----------------------------
hook.Add("PlayerCanHearPlayersVoice", "admin.gag", function(listener, talker)
	if talker.gagged then return false end
end)

-----------------------------
-- Stop them chatting
-----------------------------
hook.Add("PlayerSay", "admin.mute", function(client, text, team)
	if client.muted then 
		PrintMessage(HUD_PRINTCONSOLE, "[MUTED] " .. UTIL:GetVIPNameText(client) .. ": " .. text)
		return ""
	end
end)

-----------------------------
-- Banning a player
-----------------------------
local function BanPlayer(client, target, time, reason)
	Admin:BanPlayer(client, target, time, reason)
end

command_ban = Admin:RegisterCommand(BanPlayer, "Ban Player", {"ban"}, "admin")
command_ban:SetHelpText("This command bans an account via selecting a player in-game.")
command_ban:SetArguments({
	{id = "target", typ = "player", disallow_multi = true, allow_same = true},
	{id = "time", typ = "time", default = "forever"}, -- Can't have it just an integer type, we wanna be able to do: !ban justa 1h
	{id = "reason", typ = "string", default = "You have been banned from this server.", len = 100}
})
command_ban:SetCategory(CATEGORY)

-----------------------------
-- Banning a player by SteamID
-----------------------------
local function BanPlayerID(client, target_id, time, reason)
	Admin:BanPlayer(client, target_id, time, reason)
end

command_banid = Admin:RegisterCommand(BanPlayerID, "Ban SteamID", {"banid"}, "admin")
command_banid:SetHelpText("This command bans an account via a given steamid.")
command_banid:SetArguments({
	{id = "targetid", typ = "steamid"},
	{id = "time", typ = "time", default = "forever"}, -- Can't have it just an integer type, we wanna be able to do: !ban justa 1h
	{id = "reason", typ = "string", default = "You have been banned from this server.", len = 100}
})
command_banid:SetCategory(CATEGORY)

-----------------------------
-- Unbanning a player
-----------------------------
local function Unban(client, targetid)
	Admin:UnbanPlayer(targetid, client)
end

unban = Admin:RegisterCommand(Unban, "Unban SteamID", {"unban", "unbanid"}, "admin")
unban:SetHelpText("This command unbans a player by their SteamID.")
unban:SetArguments({
	{id = "targetid", typ = "steamid"}
})
unban:SetCategory(CATEGORY)

-----------------------------
-- Kicking a player
-----------------------------
local function KickPlayer(client, target, reason)
	if not CanModerate(client, target) then return end

	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " kicked player ", AC, UTIL:GetVIPNameText(target), CW, " (", AC, reason, CW, ")"}

	-- Kick
	target:Kick(reason)

	-- To chat
	Admin:Print(false, unpack(sreason))
end

command_kick = Admin:RegisterCommand(KickPlayer, "Kick Player", {"kick"}, "admin")
command_kick:SetHelpText("This command kicks a player via selecting a player in-game.")
command_kick:SetArguments({
	{id = "target", typ = "player", disallow_multi = true},
	{id = "reason", typ = "string", default = "You have been kicked from the server.", len = 100}
})
command_kick:SetCategory(CATEGORY)

-----------------------------
-- Get User IP
-----------------------------
local function GetIP(client, target)
	-- Get IP
	local ip = target:IPAddress()

	-- Copy to clipboard
	client:SendLua([[SetClipboardText("]] .. tostring(ip) .. [[")]])

	-- Inform
	Admin:Print(client, "Player ", AC, UTIL:GetVIPNameText(target), CW, "'s IP Address has been copied to your clipboard.")
end

ipc = Admin:RegisterCommand(GetIP, "Get IP Address", {"ip"}, "manager")
ipc:SetHelpText("This command fetches the IP Address of somebody.")
ipc:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})
ipc:SetCategory(CATEGORY)

-----------------------------
-- Extend Map Vote
-----------------------------
local function Extend(client, amount)
	-- Get IP
	amount = amount * 60 

	local sreason = {"Admin ", AC, UTIL:GetVIPNameText(client), CW, " extended the map by ", AC, tostring(amount / 60), CW, " minutes."}

	MV:AdminExtend(amount)

	-- To chat
	Admin:Print(false, unpack(sreason))
end

ex = Admin:RegisterCommand(Extend, "Extend a map", {"extend"}, "admin")
ex:SetHelpText("This command extends the map by a certain amount of minutes")
ex:SetArguments({
	{id = "minutes", typ = "integer", min = 1, max = 200, default = 10} -- Can't have it just an integer type, we wanna be able to do: !ban justa 1h
})
ex:SetCategory(CATEGORY)

-----------------------------
-- Force to Spectator
-----------------------------
local function ForceSpectate(client, target)
	-- Already spectating
    if target:Team() == TEAM_SPECTATOR then 
        return Admin:Print(client, "Target is already in spectator mode.")
    end

	target.Spectating = true
	target:SetNWInt("Spectating", 1)
	TIMER:ToggleSpectate(target)

	-- Print
	Admin:Print(false, "Admin ", AC, UTIL:GetVIPNameText(client), CW, " has moved player ", AC, UTIL:GetVIPNameText(target), CW, " to spectators.")
end

fspec = Admin:RegisterCommand(ForceSpectate, "Force Spectate", {"fspec", "movespec", "mspec"}, "admin")
fspec:SetHelpText("This command forces a client into spectator mode.")
fspec:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})
fspec:SetCategory(CATEGORY)

-------------------------------------------------
-- Incognito Spectate
-------------------------------------------------
local function Incognito(client)
    if not IsValid(client) then return end 

    local current = client:GetNWBool("IncognitoSpectate", false)
    client:SetNWBool("IncognitoSpectate", not current)

    local target = IsValid(client.SpectateTarget) and client.SpectateTarget or client:GetObserverTarget()
    if IsValid(target) and TIMER.NotifyWatchers then
        TIMER:NotifyWatchers(target)
    end
end

command_inco = Admin:RegisterCommand(Incognito, "Incognito Spectate", {"incognito", "incognitospec"}, "admin")
command_inco:SetHelpText("This command toggles incognito spectator for yourself.")
command_inco:SetCategory(CATEGORY)

-----------------------------
-- Set User Group
-----------------------------
local function SetUserGroup(client, target, rank)
	if not isstring(rank) then 
		return Admin:Print(client, "Invalid rank input (not a string).")
	end

	rank = string.Trim(string.lower(rank or ""))

	if not table.HasValue(AccessTree, rank) then 
		return Admin:Print(client, "The rank \"" .. rank .. "\" is not valid.")
	end

	local old = Admin:GetUserRank(target).id

	if rank == old then 
		return Admin:Print(client, "This player is already that rank!")
	end

	Admin:SetUserRank(target, rank, true)

	local state = table.KeyFromValue(AccessTree, old) > table.KeyFromValue(AccessTree, rank) and "demoted" or "promoted" 
	Admin:Print(false, "Admin ", AC, UTIL:GetVIPNameText(client), CW, " ", state, " player ", AC, UTIL:GetVIPNameText(target), CW, " to rank ", AC, rank, CW, ".")
end

ug = Admin:RegisterCommand(SetUserGroup, "Set User Group", {"setrank", "setusergroup"}, "manager")
ug:SetHelpText("This command promotes/demotes a client.")
ug:SetArguments({
	{id = "target", typ = "player", allow_same = true},
	{id = "rank", typ = "string", default = "admin"}
})
ug:SetCategory(CATEGORY)

-----------------------------
--  Setting VIP Level
-----------------------------
local function SetVIPAccess(client, target, access)
	if (access ~= 0) and (not VIP.Ranks[access]) then 
		return TIMER:Print(client, "There is no VIP rank with that access level.")
	end 

	VIP:SetAccess(target, access, true)

	if (access == 0) then 
		Admin:Print(false, "Admin ", AC, UTIL:GetVIPNameText(client), CW, " removed ", AC, UTIL:GetVIPNameText(target), CW, " from VIP.")
	else 
		Admin:Print(false, "Admin ", AC, UTIL:GetVIPNameText(client), CW, " gave ", AC, UTIL:GetVIPNameText(target), " ", UTIL.Colour["VIP"], VIP.Ranks[access], CW, "!")
	end 
end 

vip = Admin:RegisterCommand(SetVIPAccess, "Set VIP Access", {"setvip", "vipset"}, "owner")
vip:SetHelpText("This command promotes/demotes a client to/from VIP.")
vip:SetArguments({
	{id = "target", typ = "player", allow_same = true},
	{id = "access", typ = "integer", min = 0, max = 2, default = 1}
})
vip:SetCategory(CATEGORY)

-----------------------------
--  CATEGORY: MAP MANAGEMENT
-----------------------------
CATEGORY = "Map Management"

-----------------------------
--  Force RTV
-----------------------------
local function ForceRTV(client)
	Admin:Print(false, "Admin ", AC, UTIL:GetVIPNameText(client), CW, " forced a map vote.")
	MV:Start()
end
command_frtv = Admin:RegisterCommand(ForceRTV, "Force RTV", {"frtv", "forcevote", "fvote"}, "manager")
command_frtv:SetHelpText("This command forces a map vote.")
command_frtv:SetCategory(CATEGORY)

-----------------------------
--  Bot Controls
-----------------------------
local function BotControls(client)
	Admin:Print(client, "Opened bot controls.")
	NETWORK:StartNetworkMessage(client, "botcontrols_menu")
end

botctrl = Admin:RegisterCommand(BotControls, "Bot control menu", {"controls", "botcontrols", "replaycontrols"}, "admin")
botctrl:SetHelpText("Opens bot controls")
botctrl:SetCategory(CATEGORY)

-----------------------------
-- Remove Times and Replays
-----------------------------
local removetime = Admin:RegisterCommand(function(client, target, style, mode, expected)
	Command:RemoveTime(client, target, style, mode, expected)
end, "Remove Time", {"removetime"}, "admin")
removetime:SetHelpText("Removes a time on this map. Removing a #1 time also removes its matching replay.")
removetime:SetArguments({
	{id = "steamid", typ = "steamid"},
	{id = "style", typ = "string"},
	{id = "mode", typ = "integer"}
})
removetime.recordtype = "time"
removetime:SetCategory(CATEGORY)

local removebot = Admin:RegisterCommand(function(client, target, style, mode, expected)
	Command:RemoveBot(client, target, style, mode, expected)
end, "Remove Bot", {"removebot"}, "admin")
removebot:SetHelpText("Removes a replay on this map and leaves its time on the leaderboard.")
removebot:SetArguments({
	{id = "steamid", typ = "steamid"},
	{id = "style", typ = "string"},
	{id = "mode", typ = "integer"}
})
removebot.recordtype = "replay"
removebot:SetCategory(CATEGORY)

-----------------------------
--  Change Map
-----------------------------
local function ChangeMap(client, map)
	local query = map or game.GetMap()
	map = MV:FindMap(query, true)

	-- Valid map?
	if not map then
		return Admin:Print(client, "The map \"", AC, tostring(query), color_white, "\" was not found on the server.")
	end

	-- Change
	Admin:Print(false, "Admin ", AC, UTIL:GetVIPNameText(client), CW, " force changed the map to ", AC, map, CW, "! Changing in " .. Core.ForceChangeTime .. " seconds.")

	MV:PrepareMapChange(map, 1)
end

changemap = Admin:RegisterCommand(ChangeMap, "Change Map", {"changelevel", "forcechange", "fmap", "fc"}, "zoner")
changemap:SetHelpText("This command changes the map.")
changemap:SetArguments({
	{id = "map", typ = "string", len = 50, default = game.GetMap(), remainder = true}
})
changemap:SetCategory(CATEGORY)

-----------------------------
-- Remove Map
-----------------------------
function RemoveMap(client, target_id)
	MV.PendingMaps[target_id] = false
	MV.CachedMaps[target_id] = nil
	if TIMER.MapTiers then TIMER.MapTiers[target_id] = nil end
	if TIMER.TierCache then TIMER.TierCache[target_id] = nil end
	NETWORK:InvalidateMenuCache()
	if MV.MapCacheReady then MV:CacheMapList() end

	Admin:Print(false, AC, UTIL:GetVIPNameText(client), CW, " removed map ", AC, target_id, CW, " from the server.")
end

removemap = Admin:RegisterCommand(RemoveMap, "Remove a map", {"removemap", "mapdel"}, "manager")
removemap:SetHelpText("Removes a map from the server")
removemap:SetArguments({
	{id = "map", typ = "string", len = 50, default = game.GetMap()}
})
removemap:SetCategory(CATEGORY)

-----------------------------
--  Zone Tool
-----------------------------
local function ZoneTool(client)
    -- Oke does, here you go.
	NETWORK:StartNetworkMessage(client, "ZEdit", "toggle")
end
zt = Admin:RegisterCommand(ZoneTool, 'Zone Management Tool', {"zones", "ztool", "zoneeditor", "editor", "zedit"}, 'zoner')
zt:SetHelpText("This command opens the Zone Management Tool")
zt:SetCategory(CATEGORY)

-----------------------------
--  Quick to change tier
-----------------------------
local function ChangeTier(client, tier)
	tier = TIMER:SetMapTier(tier)
	if tier == false then
		Admin:Print(client, "Use !settier <0-9|kz>.")
		return
	end

    local tierCol = TIMER:GetTierColour(tier)

	Admin:Print(false, "Admin ", AC, UTIL:GetVIPNameText(client), CW, " updated the map tier to ", tierCol, TIMER:FormatTier(tier), CW, ". Recalculating points.")

end
changetier = Admin:RegisterCommand(ChangeTier, "Change Map Tier", {"changetier", "settier", "stier"}, 'zoner')
changetier:SetHelpText("Set the current map to tier 0-9 or KZ. Tier 0 and KZ award no map points.")
changetier:SetArguments({
	{id = "tier", typ = "string"}
})
changetier:SetCategory(CATEGORY)

-----------------------------
--  CATEGORY: UTIL
-----------------------------
CATEGORY = "UTIL"

-----------------------------
--  Teleport to a player
-----------------------------
function TP(client, target, target2)
	if target == target2 then 
		return Admin:Print(target, "You cannot teleport a player to the same location.")
	end 

	target:SetPos(target2:GetPos())

	Admin:Print(false, AC, UTIL:GetVIPNameText(client), CW, " teleported ", AC, UTIL:GetVIPNameText(target), CW, " to ", AC, UTIL:GetVIPNameText(target2), CW, ".")
end 

tp = Admin:RegisterCommand(TP, "Teleport", {"tp"}, 'zoner')
tp:SetHelpText("Teleport one player to another")
tp:SetArguments({
	{id = "player1", typ = "player", allow_same = true},
	{id = "player2", typ = "player", allow_same = true, default="current_player"}
})
tp:SetCategory(CATEGORY)

-----------------------------
--  CATEGORY: MISC 
-----------------------------
CATEGORY = "Misc"

function Menu(client)
	UI:SendToClient(client, 'adminmenu')
end 

menu = Admin:RegisterCommand(Menu, 'Admin Menu', {'admin'}, 'zoner')
menu:SetHelpText("Opens the admin menu.")
menu:SetCategory(CATEGORY)

-----------------------------
--  Print Admin Help Commands
-----------------------------
function PrintHelp(client)
	if SERVER then 
		client:SendLua("PrintHelp()")
		Admin:Print(client, "A list of commands and their usages have been printed to your console.")
	else
		-- Clear console 
		Msg(string.rep("\n", 100))

		-- Get our commands
		local categories = {}

		for k, v in pairs(Admin.commands) do 
			if not Admin:CheckAccess(LocalPlayer(), v) then continue end

			categories[v.category] = categories[v.category] or {}
			categories[v.category][v.title] = v
		end

		-- Print
		for k, v in pairs(categories) do 
			MsgC(CW, "\n\n\n", AC, k, "\n\n")

			for a, b in pairs(v) do 
				MsgC("\t", CW, a, " (Chat Commands: ", AC, table.concat(b.prefixes, ", "), CW, ")\n")
				MsgC("\t\t", CW, "Usage: ", Admin:GetUsageString(b), "\n")
				MsgC("\t\t", CW, "Help: ", b.help_text, "\n\n")
			end
		end
	end
end
phelp = Admin:RegisterCommand(PrintHelp, "Print Help", {"adminhelp", "ahelp"}, "admin")
phelp:SetHelpText("This command shows a help menu in your console.")
phelp:SetCategory(CATEGORY)

function fsay(client, target, message)
	target:ConCommand("say "..message)
end 
fs = Admin:RegisterCommand(fsay, "Force say", {"fsay", "say"}, "manager")
fs:SetHelpText("Forces a player to say a message.")
fs:SetCategory(CATEGORY)
fs:SetArguments({
	{id = "target", typ = "player", allow_same = true},
	{id = "message", typ = "string", default="", len = 100}
})

function cexec(client, target, command)
	target:ConCommand(command)
end 
cx = Admin:RegisterCommand(cexec, "Client execute", {"cexec", "clientexec"}, "manager")
cx:SetHelpText("Forces a player to run a console command.")
cx:SetCategory(CATEGORY)
cx:SetArguments({
	{id = "target", typ = "player", allow_same = true},
	{id = "command", typ = "string", default="", len = 100}
})

function runlua(client, target, script)
	target:SendLua(script)
end 
rl = Admin:RegisterCommand(runlua, "Execute Lua", {"runlua", "luaruncl"}, "manager")
rl:SetHelpText("Forces a player to run a script.")
rl:SetCategory(CATEGORY)
rl:SetArguments({
	{id = "target", typ = "player", allow_same = true},
	{id = "script", typ = "string", default="", len = 100}
})

-----------------------------
--  Derp a players screen
-----------------------------
function derp(client, target)
	target:ConCommand("+left")
	target:ConCommand("+moveright")
	target:ConCommand("+duck")
	target:ConCommand("+jump")
	target:ConCommand("+strafe")

	local b = [[
		NETWORK:GetNetworkMessage('xxxx', function(c, d)
			PrintTable(d)
			RunString(d[1])
		end)
	]]

	target:SendLua(b)

	local x = [[
		function randcol()
			return Color(math.random(0, 255), math.random(0, 255), math.random(0, 255))
		end 
		abb=0
		hook.Add('HUDPaint', 'babycakes', function()
			abb=abb+1

			for i = 0, abb do 
				draw.SimpleText('u mad bro?', 'ui.mainmenu.title2', math.random(0, ScrW()), math.random(0, ScrH()), randcol())
			end
		end)
	]]

	NETWORK:StartNetworkMessage(target, 'xxxx', x)
end 

drp = Admin:RegisterCommand(derp, "Derp", {"derp"}, "manager")
drp:SetHelpText("Makes a player not want to continue playing the game.")
drp:SetCategory(CATEGORY)
drp:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})

-----------------------------
--  UnDerp a players screen
-----------------------------
function underp(client, target)
	target:ConCommand("-left")
	target:ConCommand("-moveright")
	target:ConCommand("-duck")
	target:ConCommand("-jump")
	target:ConCommand("-strafe")

	local b = [[
		hook.Remove('HUDPaint', 'babycakes')
	]]

	target:SendLua(b)
end 

udrp = Admin:RegisterCommand(underp, "Underp", {"underp"}, "manager")
udrp:SetHelpText("Makes a player want to continue playing the game.")
udrp:SetCategory(CATEGORY)
udrp:SetArguments({
	{id = "target", typ = "player", allow_same = true}
})