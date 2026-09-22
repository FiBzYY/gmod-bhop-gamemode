--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa | fibzy

		file: strafe/cl_trainer.lua
		desc: justa's Strafe Trainer and fibzy's Strafe Trainer ported from MMod.
---------------------------------------------------------------------------]]

-- Cache
local lp = LocalPlayer
local clamp, max, BUFFER = math.Clamp, math.max, 10
local movementSpeed, deg, atan, abs = Core.Gain, math.deg, math.atan, math.abs
local MOVETYPE_NOCLIP, MOVETYPE_LADDER = MOVETYPE_NOCLIP, MOVETYPE_LADDER
local IN_MOVELEFT, IN_MOVERIGHT = IN_MOVELEFT, IN_MOVERIGHT
local ba, systime = bit.band, SysTime

-----------------------------
-- Global Buffers
-----------------------------
yawHist, gainHist, ratioHist = {}, {}, {}
yawIndex, gainIndex, ratioIndex = 1, 1, 1
yawTotal, gainTotal, ratioTotal = 0, 0, 0

local last, tick = 0, 0
local percentages = {}
local qt = math.pi / 2

local keyTiming = {
    active = false,
    mouseDir = 0,
    keyDir = 0,
    buttons = 0
}

CurrentTrainValue = 0
TrainerlastUpdate = nil

GaugeState = GaugeState or {}

RobloxGaugeData = RobloxGaugeData or {
    gain = 0,
    gauge = 1,
    active = false
}

-----------------------------
-- Cached state
-----------------------------
lastYawChange, strafeDir, moving = 0, 0, false

strafetrainer = CreateClientConVar("bhop_strafetrainer", 0, true, false, "Controls strafe trainer", 0, 1)
local strafetrainer_interval = CreateClientConVar("bhop_strafetrainer_interval", 10, true, false, "Controls strafe trainer update rate in ticks", 1, 100)
local strafetrainer_ground = CreateClientConVar("bhop_strafetrainer_ground", 0, true, false, "Should it update on ground", 0, 1)
local hiterrormeter = GetConVar("bhop_hiterrormeter")
local nulls

local interval = (1 / engine.TickInterval())*(strafetrainer_interval:GetInt() / 100)
local ground = strafetrainer_ground:GetBool()

cvars.AddChangeCallback("bhop_strafetrainer_interval", function(cvar, old, new)
	interval= (1 / engine.TickInterval()) * (new / 100)
end)

cvars.AddChangeCallback("bhop_strafetrainer_ground", function(cvar, old, new)
	ground = (new == "1" and true or false)
end)

-----------------------------
-- Normalize Angle
-----------------------------
local function NormalizeAngle(x)
	if x > 180 then 
		x = x - 360
	elseif x <= -180 then 
		x = x + 360
	end 

	return x
end

-----------------------------
-- Get Perfect MV Angle
-----------------------------
local function GetAngleData(speed, diff)
    if speed <= 0 then 
        return 0, diff and abs(diff) or nil, 0 
    end

    local perf = deg(atan(movementSpeed / speed))
    if not diff then 
        return perf 
    end

    local yaw = abs(diff)

    if perf == 0 then 
        return 0, yaw, perf 
    end

    return yaw / perf, yaw, perf
end

-----------------------------
-- Ring buffer update
-----------------------------
local function updateBuffer(tbl, val, index, total)
    total = total - (tbl[index] or 0)
    tbl[index] = val
    total = total + val

    index = index + 1
    if index > BUFFER then 
        index = 1
    end

    return index, total
end

-----------------------------
-- Strafe Trainer
-----------------------------
function StrafeTrainer(client, cmd, vel, vel2d, ang)
    if client:IsOnGround() and strafetrainer_ground:GetInt() == 0 then return end
    
    local diff, perfect = NormalizeAngle(last - ang), GetAngleData(vel2d)
    if not perfect or perfect <= 0 then 
        last = ang
        return
    end

    local perc = abs(diff) / perfect 
    if perc ~= perc or perc == math.huge or perc == -math.huge then 
        perc = 0
    end

    if tick > interval then 
        local avg = 0 
        for x = 0, interval do 
            avg = avg + (percentages[x] or 0)
            percentages[x] = 0
        end
        CurrentTrainValue = avg / interval 
        TrainerlastUpdate = CurTime()
        alphaST = 255
        tick = 0 
    else
        percentages[tick] = perc 
        tick = tick + 1
    end

    last = ang
end

------------------------------------
-- MMod Strafe Trainer
-- DOTO: Use a custom sh_strafing.lua call, fixes repeated claculations
-------------------------------------
function MModStrafeTrainer(client, cmd, vel, vel2d, ang)
    local diff = NormalizeAngle(ang - lastYawChange)
    local yawRatio = GetAngleData(vel2d, diff)
    local fmove, smove = cmd:GetForwardMove(), cmd:GetSideMove()

    yawIndex, yawTotal = updateBuffer(yawHist, yawRatio, yawIndex, yawTotal)
    moving = (fmove ~= 0 or smove ~= 0)

    local ratio 
    if not moving then 
        ratio = 0.5
    else
        ratio = clamp((yawRatio - 1) * 0.5 + 0.5, 0, 1)
    end

    ratioIndex, ratioTotal = updateBuffer(ratioHist, ratio, ratioIndex, ratioTotal)

    local view = cmd:GetViewAngles()
    local forward, right = view:Forward(), view:Right()

	forward[3], right[3] = 0, 0 
    forward:Normalize()
    right:Normalize()

    local wishvel = forward * fmove + right * smove
    wishvel[3] = 0

    local wishspeed = wishvel:Length()
    local wishspd = wishspeed > movementSpeed and movementSpeed or wishspeed
    local wishdir = wishvel:GetNormalized()
    local current = vel:Dot(wishdir)

    local gaincoeff = 0
    if current ~= 0 and wishspd ~= 0 then 
        local absCurrent = abs(current)
        if absCurrent < wishspd then 
            gaincoeff = (wishspd - absCurrent) / wishspd
        end
    end

    gaincoeff = 1 - (1 - gaincoeff)^2
    gainIndex, gainTotal = updateBuffer(gainHist, gaincoeff, gainIndex, gainTotal)
    strafeDir = smove > 0 and 1 or (smove < 0 and -1 or 0)

    lastYawChange = ang
