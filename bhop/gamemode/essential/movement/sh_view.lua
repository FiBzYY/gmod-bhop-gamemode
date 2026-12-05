--[[----------------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential/movement/sh_view.lua
		desc: The main file view that facilitates movement.
--------------------------------------------------------------------------------------]]

local util_TraceHull, mm = util.TraceHull, math.min
local Iv, Vector = IsValid, Vector
local IN_DUCK, FL_DUCKING = IN_DUCK, FL_DUCKING

-----------------------------
-- Hulls / movement
-----------------------------
local HullStand, ViewStand, ViewDuck, HullDuck = Movement.HullStand, Movement.ViewStand, Movement.ViewDuck, Movement.HullDuck
local HullMin, HullMax, EyeClearance = Movement.HullMin, Movement.HullMax, Movement.EyeClearance
local DuckEyeClearance = math.max(1, EyeClearance - (HullStand[3] - HullDuck[3]) * 0.5)

local function ViewFilter(ent)
    return not ent:IsPlayer()
end

-----------------------------
--  Movement CFG Cache
-----------------------------
local FixCrouchSnap = Movement.FixCrouchSnap

------------------------------------
-- Ducking States
------------------------------------
function Movement:FullyDucked(client, data)
	return data:KeyDown(IN_DUCK) and client:IsFlagSet(FL_DUCKING)
end

function Movement:Ducking(client, data)
	return data:KeyDown(IN_DUCK) and not client:IsFlagSet(FL_DUCKING)
end

function Movement:UnDucking(client, data)
	return not data:KeyDown(IN_DUCK) and client:IsFlagSet(FL_DUCKING)
end

function Movement:NotDucked(client, data)
	return not self:Ducking(client, data) and not self:FullyDucked(client, data) and not self:UnDucking(client, data)
end

-----------------------------------------
-- Install View Collisions
-----------------------------------------
function Movement:InstallView(client, data)
    if not Iv(client) or not client:Alive() then return end

    local origin = data:GetOrigin()
    local posX, posY, posZ = origin:Unpack()

    local ducked = client:Crouching()
    local _, hull

    if ducked then
        _, hull = client:GetHullDuck()
    else
        _, hull = client:GetHull()
    end

    local view = ducked and ViewDuck or ViewStand
    local clearance = EyeClearance

    -- Source already lifts the airborne duck hull. Let the eyes follow part of
    -- that lift instead of pinning both stances the same distance from the roof.
    if ducked and not client:IsOnGround() and client:GetMoveType() == MOVETYPE_WALK then
        clearance = DuckEyeClearance
    end

    local hullZ, viewZ = hull[3], view[3]

    -- Start inside the hull, below the ceiling contact plane.
    local startZ = posZ + mm(hullZ, viewZ) - EyeClearance
    local endZ = posZ + viewZ + clearance

	-- Trace
    local tr = util_TraceHull({
        start = Vector(posX, posY, startZ),
        endpos = Vector(posX, posY, endZ),
        mins = HullMin, maxs = HullMax,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT,
        filter = ViewFilter,
    })

	-- fraction
	if tr.Fraction < 1 then 
		local hitZ = tr.StartSolid and posZ + hullZ or tr.HitPos[3]
		local est = hitZ - posZ - (tr.StartSolid and EyeClearance or clearance)
		local offset = client:GetCurrentViewOffset()

		-- Is Ducked?
		if ducked then
			offset[3] = mm(est, viewZ)
		else
			offset[3] = mm(est, offset[3])
		end

		client:SetCurrentViewOffset(offset)
	elseif self:FullyDucked(client, data) then
        -- Fully crouched eyes must recover when we leave the ceiling.
        client:SetCurrentViewOffset(ViewDuck)
    elseif not FixCrouchSnap and self:NotDucked(client, data) then
        client:SetCurrentViewOffset(ViewStand)
	end
end

