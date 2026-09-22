--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: essential/movement/sh_stats.lua
		desc: The file that handles all movement stats.
--------------------------------------------------------------------------------------]]

local sqrt, deg, atan, mm, mx = math.sqrt, math.deg, math.atan, math.min, math.max
local mp, ma, Iv = math.pow, math.abs, IsValid
local TickInterval, ba = engine.TickInterval(), bit.band
local IN_JUMP, IN_MOVELEFT, IN_MOVERIGHT, IN_DUCK = 2, 512, 1024, 4

local netIdSpectatorInput = "BhopMonitorInput"

----------------------------------------
-- Strafe Table
----------------------------------------
Strafe = {}

hook.Add("EntityRemoved", "Movement.StrafeCleanup", function(client)
    Strafe[client] = nil
end)

----------------------------------------
-- Normalize Angle
----------------------------------------
local function norm(i) if i > 180 then i = i - 360 elseif i < -180 then i = i + 360 end return i end 

-----------------------------
--  JSS To Percent
-----------------------------
local function JSSToPercent(opti) return mx(1 - ma(opti - 1)) end

-----------------------------
--  Get Optimal Yaw
-----------------------------
local function GetOptimalYaw(speed, mv, diff)
	local yaw = ma(diff)
	local perfectYaw = (speed == 0) and 0 or deg(atan(mv / speed))

	return (perfectYaw == 0) and 0 or yaw / perfectYaw, yaw, perfectYaw
end

function GetStrafe(client)
    Strafe[client] = Strafe[client] or {
        axis = 0,
        dir = 0,
        still = 0,
        buttons = 0,
        last = 0,
        count = 0
    }
    return Strafe[client]
end

-----------------------------
--  Gain + JSS + Stats
-----------------------------
function Movement:Stats(client, data, velocity, velocity2d, onGround, current, wishspd, style, ang, lagged, mv)
    if SERVER and not client:IsBot() then 
        local gaincoeff = 0
        client.tick = (client.tick or 0) + 1

        local gain = mv or 0

        -- Gain Calculation
        if (wishspd ~= 0) and (current < gain) then
            if Core.MovementType == 3 then
                -- Zero projection is full gain when a movement direction exists.
                gaincoeff = mx(0, (wishspd - ma(current)) / wishspd)
            elseif current ~= 0 then
                gaincoeff = (wishspd - ma(current)) / wishspd
            end
            client.rawgain = (client.rawgain or 0) + gaincoeff
        end

		-- Yaw Tracking
		local yaw = ang[2]
		client.LastYaw = client.LastYaw or yaw
		local yawDiff = norm(client.LastYaw - yaw)
		client.LastYaw = yaw

		-- Optimal Yaw Check
		local opti, diffYaw, perfYaw = GetOptimalYaw(velocity2d, mv, yawDiff)

		-- JSS
		client.JSSPct = (client.JSSPct or 0) + JSSToPercent(opti)
		client.JSSAbs = (client.JSSAbs or 0) + opti
		client.JSSTotal = (client.JSSTotal or 0) + 1

		-- Traveled Distance
		local move = velocity * TickInterval * lagged
		client.Trajectory = (client.Trajectory or 0) + move:Length2D()
		client.TraveledDistance = client.TraveledDistance or Vector()
		client.TraveledDistance:Add(move)

		-- Dead-Air Time
		if not client.totalDeadTime then client.totalDeadTime = {} end 
		if not client.strafes then client.strafes = 0 end

        -- Max Height
        local z = data:GetOrigin()[3]
        if z > (client.JumpPeak or 0) then 
            client.JumpPeak = z
        end

		if (opti <= 1 and gaincoeff <= 0.05) then 
			client.tempDead = (client.tempDead or 0) + 1
		else 
			if client.tempDead and client.tempDead > 0 then 
				client.totalDeadTime[client.strafes] = client.tempDead
				client.tempDead = 0
			end
		end
	end
end

-----------------------------
--  Get Strafe Data
-----------------------------
function Movement:GetStrafeData(client)
    local s = GetStrafe(client)

    local btns = self:GetStrafeButtons(client)
    local dir = s.dir or client.strafeDir or 0

    return {
        a = ba(btns, IN_MOVELEFT) > 0,
        d = ba(btns, IN_MOVERIGHT) > 0,
        w = ba(btns, IN_FORWARD) > 0,
        s = ba(btns, IN_BACK) > 0,
        jump = ba(btns, IN_JUMP) > 0,
        duck = ba(btns, IN_DUCK) > 0,
        mouseL = dir < 0,
        mouseR = dir > 0
    }
end

function Movement:GetStrafeButtons(client)
    local s = GetStrafe(client)
    return s.buttons or client.buttons or 0
end

