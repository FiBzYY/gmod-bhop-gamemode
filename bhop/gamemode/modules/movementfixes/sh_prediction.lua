--[[------------------------------------------------------------------------
    Bunny Hop 
		file by: justa improved by fibzy

	    file: modules/movementfixes/sh_prediction.lua
	    desc: Fixes RNG Movement Bugs
---------------------------------------------------------------------------]]

-- Cache
local util, bit, math, round = util, bit, math, math.Round
local util_TraceHull, engine, IsValid = util.TraceHull, engine, IsValid
local MASK_PLAYERSOLID, MASK_PLAYERSOLID_BRUSHONLY = MASK_PLAYERSOLID, MASK_PLAYERSOLID_BRUSHONLY
local FL_ONGROUND, FL_BASEVELOCITY = FL_ONGROUND, FL_BASEVELOCITY
local MOVETYPE_WALK, IN_DUCK, IN_JUMP = MOVETYPE_WALK, 4, 2
local tickint, ft, clamp = engine.TickInterval(), FrameTime, math.Clamp

local pairs, ba = pairs, bit.band
local mmin, mmax = math.min, math.max

local FixedFrameTime = Movement.MovementType == 3 and tickint or round(tickint, 2)

-----------------------------
-- Tracking
-----------------------------
lastGroundEnt, lastTickPredicted, lastBase = {}, {}, {}
tick, btns, obtns, vels = {}, {}, {}, {}
lastTeleport, teleportedSeq = {}, {}
lastCollision, lastLand = {}, {}

function Movement:ClearPrediction(client)
    lastGroundEnt[client], lastTickPredicted[client], lastBase[client] = nil, nil, nil
    tick[client], btns[client], obtns[client], vels[client] = nil, nil, nil, nil
    lastTeleport[client], teleportedSeq[client], lastCollision[client], lastLand[client] = nil, nil, nil, nil
end

-- Cache
local out, vec = Vector(), Vector(0, 0, 0)

-----------------------------
-- Engine Cache
-----------------------------
local MV, AA, maxSpeed, JumpPower = Movement.Gain, Movement.AirAccelerate, Movement.MaxSpeed, Movement.JumpHeight
local MovementType = Movement.MovementType
local NON_JUMP_VELOCITY, NON_JUMP_VELOCITY_GMOD, MIN_STANDABLE_ZNRM = Movement.NonJumpVelocity, Movement.NonJumpVelocityGmod, Movement.MinStandableZNrm
local LAND_HEIGHT, GRAVITY = Movement.LandingHeight, Movement.Gravity
local GHalfTick, noOrg = 0.5, 0.1

-----------------------------
-- ClipVelocity
-- Unpack is always faster
-----------------------------
local function ClipVelocity(vel, nrm)
    local vx, vy, vz = vel:Unpack()
    local nx, ny, nz = nrm:Unpack()
    local backoff = vx * nx + vy * ny + vz * nz

    out[1] = vx - nx * backoff
    out[2] = vy - ny * backoff
    out[3] = vz - nz * backoff

    return out
end

-----------------------------
-- PreventCollision
-----------------------------
local function PreventCollision(client, origin, collision, veltick, mv)
	local no = collision - veltick 
	no[3] = no[3] + noOrg

	lastTickPredicted[client] = 0
	mv:SetOrigin(no)
end 

-----------------------------
-- CanJump
-----------------------------
local function CanJump(client)
	if not btns[client] or not obtns[client] then return true end
	if btns[client] and ba(btns[client], IN_JUMP) == 0 then return false end 
	return true 
end

