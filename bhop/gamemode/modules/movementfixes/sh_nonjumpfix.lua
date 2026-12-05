--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy
    
        file: modules/movementfixes/sh_nonjumpfix.lua
        desc: NonJump Slope Fix
---------------------------------------------------------------------------]]

local util_TraceHull = util.TraceHull
local MIN_STANDABLE_ZNRM, LAND_HEIGHT = Movement.MinStandableZNrm, Movement.LandingHeight
local NON_JUMP_VELOCITY, NON_JUMP_VELOCITY_GMOD = Movement.NonJumpVelocity, Movement.NonJumpVelocityGmod

-----------------------------
-- NonJump Velocity Fix
-----------------------------
function Movement:NonJump_Slopefix(client, data)
    if client:GetMoveType() ~= MOVETYPE_WALK then return end

	-- Trace
	local vMins, vMaxs = client:OBBMins(), client:OBBMaxs()
    local vel, origin = data:GetVelocity(), data:GetOrigin()

    local tr = util_TraceHull({
        start = origin,
        endpos = origin - Vector(0, 0, LAND_HEIGHT),
        mins = vMins,
        maxs = vMaxs,
        mask = MASK_PLAYERSOLID,
        filter = client
    })

    if not tr.Hit then return end

    local nrm = tr.HitNormal
    local normalZ = nrm[3]

	-- Is standable?
    if normalZ < MIN_STANDABLE_ZNRM then return end

    local dot = nrm[1] * vel[1] + nrm[2] * vel[2]

    if dot >= 0 then return end 

	-- Fix early sliding
	if vel[3] > NON_JUMP_VELOCITY_GMOD then return end

    local maxZ = NON_JUMP_VELOCITY

    if vel[3] > maxZ then 
        vel[3] = maxZ
        data:SetVelocity(vel)
    end
end