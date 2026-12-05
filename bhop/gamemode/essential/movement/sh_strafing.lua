--[[----------------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential//movement/sh_strafing.lua
		desc: The main file that makes strafing work.
--------------------------------------------------------------------------------------]]

-- Cache
local band = bit.band
local sin, cos = math.sin, math.cos
local floor, AngleDifference, clamp = math.floor, math.AngleDifference, math.Clamp
local DIAGONAL, DEG_TO_RAD = 0.7071067811865476, math.pi / 180

------------------------------
-- Source/GMod Style Movement
------------------------------
local wishdir, wishvel, forward, right, up = Vector(), Vector(), Vector(), Vector(), Vector()
local MaxSpeed = Movement.MaxSpeed
local MovementType = Movement.MovementType

-- Correct rounding errors
local round, TickInterval = math.Round, engine.TickInterval()
local FixedFrameTime, ft = round(TickInterval, 2), FrameTime

-----------------------------
-- AirMove
-----------------------------
function Movement:AirMove(client, data, fmove, smove, ang, style)
    UTIL:AngleVectors(ang, forward, right, up)

    forward[3] = 0
    right[3] = 0

    UTIL:VectorNormalize(forward)
    UTIL:VectorNormalize(right)

    wishvel[1] = forward[1] * fmove + right[1] * smove
    wishvel[2] = forward[2] * fmove + right[2] * smove
    wishvel[3] = 0

    UTIL:VectorCopy(wishvel, wishdir)

    local wishspeed = UTIL:VectorNormalize(wishdir)
    local maxspeed = data:GetMaxSpeed()

    if wishspeed > maxspeed then
        UTIL:VectorScale(wishvel, maxspeed / wishspeed, wishvel)
        wishspeed = maxspeed
    end

    return wishdir, wishspeed
end

-----------------------------
-- Air Accelerate
-----------------------------
function Movement:AirAccelerate(client, data, velocity, wishdir, wishspeed, accel, mv)
	local waterJumpTime = client:GetInternalVariable("m_flWaterJumpTime") or 0
	local currentspeed = UTIL:DotProduct(velocity, wishdir)
	local outWishVel = data:GetFinalIdealVelocity() or Vector()

	if waterJumpTime > 0 then 
		return velocity, currentspeed, outWishVel
	end

	if not client:Alive() then 
		return velocity, currentspeed, outWishVel
	end

	local wishspd = wishspeed

	-- Cap speed
	if wishspd > mv then 
		wishspd = mv
	end

	-- Wish direction and new speed
	local addspeed = wishspd - currentspeed

	-- If not adding any, done.
	if addspeed <= 0 then 
		return velocity, currentspeed, outWishVel
	end

	local surfaceFriction = client:GetInternalVariable("m_surfaceFriction") or 1
	local accelspeed
	local frameTime = FixedFrameTime * client:GetLaggedMovementValue()

	-- Flow Default ignores surface friction during air acceleration.
    accelspeed = accel * wishspeed * frameTime * surfaceFriction

	-- Accel
	if accelspeed > addspeed then 
		accelspeed = addspeed
	end

	-- Edited velocity
	local addX = accelspeed * wishdir[1]
	local addY = accelspeed * wishdir[2]
	local addZ = accelspeed * wishdir[3]

	velocity[1] = velocity[1] + addX
	velocity[2] = velocity[2] + addY
	velocity[3] = velocity[3] + addZ

	outWishVel[1] = outWishVel[1] + addX
	outWishVel[2] = outWishVel[2] + addY
	outWishVel[3] = outWishVel[3] + addZ

	return velocity, currentspeed, outWishVel
end

-----------------------------
-- Build AirMove
-----------------------------
function Movement:BuildAirMove(client, data, mv, accel, fmove, smove, right, forward, wishspeed, wishdir, velocity2d, velocity, style, onGround, ang, lagged)
    local wishdir, wishspeed = self:AirMove(client, data, fmove, smove, ang, style)
    local gaugeSpeed = (CLIENT or client.trainersample) and velocity:Length2D()
    local currentspeed, outWishVel

    velocity, currentspeed, outWishVel = self:AirAccelerate(client, data, velocity, wishdir, wishspeed, accel, mv)

    if CLIENT then
        Movement:RobloxGaugeMeter(client, gaugeSpeed, currentspeed, math.min(wishspeed, mv), velocity)
    elseif client.trainersample then
        Movement:SampleSpectatorGauge(client, gaugeSpeed, currentspeed, math.min(wishspeed, mv), velocity)
    end

    self:Stats(client, data, velocity, velocity2d, onGround, currentspeed, mv, style, ang, lagged, mv)

	client:SetSaveValue("m_vecVelocity", velocity)

	data:SetVelocity(velocity)
	data:SetFinalIdealVelocity(outWishVel)
end

