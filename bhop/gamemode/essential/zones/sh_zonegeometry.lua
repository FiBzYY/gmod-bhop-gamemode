--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: essential/zones/sh_zonesgeometry.lua
        desc: Zones geometry for polygon zones
---------------------------------------------------------------------------]]

-- Upright polygon zones. Points are ordered {x, y} pairs in world space.
Zones = Zones or {}

local abs, min, max, sqrt = math.abs, math.min, math.max, math.sqrt
local epsilon = 0.000001

local function Cross(a, b, c)
    return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
end

local function OnSegment(a, b, p)
    return abs(Cross(a, b, p)) <= epsilon and p[1] >= min(a[1], b[1]) - epsilon and p[1] <= max(a[1], b[1]) + epsilon and p[2] >= min(a[2], b[2]) - epsilon and p[2] <= max(a[2], b[2]) + epsilon
end

local function EdgesCross(a, b, c, d)
    local ab, ad, ca, cb = Cross(a, b, c), Cross(a, b, d), Cross(c, d, a), Cross(c, d, b)
    return ((ab > epsilon and ad < -epsilon or ab < -epsilon and ad > epsilon) and (ca > epsilon and cb < -epsilon or ca < -epsilon and cb > epsilon)) or OnSegment(a, b, c) or OnSegment(a, b, d) or OnSegment(c, d, a) or OnSegment(c, d, b)
end

local function InTriangle(p, a, b, c)
    return Cross(a, b, p) >= -epsilon and Cross(b, c, p) >= -epsilon and Cross(c, a, p) >= -epsilon
end

