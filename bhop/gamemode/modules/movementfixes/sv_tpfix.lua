--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/movementfixes/sh_tpfix.lua
		desc: fixes teleports ported goes hand and hand with RNGFix
---------------------------------------------------------------------------]]

-- Values
local HEIGHT, BOTTOM_PAD, TOP_PAD = Movement.HullStand[3] - Movement.HullMin[3], 2, 0.01
local Vector, Iv, hook_Add = Vector, IsValid, hook.Add
local trace, ipairs = util.TraceHull, ipairs

FIXED_TELEPORTS, preTeleportVelocity = {}, {}

-----------------------------
-- Bounds
-----------------------------
local MIN_BOUNDS = Vector(Movement.HullMin[1], Movement.HullMin[2], -BOTTOM_PAD)
local MAX_BOUNDS = Vector(Movement.HullStand[1], Movement.HullStand[2], TOP_PAD)

-----------------------------
-- Check teleport and correct
-----------------------------
function PLAYER:CheckAndFixTeleport(targetEnt)
    if not Iv(targetEnt) or FIXED_TELEPORTS[targetEnt] then return end
    if targetEnt:GetClass() ~= "info_teleport_destination" then return end

    local origin = targetEnt:GetPos()
    origin[3] = origin[3] + Movement.HullMin[3] + HEIGHT / 2

    local traceDown = trace({start = origin, endpos = origin - Vector(0, 0, HEIGHT / 2 + 5), mins = MIN_BOUNDS, maxs = MAX_BOUNDS, mask = MASK_PLAYERSOLID_BRUSHONLY })
    local traceUp = trace({start = origin, endpos = origin + Vector(0, 0, HEIGHT / 2 + 5), mins = MIN_BOUNDS, maxs = MAX_BOUNDS, mask = MASK_PLAYERSOLID_BRUSHONLY})
    if not traceDown or not traceUp then return end

    local moveUp, moveDown = 0, 0

    if traceDown.Hit then
        local dist = origin[3] - traceDown.HitPos[3]
        if dist < HEIGHT / 2 then moveUp = HEIGHT / 2 - dist end
    end

    if traceUp.Hit then
        local dist = traceUp.HitPos[3] - origin[3]
        if dist < HEIGHT / 2 then moveDown = HEIGHT / 2 - dist end
    end

    if moveUp > 0 and moveDown > 0 then
    elseif moveUp > 0 then
        targetEnt:SetPos(targetEnt:GetPos() + Vector(0, 0, moveUp))
    elseif moveDown > 0 then
        targetEnt:SetPos(targetEnt:GetPos() - Vector(0, 0, moveDown))
    end

    FIXED_TELEPORTS[targetEnt] = true
end