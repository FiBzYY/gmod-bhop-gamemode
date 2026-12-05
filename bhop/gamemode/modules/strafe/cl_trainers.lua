--[[------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: strafe/cl_trainers.lua
		desc: main tracking for all types of trainers
---------------------------------------------------------------------------]]

-- Cache
local lp = LocalPlayer
local clamp, max, BUFFER = math.Clamp, math.max, 10
local movementSpeed, deg, atan, abs = Movement.Gain, math.deg, math.atan, math.abs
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

RobloxGaugeData = RobloxGaugeData or {
    gain = 0,
    gauge = 1,
    active = false
}

local gaugeHist = {}
local gaugeIndex, gaugeTotal, gaugeCount = 1, 0, 0

function Track:GetTrainerTarget()
    local client = lp()
    if not IsValid(client) then return end

    local mode = client:GetObserverMode()
    if mode == OBS_MODE_NONE then return client end
    if mode ~= OBS_MODE_IN_EYE and mode ~= OBS_MODE_CHASE then return end

    local target = client:GetObserverTarget()
    if IsValid(target) and target:IsPlayer() then return target end
end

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
function Track:StrafeTrainer(client, cmd, vel, vel2d, ang, sample)
    local grounded = client:IsOnGround()
    if sample then grounded = sample.grounded end
    if grounded and strafetrainer_ground:GetInt() == 0 then return end
    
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
function Track:MModStrafeTrainer(client, cmd, vel, vel2d, ang, sample)
    local diff = NormalizeAngle(ang - lastYawChange)
    local yawRatio = GetAngleData(vel2d, diff)
    local fmove = sample and sample.forward or cmd:GetForwardMove()
    local smove = sample and sample.side or cmd:GetSideMove()

    yawIndex, yawTotal = updateBuffer(yawHist, yawRatio, yawIndex, yawTotal)
    moving = (fmove ~= 0 or smove ~= 0)

    local ratio 
    if not moving then 
        ratio = 0.5
    else
        ratio = clamp((yawRatio - 1) * 0.5 + 0.5, 0, 1)
    end

    ratioIndex, ratioTotal = updateBuffer(ratioHist, ratio, ratioIndex, ratioTotal)

    local view = sample and Angle(0, ang, 0) or cmd:GetViewAngles()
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

local function GetKeyTimingDirection(client, buttons, side)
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

    -- Observed commands already contain the target's resolved null movement.
    if side ~= nil then
        return left and (side > 0 and 1 or (side < 0 and -1 or 0)) or 0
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
function Track:KeyTiming(client, cmd, sample)
    if not hiterrormeter:GetBool() then
        if keyTiming.active then
            ResetKeyTiming()
        end

        return
    end

    local moveType = client:GetMoveType()
    local active = client:Alive() and not client:IsOnGround() and client:WaterLevel() < 2
        and moveType ~= MOVETYPE_NOCLIP and moveType ~= MOVETYPE_LADDER and TIMER:GetStyle(client) ~= 12
    if sample then active = sample.active and not sample.grounded and sample.style ~= 12 end

    if not active then
        if keyTiming.active then
            ResetKeyTiming()
        end

        return
    end

    local buttons = sample and sample.buttons or cmd:GetButtons()
    local mouseX = sample and sample.mouse or cmd:GetMouseX()
    local mouseDir = mouseX > 0 and 1 or (mouseX < 0 and -1 or 0)
    local keyDir = GetKeyTimingDirection(client, buttons, sample and sample.side)

    if not keyTiming.active then
        keyTiming.active = true
        keyTiming.mouseDir = mouseDir
        keyTiming.keyDir = keyDir
        return
    end

    local sampleTime = sample and sample.time or systime()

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
function Movement:RobloxGaugeMeter(client, speed, projection, mv, velocity)
    if not IsFirstTimePredicted() or client ~= Track:GetTrainerTarget() then return end

    if not speed or speed <= 0 or mv <= 0 or not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK
        or client:IsOnGround() or client:WaterLevel() >= 2 or client:IsFlagSet(FL_FROZEN) then
        RobloxGaugeData.active = false
        RobloxGaugeData.gain = 0
        RobloxGaugeData.gauge = 1

        return
    end

    return self:SetGaugeSample(speed, projection, mv, velocity:Length2D())
end

function Movement:SetGaugeSample(speed, projection, mv, speedafter)
    -- Share the calculation between local movement and observed samples.
    local theta = math.acos(clamp(projection / speed, -1, 1))
    local angleGauge = clamp(1 + (theta - qt) / math.atan2(mv, speed), 0, 2)

    -- Measure this strafe impulse, without mixing separate prediction passes.
    local maxGain = math.sqrt(speed * speed + mv * mv) - speed
    local gain = maxGain > 0 and clamp((speedafter - speed) / maxGain, 0, 1) or 0

    -- Store for HUD
    RobloxGaugeData.active = true
    RobloxGaugeData.gain = gain
    RobloxGaugeData.gauge = angleGauge

    return gain, angleGauge
