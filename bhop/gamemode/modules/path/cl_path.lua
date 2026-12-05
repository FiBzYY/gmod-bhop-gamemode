--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/path/cl_path.lua
		desc: user interface module for replays
---------------------------------------------------------------------------]]

local function translate(mode)
    local name = TIMER:TranslateMode(mode)
    return name ~= "" and name or "Main"
end

-----------------------------
-- Path Callback
-----------------------------
local function Path_Callback(id)
    return function()
        if id == 1 then 
            PATH.enabled = not PATH.enabled
            NETWORK:StartNetworkMessage(false, "pathCallback", 1, PATH.enabled)
        elseif id == 2 then 
            PATH.record = not PATH.record
        elseif id == 3 then 
            local MODES, STYLES, mz = {}, {}, {}

            for k, v in SortedPairs(TIMER.StyleInfo) do
                STYLES[#STYLES + 1] = {v.displayName, k}
            end

            for _, mode in SortedPairs(TIMER.modes) do 
                MODES[#MODES + 1] = {translate(mode), mode}
                mz[mode] = #MODES
            end

            for _, mode in SortedPairs(TIMER.modes) do 
                MODES[#MODES + 1] = {"Segmented " .. translate(mode), -mode}
                mz[-mode] = #MODES
            end

            local current = mz[PATH.mode] or 1

            current = current + 1
            if current > #MODES then 
                current = 1
            end

            PATH.mode = MODES[current][2]

            NETWORK:StartNetworkMessage(false, "pathCallback", 3, PATH.mode)
        elseif id == 4 then 
            PATH.style = PATH.style + 1

            if PATH.style > #TIMER.StyleInfo then
                PATH.style = 1
            end

            NETWORK:StartNetworkMessage(false, "pathCallback", 4, PATH.style)
        end

        OpenPathMenu()
    end
end

-----------------------------
-- Path Settings Callback
-----------------------------
local function PathSettings_Callback(id)
    return function()
        if id == 1 then 
            PATH.showPATH = not PATH.showPATH

            NETWORK:StartNetworkMessage(false, "pathSettingsCallback", 1)
        elseif id == 2 then 
            PATH.type = PATH.type + 1

            if PATH.type > #PATH.Types then 
                PATH.type = 1
            end

            NETWORK:StartNetworkMessage(false, "pathSettingsCallback", 2, PATH.type)
        elseif id == 3 then 
            PATH.colour = PATH.colour + 1

            if PATH.colour > #PATH.Colours then 
                PATH.colour = 1
            end
        elseif id == 4 then 
            PATH.size = PATH.size + 1

            if PATH.size > 10 then 
                PATH.size = 1
            end
        end

        OpenPathSettings()
    end
end

-----------------------------
-- Marker Settings Callback
-----------------------------
local function MarkerSettings_Callback(id)
    return function()
        if id == 1 then 
            PATH.showJumps = not PATH.showJumps

            NETWORK:StartNetworkMessage(false, "markerSettingsCallback", 1)
        elseif id == 2 then 
            PATH.markersize = PATH.markersize + 1

            if PATH.markersize > 16 then 
                PATH.markersize = 1
            end

            NETWORK:StartNetworkMessage(false, "markerSettingsCallback", 2, PATH.markersize)
        elseif id == 3 then 
            PATH.markercolour = PATH.markercolour + 1

            if PATH.markercolour > #PATH.markerColours then 
                PATH.markercolour = 1
            end
        elseif id == 4 then 
            PATH.jumpsAhead = PATH.jumpsAhead + 1

            if PATH.jumpsAhead > 50 then 
                PATH.jumpsAhead = 1
            end
        elseif id == 5 then 
            PATH.showCrouching = not PATH.showCrouching
        elseif id == 6 then 
            PATH.showCrouchBoost = not PATH.showCrouchBoost
        elseif id == 7 then 
            PATH.showJumpCancel = not PATH.showJumpCancel
        elseif id == 8 then 
            PATH.drawtype = PATH.drawtype + 1

            if PATH.drawtype > #PATH.DrawTypes then 
                PATH.drawtype = 1
            end
        end

        OpenJumpSettings()
    end
end

-----------------------------
-- Open Path Settings
-----------------------------
function OpenPathSettings()
    UI.PATH:UpdateTitle("Path Settings")

    UI.PATH.options = {
        {
            name = "Enabled: " .. (PATH.showPATH and "On" or "Off"),
            ["function"] = PathSettings_Callback(1)
        },
        {
            name = "Path Type: " .. PATH.Types[PATH.type],
            ["function"] = PathSettings_Callback(2)
        },
        {
            name = "Path Colour: " .. ((PATH.Colours[PATH.colour] or PATH.Colours[1])[1]),
            ["function"] = OpenPathColours
        },
        {
            name = "Size: " .. PATH.size,
            ["function"] = PathSettings_Callback(4)
        }
    }

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
            OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Jump Settings
-----------------------------
function OpenJumpSettings()
    UI.PATH:UpdateTitle("Jump Marker Settings")

    UI.PATH.options = {
        {
            name = "Enabled: " .. (PATH.showJumps and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(1)
        },
        {
            name = "Size: " .. PATH.markersize,
            ["function"] = MarkerSettings_Callback(2)
        },
        {
            name = "Marker Colours: " .. ((PATH.markerColours[PATH.markercolour] or PATH.markerColours[1])[1]),
            ["function"] = OpenMarkerColours
        },
        {
            name = "Jumps Ahead: " .. PATH.jumpsAhead,
            ["function"] = MarkerSettings_Callback(4)
        },
        {
            name = "Show Crouching: " .. (PATH.showCrouching and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(5)
        },
        {
            name = "Show Crouch Boost: " .. (PATH.showCrouchBoost and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(6)
        },
        {
            name = "Show Jump Cancel: " .. (PATH.showJumpCancel and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(7)
        },
        {
            name = "Type: " .. (PATH.drawtype and "Box" or "Circle"),
            ["function"] = MarkerSettings_Callback(8)
        },
    }

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
            OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Path Colours
-----------------------------
function OpenPathColours()
    UI.PATH:UpdateTitle("Path - Choose Colour")

    UI.PATH.options = {}

    for k, v in ipairs(PATH.Colours) do
        table.insert(UI.PATH.options, {
            name = v[1],
            ["function"] = function()
                PATH.colour = k
                OpenPathSettings()
            end
        })
    end

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
            OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Marker Colours
-----------------------------
function OpenMarkerColours()
    UI.PATH:UpdateTitle("Marker - Choose Colour")

    UI.PATH.options = {}

    for k, v in ipairs(PATH.markerColours) do
        table.insert(UI.PATH.options, {
            name = v[1],
            ["function"] = function()
                PATH.markercolour = k
                OpenJumpSettings()
            end
        })
    end

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
           OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Path Menu
-----------------------------
function OpenPathMenu()
    local source = PATH.record and "Server Record" or "Replay"
    local style = TIMER.StyleInfo[PATH.style].displayName
    local mode = TIMER:GetFullStateByStyleMode(PATH.style, PATH.mode)

    -- Existing panel
    if IsValid(UI.PATH) and UI.PATH.UpdateTitle then 
        UI.PATH:UpdateTitle("Routing Tool")

        UI.PATH.options = {
            {
                name = "Enabled: " .. (PATH.enabled and "On" or "Off"),
                ["function"] = Path_Callback(1)
            },
            {
                name = "Route: " .. source,
                ["function"] = Path_Callback(2)
            },
            {
                name = "Mode: " .. mode,
                ["function"] = Path_Callback(3)
            },
            {
                name = "Style: " .. style,
                ["function"] = Path_Callback(4)
            },
            {
                name = "Path Marker",
                ["function"] = OpenPathSettings
            },
            {
                name = "Jump Marker",
                ["function"] = OpenJumpSettings
            }
        }

        UI.PATH:RemoveNextPrevious()
        UI.PATH:UpdateLongestOption()
        UI.PATH.page = 1
        return
    end

    -- Create it the first time
    UI.PATH = UI:NumberedUIPanel("Routing Tool",
        {
            name = "Enabled: " .. (PATH.enabled and "On" or "Off"),
            ["function"] = Path_Callback(1)
        },
        {
            name = "Route: " .. source,
            ["function"] = Path_Callback(2)
        },
        {
            name = "Mode: " .. mode,
            ["function"] = Path_Callback(3)
        },
        {
            name = "Style: " .. style,
            ["function"] = Path_Callback(4)
        },
        {
            name = "Path Marker",
            ["function"] = OpenPathSettings
        },
        {
            name = "Jump Marker",
            ["function"] = OpenJumpSettings
        }
    )

    function UI.PATH:OnExit()
        UI.PATH = nil
    end
end

-----------------------------
-- Listeners
-----------------------------
NETWORK:GetNetworkMessage("pathmenu", function(_, data)
    local key = data[1]
    local value = data[2]

    if key == 1 then 
        PATH.enabled = value
    end

    OpenPathMenu()
end)

NETWORK:GetNetworkMessage("pathSettingsMenu", function(_, data)
    local key = data[1]
    local value = data[2]

    if key == 1 then 
        OpenPathSettings()
    elseif key == 2 then 
        PATH.type = value
        OpenPathSettings()
    end
end)

NETWORK:GetNetworkMessage("markerSettingsMenu", function(_, data)
    local key = data[1]
    local value = data[2]

    if key == 1 then 
        OpenJumpSettings()
    elseif key == 2 then 
        PATH.markersize = value
        OpenJumpSettings()
    elseif key == 4 then 
        PATH.jumpsAhead = value
        OpenJumpSettings()
    end
end)


-- Replay path
local landingBoxes = {}
local landingJumps = {}
local ReplayFrames = {}
local pathCells = {}
local ReplayType

local height = 0.1
local overlap = 0.5
local pathDistance = 100
local pathDistanceSqr = pathDistance * pathDistance
local pathCellSize = pathDistance * 2
local defaultColour = Color(0, 0, 255)

-- cache math
local mat = Material("zone/default")
local sin, cos = math.sin, math.cos
local pi = math.pi
local floor = math.floor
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
local function DrawRing(box, radius, col, thickness)
    if box.size ~= radius or box.drawtype ~= 2 then
        local center = box.pos + vec(0, 0, height)
        local ring = GetRing(radius)
        local points = {}

        for i = 1, #ring do
            points[i] = center + ring[i]
        end

        box.points, box.size, box.drawtype = points, radius, 2
    end

    local points = box.points
    for i = 2, #points do
        drawBeam(points[i - 1], points[i], thickness, 0, 1, col)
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
-- Index Full Trail Segments
-----------------------------
local function BuildPathCells()
    for i = 2, #ReplayFrames do
        local previous, pos = ReplayFrames[i - 1], ReplayFrames[i]
        local x, y, z = previous:Unpack()
        x, y, z = floor(x / pathCellSize), floor(y / pathCellSize), floor(z / pathCellSize)

        local column = pathCells[x]
        if not column then
            column = {}
            pathCells[x] = column
        end

        local row = column[y]
        if not row then
            row = {}
            column[y] = row
        end

        local cell = row[z]
        if not cell then
            cell = {}
            row[z] = cell
        end

        local from, to = ExtendBeam(previous, pos)
        cell[#cell + 1] = {previous = previous, pos = pos, from = from, to = to}
    end
end

-----------------------------
-- Draw Types
-----------------------------
local DrawTypes = {
    [1] = function(box, size, color, thickness)
        if box.size ~= size or box.drawtype ~= 1 then
            local pos = box.pos
            local corners = {
                pos + vec(-size, -size, height),
                pos + vec(size, -size, height),
                pos + vec(size, size, height),
                pos + vec(-size, size, height)
            }
            local points = {}

            for i = 1, 4 do
                local from, to = ExtendBeam(corners[i], corners[i % 4 + 1])
                points[#points + 1] = from
                points[#points + 1] = to
            end

            box.points, box.size, box.drawtype = points, size, 1
        end

        local points = box.points
        for i = 1, #points, 2 do
            drawBeam(points[i], points[i + 1], thickness, 0, 0, color)
        end
    end,

    [2] = function(box, size, color, thickness)
        DrawRing(box, size, color, thickness)
    end
}

-----------------------------
-- Draw Replay Path
-----------------------------
function Render:ReplayPath(depth, skybox)
    if depth or skybox then return end
    if not PATH.showPATH and not PATH.showJumps then return end
    if (#landingBoxes == 0) and (#ReplayFrames == 0) then return end

    local client = LocalPlayer()
    if not IsValid(client) then return end

    local target = client:GetObserverTarget()
    if IsValid(target) and target:IsPlayer() then client = target end

    -- Sizes
    local size = PATH.markersize or 6
    local linessize = PATH.size or 1

    -- Custom
    local markercol = (PATH.markerColours[PATH.markercolour] and PATH.markerColours[PATH.markercolour][2]) or defaultColour
    local linescol = (PATH.Colours[PATH.colour] and PATH.Colours[PATH.colour][2]) or defaultColour

    render.SetColorMaterial()

    -- Only inspect cells touching the existing draw radius, not the whole replay.
    if PATH.showPATH and ReplayType == "full" and #ReplayFrames > 1 then
        local posPlayer = client:GetPos()
        local x, y, z = posPlayer:Unpack()

        for cx = floor((x - pathDistance) / pathCellSize), floor((x + pathDistance) / pathCellSize) do
            local column = pathCells[cx]
            if not column then continue end

            for cy = floor((y - pathDistance) / pathCellSize), floor((y + pathDistance) / pathCellSize) do
                local row = column[cy]
                if not row then continue end

                for cz = floor((z - pathDistance) / pathCellSize), floor((z + pathDistance) / pathCellSize) do
                    local cell = row[cz]
                    if not cell then continue end

                    for i = 1, #cell do
                        local segment = cell[i]
                        if segment.previous:DistToSqr(posPlayer) <= pathDistanceSqr and segment.pos:DistToSqr(posPlayer) <= pathDistanceSqr then
                            drawBeam(segment.from, segment.to, linessize, 0, 0, linescol)
                        end
                    end
                end
            end
        end
    end

    -- Keep the current jump and upcoming jumps. Restart/rewind selects them again.
    local currentJump = client.jumps or 0
    local lastJump = currentJump + (PATH.jumpsAhead or 5)

    if PATH.showPATH and ReplayType ~= "full" then
        for jump = currentJump, lastJump do
            local boxes = landingJumps[jump]
            if not boxes then continue end

            for i = 1, #boxes do
                local box = boxes[i]
                local previous = box.previous
                if previous and previous.jump >= currentJump and previous.jump <= lastJump then
                    drawBeam(box.from, box.to, linessize, 0, 0, linescol)
                end
            end
        end
    end

    if not PATH.showJumps then return end
    local draw = DrawTypes[PATH.drawtype]
    if not draw then return end
    if PATH.drawtype == 2 then render.SetMaterial(mat) end

    for jump = currentJump, lastJump do
        local boxes = landingJumps[jump]
        if not boxes then continue end

        for i = 1, #boxes do
            local box = boxes[i]
            local color = markercol

            if box.crouchboost then
                if PATH.showCrouchBoost then color = PATH.crouchBoostColour end
            elseif box.crouch then
                if PATH.showCrouching then color = PATH.crouchColour end
            end

            draw(box, size, color, linessize)
        end
    end
end

-----------------------------
-- Show Path Networking
-----------------------------
NETWORK:GetNetworkMessage("showPath", function(_, args)
    table.Empty(landingBoxes)
    table.Empty(landingJumps)
    table.Empty(ReplayFrames)
    table.Empty(pathCells)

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

    BuildPathCells()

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

        local box = {
            pos = Vector(x, y, z + height),
            jump = jump or 0,
            crouch = crouch or false,
            crouchboost = crouchboost or false
        }

        local previous = landingBoxes[#landingBoxes]
        if previous then
            box.previous = previous
            box.from, box.to = ExtendBeam(previous.pos, box.pos)
        end

        landingBoxes[#landingBoxes + 1] = box
        local boxes = landingJumps[box.jump]
        if not boxes then
            boxes = {}
            landingJumps[box.jump] = boxes
        end
        boxes[#boxes + 1] = box
    end
end)

-- Clear path
NETWORK:GetNetworkMessage("pathClear", function()
    table.Empty(landingBoxes)
    table.Empty(landingJumps)
    table.Empty(ReplayFrames)
    table.Empty(pathCells)
end)