local function TracePlayerBBoxForGround(origin, originBelow, mins, maxs, client)
	local origMins, origMaxs = Vector(mins), Vector(maxs)
	local tr = nil

	mins = origMins
	maxs = Vector(mmin(origMaxs[1], 0), mmin(origMaxs[2], 0), origMaxs[3])
	tr = util_TraceHull({
		start = origin,
		endpos = originBelow,
		mins = mins,
		maxs = maxs,
		mask = MASK_PLAYERSOLID
	})

	if tr.Hit and tr.HitNormal[3] >= MIN_STANDABLE_ZNRM then 
		return tr
	end

	mins = Vector(mmax(origMins[1], 0), mmax(origMins[2], 0), origMins[3])
	maxs = origMaxs
	tr = util_TraceHull({
		start = origin,
		endpos = originBelow,
		mins = mins,
		maxs = maxs,
		mask = MASK_PLAYERSOLID
	})

	if tr.Hit and tr.HitNormal[3] >= MIN_STANDABLE_ZNRM then 
		return tr
	end

	mins = Vector(origMins[1], mmax(origMins[2], 0), origMins[3])
	maxs = Vector(mmin(origMaxs[1], 0), origMaxs[2], origMaxs[3])
	tr = util_TraceHull({
		start = origin,
		endpos = originBelow,
		mins = mins,
		maxs = maxs,
		mask = MASK_PLAYERSOLID
	})

	if tr.Hit and tr.HitNormal[3] >= MIN_STANDABLE_ZNRM then 
		return tr
	end

	mins = Vector(mmax(origMins[1], 0), origMins[2], origMins[3])
	maxs = Vector(origMaxs[1], mmin(origMaxs[2], 0), origMaxs[3])
	tr = util_TraceHull({
		start = origin,
		endpos = originBelow,
		mins = mins,
		maxs = maxs,
		mask = MASK_PLAYERSOLID
	})

	if tr.Hit and tr.HitNormal[3] >= MIN_STANDABLE_ZNRM then 
		return tr
	end

	return nil
end

-----------------------------
-- CheckVelocity
-----------------------------
local function CheckVelocity(velocity)
    local max = 999999
    for i = 1, 3 do 
        if velocity[i] > max then 
            velocity[i] = max
        elseif velocity[i] < -max then 
            velocity[i] = -max
        end
    end

    return velocity
end

-----------------------------
-- CheckWater
-----------------------------
local function CheckWater(client)
    return client:WaterLevel() > 1
end

-----------------------------
-- StartGravity
-----------------------------
local function StartGravity(client, velocity)
	local localGravity = client:GetGravity()
	if localGravity == 0 then localGravity = 1 end

	local baseVelocity = client:GetBaseVelocity()
	velocity[3] = velocity[3] + (baseVelocity[3] - localGravity * GRAVITY * GHalfTick) * FixedFrameTime * client:GetLaggedMovementValue()

	return velocity
end

-----------------------------
-- FinishGravity
-----------------------------
local function FinishGravity(client, velocity)
	local localGravity = client:GetGravity()
	if localGravity == 0 then localGravity = 1 end

	velocity[3] = velocity[3] - localGravity * GRAVITY * GHalfTick * FixedFrameTime * client:GetLaggedMovementValue()

	return velocity
end

-----------------------------
-- CheckJumpButton
-----------------------------
local function CheckJumpButton(client, mv, velocity)
    -- Use move data, not entity state
    if not client:IsOnGround() then return velocity end
    if not mv:KeyDown(IN_JUMP) then return velocity end
    if not CanJump(client) then return velocity end

    local jumpPower = JumpPower
    local info = TIMER.StyleInfo[TIMER:GetStyle(client)]
    if info and info.stamina then
        if ba(mv:GetOldButtons(), IN_JUMP) ~= 0 then return velocity end
        jumpPower = client:GetJumpPower()
    end

    if client:Crouching() then 
        velocity[3] = jumpPower
    else
        velocity[3] = velocity[3] + jumpPower
    end

    return FinishGravity(client, velocity)
end

-----------------------------
-- Set Velocity
-----------------------------
local function SetVelocity(client, velocity, mv, dontUseTeleportEntity)
	if not velocity then return end

	velocity:Sub(lastBase[client])

	if not mv or dontUseTeleportEntity then 
		client:RemoveEFlags(EFL_DIRTY_ABSVELOCITY)
		client:SetSaveValue("m_vecAbsVelocity", velocity)
		client:SetSaveValue("m_vecVelocity", velocity)
	else
		mv:SetVelocity(velocity)
	end
