--[[------------------------------------------------------------------------
    Bunny Hop
        file by: fibzy idea by spicy

        file: modules/strafe/cl_deadzones.lua
        desc: Camera markers for velocity and air acceleration deadzones.
---------------------------------------------------------------------------]]

local setting_deadzones = CreateClientConVar("bhop_deadzones", "0", true, false, "Draw velocity and deadzone markers in the camera.", 0, 1)

local band, bor = bit.band, bit.bor
local sin, cos, rad, deg = math.sin, math.cos, math.rad, math.deg
local acos, atan2, min = math.acos, math.atan2, math.min
local AngleDifference = math.AngleDifference
local lp, Vec, Ang = LocalPlayer, Vector, Angle
local Start3D2D, End3D2D, IgnoreZ = cam.Start3D2D, cam.End3D2D, cam.IgnoreZ
local DrawLine, SetDrawColor = surface.DrawLine, surface.SetDrawColor

-- Each pair offers the two strafe directions for that input family.
local inputs = {
    {IN_MOVELEFT, IN_MOVERIGHT},
    {bor(IN_FORWARD, IN_MOVELEFT), bor(IN_FORWARD, IN_MOVERIGHT)},
    {bor(IN_BACK, IN_MOVELEFT), bor(IN_BACK, IN_MOVERIGHT)},
    {IN_FORWARD, IN_BACK}
}

local buttons = 0
local distance, height, scale = 128, -12, 0.2
local sideKeys = bor(IN_MOVELEFT, IN_MOVERIGHT)

function Track:DeadZones(client, cmd)
    if not setting_deadzones:GetBool() then return end

    buttons = cmd:GetButtons()
end

local function InputYaw(info, keys, yaw, velocity)
    local forward = (band(keys, IN_FORWARD) ~= 0 and 1 or 0) - (band(keys, IN_BACK) ~= 0 and 1 or 0)
    local side = (band(keys, IN_MOVERIGHT) ~= 0 and 1 or 0) - (band(keys, IN_MOVELEFT) ~= 0 and 1 or 0)

    if info.restrictInput then
        forward, side = info.restrictInput(forward, side, keys, yaw, velocity)
    end

    if forward == 0 and side == 0 then return end

    return deg(atan2(-side, forward))
end

local function DrawMarker(origin, yaw, arrow, slope)
    local angle = rad(yaw)
    local position = origin + Vec(cos(angle) * distance, sin(angle) * distance, height)

    -- A vertical plane facing back towards the camera, placed at this world yaw.
    Start3D2D(position, Ang(0, yaw - 90, 90), scale)
        SetDrawColor(255, 255, 255, 230)

        if arrow then
            DrawLine(-7, 4, 0, -4)
            DrawLine(0, -4, 7, 4)
        else
            DrawLine(-4, -4 * slope, 4, 4 * slope)
        end

    End3D2D()
end

local function DrawBoundaries(origin, info, keys, offset, velocity, yaw, limit)
    if offset == nil then return end

    for side = -1, 1, 2 do
        local boundary = yaw - offset + side * limit

        -- Some styles also restrict camera yaw, such as Backwards.
        if InputYaw(info, keys, boundary, velocity) == offset then
            local slope = AngleDifference(boundary, yaw) > 0 and 1 or -1
            DrawMarker(origin, boundary, false, slope)
        end
    end
end

function Render:DeadZones(depth, skybox)
    if not setting_deadzones:GetBool() or depth or skybox then return end

    local client = lp()
    if not IsValid(client) or not client:Alive() then return end
    if client:Team() == TEAM_SPECTATOR or client:GetMoveType() ~= MOVETYPE_WALK then return end

    local velocity = client:GetVelocity()
    local speed = velocity:Length2D()
    if speed == 0 then return end

    local yaw = deg(atan2(velocity[2], velocity[1]))
    local origin = EyePos()

    IgnoreZ(true)
    DrawMarker(origin, yaw, true)
    IgnoreZ(false)

    -- Ground friction and water movement do not use this air acceleration rule.
    if client:IsOnGround() or client:WaterLevel() >= 2 then return end
    if (client:GetInternalVariable("m_flWaterJumpTime") or 0) > 0 then return end

    local info = TIMER.StyleInfo[TIMER:GetStyle(client)]
    if not info then return end

    local cap = info.mv
    if Movement.MovementType == 3 then
        if info.airaccel and info.airaccel <= 0 then return end
    else
        cap = min(cap, Movement.MaxSpeed)
        local accel = info.aa or (Movement.MovementType == 1 and 500 or Movement.AirAccelerate)
        if accel <= 0 or client:GetLaggedMovementValue() <= 0 then return end
        if Movement.MovementType ~= 1 and (client:GetInternalVariable("m_surfaceFriction") or 1) <= 0 then return end
    end

    -- v dot wishdir >= cap adds no velocity. Below the cap there is no deadzone.
    if cap <= 0 or speed <= cap then return end
    local limit = deg(acos(cap / speed))

    local forward = band(buttons, IN_FORWARD) ~= 0
    local back = band(buttons, IN_BACK) ~= 0
    local sideways = band(buttons, sideKeys) ~= 0
    local family = 1

    if forward ~= back then
        family = sideways and (forward and 2 or 3) or 4
    end

    local viewYaw = client:EyeAngles()[2]
    local pair = inputs[family]
    local left = InputYaw(info, pair[1], viewYaw, velocity)
    local right = InputYaw(info, pair[2], viewYaw, velocity)

    -- On unrestricted styles, W or S alone should not also draw the opposite key.
    if not info.restrictInput and forward ~= back and not sideways then
        if forward then
            right = nil
        else
            left = nil
        end
    end

    -- With no permitted input in this family, find the style's available pair.
    -- This selects WA/WD for HSW and W/S for Sideways without copying style rules.
    if left == nil and right == nil then
        for i = 1, #inputs do
            pair = inputs[i]
            left = InputYaw(info, pair[1], viewYaw, velocity)
            right = InputYaw(info, pair[2], viewYaw, velocity)
            if left ~= nil or right ~= nil then break end
        end
    end

    IgnoreZ(true)
    DrawBoundaries(origin, info, pair[1], left, velocity, yaw, limit)

    if right ~= left then
        DrawBoundaries(origin, info, pair[2], right, velocity, yaw, limit)
    end

    IgnoreZ(false)
end