--[[-------------------------------------------------------------------------
    Bunny Hop 
		by: fibzy

		file: modules/misc/cl_jumppred.lua
		desc: Shows circle where you're about to land. If you dont turn if you turn you should land about somewhere on the dotted curve without an abrupt turn.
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
local GRAVITY, PREDICTION_TIME = Core.Gravity, 2.5
local mins, maxs = Core.HullMin, Core.HullStand
local STEP, STEPS = 0.03, PREDICTION_TIME / 0.03

--------------------------------------------------
-- Cached
--------------------------------------------------
local cachedLanding
local cachedAng
local cachedVelAng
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
local function PredictLanding(client)
    local pos = client:GetPos()
    local vel = client:GetVelocity()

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
function LandingPrediction(client, cmd)
    if not bhop_prediction:GetBool() then
        cachedLanding = nil
        cachedAng = nil
        cachedVelAng = nil
        return
    end

    if not IsValid(client) then return end

    local grounded = client:IsOnGround()
    local live = bhop_prediction_live:GetBool()

    if not live then 
        if wasGrounded and not grounded then 
            cachedLanding = PredictLanding(client)

            local eye = client:EyeAngles()
            cachedAng = Angle(0, eye[2], 0)
            local vel = client:GetVelocity()
            vel[3] = 0

            if vel:LengthSqr() > 0 then 
                cachedVelAng = Angle(90, vel:Angle()[2], 0)
            end
        end
    else
        cachedLanding = PredictLanding(client)

        local eye = client:EyeAngles()
        cachedAng = Angle(0, eye[2], 0)

        local vel = client:GetVelocity()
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
function DrawLanding()
    if not bhop_prediction:GetBool() then return end

    local client = lp()
    if not IsValid(client) then return end

    local predicted = cachedLanding
    if not predicted then return end

    local ang = cachedAng
    if not ang then return end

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