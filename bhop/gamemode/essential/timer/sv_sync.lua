--[[------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: modules/strafe/sv_sync.lua
		desc: Module for sync status
---------------------------------------------------------------------------]]

-- Sync Tables
TIMER.SyncMonitored = TIMER.SyncMonitored or {} 
TIMER.SyncTick = TIMER.SyncTick or {} 
TIMER.SyncA = TIMER.SyncA or {}
TIMER.SyncB = TIMER.SyncB or {} 
TIMER.SyncAngles = TIMER.SyncAngles or {}

-- Default HUD update interval in seconds
local UPDATE_RATE = 2
local MIN_UPDATE_RATE, MAX_UPDATE_RATE = 0.1, 10

-- Cache
local Iv, mround, floor = IsValid, math.Round, math.floor 
local mx, fl = math.max, math.floor
local ct = CurTime

-----------------------------
-- Start Monitoring a Player
-----------------------------
function TIMER:Monitor(client, reset)
	if not Iv(client) then return end 

	self.SyncMonitored[client] = true 

	if not client.syncrate then
		local rate = tonumber(client:GetPData("jcs_sync_rate", UPDATE_RATE))
		client.syncrate = rate and rate >= MIN_UPDATE_RATE and rate <= MAX_UPDATE_RATE and rate or UPDATE_RATE
	end

	-- Only fully reset when wanted
	if reset then 
		self.SyncTick[client] = 0
		self.SyncA[client] = 0
		self.SyncB[client] = 0
		self.SyncAngles[client] = client:EyeAngles()[2]

		client.strafes = 0
		client.strafesjump = 0
		client.lastkey = 0
	end
end

-----------------------------
-- Reset Sync Stats
-----------------------------
function TIMER:ResetStatistics(client)
	if not Iv(client) then return end 

	self.SyncTick[client] = 0 
	self.SyncA[client] = 0 
	self.SyncB[client] = 0 
	self.SyncAngles[client] = client:EyeAngles()[2]

	client.strafes = 0 
	client.strafesjump = 0 
	client.lastkey = 0 

	-- Resets must reach watchers immediately, outside the HUD update interval.
	self:SendSyncData(client, nil, true)
end

-----------------------------
-- Remove Player Data
-----------------------------
function TIMER:RemovePlayer(client) 
	self.SyncMonitored[client] = nil 
	self.SyncTick[client] = nil 
	self.SyncA[client] = nil 
	self.SyncB[client] = nil 
	self.SyncAngles[client] = nil 
	client.syncnext = nil
	client.strafetarget = nil
	client.strafecount = nil
end

-----------------------------
-- Get Finishing Sync
-----------------------------
function TIMER:GetFinishingSync(client)
	return self:GetSync(client)
end

-----------------------------
-- Toggle Sync State
-----------------------------
function TIMER:ToggleSyncState(client)
	if not self.SyncMonitored[client] then
		TIMER:Monitor(client, true)
	end

	client.SyncDisplay = not client.SyncDisplay and "" or nil

	local target = client
	local mode = client.SpectateType and self.Modes and self.Modes[client.SpectateType] or client:GetObserverMode()
	if mode == OBS_MODE_IN_EYE or mode == OBS_MODE_CHASE then
		target = Iv(client.SpectateTarget) and client.SpectateTarget or client:GetObserverTarget()
	end

	self:SendSyncData(target, client, not client.SyncDisplay)

	TIMER:Print(client, L(client.SyncDisplay and "sync_display_enabled" or "sync_display_disabled", client))
end

