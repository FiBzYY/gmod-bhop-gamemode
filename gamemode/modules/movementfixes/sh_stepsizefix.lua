--[[-------------------------------------------------------------------------
    Bunny Hop 
        by: fibzy

    file: modules/movementfixes/sh_stepsizefix.lua
    desc: Step Size Fix
	DOTO: Fix some problems with looking direction making it 0
---------------------------------------------------------------------------]]

local DefStepSize, sqrt = Core.StepSize, math.sqrt
local MIN_STANDABLE_ZNRM = Core.MinStandableZNrm
local util_TraceHull, util_TraceLine = util.TraceHull, util.TraceLine

-----------------------------
--  Trace Cache
-----------------------------
local trHull = {start = Vector(), endpos = Vector(), mins = Core.HullMin, maxs = Vector(16, 16, 2), mask = MASK_PLAYERSOLID}
local trPoint = {start = Vector(), endpos = Vector(), mask = MASK_PLAYERSOLID}

-----------------------------------------
-- Step Size Units
-----------------------------------------
function Movement:StepSizeUnits(client, data)
	local px, py, pz = client:GetPos():Unpack()

	local start = trHull.start
	start[1], start[2], start[3] = px, py, pz + 2

	local endpos = trHull.endpos
	endpos[1], endpos[2], endpos[3] = px, py, pz - 4

	trHull.filter = client

    local hullHit = util_TraceHull(trHull)
    if hullHit.Hit then 
        local normalZ = hullHit.HitNormal and hullHit.HitNormal[3] or 1

		-- On Slope?
        if normalZ < 1 and normalZ > MIN_STANDABLE_ZNRM then 
            client:SetStepSize(DefStepSize)
            return
        end
    end

    local forward = data:GetMoveAngles():Forward()

    local vx = forward[1]
    local vy = forward[2]

    local len = vx * vx + vy * vy
    if len > 0 then
        len = sqrt(len)
        vx, vy = vx / len, vy / len
    end

	local stepDist = 16
	local fx = px + vx * stepDist
	local fy = py + vy * stepDist
	local fz = pz

	trPoint.start[1], trPoint.start[2], trPoint.start[3] = fx, fy, fz + 2
	trPoint.endpos[1], trPoint.endpos[2], trPoint.endpos[3] = fx, fy, fz - (DefStepSize + 4)
	trPoint.filter = client

	local hit = util_TraceLine(trPoint)
	if not hit.Hit then 
		client:SetStepSize(0)
		return
	end

	local drop = (fz + 2) - hit.HitPos[3]
	if drop < 0 then drop = 0 end 

	-- Drop is greater then stepsize
	if drop > DefStepSize then  
		client:SetStepSize(0)
		return
	end

	client:SetStepSize(DefStepSize)
end