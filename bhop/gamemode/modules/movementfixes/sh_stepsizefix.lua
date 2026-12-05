--[[------------------------------------------------------------------------
    Bunny Hop 
		file by: fibzy

	    file: modules/movementfixes/sh_stepsizefix.lua
	    desc: fixes 32 unit drop snap stairs bug
---------------------------------------------------------------------------]]

local DefStepSize, sqrt, TickInterval = Movement.StepSize, math.sqrt, engine.TickInterval()
local LAND_HEIGHT = Movement.LandingHeight
local util_TraceHull, util_TraceLine = util.TraceHull, util.TraceLine

-----------------------------
--  Trace Cache
-----------------------------
local trHull = {start = Vector(), endpos = Vector(), mins = Movement.HullMin, maxs = Vector(Movement.HullStand[1], Movement.HullStand[2], 2), mask = MASK_PLAYERSOLID, collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT}
local trPoint = {start = Vector(), endpos = Vector(), mask = MASK_PLAYERSOLID, collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT}
local trMove = {start = Vector(), endpos = Vector(), mask = MASK_PLAYERSOLID, collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT}

-----------------------------------------
-- Step Size Units
-----------------------------------------
function Movement:StepSizeUnits(client, data)
	if client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 then
		client:SetStepSize(DefStepSize)
		return
	end

	-- Check the direction of travel, independent of view pitch and yaw.
	local onGround = client:IsOnGround()
	local vx, vy, vz = data:GetVelocity():Unpack()
	local len = vx * vx + vy * vy

	if (onGround and len == 0) or (not onGround and vz > 0) then
		client:SetStepSize(DefStepSize)
		return
	end

	local px, py, pz = data:GetOrigin():Unpack()

	local start = trHull.start
	start[1], start[2], start[3] = px, py, pz + 2

	local endpos = trHull.endpos
	-- Keep checking the lower tread after takeoff, through the step-down reach.
	endpos[1], endpos[2], endpos[3] = px, py, pz - (onGround and 4 or DefStepSize * 2 + LAND_HEIGHT)

	trHull.filter = client

	local hullHit = util_TraceHull(trHull)

	-- Slopes and inconclusive traces must keep normal stepping.
	if not hullHit.Hit or hullHit.StartSolid or hullHit.HitNormal[3] ~= 1 then
		client:SetStepSize(DefStepSize)
		return
	end

	if onGround then
		len = sqrt(len)

		local stepDist = 16
		local fx = px + vx / len * stepDist
		local fy = py + vy / len * stepDist

		trPoint.start[1], trPoint.start[2], trPoint.start[3] = fx, fy, pz + 2
		trPoint.endpos[1], trPoint.endpos[2], trPoint.endpos[3] = fx, fy, pz - (DefStepSize + 4)
		trPoint.filter = client

		local hit = util_TraceLine(trPoint)
		-- Measure from the feet; a trace inside a rising step is not a drop.
		if hit.StartSolid or (hit.Hit and pz - hit.HitPos[3] <= DefStepSize) then
			client:SetStepSize(DefStepSize)
			return
		end
	end

	-- A point can miss a ramp or riser that the player's hull will hit this tick.
	local interval = TickInterval * client:GetLaggedMovementValue()
	trMove.start[1], trMove.start[2], trMove.start[3] = px, py, pz
	trMove.endpos[1], trMove.endpos[2], trMove.endpos[3] = px + vx * interval, py + vy * interval, pz + vz * interval
	trMove.filter = client

	if client:Crouching() then
		trMove.mins, trMove.maxs = client:GetHullDuck()
	else
		trMove.mins, trMove.maxs = client:GetHull()
	end

	local moveHit = util_TraceHull(trMove)
	local normal = moveHit.HitNormal
	if moveHit.StartSolid or (moveHit.Hit and normal[3] >= 0 and vx * normal[1] + vy * normal[2] < 0) then
		client:SetStepSize(DefStepSize)
		return
	end

	-- Keep the flat-floor drop protected through the airborne ticks until landing.
	client:SetStepSize(0)
end