end

-----------------------------
-- PredictVelocity
-----------------------------
local function PredictVelocity(client, data, cmd)
	if MovementType == 3 then
		-- Match BuildTickVelocity when Source is handling a water jump.
		if (client:GetInternalVariable("m_flWaterJumpTime") or 0) > 0 then
			return data:GetVelocity()
		end

		return Movement:OnUpdate(client, data, cmd)
	end

	local velocity = data:GetVelocity()

	local getMoveType = client:GetMoveType()
	local ang = data:GetAngles()
	local onGround = client:IsOnGround()

	local style = TIMER:GetStyle(client)
	local info = TIMER.StyleInfo[style]

	if info and info.autostrafe then
		ang = data:GetMoveAngles()
	end

	local fmove = data:GetForwardSpeed()
	local smove = data:GetSideSpeed()
	local umove = data:GetUpSpeed()

	local crouching = client:Crouching()
	local forward, right = ang:Forward(), ang:Right()

	-- Base movement values
	local aa, mv

	if MovementType == 1 then
		aa, mv = 500, 32.8

		-- Old FLow Movement speed
	    if (style == 1) or (style == 8) or (style == 9) or (style == 10) or (style == 11) then 
	        smove = data:KeyDown(IN_MOVERIGHT) and smove + 500 or smove
	        smove = data:KeyDown(IN_MOVELEFT) and smove - 500 or smove
	    elseif (style == 2) then  
	        fmove = data:KeyDown(IN_FORWARD) and fmove + 500 or fmove 
	        fmove = data:KeyDown(IN_BACK) and fmove - 500 or fmove
	    end
	else
		aa, mv = AA, MV
	end

	-- Style-specific movement overrides
	if info then
		aa = info.aa or aa
		mv = info.mv or mv
	end

	fmove, smove, umove = Movement:StrippingMovements(client, data, style, getMoveType, onGround, fmove, smove, umove, crouching)

	-- Old Flow Movement
	if MovementType == 1 then
	    local wishdir, wishvel, vel, current = Movement:FlowMove(client, data, fmove, smove, right, forward, onGround, aa, mv, style, velocity)
	    return vel
	end

	-- Source Flow Movement
	if MovementType == 2 then
		local wishdir, wishspeed = Movement:AirMove(client, data, fmove, smove, ang, style)
		return Movement:AirAccelerate(client, data, velocity, wishdir, wishspeed, aa, mv)
	end
end

