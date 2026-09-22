--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam) edited by fibzy

		file: essential//movement/sh_strafing.lua
		desc: The main file that makes strafing work.
--------------------------------------------------------------------------------------]]

-- Cache
local band = bit.band
local sin, cos, min = math.sin, math.cos, math.min
local floor, AngleDifference, Clamp = math.floor, math.AngleDifference, math.Clamp
local DIAGONAL, DEG_TO_RAD = 0.7071067811865476, math.pi / 180

------------------------------
-- Source/GMod Style Movement
------------------------------
local wishdir, wishvel, forward, right, up = Vector(), Vector(), Vector(), Vector(), Vector()
local MaxSpeed = Core.MaxSpeed
local MovementType = Core.MovementType

-- Correct rounding errors
local round, TickInterval = math.Round, engine.TickInterval()
local FixedFrameTime = round(TickInterval, 2)

-- Wish Velocity
function Movement:WishVelocity(client, data, fmove, smove, ang, style)
    UTIL:AngleVectors(ang, forward, right, up)

    -- Input
    forward[3], right[3] = 0, 0
    UTIL:VectorNormalize(forward)
    UTIL:VectorNormalize(right)

    -- Wish velocity
	wishvel[1] = forward[1] * fmove + right[1] * smove
	wishvel[2] = forward[2] * fmove + right[2] * smove
	wishvel[3] = 0

	UTIL:VectorCopy(wishvel, wishdir)

	local wishspeed = UTIL:VectorNormalize(wishdir)
    local maxspeed = MaxSpeed

    if wishspeed ~= 0 and wishspeed > maxspeed then 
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
	if MovementType == 1 then
		accelspeed = accel * frameTime * wishspeed
	else
		accelspeed = accel * wishspeed * frameTime * surfaceFriction
	end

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
-- Air Move
-----------------------------
function Movement:AirMove(client, data, mv, accel, fmove, smove, right, forward, wishspeed, wishdir, velocity2d, velocity, style, onGround, ang, lagged)
    local wishdir, wishspeed = self:WishVelocity(client, data, fmove, smove, ang, style)
    local currentspeed, outWishVel

    velocity, currentspeed, outWishVel = self:AirAccelerate(client, data, velocity, wishdir, wishspeed, accel, mv)
    self:Stats(client, data, velocity, velocity2d, onGround, currentspeed, mv, style, ang, lagged, mv)

	client:SetSaveValue("m_vecVelocity", velocity)

	data:SetVelocity(velocity)
	data:SetFinalIdealVelocity(outWishVel)
end

-----------------------------
-- StrafesNET movement
-----------------------------
function Movement:GetInputYaw(client, cmd)
    return cmd:GetViewAngles()[2]
end

-- Roblox control direction port
function Movement:CalculateControlDir(buttons, yaw, style, velocity)
    local forward = (band(buttons, IN_FORWARD) ~= 0 and 1 or 0) - (band(buttons, IN_BACK) ~= 0 and 1 or 0)
    local right = (band(buttons, IN_MOVERIGHT) ~= 0 and 1 or 0) - (band(buttons, IN_MOVELEFT) ~= 0 and 1 or 0)

    -- Filter digital input before normalizing, without applying Source speed caps.
    local info = style and TIMER.StyleInfo[style]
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

-- Roblox TickVelocity port
function Movement:TickVelocity(vel, wishX, wishY, mv, airaccel)
    local projection = vel.x * wishX + vel.y * wishY

    if projection < mv then
        local mvdiff = mv - projection

        if airaccel and airaccel < mvdiff then
            vel = Vector(vel.x + wishX * airaccel, vel.y + wishY * airaccel, vel.z)
        else
            vel = Vector(vel.x + wishX * mvdiff, vel.y + wishY * mvdiff, vel.z)
        end
    end

    return vel, projection
end

function Movement:TickWishDir(client, data, cmd)
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style] or TIMER.StyleInfo[1]
    local yaw = self:GetInputYaw(client, cmd)
    local velocity = data:GetVelocity()
    local wishX, wishY, isZero = self:CalculateControlDir(data:GetButtons(), yaw, style, velocity)

    if isZero then
        return velocity, 0, 0, yaw, 0, 0
    end

    local newVelocity, projection = self:TickVelocity(velocity, wishX, wishY, info.mv, info.airaccel)

    return newVelocity, projection, info.mv, yaw, wishX, wishY
end

function Movement:TickRustAir(client, data, cmd)
    if client:GetMoveType() ~= MOVETYPE_WALK then
        return data:GetVelocity(), 0
    end

    if client:IsOnGround() then
        return data:GetVelocity(), 0
    end

    data:SetForwardSpeed(0)
    data:SetSideSpeed(0)
    data:SetMaxSpeed(0)

    cmd:SetSideMove(0)
    cmd:SetForwardMove(0)

    local initial = data:GetVelocity()
    local velocity2d = initial:Length2D()

    local velocity, projection, wishspeed, yaw, wishX, wishY = self:TickWishDir(client, data, cmd)
    data:SetVelocity(velocity)

    local ang = cmd:GetViewAngles()
    ang[2] = yaw

    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style] or TIMER.StyleInfo[1]
    self:Stats(client, data, velocity, velocity2d, false, projection, wishspeed, style, ang, client:GetLaggedMovementValue(), info.mv)

    return velocity, projection
end