-- Old Flow movement
function Movement:FlowMove(client, data, fmove, smove, right, forward, onGround, aa, mv, style, velocity)
    if (style == 1) or (style == 8) or (style == 9) or (style == 10) or (style == 11) then 
        smove = data:KeyDown(IN_MOVERIGHT) and smove + 500 or smove
        smove = data:KeyDown(IN_MOVELEFT) and smove - 500 or smove
    elseif (style == 2) then  
        fmove = data:KeyDown(IN_FORWARD) and fmove + 500 or fmove 
        fmove = data:KeyDown(IN_BACK) and fmove - 500 or fmove
    end
  
    -- Let's do this!
    forward.z, right.z = 0,0
    forward:Normalize()
    right:Normalize()

    -- Wish velocity
    local wishvel = forward * fmove + right * smove
    wishvel.z = 0

    -- ALter wish speed to correct value
    local wishspeed = wishvel:Length()
    local maxspeed = data:GetMaxSpeed()
    if wishspeed > maxspeed then
        wishvel = wishvel * (maxspeed / wishspeed)
        wishspeed = maxspeed
    end

    -- Clamp wishspeed
    local wishspd = wishspeed
    wishspd = clamp(wishspd, 0, mv)

    -- Wish direction and new speed
    local wishdir = wishvel:GetNormal()
    local current = velocity:Dot(wishdir)
    local addspeed = wishspd - current

    -- No additional speed?
    if addspeed <= 0 then
        return wishdir, wishvel, velocity, current
    end

    -- Accel
    local accelspeed = aa * ft() * wishspeed
    if accelspeed > addspeed then
        accelspeed = addspeed
    end

    -- Edited velocity
    local vel = velocity + (wishdir * accelspeed)

    return wishdir, wishvel, vel, current
end

-----------------------------
-- Build AirMove
-----------------------------
function Movement:BuildFlowMove(client, data, mv, accel, fmove, smove, right, forward, wishspeed, wishdir, velocity2d, velocity, style, onGround, ang, lagged)
    local wishdir, wishvel, newVelocity, currentspeed = self:FlowMove(client, data, fmove, smove, right, forward, onGround, accel, mv, style, velocity)

    local gaugeSpeed = (CLIENT or client.trainersample) and newVelocity:Length2D()

    if CLIENT then
        Movement:RobloxGaugeMeter(client, gaugeSpeed, currentspeed, math.min(wishvel:Length(), mv), newVelocity)
    elseif client.trainersample then
        Movement:SampleSpectatorGauge(client, gaugeSpeed, currentspeed, math.min(wishvel:Length(), mv), newVelocity)
    end

    self:Stats(client, data, newVelocity, velocity2d, onGround, currentspeed, mv, style, ang, lagged, mv)

    if not onGround then
        data:SetVelocity(newVelocity)
        return false
    end
end

------------------------------
-- StrafesNET movement
-- Ported closey from the roblox source codes that are known
------------------------------
function Movement:GetInputYaw(client, cmd)
    local camera = self:UseInputCamera(client, cmd)
    return camera.angles[2]
end

------------------------------
-- CalculateControlDir
------------------------------
function Movement:CalculateControlDir(buttons, yaw, info, velocity)
    local forward = (band(buttons, IN_FORWARD) ~= 0 and 1 or 0) - (band(buttons, IN_BACK) ~= 0 and 1 or 0)
    local right = (band(buttons, IN_MOVERIGHT) ~= 0 and 1 or 0) - (band(buttons, IN_MOVELEFT) ~= 0 and 1 or 0)

    if info and info.restrictInput then
        forward, right = info.restrictInput(forward, right, buttons, yaw, velocity)
    end

    if forward == 0 and right == 0 then
        return 0, 0, true
    end

    if forward ~= 0 and right ~= 0 then
        forward = forward * DIAGONAL
        right = right * DIAGONAL
    end

    local yawRad = yaw * DEG_TO_RAD
    local cy = cos(yawRad)
    local sy = sin(yawRad)

    local wishX = cy * forward + sy * right
    local wishY = sy * forward - cy * right

    return wishX, wishY, false
end

------------------------------
-- TickVelocity
------------------------------
function Movement:TickVelocity(vel, dir, mv, airaccel)
    local d = vel:Dot(dir)

    if d < mv then
        local mvdiff = mv - d

        if airaccel and airaccel < mvdiff then
            return vel + dir * airaccel, d
        else
            return vel + dir * mvdiff, d
        end
    else
        return vel, d
    end
end

------------------------------
-- OnUpdate
------------------------------
function Movement:OnUpdate(client, data, cmd)
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style] or TIMER.StyleInfo[1]
    local yaw = self:GetInputYaw(client, cmd)

    if info.autostrafe then
        yaw = data:GetMoveAngles()[2]
    end

    local velocity = data:GetVelocity()
    local wishX, wishY, isZero = self:CalculateControlDir(data:GetButtons(), yaw, info, velocity)

    if isZero then
        return velocity, 0, 0, yaw, 0, 0
    end

    local dir = Vector(wishX, wishY, 0)
    local newVelocity, projection = self:TickVelocity(velocity, dir, info.mv, info.airaccel)

    return newVelocity, projection, info.mv or 0, yaw, wishX, wishY
end

------------------------------
-- BuildTickVelocity
------------------------------
function Movement:BuildTickVelocity(client, data, cmd)
    if client:WaterLevel() >= 2 then 
        return
    end

    if (client:GetInternalVariable("m_flWaterJumpTime") or 0) > 0 then
        return
    end

    local initial = data:GetVelocity()
    local velocity2d = initial:Length2D()
    local velocity, projection, wishspeed = self:OnUpdate(client, data, cmd)

    if CLIENT then
        Movement:RobloxGaugeMeter(client, velocity2d, projection, wishspeed, velocity)
    elseif client.trainersample then
        Movement:SampleSpectatorGauge(client, velocity2d, projection, wishspeed, velocity)
    end

    data:SetVelocity(velocity)

    local ang = data:GetMoveAngles()
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style] or TIMER.StyleInfo[1]

    self:Stats(client, data, velocity, velocity2d, false, projection, wishspeed, style, ang, client:GetLaggedMovementValue(), info.mv or 0)

    return velocity, projection
end