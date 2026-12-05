--[[------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy, sourcespawn code by enimmy

		file: essential/movement/sh_autostrafe.lua
		desc: Auto-Strafe
---------------------------------------------------------------------------]]

-----------------------------
-- Cache
-----------------------------
local MOVETYPE_WALK = MOVETYPE_WALK
local IN_MOVELEFT, IN_MOVERIGHT = IN_MOVELEFT, IN_MOVERIGHT
local ba, bn, bo = bit.band, bit.bnot, bit.bor
local angleDifference, abs, min = math.AngleDifference, math.abs, math.min
local u_tr, znrm = util.TraceHull, Movement.MinStandableZNrm
local traceEnd = Vector()
local tr = { endpos = traceEnd, mask = MASK_PLAYERSOLID }
local sideSpeed = GetConVar("cl_sidespeed")
local speedFloat = sideSpeed:GetFloat()

-- Player DT Angle 0, Bool 1 and Int 0/1 belong to autostrafe.
-- Command history must rewind with prediction, including ground/teleport ticks.
local STRAFE_ANGLES, STRAFE_READY, STRAFE_GROUND, STRAFE_TELEPORT = 0, 1, 0, 1

function Movement:ClearAutoStrafe(client)
    client:SetDTBool(STRAFE_READY, false)
    client:SetDTInt(STRAFE_GROUND, 0)
    client:SetDTInt(STRAFE_TELEPORT, 0)
end

-----------------------------
-- Predicted Auto Strafer
-----------------------------
function Movement:AutoStrafeSync(client, data, cmd, onGround, teleported)
    if not IsValid(client) or client:IsBot() then return end
    if cmd:CommandNumber() == 0 then return end

    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]

    if not info or not info.autostrafe or client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() >= 2 then
        if client:GetDTBool(STRAFE_READY) then
            self:ClearAutoStrafe(client)
        end

        return
    end

    if teleported then self:ClearAutoStrafe(client) end

    local angles = cmd:GetViewAngles()
    local previous = client:GetDTAngle(STRAFE_ANGLES)
    local ready = client:GetDTBool(STRAFE_READY)

    client:SetDTAngle(STRAFE_ANGLES, angles)
    client:SetDTBool(STRAFE_READY, true)

    local buttons = data:GetButtons()
    local groundTicks = onGround and min(client:GetDTInt(STRAFE_GROUND) + 1, 2) or 0
    if groundTicks == 1 and ba(buttons, IN_JUMP) ~= 0 then
        groundTicks = 0
    end

    client:SetDTInt(STRAFE_GROUND, groundTicks)

    local teleportTicks = client:GetDTInt(STRAFE_TELEPORT)
    if teleportTicks < 9 then
        client:SetDTInt(STRAFE_TELEPORT, teleportTicks + 1)
    end

    if not ready then return end

    local yawDiff = angleDifference(angles[2], previous[2])

    -- Match syncstyles previous-command movement angles without rewriting the
    -- original command, which may be replayed by prediction more than once.
    data:SetMoveAngles(previous)

    if groundTicks ~= 0 or abs(yawDiff) <= 0.01 or teleportTicks <= 8 or self:IsSurfing(client, data) then return end

    if yawDiff < 0 then
        data:SetSideSpeed(speedFloat)
        buttons = ba(buttons, bn(IN_MOVELEFT))
        buttons = bo(buttons, IN_MOVERIGHT)
    else
        data:SetSideSpeed(-speedFloat)
        buttons = ba(buttons, bn(IN_MOVERIGHT))
        buttons = bo(buttons, IN_MOVELEFT)
    end

    data:SetButtons(buttons)
end

function Movement:IsSurfing(client, data)
    local pos = data:GetOrigin()

    tr.start = pos
    traceEnd[1], traceEnd[2], traceEnd[3] = pos[1], pos[2], pos[3] - 64
    tr.mins = client:OBBMins()
    tr.maxs = client:OBBMaxs()
    tr.filter = client

    local trace = u_tr(tr)

    if not trace.Hit then 
        return false
    end

    local normal = trace.HitNormal[3]
    return normal >= -znrm and normal <= znrm
end