-----------------------------------------
-- Airborne presentation trajectory
-----------------------------------------
if CLIENT then
    local tan, rad, sqrt = math.tan, math.rad, math.sqrt

    function Movement:ClipCeilingView(client, pos, fov, znear)
        if not client:Alive() or not client:Crouching() or client:IsOnGround()
            or client:GetMoveType() ~= MOVETYPE_WALK then return pos, znear end

        local x, y, z = pos:Unpack()
        local trace = util_TraceHull({
            start = Vector(x, y, z - EyeClearance),
            endpos = Vector(x, y, z + EyeClearance),
            mins = HullMin, maxs = HullMax,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT,
            filter = ViewFilter
        })

        if not trace.Hit or trace.StartSolid or trace.HitNormal[3] >= 0 then return pos, znear end

        -- CalcView can move the camera again (including StrafesNET's setback).
        pos[3] = mm(z, trace.HitPos[3] - DuckEyeClearance)

        -- Keep the near-plane corners below the roof too. Source scales its
        -- 4:3 FOV to the current aspect ratio; only shorten it near a ceiling.
        local height = tan(rad(fov) * 0.5) * 0.75
        local width = height * ScrW() / ScrH()
        local distance = trace.HitPos[3] - pos[3] - 0.5
        znear = mm(znear, distance / sqrt(1 + width * width + height * height))

        return pos, znear
    end

    local MovementType = Core.MovementType
    local abs, floor = math.abs, math.floor
    local CurTime, UnPredictedCurTime = CurTime, UnPredictedCurTime
    local interval = engine.TickInterval()
    local history = {{}, {}, {}}
    local owner, lasttick, capturetick

    function Movement:StoreRustView(client, data)
        if MovementType ~= 3 or not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK
            or client:IsOnGround() or client:WaterLevel() >= 2 or client:IsFlagSet(FL_FROZEN)
            or client:GetLaggedMovementValue() ~= 1 then
            lasttick = nil
            return
        end

        if owner ~= client or not lasttick then
            for i = 1, 3 do history[i].tick = nil end
            owner = client
        end

        -- Prediction repeats replace the same tick, including corrected endpoints.
        local tick = floor(CurTime() / interval + 0.5)
        local sample = history[tick % 3 + 1]
    
        sample.tick = tick
        sample.x, sample.y = data:GetOrigin():Unpack()
        sample.vx, sample.vy = data:GetVelocity():Unpack()
        lasttick = tick
        capturetick = floor(UnPredictedCurTime() / interval)
    end

    function Movement:GetRustView(client, pos)
        if not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() >= 2 or client:IsFlagSet(FL_FROZEN) or client:GetLaggedMovementValue() ~= 1 then
            lasttick = nil
            return pos, "inactive"
        end

        if client:IsOnGround() then
            lasttick = nil
            return pos, "ground"
        end

        if owner ~= client or not lasttick then return pos, "history" end

        local time = UnPredictedCurTime() / interval

        if floor(time) ~= capturetick then
            -- Do not wrap the render fraction over an old movement result.
            return pos, "stale"
        end

        local newest = history[lasttick % 3 + 1]
        local older = history[(lasttick - 1) % 3 + 1]
        local oldest = history[(lasttick - 2) % 3 + 1]

        if older.tick ~= lasttick - 1 or oldest.tick ~= lasttick - 2 then
            return pos, "history"
        end

        local dx, dy = newest.x - older.x, newest.y - older.y
        local oldx, oldy = older.x - oldest.x, older.y - oldest.y

        -- Reject horizontal discontinuities that do not match uninterrupted flight.
        if abs(dx - newest.vx * interval) > 0.01 or abs(dy - newest.vy * interval) > 0.01
            or abs(oldx - older.vx * interval) > 0.01 or abs(oldy - older.vy * interval) > 0.01 then
            return pos, "segment"
        end

        local fraction = time - floor(time)
        local curve = fraction * (1 - fraction) * (1 - fraction)
        local x, y, z = pos:Unpack()
        local expectedx = older.x + dx * fraction + (oldx - dx) * curve
        local expectedy = older.y + dy * fraction + (oldy - dy) * curve

        -- The async clock is only a candidate phase. Require the incoming Source view to agree.
        if abs(x - expectedx) > 0.01 or abs(y - expectedy) > 0.01 then
            return pos, "view_mismatch"
        end

        -- The impulse precedes this segment, so its velocity belongs to the newer result.
        -- Evaluate p0 + v * dt at the same phase; Source still supplies vertical/duck motion.
        local dt = fraction * interval
        return Vector(older.x + newest.vx * dt, older.y + newest.vy * dt, z), "trajectory"
    end
end