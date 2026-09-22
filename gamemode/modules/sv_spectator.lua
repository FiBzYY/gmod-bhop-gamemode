--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: Gravious edited by fibzy

		file: modules/sv_spectator.lua
		desc: handles spectating players and bots
---------------------------------------------------------------------------]]

local OBS_MODE_IN_EYE = OBS_MODE_IN_EYE
local OBS_MODE_CHASE = OBS_MODE_CHASE
local OBS_MODE_ROAMING = OBS_MODE_ROAMING
local ipairs = ipairs
local TEAM_SPECTATOR = TEAM_SPECTATOR
local IN_RELOAD = IN_RELOAD
local IN_ATTACK2 = IN_ATTACK2
local IN_ATTACK = IN_ATTACK

-----------------------------
-- Spectator Modes
-----------------------------
TIMER.Modes = {OBS_MODE_IN_EYE, OBS_MODE_CHASE, OBS_MODE_ROAMING}

-----------------------------
-- Cache
-----------------------------
local hook_Add, insert = hook.Add, table.insert 

local function GetSpectateTarget(client)
    if IsValid(client.SpectateTarget) then
        return client.SpectateTarget
    end

    local mode = client:GetObserverMode()
    if mode ~= OBS_MODE_IN_EYE and mode ~= OBS_MODE_CHASE then return end

    local target = client:GetObserverTarget()
    return IsValid(target) and target or nil
end

local function IsWatching(client, target)
    if not IsValid(client) or not IsValid(target) then return false end

    local mode = client.SpectateType and TIMER.Modes[client.SpectateType] or client:GetObserverMode()
    if mode ~= OBS_MODE_IN_EYE and mode ~= OBS_MODE_CHASE then return false end

    return client:GetObserverTarget() == target or client.SpectateTarget == target
end

-----------------------------
-- Spectator Input Networking
-----------------------------
local Iv, mx, clamp = IsValid, math.max, math.Clamp
local netIdSpectatorInput = "BhopMonitorInput"

