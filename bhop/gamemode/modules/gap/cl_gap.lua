--[[------------------------------------------------------------------------
     Bunny Hop
		    file by: fibzy

		    file: modules/gap/cl_gap.lua
		    desc: Ported gap from CS:S
---------------------------------------------------------------------------]]

Gap = {}
Gap.points = {
    [1] = nil,
    [2] = nil
}

Gap.stage = 0
Gap.current = POINT_A

-- Timers
Gap.cursorTime = 0
Gap.previewTime = 0
Gap.showCursor = false
Gap.active = false

-- Snapping
Gap.snap = false
Gap.snapValues = {0, 1, 2, 4, 8, 16}

local gapMenu = {}

gapMenu.selecting = false
gapMenu.showCursor = false
gapMenu.snapIndex = 0
gapMenu.snapValues = {0, 1, 2, 4, 8, 16}

-- Cache
local mat, HC, round = Material("zone/default"), UTIL.Colour["Hint"], math.Round
local fo, mpi, sqrt = string.format, math.pi, math.sqrt
local sin, cos, rad = math.sin, math.cos, math.rad

local function SnapToGrid(pos, grid, third)
    local x = round(pos[1] / grid) * grid
    local y = round(pos[2] / grid) * grid
    local z = pos[3]

    if third then
        z = round(pos[3] / grid) * grid
    end

    return Vector(x, y, z)
end

local function Gap_Callback(id)
    return function()
    if id == 1 then 
        local client = LocalPlayer()
        local tr = client:GetEyeTrace()

        if not tr.Hit then 
            return
        end

        local pos = tr.HitPos
        if gapMenu.snapIndex ~= 0 then 
            local grid = gapMenu.snapValues[gapMenu.snapIndex]
            pos = SnapToGrid(pos, grid, true)
        end

        if Gap.stage == 0 then 
            Gap.points[1] = pos
            Gap.stage = 1
        elseif Gap.stage == 1 then 
            Gap.points[2] = pos
            Gap.stage = 2

            local a = Gap.points[1]
            local b = Gap.points[2]

            if a and b then 
                local client = LocalPlayer()
                local dist = a:Distance(b)
                local diff = b - a

                if diff[3] > 65 then 
                    UTIL:AddMessage("Gap", color_white, "Distance: ", HC, fo("%.2f", dist), color_white, " | ΔZ: ", HC, fo("%.2f", diff[3]), color_white, " | MinVel: ", HC, "Impossible Jump ΔZ>65")
                    return
                end

                local minVel, minVel1 = CalculateGap(a, b, client)

                UTIL:AddMessage("Gap", color_white, "Distance: ", HC, fo("%.2f", dist), color_white, " | ΔX: ", HC, fo("%.2f", diff[1]), color_white, " | ΔY: ", HC, fo("%.2f", diff[2]), color_white, " | ΔZ: ", HC, fo("%.2f", diff[3]), color_white, " | MinVel: ", HC, fo("%.1f", minVel))
            end
            else 
                Gap.points[1] = pos
                Gap.points[2] = nil
                Gap.stage = 1
            end

        elseif id == 2 then 
            gapMenu.showCursor = not gapMenu.showCursor
        elseif id == 3 then 
            gapMenu.snapIndex = gapMenu.snapIndex + 1

            if gapMenu.snapIndex > #gapMenu.snapValues then 
                gapMenu.snapIndex = 0
            end
        end

        OpenGapMenu()
    end
end

function OpenGapMenu()
    local snapText
    if gapMenu.snapIndex == 0 then 
        snapText = "Snap to grid: off"
    else 
        snapText = "Snap to grid: " .. gapMenu.snapValues[gapMenu.snapIndex]
    end

    if UI.Gap and UI.Gap.title then 
        UI.Gap:UpdateOption(1, "Select point")
        UI.Gap:UpdateOption(2, "Show cursor: " .. (gapMenu.showCursor and "on" or "off"))
        UI.Gap:UpdateOption(3, snapText)
        return 
    end

    UI.Gap = UI:NumberedUIPanel("Gap",

        {
            name = "Select point",
            ["function"] = Gap_Callback(1)
        },

        {
            name = "Show cursor: " .. (gapMenu.showCursor and "on" or "off"),
            ["function"] = Gap_Callback(2)
        },

        {
            name = snapText,
            ["function"] = Gap_Callback(3)
        }
    )

    function UI.Gap:OnExit()
        Gap.active = false
        Gap.points[1] = nil
        Gap.points[2] = nil
        Gap.stage = 0

        gapMenu.showCursor = false

        UI.Gap = nil
    end
end