-----------------------------
-- Sync Send Networking
-----------------------------
function TIMER:SendSyncData(client, recipients, clear)
	if not Iv(client) then return end

	local isReplay = client:IsBot() and BOT and BOT.BotPlayer and BOT.BotPlayer[client] ~= nil
	local syncA = isReplay and 0 or tonumber(self.SyncA[client]) or 0
	local syncB = isReplay and 0 or tonumber(self.SyncB[client]) or 0
	local sync = isReplay and (tonumber(client.sync) or 0) or self:GetSync(client)

	if clear then
		syncA, syncB, sync = 0, 0, 0
	end

	if recipients ~= nil then
		if istable(recipients) and #recipients == 0 then return end

		NETWORK:StartNetworkMessage(recipients, "Sync", client, syncA, syncB, sync)
		return
	end

	if not isReplay and (client.SyncDisplay or clear) then
		NETWORK:StartNetworkMessage(client, "Sync", client, syncA, syncB, sync)
	end

	local watchers = {}
	for _, spectator in ipairs(player.GetHumans()) do
		if spectator == client then continue end
		if not spectator.SyncDisplay and not clear then continue end

		local mode = spectator.SpectateType and self.Modes and self.Modes[spectator.SpectateType] or spectator:GetObserverMode()
		local watching = spectator:GetObserverTarget() == client or spectator.SpectateTarget == client

		if watching and (mode == OBS_MODE_IN_EYE or mode == OBS_MODE_CHASE) then
			watchers[#watchers + 1] = spectator
		end
	end

	if #watchers > 0 then
		NETWORK:StartNetworkMessage(watchers, "Sync", client, syncA, syncB, sync)
	end
end

-----------------------------
-- Get Sync State
-----------------------------
function TIMER:GetSyncState(client)
	if not Iv(client) or not self.SyncMonitored[client] then return end

	return {
		tick = tonumber(self.SyncTick[client]) or 0,
		a = tonumber(self.SyncA[client]) or 0,
		b = tonumber(self.SyncB[client]) or 0,
		angle = tonumber(self.SyncAngles[client]) or client:EyeAngles()[2],
		strafes = tonumber(client.strafes) or 0,
		strafesjump = tonumber(client.strafesjump) or 0,
		lastdir = tonumber(client.lastdir) or 0,
		jumpTick = tonumber(client.jSyncTick) or 0,
		jumpA = tonumber(client.jSyncA) or 0,
		jumpB = tonumber(client.jSyncB) or 0
	}
end

-----------------------------
-- Set Sync State
-----------------------------
function TIMER:SetSyncState(client, state)
	if not Iv(client) or not istable(state) or not self.SyncMonitored[client] then return false end

	self.SyncTick[client] = mx(fl(tonumber(state.tick) or 0), 0)
	self.SyncA[client] = mx(fl(tonumber(state.a) or 0), 0)
	self.SyncB[client] = mx(fl(tonumber(state.b) or 0), 0)
	self.SyncAngles[client] = tonumber(state.angle) or client:EyeAngles()[2]

	client.strafes = mx(fl(tonumber(state.strafes) or 0), 0)
	client.strafesjump = mx(fl(tonumber(state.strafesjump) or 0), 0)
	client.lastdir = tonumber(state.lastdir) or 0
	client.jSyncTick = mx(fl(tonumber(state.jumpTick) or 0), 0)
	client.jSyncA = mx(fl(tonumber(state.jumpA) or 0), 0)
	client.jSyncB = mx(fl(tonumber(state.jumpB) or 0), 0)

	-- Movement:Sync consumes this so the synthetic teleport sample does not
	-- immediately alter the state that was just restored.
	client.segmentSyncRewound = true

	self:SendSyncData(client)

	return true
end

-----------------------------
-- Sync Update Time
-----------------------------
-- Remove old distributors when this file is refreshed on a running server.
timer.Remove("SyncDistribute")
hook.Remove("SetupMove", "SyncDistribute")

function TIMER:UpdateSync(client)
	if client:IsBot() or client.loadpending then return end

	local target = client
	local mode = client.SpectateType and self.Modes and self.Modes[client.SpectateType] or client:GetObserverMode()
	if mode == OBS_MODE_IN_EYE or mode == OBS_MODE_CHASE then
		target = Iv(client.SpectateTarget) and client.SpectateTarget or client:GetObserverTarget()
	end

	if not Iv(target) or not target:IsPlayer() then return end

	-- Counts update on change, including resets, replay rewinds and target switches.
	local strafes = tonumber(target.strafes) or 0
	if client.strafetarget ~= target or client.strafecount ~= strafes then
		NETWORK:StartNetworkMessage(client, "UpdateSingleVar", target, "strafes", strafes)
		client.strafetarget = target
		client.strafecount = strafes
	end

	local now = ct()
	if client.syncnext and now < client.syncnext then return end

	client.syncnext = now + (client.syncrate or UPDATE_RATE)

	local isReplay = target:IsBot() and BOT and BOT.BotPlayer and BOT.BotPlayer[target] ~= nil
	if not client.SyncDisplay or (not isReplay and not self.SyncMonitored[target]) then return end

	-- Only HUD delivery is rate limited; movement counters and finishing stats stay live.
	self:SendSyncData(target, client)
end

-----------------------------
-- Player Sync Update Interval
-----------------------------
function TIMER:SetSyncRate(client, rate)
	if not Iv(client) or client:IsBot() then return end

	rate = tonumber(rate)
	if not rate or rate ~= rate or rate < MIN_UPDATE_RATE or rate > MAX_UPDATE_RATE then
		self:Print(client, "Usage: !syncrate <seconds> or bhop_sync_rate <seconds> (0.1 to 10, default 2). Current: " .. (client.syncrate or UPDATE_RATE) .. " seconds.")
		return
	end

	if client.syncrate ~= rate then
		client.syncrate = rate
		client.syncnext = ct() + rate
		client:SetPData("jcs_sync_rate", rate)
	end

	self:Print(client, "Sync HUD updates every " .. rate .. " seconds.")
end

concommand.Add("bhop_sync_rate", function(client, command, args)
	TIMER:SetSyncRate(client, args[1])
end, nil, "Set your sync HUD update interval in seconds (0.1 to 10, default 2).")

-----------------------------
-- Get Sync Percentage
-----------------------------
function TIMER:GetSyncPercentage(client)
	if SERVER then 
		return self:GetSync(client)
	else
		return client.sync or 0 
	end
end