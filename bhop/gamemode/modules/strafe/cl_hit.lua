--[[------------------------------------------------------------------------
    Bunny Hop 
		file by: fibzy idea by roblox hit gauge

		file: modules/misc/cl_hit.lua
		desc: shows circle where you're about to land,
        if you dont turn if you turn you should land about somewhere 
        on the dotted curve without an abrupt turn.
---------------------------------------------------------------------------]]

-- Landing prediction toggle
local bhop_prediction = CreateClientConVar("bhop_landing_prediction", "0", true, false)
local bhop_prediction_live = CreateClientConVar("bhop_landing_prediction_live", "0", true, false)

--------------------------------------------------
-- Cache
--------------------------------------------------
local lp, TraceHull = LocalPlayer, util.TraceHull
local Vec, Ang = Vector, Angle
local render_SetMaterial = render.SetMaterial
local render_DrawLine = render.DrawLine
local surface_DrawLine = surface.DrawLine
local surface_DrawRect = surface.DrawRect
local surface_SetDrawColor = surface.SetDrawColor

--------------------------------------------------
-- Constants
--------------------------------------------------
local GRAVITY, PREDICTION_TIME = Movement.Gravity, 2.5
local MovementType = Movement.MovementType
local mins, maxs = Core.HullMin, Movement.HullStand
local STEP, STEPS = 0.03, PREDICTION_TIME / 0.03

--------------------------------------------------
-- Cached
--------------------------------------------------
local cachedLanding
local cachedAng
local cachedVelAng
local cachedTarget
local wasGrounded = true
local laserMat = Material("cable/redlaser")

local function BuildCircle(radius, seg)
    local poly = {}

    for i = 0, seg do 
        local a = (i / seg) * math.pi * 2
        poly[#poly + 1] = {x = math.cos(a) * radius, y = math.sin(a) * radius}
    end

    return poly
end

local circle = BuildCircle(50, 64)

--------------------------------------------------
-- Predict landing
--------------------------------------------------
local function PredictLanding(client, origin, velocity)
    local pos = Vector(origin)
    local vel = Vector(velocity)

    for i = 1, STEPS do 
        vel[3] = vel[3] - GRAVITY * STEP
        local nextPos = pos + vel * STEP

        local tr = TraceHull({
            start = pos,
            endpos = nextPos,
            mins = mins,
            maxs = maxs,
            filter = client,
            mask = MASK_PLAYERSOLID
        })

        if tr.Hit then return tr.HitPos end
        pos = nextPos
    end
end

--------------------------------------------------
-- Landing Prediction
--------------------------------------------------
function Track:ResetLandingPrediction()
    cachedLanding, cachedAng, cachedVelAng, cachedTarget = nil, nil, nil, nil
    wasGrounded = true
end

function Track:LandingPrediction(client, data)
    if data and not IsFirstTimePredicted() then return end

    if not bhop_prediction:GetBool() or not IsValid(client) or not client:Alive()
        or (data and client:GetMoveType() == MOVETYPE_NOCLIP) then
        self:ResetLandingPrediction()
        return
    end

    if client ~= cachedTarget then self:ResetLandingPrediction() end
    cachedTarget = client

    local grounded = client:IsOnGround()
    local origin = data and data:GetOrigin() or client:GetPos()
    local velocity = data and data:GetVelocity() or client:GetVelocity()
    local angles = data and data:GetMoveAngles() or client:EyeAngles()
    if client == lp() and MovementType == 3 then
        angles = Movement:GetInputView(client) or angles
    end

    local sample = self:GetTrainerSample(client)
    if sample then
        if not sample.active then
            self:ResetLandingPrediction()
            return
        end

        grounded, velocity = sample.grounded, sample.velocity
    elseif client:IsBot() then
        self:ResetLandingPrediction()
        return
    end

    local live = bhop_prediction_live:GetBool()

    if not live then 
        if wasGrounded and not grounded then 
            cachedLanding = PredictLanding(client, origin, velocity)

            cachedAng = Angle(0, angles[2], 0)
            local vel = Vector(velocity)
            vel[3] = 0

            if vel:LengthSqr() > 0 then 
                cachedVelAng = Angle(90, vel:Angle()[2], 0)
            end
        end
    else
        cachedLanding = PredictLanding(client, origin, velocity)

        cachedAng = Angle(0, angles[2], 0)

        local vel = Vector(velocity)
        vel[3] = 0

        if vel:LengthSqr() > 0 then 
            cachedVelAng = Angle(90, vel:Angle()[2], 0)
        end
    end

    if not wasGrounded and grounded then 
        cachedLanding = nil
        cachedAng = nil
        cachedVelAng = nil
    end

    wasGrounded = grounded
end

--------------------------------------------------
-- Render
--------------------------------------------------
function Render:LandingPrediction()
    if not bhop_prediction:GetBool() then return end

    local client = Track:GetTrainerTarget()
    if not IsValid(client) or client ~= cachedTarget then return end

    local predicted = cachedLanding
    if not predicted then return end

    local ang = cachedAng
    if not ang then return end

    if client == lp() and MovementType == 3 and bhop_prediction_live:GetBool() then
        -- CalcView uses this live camera too; don't wait for another movement tick.
        local view = Movement:GetInputView(client)
        if view then ang = Angle(0, view[2], 0) end
    end

    render_SetMaterial(laserMat)

    local startPos = client:GetPos() + Vec(0, 0, 36)
    local endPos = predicted + Vec(0, 0, 2)

    render_DrawLine(startPos, endPos, color_white, true)

    local angCircle = cachedVelAng
    if not angCircle then return end

    cam.IgnoreZ(true)
    cam.Start3D2D(predicted + Vec(0, 0, 1), angCircle, 0.1)
        surface_SetDrawColor(255, 255, 255)

        for i = 1, #circle - 1 do 
            local c1 = circle[i]
            local c2 = circle[i+1]

            surface_DrawLine(c1.x, c1.y, c2.x, c2.y)
        end

    cam.End3D2D()

    cam.Start3D2D(predicted + Vec(0, 0, 1), ang, 0.1)
        surface_SetDrawColor(255, 255, 255)

        local spacing = 100
        local count = 35
        local bend = 0.0001

        for i = -count, count do 
            local y = i * spacing
            local x = -(y * y * bend)

            surface_DrawRect(x - 2, y - 2, 10, 10)
        end

    cam.End3D2D()
    cam.IgnoreZ(false)
end