-----------------------------
-- Networking
-----------------------------
NETWORK:GetNetworkMessage("gap", function(client, data)
    Gap.active = true

    if data[1] then 
        OpenGapMenu(data[1], data[2])
    else 
        OpenGapMenu()
    end 
end)

-- cache math
local sin, cos = math.sin, math.cos
local pi = math.pi
local vec = Vector

-- ring cache per radius
local RING_CACHE = {}

local function BuildRing(radius, segments)
    local pts = {}
    local step = (pi * 2) / segments

    for i = 0, segments do
        local a = i * step
        pts[i + 1] = vec(cos(a) * radius, sin(a) * radius, 0)
    end

    return pts
end

-- get cached ring (build once per radius)
local function GetRing(radius)
    if not RING_CACHE[radius] then
        RING_CACHE[radius] = BuildRing(radius, 24)
    end
    return RING_CACHE[radius]
end

-- draw
local function DrawRing(center, radius, col)
    render.SetMaterial(mat)

    local pts = GetRing(radius)

    local prev = center + pts[1]

    for i = 2, #pts do
        local cur = center + pts[i]

        render.DrawBeam(prev, cur, 0.2, 0, 1, col)

        prev = cur
    end
end

local function DrawCursor(center, size, col)
    if not gapMenu.showCursor then return end

    render.SetMaterial(mat)

    local x = Vector(size, 0, 0)
    local y = Vector(0, size, 0)
    local z = Vector(0, 0, size)

    render.DrawBeam(center - x, center + x, 0.2, 0, 1, col)
    render.DrawBeam(center - y, center + y, 0.2, 0, 1, col)
    render.DrawBeam(center - z, center + z, 0.2, 0, 1, col)
end

function Render:Gap()
    local client = LocalPlayer()
    if not IsValid(client) then return end
    if not Gap.active then return end

    local tr = client:GetEyeTrace()
    if not tr.Hit then return end

    local pos = tr.HitPos
    if gapMenu.snapIndex ~= 0 then
        local grid = gapMenu.snapValues[gapMenu.snapIndex]
        pos = SnapToGrid(pos, grid, true)
    end

    render.SetMaterial(mat)

    local a = Gap.points[1]
    local b = Gap.points[2]

    -- placing A
    if Gap.stage == 0 then 
        DrawRing(pos, 5, Color(255, 255, 255))

    -- placing B
    elseif Gap.stage == 1 and a then 
        DrawRing(a, 5, Color(0, 255, 0))
        DrawRing(pos, 5, Color(255, 255, 255))

        render.DrawBeam(a, pos, 0.2, 0, 1, Color(200, 200, 200))

    -- finished
    elseif a and b then 
        DrawRing(a, 5, Color(0, 255, 0))
        DrawRing(b, 5, Color(255, 0, 0))

        render.DrawBeam(a, b, 0.2, 0, 1, Color(255, 255, 255))
    end

    DrawCursor(pos, 8, Color(0, 255, 0))
end

function CalculateGap(startPos, endPos, client)
    local gravity = Movement.Gravity
    local tick = engine.TickInterval()
    local diff = endPos - startPos
    local dz = diff[3]

    -- fall height
    local fallHeight
    if dz > 64 then 
        fallHeight = 65 - dz
    else
        fallHeight = 64 - dz
    end

    local gravMul = client:GetGravity()

    -- gravity tick adjustment
    local gravTick = 290 - (gravity * gravMul * 1.5 * tick)

    -- fall velocity
    local fallVel = -sqrt(2 * gravity * gravMul * fallHeight)

    -- fall time
    local fallTime = -((fallVel - gravTick) / (gravity * gravMul))

    if fallTime <= 0 then return 0, 0 end 

    -- horizontal velocity needed
    local vx = diff[1] / fallTime
    local vy = diff[2] / fallTime

    local minVel = sqrt(vx * vx + vy * vy)

    -- tick math
    local gainConst = Core.Gain or 30.02
    local initialTick = ((minVel - 16.97) / gainConst) ^ (1 / 0.5029)
    local fallTicks = fallTime / tick
    local velGain = (gainConst * (initialTick + fallTicks) ^ 0.5029 + 16.97) - (gainConst * initialTick ^ 0.5029 + 16.97)
    local minVelOneTick = minVel - velGain

    if minVelOneTick < 0 or minVel < 16.97 then 
        minVelOneTick = 0
    end

    return minVel, minVelOneTick
end

function Track:Gap(client, cmd)
    if client ~= LocalPlayer() then return end 
    if not Gap.points then return end 

    local a = Gap.points[1]
    local b = Gap.points[2]

    if not a or not b then return end 

    -- calculate once per tick
    local minVel, minVelOneTick = CalculateGap(a, b, client)

    Gap.minVel = minVel
    Gap.minVel1Tick = minVelOneTick
end