-----------------------------
-- DoPreTickChecks
-----------------------------
function Movement:DoPreTickChecks(client, mv, cmd, OnGround, groundEnt, airVelocity)
	if not client:Alive() then return false end 
    if client:GetMoveType() ~= MOVETYPE_WALK then return false end
	if client:GetMoveType() == MOVETYPE_NOCLIP then return end
    if CheckWater(client) then return end

	lastGroundEnt[client] = groundEnt
	btns[client] = mv:GetButtons()
	obtns[client] = mv:GetOldButtons()

	if not CanJump(client) and lastGroundEnt[client] ~= NULL then return false end

	lastTickPredicted[client] = tick[client] 

	-- SetupMove already applied OnUpdate when it supplies airVelocity.
	-- Gravity and base velocity must not modify the applied StrafesNET result.
	local vel = airVelocity and Vector(airVelocity) or PredictVelocity(client, mv, cmd)
	-- vel = StartGravity(client, vel)
	-- vel = CheckJumpButton(client, mv, vel)
	-- vel = CheckVelocity(vel)

	local shouldDoDownhillFixInstead = false 
	local base = (ba(client:GetFlags(), FL_BASEVELOCITY) ~= 0) and client:GetBaseVelocity() or vec
	vel:Add(base)

	lastBase[client] = base
	vels[client] = vel

	local origin = mv:GetOrigin()
	local vMins, vMaxs, vEndPos = client:OBBMins(), client:OBBMaxs(), out

	vEndPos:Set(origin)

	local lagged = client:GetLaggedMovementValue()
	local scale = FixedFrameTime * lagged 

	vEndPos[1] = origin[1] + vel[1] * scale
	vEndPos[2] = origin[2] + vel[2] * scale
	vEndPos[3] = origin[3] + vel[3] * scale

	local tr = util_TraceHull{start = origin, endpos = vEndPos, mins = vMins, maxs = vMaxs, mask = MASK_PLAYERSOLID, filter = client}
	local nrm = tr.HitNormal 
	
	if tr.Hit then 
		lastCollision[client] = tick[client]
		if OnGround then return false end 
		
		if nrm[3] < MIN_STANDABLE_ZNRM then return end 
	    if vel[3] > NON_JUMP_VELOCITY then return end

		local collision = tr.HitPos
		local veltick = vel * FixedFrameTime * lagged
		
		if nrm[3] < 1 and nrm[1] * vel[1] + nrm[2] * vel[2] < 0 then 
			local newVel = ClipVelocity(vel, nrm)

			if newVel[1] * newVel[1] + newVel[2] * newVel[2] > vel[1] * vel[1] + vel[2] * vel[2] then 
				shouldDoDownhillFixInstead = true 
			end

			if not shouldDoDownhillFixInstead then 
				PreventCollision(client, origin, collision, veltick, mv)
				return
			end
		end

		local fraction_left = 1 - tr.Fraction
		local tickEnd = Vector()

		if nrm[3] == 1 then 
			local cx, cy, cz = collision:Unpack()
			local vx, vy, vz = veltick:Unpack()

			tickEnd[1] = cx + vx * fraction_left
			tickEnd[2] = cy + vy * fraction_left
			tickEnd[3] = cz
		else
			local vel = ClipVelocity(vel, nrm)

			if vel[3] > NON_JUMP_VELOCITY then 
				return
			end

			local scale = FixedFrameTime * lagged * fraction_left

			vel[1] = vel[1] * scale
			vel[2] = vel[2] * scale
			vel[3] = vel[3] * scale

			tickEnd = collision + vel
		end

		local tickEndBelow = out

		tickEndBelow[1] = tickEnd[1]
		tickEndBelow[2] = tickEnd[2]
		tickEndBelow[3] = tickEnd[3] - LAND_HEIGHT

		local tr_edge = util_TraceHull({
			start = tickEnd,
			endpos = tickEndBelow,
			mins = vMins,
			maxs = vMaxs,
			mask = MASK_PLAYERSOLID,
			filter = client
		})

		if tr_edge.Hit then 
			local z = tr_edge.HitNormal[3]

			if z >= MIN_STANDABLE_ZNRM then 
				return
			end

			local tr2 = TracePlayerBBoxForGround(tickEnd, tickEndBelow, vMins, vMaxs, client)

			if tr2 and tr2.Hit and tr2.HitNormal[3] >= MIN_STANDABLE_ZNRM then 
				return
			end
		end

		PreventCollision(client, origin, collision, veltick, mv)
	end 
end 

-----------------------------
-- Do Incline Collison Fixes
-----------------------------
local function DoInclineCollisionFixes(client, nrm)
	if not vels[client] then return end
	if tick[client] ~= lastTickPredicted[client] then return end
	if lastCollision[client] == tick[client] then return end

	local velocity = vels[client]

	if nrm[3] == 1 then return end

	local dot = nrm[1] * velocity[1] + nrm[2] * velocity[2]

	local newVelocity = ClipVelocity(velocity, nrm)

	local old2d = velocity[1] * velocity[1] + velocity[2] * velocity[2]
	local new2d = newVelocity[1] * newVelocity[1] + newVelocity[2] * newVelocity[2]

	local downhill = new2d > old2d

	if dot < 0 then 
		if not downhill then 
			return
		end
	end

	newVelocity[3] = 0

	SetVelocity(client, newVelocity)
end

