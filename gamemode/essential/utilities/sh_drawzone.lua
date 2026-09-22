--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam)

		file: essential/utilities/sh_drawzone.lua
		desc: Easy to use draw zone functions.
---------------------------------------------------------------------------]]

local matCache = {}
local DEFAULT_ZONE_MAT, noang = "zone/default", Angle(0, 0, 0)

local function GetZoneMaterial(path)
    if not path or path == "" then 
        path = DEFAULT_ZONE_MAT
    end

    local mat = matCache[path]
    if not mat then 
        mat = Material(path)
        matCache[path] = mat
    end

    return mat
end

local function GetZoneMatPath()
    local t = theme.getTheme(THEME_ZONES)

    if not t or not t.settings then 
        return DEFAULT_ZONE_MAT
    end

    return t.settings.material or DEFAULT_ZONE_MAT
end

local overlap = 0.4
local function ExtendBeam(p1, p2)
    if not p1 or not p2 then return p1, p2 end

    local dir = (p2 - p1):GetNormalized()
    return p1 - dir * overlap, p2 + dir * overlap
end

function UTIL:DrawZone(min, max, colour, fill, pos, IsZoneEditor)
    local drawBeam = render.DrawBeam
    pos = pos or vector_origin

    local p1 = pos + Vector(min[1], min[2], min[3])
    local p2 = pos + Vector(min[1], max[2], min[3])
    local p3 = pos + Vector(max[1], max[2], min[3])
    local p4 = pos + Vector(max[1], min[2], min[3])
    local p5 = pos + Vector(min[1], min[2], max[3])
    local p6 = pos + Vector(min[1], max[2], max[3])
    local p7 = pos + Vector(max[1], max[2], max[3])
    local p8 = pos + Vector(max[1], min[2], max[3])

    if not fill then 
        local t = theme.getTheme(THEME_ZONES)
        local mat = t.settings.material or DEFAULT_ZONE_MAT
        local width = t.settings.width or 1
        local simple = t.settings.simple or false

        if fill or IsZoneEditor then 
            mat = DEFAULT_ZONE_MAT
        end

        if IsZoneEditor then 
            width = 1
        end

        render.SetMaterial(GetZoneMaterial(mat))

        local texScale = 150
        local sx = (max[1] - min[1]) / texScale
        local sy = (max[2] - min[2]) / texScale
        local sz = (max[3] - min[3]) / texScale

        local function Beam(a, b, scale)
            a, b = ExtendBeam(a, b)
            drawBeam(a, b, width, 0, scale, colour)
        end

        -- Bottom
        Beam(p1, p2, sy)
        Beam(p2, p3, sx)
        Beam(p3, p4, sy)
        Beam(p4, p1, sx)

        if not simple or IsZoneEditor then 
            -- Top
            Beam(p5, p6, sy)
            Beam(p6, p7, sx)
            Beam(p7, p8, sy)
            Beam(p8, p5, sx)

            -- Verticals
            Beam(p1, p5, sz)
            Beam(p2, p6, sz)
            Beam(p3, p7, sz)
            Beam(p4, p8, sz)
        end
    else
        render.SetColorMaterial()
        render.DrawBox(pos, noang, min, max, ColorAlpha(colour, 30), true)
    end
end