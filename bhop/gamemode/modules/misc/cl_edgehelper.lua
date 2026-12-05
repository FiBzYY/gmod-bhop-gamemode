--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: modules/misc/cl_edgehelper.lua
        desc: Ported edge helper for KZ
---------------------------------------------------------------------------]]

local edgeHelperCorners = {}
local setting_edgehelper = CreateClientConVar("bhop_edgehelper", "1", true, false, "Edge helper visibility")
local startedOnGround, START_CHECKING = {}, 0.1

local PLAYER_HULL_MIN, PLAYER_HULL_STAND = Core.HullMin, Core.HullStand
local PLAYER_HULL_DUCK, PLAYER_HULL_MAX = Core.HullDuck, Core.HullMax

local function IsHullOnSomething(origin)
    local endpoint = Vector(origin[1], origin[2], origin[3] - START_CHECKING)
    local trace = util.TraceHull({
        start = origin,
        endpos = endpoint,
        mins = PLAYER_HULL_MIN,
        maxs = PLAYER_HULL_MAX,
        mask = MASK_PLAYERSOLID,
        filter = LocalPlayer()
    })
    return trace.Hit
end

local function HowFarFromSide(origin, idx, add_this)
    local startpos = Vector(origin[1], origin[2], origin[3])
        
    for i = 0, 63 do 
        if idx == 0 then 
            startpos[1] = startpos[1] + add_this
        elseif idx == 1 then 
            startpos[2] = startpos[2] + add_this
        end
            
        if not IsHullOnSomething(startpos) then
            return 16 - (i / 4)
        end
    end

    return 0
end

function Track:EdgeHelper(client, cmd)
    if not setting_edgehelper:GetBool() then return end
    if not client:IsOnGround() or not client:Crouching() then 
        startedOnGround[client] = 0
        edgeHelperCorners[client]  = {}
        return
    end

    if startedOnGround[client] == 0 then 
        startedOnGround[client] = cmd:TickCount()
    end

    if cmd:TickCount() - startedOnGround[client] < START_CHECKING then return end
    local origin = client:GetPos()

    -- Edge Distance
    local distLeft = HowFarFromSide(origin, 0, -0.25)
    local distRight = HowFarFromSide(origin, 0, 0.25)
    local distFront = HowFarFromSide(origin, 1, -0.25)
    local distBack = HowFarFromSide(origin, 1, 0.25)

    if distLeft == 0 and distRight == 0 and distFront == 0 and distBack == 0 then 
        edgeHelperCorners[client] = {}
        return
    end

     edgeHelperCorners[client] = {
        origin + Vector(-16,  16, 0),
        origin + Vector( 16,  16, 0),
        origin + Vector(-16, -16, 0),
        origin + Vector( 16, -16, 0)
    }
end

-- Render
function Render:DrawEdgeHelper()
    if not setting_edgehelper:GetBool() then return end

    local client = LocalPlayer()
    local corners = edgeHelperCorners[client]
    if not corners or #corners == 0 then return end

    render.SetColorMaterial()

    local width = 0.1
    local colour = Color(0, 255, 0)
    local drawBeam = render.DrawBeam

    drawBeam(corners[1], corners[2], width, 0, 0, colour)
    drawBeam(corners[1], corners[3], width, 0, 0, colour)
    drawBeam(corners[3], corners[4], width, 0, 0, colour)
    drawBeam(corners[2], corners[4], width, 0, 0, colour)
end

-- Toggle
cvars.AddChangeCallback("bhop_edgehelper", function(convar_name, old_value, new_value)
    local client = LocalPlayer()
    if not new_value == "1" then 
        edgeHelperCorners[client] = {}
    end
end)