-----------------------------
--  Monitor Input
-----------------------------
function Movement:MonitorInputValues(client, buttons, yaw)
    local s = GetStrafe(client)
    local oldButtons = s.buttons or 0
    local oldDir = s.dir or 0
    local oldKeypresses = client.keypresses or 0
    buttons = tonumber(buttons) or 0

    if SERVER then
        local pressedLeft = ba(buttons, IN_MOVELEFT) > 0 and ba(oldButtons, IN_MOVELEFT) == 0
        local pressedRight = ba(buttons, IN_MOVERIGHT) > 0 and ba(oldButtons, IN_MOVERIGHT) == 0

        if pressedLeft or pressedRight then
            client.keypresses = (client.keypresses or 0) + 1
        end
    end

    s.buttons = buttons

    yaw = tonumber(yaw) or 0
    local diff = norm(yaw - s.axis)
    if diff ~= 0 then 
        s.dir = diff > 0 and -1 or 1
        s.still = 0
    else
        s.still = s.still + 1
        if s.still > 20 then 
            s.dir = 0
        end
    end

    s.axis = yaw

    if SERVER and (s.buttons ~= oldButtons or s.dir ~= oldDir or (client.keypresses or 0) ~= oldKeypresses) then
        self:SendSpectatorInput(client)
    end
end

function Movement:MonitorInput(client, data, cmd, buttons, ang)
    self:MonitorInputValues(client, buttons, ang[2])
end

-- Apply input received for the player currently being observed. This writes
-- into the same cache GetStrafeData already uses, so every HUD can keep
-- requesting data with its existing player argument.
function Movement:SetSpectatorStrafeData(client, buttons, dir, keypresses)
    if not Iv(client) then return end

    local s = GetStrafe(client)
    s.buttons = tonumber(buttons) or 0
    s.dir = math.Clamp(tonumber(dir) or 0, -1, 1)
    s.still = s.dir == 0 and 21 or 0

    if keypresses ~= nil then
        client.keypresses = mx(tonumber(keypresses) or 0, 0)
    end
end

function Movement:ResetSpectatorInput(client, yaw, recipients)
    if not Iv(client) then return end

    local s = GetStrafe(client)
    s.axis = tonumber(yaw) or 0
    s.dir = 0
    s.still = 21
    s.buttons = 0
    s.last = 0
    s.count = 0

    client.buttons = 0
    client.keypresses = 0

    if not SERVER then return end

    if istable(recipients) then
        for _, recipient in ipairs(recipients) do
            self:SendSpectatorInput(client, recipient)
        end
    else
        self:SendSpectatorInput(client, recipients)
    end
end

if CLIENT then
    net.Receive(netIdSpectatorInput, function()
        local target = net.ReadEntity()
        local buttons = net.ReadUInt(32)
        local dir = net.ReadInt(3)
        local keypresses = net.ReadUInt(32)

        if Iv(target) then
            Movement:SetSpectatorStrafeData(target, buttons, dir, keypresses)
        end
    end)
end

-----------------------------
-- Sync Stats
-----------------------------
function Movement:Sync(client, getMoveType, ang, smove, buttons)
    if SERVER and client.segmentSyncRewound then 
        client.segmentSyncRewound = nil

		if TIMER.SyncMonitored[client] then 
			TIMER.SyncAngles[client] = ang[2]
		end

		return
	end

    if SERVER and not client:IsFlagSet(FL_ONGROUND + FL_INWATER) and getMoveType ~= MOVETYPE_LADDER and getMoveType ~= MOVETYPE_NOCLIP and TIMER.SyncMonitored[client] and TIMER.SyncAngles[client] then 
        local diff = norm(ang[2] - TIMER.SyncAngles[client])
        local left = ba(buttons, IN_MOVELEFT) > 0
        local right = ba(buttons, IN_MOVERIGHT) > 0

        local dir = diff > 0 and 1 or (diff < 0 and -1 or 0)

        if dir ~= 0 then
            TIMER.SyncTick[client] = TIMER.SyncTick[client] + 1
            client.jSyncTick = (client.jSyncTick or 0) + 1

            local correctKey = (dir == 1 and left and not right) or (dir == -1 and right and not left)
            local correctMove = (dir == 1 and smove < 0) or (dir == -1 and smove > 0)

            -- Nulls keeps both physical key bits but resolves movement through side speed.
            if left and right then
                correctKey = correctMove
            end

            if correctKey then 
                TIMER.SyncA[client] = TIMER.SyncA[client] + 1
                client.jSyncA = (client.jSyncA or 0) + 1
            end

            if correctMove then
                TIMER.SyncB[client] = TIMER.SyncB[client] + 1
                client.jSyncB = (client.jSyncB or 0) + 1
            end

            if correctKey and dir ~= (client.lastdir or 0) then
                client.strafes = client.strafes + 1
                client.strafesjump = client.strafesjump + 1
            end

            if correctKey then
                client.lastdir = dir
            end
        end

        TIMER.SyncAngles[client] = ang[2]
    end
end