local function GetInputRecipients(target, recipient)
    if recipient ~= nil then
        if not Iv(recipient) or not recipient:IsPlayer() or recipient:IsBot() or recipient == target then return {} end

        local observerMode = recipient.SpectateType and TIMER.Modes[recipient.SpectateType] or recipient:GetObserverMode()
        local isWatching = observerMode == OBS_MODE_IN_EYE or observerMode == OBS_MODE_CHASE
        local hasTarget = recipient:GetObserverTarget() == target or recipient.SpectateTarget == target

        if isWatching and hasTarget then
            return {recipient}
        end

        return {}
    end

    local recipients = {}
    local watchers = target.Watchers
    if not istable(watchers) then return recipients end

    for _, spectator in ipairs(watchers) do
        if not Iv(spectator) or not spectator:IsPlayer() or spectator:IsBot() or spectator == target then continue end

        local observerMode = spectator.SpectateType and TIMER.Modes[spectator.SpectateType] or spectator:GetObserverMode()
        local isWatching = observerMode == OBS_MODE_IN_EYE or observerMode == OBS_MODE_CHASE
        local hasTarget = spectator:GetObserverTarget() == target or spectator.SpectateTarget == target

        if isWatching and hasTarget then
            recipients[#recipients + 1] = spectator
        end
    end

    return recipients
end

-- Send only when SetupMove changes the tracked state. Passing a recipient
-- forces an initial snapshot when that player starts observing the target.
function Movement:SendSpectatorInput(target, recipient)
    if not Iv(target) or not target:IsPlayer() then return end

    local recipients = GetInputRecipients(target, recipient)
    if #recipients == 0 then return end

    local s = GetStrafe(target)
    net.Start(netIdSpectatorInput)
    net.WriteEntity(target)
    net.WriteUInt(mx(tonumber(s.buttons) or 0, 0), 32)
    net.WriteInt(clamp(tonumber(s.dir) or 0, -1, 1), 3)
    net.WriteUInt(mx(tonumber(target.keypresses) or 0, 0), 32)
    net.Send(recipients)
end

-----------------------------
-- Get list of alive players
-----------------------------
function TIMER:GetAlive()
    local list = {}
    for _, v in ipairs(player.GetAll()) do 
        if v:Team() == 1 and v:Alive() then 
            insert(list, v)
        end
    end

    return list
end

-----------------------------
-- Key inputs for spectating
-----------------------------
function TIMER:OnPlayerKeyPress(client, key)
    if not IsValid(client) or client:IsBot() or client:Team() ~= TEAM_SPECTATOR then return end 

    client.SpectateID = client.SpectateID or 1
    client.SpectateType = client.SpectateType or 1

    local alive = TIMER:GetAlive()

    if key == IN_ATTACK then 
        client.SpectateType = 1
        TIMER:Mode(client)
        TIMER:ChangeTarget(client, alive, true)
    elseif key == IN_ATTACK2 then 
        client.SpectateType = 1
        TIMER:Mode(client)
        TIMER:ChangeTarget(client, alive, false)
    elseif key == IN_RELOAD then 
        if #alive == 0 then
            client.SpectateType = #TIMER.Modes
        else
            local isRoaming = client.SpectateType == #TIMER.Modes
            client.SpectateType = (client.SpectateType % #TIMER.Modes) + 1
            TIMER:Mode(client, nil, isRoaming)
        end
    end
end

-----------------------------
-- Change Observer Target
-----------------------------
function TIMER:ChangeTarget(client, list, forward)
	if not IsValid(client) then return false end

	local previous = GetSpectateTarget(client)
	local count = #list

	if count == 0 then
		if IsValid(previous) then
			self:NotifyWatchers(previous, client)
		end

		client.SpectateType = #self.Modes
		client:Spectate(self.Modes[client.SpectateType])
		client:SpectateEntity(NULL)
		client.SpectateTarget = nil
		return false
	end

	local index
	for i = 1, count do
		if list[i] == previous then
			index = i
			break
		end
	end

	if index then
		index = forward and index + 1 or index - 1
	else
		index = client.SpectateID or 1
		if not forward then index = index - 1 end
	end

	if index > count then
		index = 1
	elseif index < 1 then
		index = count
	end

	for _ = 1, count do
		local target = list[index]
		if IsValid(target) then
			client.SpectateID = index
			client:SpectateEntity(target)
			self:Checks(client, previous, target)
			return true
		end

		index = forward and index + 1 or index - 1
		if index > count then index = 1 end
		if index < 1 then index = count end
	end

	return false
end

-----------------------------
-- Set Spectator Mode
-----------------------------
function TIMER:Mode(client, _, forceCheck)
    if not IsValid(client) or not self.Modes[client.SpectateType] then return end 

    local previous = GetSpectateTarget(client)

    if client:Team() ~= TEAM_SPECTATOR then 
        client:SetTeam(TEAM_SPECTATOR)
    end

    client:Spectate(self.Modes[client.SpectateType])

    -- Noclip cleanup must not restore a solid hull while observing a player.
    client.customNoclip = nil
    client:SetNotSolid(true)

    if client.SpectateType == #self.Modes or forceCheck then 
        self:Checks(client, previous)
    end
end

-----------------------------
-- End Spectating Someone
-----------------------------
function TIMER:End(client, watching)
	if not IsValid(client) then return end

	watching = IsValid(watching) and watching or GetSpectateTarget(client)
	if IsValid(watching) then
		self:NotifyWatchers(watching, client)
	end

	client.SpectateTarget = nil
end

-----------------------------
-- Stop Spectating
-----------------------------
function TIMER:StopSpectate(client, watching)
	if not IsValid(client) then return end

	local previous = IsValid(watching) and watching or GetSpectateTarget(client)
	if IsValid(previous) then
		self:NotifyWatchers(previous, client)
	end

	self:FixSpectators(client)

	client:UnSpectate()

	client.SpectatorList = {}
	client.Watchers = {}
	client.SpectateTarget = nil
	client.SpectateID = nil
	client.SpectateType = nil

	NETWORK:StartNetworkMessage(false, "SpectatorList", client, {})
end

-----------------------------
-- Toggle Spectating
-----------------------------
function TIMER:ToggleSpectate(client)
    if not IsValid(client) then return end

    local previous = GetSpectateTarget(client)
    local list = self:GetAlive()

    -- Try to prioritize spectating Replay first
    local replayTarget, replayID
    for id, v in ipairs(list) do 
        if v:IsBot() then
            replayTarget = v
            replayID = id
            break
        end
    end

    if #list == 0 then 
        client.SpectateType = #self.Modes
        self:Mode(client, true)
        return
    end

    client.SpectateType = 1
    client.SpectateID = replayID or client.SpectateID or 1
    if not IsValid(list[client.SpectateID]) then client.SpectateID = 1 end

    self:Mode(client)
    local target = replayTarget or list[client.SpectateID]
    client:SpectateEntity(target)

    self:Checks(client, previous, target)
end

-----------------------------
-- Spectate by SteamID or BOT
-----------------------------
function TIMER:NewById(client, steam, mode, name)
    local list = self:GetAlive() 
    local target = nil

    for id, ent in ipairs(list) do 
        if (steam == "NULL" and ent:IsBot() and name == ent:Name()) or (ent:SteamID() == steam) then
            -- Block spectating yourself
            if ent == client then
                return TIMER:Print(client, "You cannot spectate yourself.")
            end

            target = ent
            client.SpectateID = id
            break
        end
    end

    if not IsValid(target) then 
        return TIMER:Print(client, "The person you're trying to spectate isn't in the server.")
    end

    local previous = GetSpectateTarget(client)
    client.SpectateType = 1
    self:Mode(client)
    client:SpectateEntity(target)

    self:Checks(client, previous, target)
end

-----------------------------
-- Check and sync watcher notifications
-----------------------------
function TIMER:Checks(client, previous, intended)
    if not IsValid(client) then return end

    previous = IsValid(previous) and previous or GetSpectateTarget(client)

    local current = intended
    if not IsValid(current) then
        current = IsWatching(client, client.SpectateTarget) and client.SpectateTarget or client:GetObserverTarget()
        if not IsWatching(client, current) then
            current = nil
        end
    end

    if IsValid(previous) and previous ~= current then 
        self:NotifyWatchers(previous, client)
    end

    if IsValid(current) then 
        client.SpectateTarget = current

        if current:IsBot() then 
            self:NotifyBot(current)
        else
            self:Notify(current, client)
        end

        NETWORK:StartNetworkMessage(client, "UpdateMultiVar", current, {"speed", "status"}, {1, false})

        -- Change-only input updates may not fire immediately after switching
        -- targets, so seed the new spectator with the current cached state.
        Movement:SendSpectatorInput(current, client)

        if current:IsBot() and BOT then
            if BOT.SendReplayTimer then
                BOT:SendReplayTimer(current, client)
            end

            if BOT.SendReplayJumps then
                BOT:SendReplayJumps(current, client)
                TIMER:SendSyncData(current, client)
            end
        end
    else
        client.SpectateTarget = nil
    end
end

-----------------------------
-- Notify a player being spectated
-----------------------------
function TIMER:Notify(target)
    self:NotifyWatchers(target)
end

-----------------------------
-- Notify a Bot
-----------------------------
function TIMER:NotifyBot(bot)
    self:NotifyWatchers(bot)
end

-----------------------------
-- Sync Timer when someone restarts
-----------------------------
function TIMER:PlayerRestart(client)
    if not IsValid(client) then return end
    self:NotifyWatchers(client)
end

-----------------------------
-- Notify all watchers of a player
-----------------------------
function TIMER:NotifyWatchers(client, ending)
    if not IsValid(client) then return end

    local watchers, visible = {}, {}

    for _, spectator in ipairs(player.GetHumans()) do
        if IsValid(ending) and spectator == ending then continue end
        if not IsWatching(spectator, client) then continue end

        insert(watchers, spectator)

        if not spectator:GetNWBool("IncognitoSpectate", false) then
            insert(visible, spectator)
        end
    end

    client.Watchers = watchers
    client.SpectatorList = visible

    NETWORK:StartNetworkMessage(false, "SpectatorList", client, visible)
end

function TIMER:FixSpectators(target)
    if not IsValid(target) then return end

    local alive, list = self:GetAlive(), {}
    for i = 1, #alive do
        if alive[i] ~= target then
            insert(list, alive[i])
        end
    end

    for _, client in ipairs(player.GetHumans()) do
        if client == target then continue end

        local watching = GetSpectateTarget(client)
        if watching ~= target then continue end

        if #list > 0 then
            client.SpectateType = 1
            client:Spectate(self.Modes[client.SpectateType])
            self:ChangeTarget(client, list, true)
        else
            client.SpectateType = #self.Modes
            client:Spectate(self.Modes[client.SpectateType])
            client:SpectateEntity(NULL)
            client.SpectateTarget = nil
            self:NotifyWatchers(target, client)
        end
    end

    self:NotifyWatchers(target)
end