end

function Movement:UpdateRobloxGauge(observed)
    if not observed and (not IsFirstTimePredicted() or Track:GetTrainerTarget() ~= lp()) then return end

    -- Finalize once after movement. SetupMove clears the sample before each tick.
    if not RobloxGaugeData.active then
        if gaugeCount > 0 then
            gaugeHist = {}
            gaugeIndex, gaugeTotal, gaugeCount = 1, 0, 0
        end

        return
    end

    gaugeIndex, gaugeTotal = updateBuffer(gaugeHist, RobloxGaugeData.gauge, gaugeIndex, gaugeTotal)
    if gaugeCount < BUFFER then
        gaugeCount = gaugeCount + 1
    end

    RobloxGaugeData.gauge = gaugeTotal / gaugeCount
end

local trainerTarget, trainerStyle, trainerMode, trainerTime, trainerReceived, trainerSample

function Track:GetTrainerSample(target)
    if target == trainerTarget and target ~= lp() then return trainerSample end
end

function Track:ResetTrainers(target)
    local yaw = IsValid(target) and target:EyeAngles()[2] or 0
    last, tick, lastYawChange = yaw, 0, yaw
    percentages = {}
    yawHist, gainHist, ratioHist, gaugeHist = {}, {}, {}, {}
    yawIndex, gainIndex, ratioIndex, gaugeIndex = 1, 1, 1, 1
    yawTotal, gainTotal, ratioTotal, gaugeTotal, gaugeCount = 0, 0, 0, 0, 0
    CurrentTrainValue, TrainerlastUpdate, alphaST = 0, nil, 0
    strafeDir, moving = 0, false
    RobloxGaugeData.active, RobloxGaugeData.gain, RobloxGaugeData.gauge = false, 0, 1
    trainerTime, trainerReceived, trainerSample = nil, nil, nil
    ResetKeyTiming()

    if HUD then HUD:ResetBarHitMeter() end
    self:ResetLandingPrediction()
end

function Track:UpdateTrainerTarget()
    local target = self:GetTrainerTarget()
    local style = IsValid(target) and TIMER:GetStyle(target)
    local mode = IsValid(target) and TIMER:GetMode(target)

    if target ~= trainerTarget or style ~= trainerStyle or mode ~= trainerMode then
        self:ResetTrainers(target)
        trainerTarget, trainerStyle, trainerMode = target, style, mode
    end

    return target
end

net.Receive("BhopSpectatorTrainers", function()
    local target = net.ReadEntity()
    if not IsValid(target) or target == lp() or target ~= Track:UpdateTrainerTarget() then return end

    local count = net.ReadUInt(6)
    for i = 1, count do
        local velocity = Vector(net.ReadFloat(), net.ReadFloat(), net.ReadFloat())
        local yaw = net.ReadFloat()
        local sample = {
            forward = net.ReadFloat(),
            side = net.ReadFloat(),
            buttons = net.ReadUInt(32),
            mouse = net.ReadInt(16),
            time = net.ReadDouble(),
            grounded = net.ReadBool(),
            active = net.ReadBool(),
            reset = net.ReadBool(),
            style = net.ReadUInt(8)
        }

        local gauge = net.ReadBool()
        local speed, projection, wishspeed, speedafter
        if gauge then
            speed, projection, wishspeed, speedafter = net.ReadFloat(), net.ReadFloat(), net.ReadFloat(), net.ReadFloat()
        end

        if sample.reset or (not sample.active and (not trainerSample or trainerSample.active))
            or (trainerSample and trainerSample.style ~= sample.style)
            or (trainerTime and (sample.time <= trainerTime or sample.time - trainerTime > 0.25)) then
            Track:ResetTrainers(target)
        end

        if not trainerTime then last, lastYawChange = yaw, yaw end
        sample.velocity, sample.yaw = velocity, yaw
        trainerSample = sample

        if sample.active then
            local speed2d = velocity:Length2D()
            Track:MModStrafeTrainer(target, nil, velocity, speed2d, yaw, sample)
            Track:StrafeTrainer(target, nil, velocity, speed2d, yaw, sample)
            Track:KeyTiming(target, nil, sample)
        end

        RobloxGaugeData.active = false
        if gauge then Movement:SetGaugeSample(speed, projection, wishspeed, speedafter) end
        Movement:UpdateRobloxGauge(true)
        trainerTime = sample.time
    end

    trainerReceived = CurTime()
end)

hook.Add("Tick", "SpectatorTrainers", function()
    local target = Track:UpdateTrainerTarget()
    if not IsValid(target) or target == lp() then return end

    if trainerReceived and CurTime() - trainerReceived > 0.5 then
        Track:ResetTrainers(target)
    end

    Track:LandingPrediction(target)
end)