-----------------------------
-- On Player Teleported
-----------------------------
function OnPlayerTeleported(activator)
    if not IsValid(activator) then return end

    local vel, t = vels[activator], tick[activator]

    if not vel or not t then return end
    local oldLen = vel:Length2D()
    if oldLen <= 0 then return end

    local newLen = activator:GetVelocity():Length2D()
    local isWorthIt = (newLen / oldLen) < 0.4

    if not isWorthIt then return end 
    if lastTeleport[activator] == t - 1 then
        teleportedSeq[activator] = true
    end

    lastTeleport[activator] = t
end

-----------------------------
-- Do RNG Telehop Fix
-----------------------------
function Movement:DoTelehopFix(client)
	-- Mei TeleFix handles teleport velocity instead
	if client.TeleFix and client.TeleFix.Enabled then return false end

    if client.TouchingTrigger then OnPlayerTeleported(client) end 
	if not client:Alive() then return false end
	if client:GetMoveType() ~= MOVETYPE_WALK then return false end
	if CheckWater(client) then return false end

	if lastTickPredicted[client] ~= tick[client] then return false end
	if lastTeleport[client] ~= tick[client] then return false end
	if teleportedSeq[client] then return false end

	if lastCollision[client] ~= tick[client] and lastLand[client] ~= tick[client] then
		return false
	end

	local oldVel = vels[client]
	if not oldVel then return false end

	local vel = Vector(oldVel)

	FinishGravity(client, vel)

	local origin = client:GetPos()
	local mins, maxs = client:OBBMins(), client:OBBMaxs()

	local tr = util_TraceHull({
		start = origin,
		endpos = origin,
		mins = mins,
		maxs = maxs,
		mask = MASK_PLAYERSOLID,
		filter = client
	})

	local stuck = tr.Hit

	SetVelocity(client, vel, nil, stuck)

	return true
end

-----------------------------
-- Backwards Tele Fix
-----------------------------
function Movement:DoMeiTeleFix(client, mv)
    if not IsValid(client) or not client.PendingTeleDest then return end

    local dest = client.PendingTeleDest
    -- Consume the teleport even when the fix is disabled.
    client.PendingTeleDest = nil

    if not (client.TeleFix and client.TeleFix.Enabled) then return end
    if not IsValid(dest) then return end

    local vel = vels[client]
    if not vel then return end

    FinishGravity(client, vel)

    local newVel = Vector(vel[1], vel[2], vel[3])
    local yawDiff = dest:GetAngles()[2] - vel:Angle()[2]
    newVel:Rotate(Angle(0, yawDiff, 0))

    mv:SetVelocity(newVel)
end

-----------------------------
-- PlayerPostThink
-----------------------------
function Movement:PlayerPostThink(client)
	if not client:Alive() then return end
	if client:GetMoveType() ~= MOVETYPE_WALK then return end
	if CheckWater(client) then return end

	local ground = client:GetGroundEntity()
	local last = lastGroundEnt[client]

	local landed = ground ~= NULL and (last == NULL or last == nil)

	lastGroundEnt[client] = ground

	local nrm

	if landed then 
		local origin = client:GetPos()
		local mins, maxs = client:OBBMins(), client:OBBMaxs()

		local endpos = Vector(origin)
		endpos[3] = endpos[3] - LAND_HEIGHT

		local tr = util_TraceHull({
			start = origin,
			endpos = endpos,
			mins = mins,
			maxs = maxs,
			mask = MASK_PLAYERSOLID_BRUSHONLY,
			filter = client
		})

		if tr.Hit then 
			nrm = tr.HitNormal

			if nrm[3] < MIN_STANDABLE_ZNRM then 
				local tr2 = TracePlayerBBoxForGround(origin, endpos, mins, maxs, client)

				if tr2 and tr2.Hit then 
					nrm = tr2.HitNormal
				else
					landed = false
				end
			end
		else 
			landed = false 
		end
	end 

	if landed and nrm and nrm[3] < 1 then 
		DoInclineCollisionFixes(client, nrm)
	end

	if SERVER then 
		Movement:DoTelehopFix(client)
	end
end
