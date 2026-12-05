--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: essential/utilities/sh_mathvectors.lua
		desc: math functions that come in handy in most scenarios.
---------------------------------------------------------------------------]]

local mpi, cos, sin, sqrt = math.pi, math.cos, math.sin, math.sqrt
local DEG2RAD, FLT_EPSILON = mpi / 180, 1.192092896e-07

-- Source Angle Vectors
function UTIL:AngleVectors(angles, forward, right, up)
    local angle
    local sr, sp, sy, cr, cp, cy

    angle = angles[2] * DEG2RAD
    sy = sin(angle)
    cy = cos(angle)

    angle = angles[1] * DEG2RAD
    sp = sin(angle)
    cp = cos(angle)

    angle = angles[3] * DEG2RAD
    sr = sin(angle)
    cr = cos(angle)

    if forward then 
        forward[1] = cp * cy
        forward[2] = cp * sy
        forward[3] = -sp
    end

    if right then 
        right[1] = -sr * sp * cy + cr * sy
        right[2] = -sr * sp * sy - cr * cy
        right[3] = -sr * cp
    end

    if up then 
        up[1] = cr * sp * cy + sr * sy
        up[2] = cr * sp * sy - sr * cy
        up[3] = cr * cp
    end
end

local function RSqrt(a)
    return 1 / sqrt(a)
end

-- Vector Normalize
function UTIL:VectorNormalize(vec)
    local sqrlen = vec[1] * vec[1] + vec[2] * vec[2] + vec[3] * vec[3] + FLT_EPSILON

    local invlen = RSqrt(sqrlen)

    vec[1] = vec[1] * invlen
    vec[2] = vec[2] * invlen
    vec[3] = vec[3] * invlen

    return sqrlen * invlen
end

-- Vector Copy
function UTIL:VectorCopy(fromVec, toVec)
    toVec[1] = fromVec[1]
    toVec[2] = fromVec[2]
    toVec[3] = fromVec[3]
end

-- Vector Scale
function UTIL:VectorScale(vec, scale)
    return vec[1] * scale, vec[2] * scale, vec[3] * scale
end

-- Dot Product
function UTIL:DotProduct(vec1, vec2)
    return vec1[1] * vec2[1] + vec1[2] * vec2[2] + vec1[3] * vec2[3]
end

-- Vector Subtract
function UTIL:VectorSubtract(a, b, result)
    result[1] = a[1] - b[1]
    result[2] = a[2] - b[2]
    result[3] = a[3] - b[3]
end

-- Vector Add
function UTIL:VectorAdd(a, b, result)
    result[1] = a[1] + b[1]
    result[2] = a[2] + b[2]
    result[3] = a[3] + b[3]
end

-- Vector2Lerp
function UTIL:Vector2Lerp(from, to, t)
    return Vector(from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t, 0)
end