--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/path/cl_drawpath.lua
		desc: Draws BOT Path shows replay landings box
---------------------------------------------------------------------------]]

-- Replay path
local landingBoxes = {}
local ReplayFrames = ReplayFrames or {}

local boxthickness = 1.5
local height = 0.1
local overlap = 0.5

-- cache math
local mat = Material("zone/default")
local sin, cos = math.sin, math.cos
local pi = math.pi
local vec = Vector

-- ring cache per radius
local RING_CACHE = {}
local drawBeam = render.DrawBeam

-----------------------------
-- Build Ring
-----------------------------
local function BuildRing(radius, segments)
    local pts = {}
    local step = (pi * 2) / segments

    for i = 0, segments do
        local a = i * step
        pts[i + 1] = vec(cos(a) * radius, sin(a) * radius, 0)
    end

    return pts
end

-----------------------------
-- Get Ring
-----------------------------
local function GetRing(radius)
    if not RING_CACHE[radius] then
        RING_CACHE[radius] = BuildRing(radius, 24)
    end
    return RING_CACHE[radius]
end

-----------------------------
-- Draw Ring
-----------------------------
local function DrawRing(center, radius, col, thickness)
    render.SetMaterial(mat)

    local pts = GetRing(radius)

    local prev = center + pts[1]

    for i = 2, #pts do
        local cur = center + pts[i]

        drawBeam(prev, cur, thickness, 0, 1, col)

        prev = cur
    end
end

-----------------------------
-- Extend Beam
-----------------------------
local function ExtendBeam(p1, p2)
    if not p1 or not p2 then return p1, p2 end
    local direction = (p2 - p1):GetNormalized()
    return p1 - direction * overlap, p2 + direction * overlap
end

-----------------------------
-- Draw Types
-----------------------------
local DrawTypes = {
    [1] = function(pos, size, height, color, thickness)
        local tl = pos + Vector(-size, -size, height)
        local tr = pos + Vector( size, -size, height)
        local br = pos + Vector( size,  size, height)
        local bl = pos + Vector(-size,  size, height)

        local a, b = ExtendBeam(tl, tr)
        drawBeam(a, b, thickness, 0, 0, color)

        a, b = ExtendBeam(tr, br)
        drawBeam(a, b, thickness, 0, 0, color)

        a, b = ExtendBeam(br, bl)
        drawBeam(a, b, thickness, 0, 0, color)

        a, b = ExtendBeam(bl, tl)
        drawBeam(a, b, thickness, 0, 0, color)
    end,

    [2] = function(pos, size, height, color, thickness)
        DrawRing(pos + Vector(0, 0, height), size, color, thickness)
    end
}

-----------------------------
-- Draw Replay Path
-----------------------------
function PATH:DrawReplayPath()
    if (#landingBoxes == 0) and (#ReplayFrames == 0) then return end

    local client = LocalPlayer()
    if not IsValid(client) then return end

    -- Sizes
    local size = PATH.markersize or 6
    local linessize = PATH.size or 1
    local defcolour = Color(0, 0, 255)

    -- Custom
    local markercol = (PATH.markerColours[PATH.markercolour] and PATH.markerColours[PATH.markercolour][2]) or defcolour
    local linescol = (PATH.Colours[PATH.colour] and PATH.Colours[PATH.colour][2]) or defcolour

    render.SetColorMaterial()

    -- Full Frames
    if ReplayType == "full" and ReplayFrames and #ReplayFrames > 1 then 
        local posPlayer = client:GetPos()
        local drawDistanceSqr = 10 * 10
        local lastFrame

        -- Full Frames
        for i = 1, #ReplayFrames do 
            local pos = ReplayFrames[i]
            local isVisible = pos:DistToSqr(posPlayer) <= drawDistanceSqr

            if lastFrame and isVisible and lastFrame:DistToSqr(posPlayer) <= drawDistanceSqr then 
                local from, to = ExtendBeam(lastFrame, pos)
                drawBeam(from, to, linessize, 0, 0, linescol)
            end

            lastFrame = pos
        end
    end

    local lastValidPos = nil

    -- Landing Boxes
    for i = 1, #landingBoxes do 
        local box = landingBoxes[i]
        local pos = box.pos

        -- Sizes
        local markercol = (PATH.markerColours[PATH.markercolour] and PATH.markerColours[PATH.markercolour][2]) or Color(0, 0, 255)
        local color = PATH.markerColours[PATH.markercolour][2]

        -- Crouch Colours
        if box.crouchboost then 
            if PATH.showCrouchBoost then 
                color = PATH.crouchBoostColour
            end
        elseif box.crouch then 
            if PATH.showCrouching then 
                color = PATH.crouchColour
            end
        end

        -- Get Jumps
        local currentJump = client.jumps or 0

        -- Show Jumps
        if PATH.showJumps then 
            if box.jump > currentJump + PATH.jumpsAhead then  
                break
            end

            local draw = DrawTypes[PATH.drawtype]
            if draw then 
                draw(pos, size, height, color, linessize)
            end
        end

        -- Box Type
        if PATH.showPATH and ReplayType ~= "full" then 
            if lastValidPos then
                local from, to = ExtendBeam(lastValidPos, pos)
                drawBeam(from, to, linessize, 0, 0, linescol)
            end

            lastValidPos = pos
        end
    end
end

-----------------------------
-- Show Path Networking
-----------------------------
NETWORK:GetNetworkMessage("showPath", function(_, args)
    table.Empty(landingBoxes)
    table.Empty(ReplayFrames)

    ReplayType = args[#args] or "lines"

    local frames, landings

    -- Full or Lines
    if ReplayType == "full" then 
        frames = args[1]
        landings = args[2]
    else
        landings = args[1]
    end

    -- Encoded full paths arrive as compact xyz arrays. Keep accepting Vectors
    -- so this listener remains compatible with the old message shape.
    for i = 1, #(frames or {}) do
        local pos = frames[i]

        if isvector(pos) then
            ReplayFrames[#ReplayFrames + 1] = pos
        elseif istable(pos) and isnumber(pos[1]) and isnumber(pos[2]) and isnumber(pos[3]) then
            ReplayFrames[#ReplayFrames + 1] = Vector(pos[1], pos[2], pos[3])
        end
    end

    -- Get Data
    for i = 1, #(landings or {}) do 
        local data = landings[i]
        if not istable(data) then continue end

        local pos = data.pos
        local jump = data.jump
        local crouch = data.crouch
        local crouchboost = data.crouchboost

        -- Full paths use compact positional landing data to keep the payload
        -- well below the net message limit.
        if not pos and isnumber(data[1]) and isnumber(data[2]) and isnumber(data[3]) then
            pos = data
            jump = data[4]
            crouch = data[5] == 1
            crouchboost = data[6] == 1
        end

        if not pos then continue end

        local x, y, z = pos[1], pos[2], pos[3]
        if not isnumber(x) or not isnumber(y) or not isnumber(z) then continue end

        landingBoxes[#landingBoxes + 1] = {
            pos = Vector(x, y, z + height),
            jump = jump or 0,
            crouch = crouch or false,
            crouchboost = crouchboost or false
        }
    end
end)

-- Clear path
NETWORK:GetNetworkMessage("pathClear", function()
    table.Empty(landingBoxes)
    table.Empty(ReplayFrames)
end)