local function MakePart(points, indices)
    local first = points[indices[1]]
    local xmin, xmax, ymin, ymax = first[1], first[1], first[2], first[2]
    local planes = {}

    for i = 1, #indices do
        local a, b = points[indices[i]], points[indices[i % #indices + 1]]
        xmin, xmax = min(xmin, a[1]), max(xmax, a[1])
        ymin, ymax = min(ymin, a[2]), max(ymax, a[2])
        local nx, ny = b[2] - a[2], a[1] - b[1]
        local length = sqrt(nx * nx + ny * ny)
        nx, ny = nx / length, ny / length
        planes[#planes + 1] = {nx, ny, nx * a[1] + ny * a[2]}
    end

    -- Rectangle axes are also required for an exact polygon/hull overlap.
    planes[#planes + 1] = {1, 0, xmax}
    planes[#planes + 1] = {-1, 0, -xmin}
    planes[#planes + 1] = {0, 1, ymax}
    planes[#planes + 1] = {0, -1, -ymin}

    return {indices = indices, planes = planes}
end

function Zones:BuildPolygon(input)
    if type(input) ~= "table" or #input < 3 then return nil, "A polygon needs at least three corners." end

    local points = {}

    for i = 1, #input do
        local point = input[i]
        if type(point) ~= "table" then return nil, "Invalid polygon corner." end
        local x, y = point[1], point[2]
        if type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y or abs(x) > 3.402823466e38 or abs(y) > 3.402823466e38 then return nil, "Invalid polygon coordinates." end
        local previous = points[#points]
        if not previous or previous[1] ~= x or previous[2] ~= y then points[#points + 1] = {x, y} end
    end

    if #points > 1 and points[1][1] == points[#points][1] and points[1][2] == points[#points][2] then
        table.remove(points)
    end

    -- Remove redundant straight-line corners, but reject edges that double back.
    local changed = true

    while changed and #points >= 3 do
        changed = false
        for i = #points, 1, -1 do
            local a, b, c = points[(i - 2) % #points + 1], points[i], points[i % #points + 1]
            if abs(Cross(a, b, c)) <= epsilon then
                if not OnSegment(a, c, b) then return nil, "Polygon edges cannot double back." end
                table.remove(points, i)
                changed = true
                break
            end
        end
    end

    if #points < 3 then return nil, "The corners must enclose an area." end

    local area = 0

    for i = 1, #points do
        local a, b = points[i], points[i % #points + 1]
        area = area + a[1] * b[2] - b[1] * a[2]
        for j = i + 1, #points do
            if j ~= i + 1 and not (i == 1 and j == #points) then
                if EdgesCross(a, b, points[j], points[j % #points + 1]) then
                    return nil, "Polygon edges cannot cross or touch each other. Click around the outline in order."
                end
            end
        end
    end

    if abs(area) <= epsilon then return nil, "The corners must enclose an area." end
    if area < 0 then
        local reversed = {}
        for i = #points, 1, -1 do reversed[#reversed + 1] = points[i] end
        points = reversed
    end

    local indices, triangles, convex = {}, {}, true
    for i = 1, #points do
        indices[i] = i
        if Cross(points[(i - 2) % #points + 1], points[i], points[i % #points + 1]) < 0 then convex = false end
    end

    if convex then
        for i = 2, #points - 1 do triangles[#triangles + 1] = {1, i, i + 1} end
    else
        local remaining = {}
        for i = 1, #indices do remaining[i] = i end
        while #remaining > 3 do
            local clipped = false
            for i = 1, #remaining do
                local a, b, c = remaining[(i - 2) % #remaining + 1], remaining[i], remaining[i % #remaining + 1]
                local ear = Cross(points[a], points[b], points[c]) > epsilon
                if ear then
                    for _, index in ipairs(remaining) do
                        if index ~= a and index ~= b and index ~= c and InTriangle(points[index], points[a], points[b], points[c]) then
                            ear = false
                            break
                        end
                    end
                end
                if ear then
                    triangles[#triangles + 1] = {a, b, c}
                    table.remove(remaining, i)
                    clipped = true
                    break
                end
            end
            if not clipped then return nil, "Could not triangulate this outline. Check its corners." end
        end
        triangles[#triangles + 1] = remaining
    end

    local shape = {points = points, triangles = triangles, parts = {}, minx = points[1][1], maxx = points[1][1], miny = points[1][2], maxy = points[1][2]}

    for _, point in ipairs(points) do
        shape.minx, shape.maxx = min(shape.minx, point[1]), max(shape.maxx, point[1])
        shape.miny, shape.maxy = min(shape.miny, point[2]), max(shape.maxy, point[2])
    end

    if convex then
        shape.parts[1] = MakePart(points, indices)
    else
        for _, triangle in ipairs(triangles) do shape.parts[#shape.parts + 1] = MakePart(points, triangle) end
    end

    -- A concave zone's bounding-box centre can be outside the zone.
    local bestRadius = -1

    for _, triangle in ipairs(triangles) do
        local a, b, c = points[triangle[1]], points[triangle[2]], points[triangle[3]]
        local ab = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
        local bc = sqrt((b[1] - c[1]) ^ 2 + (b[2] - c[2]) ^ 2)
        local ca = sqrt((c[1] - a[1]) ^ 2 + (c[2] - a[2]) ^ 2)
        local perimeter = ab + bc + ca
        local radius = Cross(a, b, c) / perimeter

        if radius > bestRadius then
            bestRadius = radius
            shape.center = {(bc * a[1] + ca * b[1] + ab * c[1]) / perimeter, (bc * a[2] + ca * b[2] + ab * c[2]) / perimeter}
        end
    end

    return shape
end

local function PlaneLimit(plane, mins, maxs)
    local x, y = plane[1], plane[2]
    return plane[3] - x * (x >= 0 and mins[1] or maxs[1]) - y * (y >= 0 and mins[2] or maxs[2])
end

function Zones:PolygonContains(shape, bottom, top, pos, mins, maxs)
    if pos[3] < bottom - maxs[3] or pos[3] > top - mins[3] then return false end

    for _, part in ipairs(shape.parts) do
        local inside = true
        for _, plane in ipairs(part.planes) do
            if plane[1] * pos[1] + plane[2] * pos[2] > PlaneLimit(plane, mins, maxs) + epsilon then
                inside = false
                break
            end
        end
        if inside then return true end
    end

    return false
end

local function ClipInterval(enter, leave, start, delta, limit)
    if abs(delta) <= epsilon then
        if start > limit + epsilon then return end
    elseif delta > 0 then
        leave = min(leave, (limit - start) / delta)
    else
        enter = max(enter, (limit - start) / delta)
    end

    if enter > leave + epsilon then return end
    return enter, leave
end

function Zones:SweepPolygon(shape, bottom, top, start, finish, mins, maxs, leaving)
    local dx, dy, dz = finish[1] - start[1], finish[2] - start[2], finish[3] - start[3]
    local intervals = {}

    for _, part in ipairs(shape.parts) do
        local enter, leave = ClipInterval(0, 1, start[3], dz, top - mins[3])
        if enter then enter, leave = ClipInterval(enter, leave, -start[3], -dz, maxs[3] - bottom) end
        if enter then
            for _, plane in ipairs(part.planes) do
                enter, leave = ClipInterval(enter, leave, plane[1] * start[1] + plane[2] * start[2], plane[1] * dx + plane[2] * dy, PlaneLimit(plane, mins, maxs))
                if not enter then break end
            end
        end
        if enter then intervals[#intervals + 1] = {enter, leave} end
    end

    if #intervals == 0 then return end
    table.sort(intervals, function(a, b) return a[1] < b[1] end)
    if not leaving then return max(0, intervals[1][1]) end

    -- Merge touching triangle intervals, so internal diagonals never end a run.
    local finish = intervals[1][2]
    if intervals[1][1] > epsilon then return end
    for i = 2, #intervals do
        if intervals[i][1] > finish + epsilon then break end
        finish = max(finish, intervals[i][2])
    end

    return min(1, finish)
end

-- Static polygon blockers use the same convex pieces as the timer checks.
function Zones:SetupPolygonPhysics(ent, shape, bottom, top)
    local origin, meshes = ent:GetPos(), {}

    for _, part in ipairs(shape.parts) do
        local vertices = {}
        for _, index in ipairs(part.indices) do
            local point = shape.points[index]
            vertices[#vertices + 1] = Vector(point[1], point[2], bottom) - origin
            vertices[#vertices + 1] = Vector(point[1], point[2], top) - origin
        end
        meshes[#meshes + 1] = vertices
    end

    ent:SetSolid(SOLID_VPHYSICS)

    if not ent:PhysicsInitMultiConvex(meshes) then return false end

    ent:EnableCustomCollisions()
    ent:SetMoveType(MOVETYPE_NONE)

    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then phys:EnableMotion(false) end

    return true
end