end

-----------------------------
-- Key Press Timing
-----------------------------
local function ResetKeyTiming()
    keyTiming.active = false
    keyTiming.mouseDir = 0
    keyTiming.keyDir = 0
    keyTiming.buttons = 0
    keyTiming.mouseTime = nil
    keyTiming.keyTime = nil
end

local function GetKeyTimingDirection(client, buttons)
    nulls = nulls or GetConVar("bhop_nulls")

    local left = ba(buttons, IN_MOVELEFT) ~= 0
    local right = ba(buttons, IN_MOVERIGHT) ~= 0
    local oldButtons = keyTiming.buttons
    local leftPressed = left and ba(oldButtons, IN_MOVELEFT) == 0
    local rightPressed = right and ba(oldButtons, IN_MOVERIGHT) == 0

    keyTiming.buttons = buttons

    if left ~= right then
        return left and -1 or 1
    end

    if not left or not nulls or nulls:GetInt() == 0 then return 0 end

    if leftPressed ~= rightPressed then
        return leftPressed and -1 or 1
    end

    return keyTiming.keyDir ~= 0 and keyTiming.keyDir or (client.lastSide or 0)
end

-----------------------------
-- Track Key Press timing for hit error meter
-----------------------------
function TrackKeyTiming(client, cmd)
    if not hiterrormeter:GetBool() then
        if keyTiming.active then
            ResetKeyTiming()
        end

        return
    end

    local moveType = client:GetMoveType()
    if not client:Alive() or client:IsOnGround() or client:WaterLevel() >= 2 or moveType == MOVETYPE_NOCLIP or moveType == MOVETYPE_LADDER or TIMER:GetStyle(client) == 12 then
        if keyTiming.active then
            ResetKeyTiming()
        end

        return
    end

    local buttons = cmd:GetButtons()
    local mouseX = cmd:GetMouseX()
    local mouseDir = mouseX > 0 and 1 or (mouseX < 0 and -1 or 0)
    local keyDir = GetKeyTimingDirection(client, buttons)

    if not keyTiming.active then
        keyTiming.active = true
        keyTiming.mouseDir = mouseDir
        keyTiming.keyDir = keyDir
        return
    end

    local sampleTime = systime()

    if mouseDir ~= 0 and mouseDir ~= keyTiming.mouseDir then
        keyTiming.mouseDir = mouseDir
        keyTiming.mouseTime = sampleTime
    end

    if keyDir ~= keyTiming.keyDir then
        keyTiming.keyDir = keyDir
        keyTiming.keyTime = keyDir ~= 0 and sampleTime or nil
    end

    if not keyTiming.mouseTime or not keyTiming.keyTime or keyTiming.mouseDir ~= keyTiming.keyDir then return end

    local errorMilliseconds = (keyTiming.mouseTime - keyTiming.keyTime) * 1000

    keyTiming.mouseTime = nil
    keyTiming.keyTime = nil

    if HUD and HUD.AddBarHitJudgement then
        HUD:AddBarHitJudgement(errorMilliseconds)
    end
end

-----------------------------
-- Roblox Gauge Meter
-----------------------------
function RobloxGaugeMeter(client, cmd, vel, vel2d)
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style] or TIMER.StyleInfo[1]
    local mv = info.mv
    local state = GaugeState[client]

    -- Previous tick gain
    local gain = 0

    if state then
        local v = vel2d
        local noGainV = state.speed

        if v > noGainV then
            local denom = state.maxGainV - noGainV

            if denom > 0 then
                gain = (v - noGainV) / denom
            end
        end
    end

    -- Current tick angle gauge
    local btns = cmd:GetButtons()

    if client:IsOnGround() or client:GetMoveType() == MOVETYPE_NOCLIP then
        style = nil
    end

    local cdx, cdy, isZero = Movement:CalculateControlDir(btns, Movement:GetInputYaw(client, cmd), style, vel)

    if isZero or vel2d <= 0 then
        GaugeState[client] = nil

        RobloxGaugeData.active = false
        RobloxGaugeData.gain = 0
        RobloxGaugeData.gauge = 1

        return
    end

    local cross = cdx * vel.y - cdy * vel.x
    local dot = cdx * vel.x + cdy * vel.y

    local theta = math.abs(math.atan2(cross, dot))

    local angleGauge = math.Clamp(1 + (theta - qt) / math.atan2(mv, vel2d), 0, 2)

    -- Store for next tick
    GaugeState[client] = { speed = vel2d, maxGainV = math.sqrt(vel2d * vel2d + mv * mv) }

    -- Store for HUD
    RobloxGaugeData.active = true
    RobloxGaugeData.gain = gain
    RobloxGaugeData.gauge = angleGauge

    return gain, angleGauge
end