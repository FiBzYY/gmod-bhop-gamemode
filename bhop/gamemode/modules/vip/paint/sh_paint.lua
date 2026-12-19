--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/vip//paint/sh_paint.lua
		desc: shared paint Module 
---------------------------------------------------------------------------]]

-- Paint Tables
Paint = Paint or {}

Paint.Distance = 1 
Paint.TickInterval = 0.01 
Paint.TraceDistance = 100000 

Paint.LastPaintPos = Paint.LastPaintPos or {}
Paint.PaintingHeld = Paint.PaintingHeld or {}
Paint.PlayerPaintColour = {} 
Paint.PlayerPaintSize = {} 
Paint.Sprites = {}

-----------------------------
-- Paint Colours
-----------------------------
Paint.Colors = {
    [0] = { "Random", "random" },
    { "White", "white" },
    { "Black", "black" },
    { "Blue", "blue" },
    { "Light Blue", "lightblue" },
    { "Brown", "brown" },
    { "Cyan", "cyan" },
    { "Green", "green" },
    { "Dark Green", "darkgreen" },
    { "Red", "red" },
    { "Orange", "orange" },
    { "Yellow", "yellow" },
    { "Pink", "pink" },
    { "Light Pink", "lightpink" },
    { "Purple", "purple" }
}

-----------------------------
-- Paint Sizes
-----------------------------
Paint.Sizes = {
    { "Random", "", 16 },
    { "Small", "", 16 },
    { "Medium", "_med", 32 },
    { "Large", "_large", 64 }
}

-----------------------------
-- Init Decals
-----------------------------
function Paint:InitDecals()
    for col = 0, #self.Colors do 
        self.Sprites[col] = {}

        for sz = 1, #self.Sizes do 
            local mat = "decals/paint/paint_" .. self.Colors[col][2] .. self.Sizes[sz][2]
            game.AddDecal("paint_" .. self.Colors[col][2] .. self.Sizes[sz][2], mat)

            if SERVER then
                resource.AddFile("materials/" .. mat .. ".vmt")
                resource.AddFile("materials/" .. mat .. ".vtf")
                resource.AddFile("materials/decals/paint/paint_decal.vtf")
            end

            self.Sprites[col][sz - 1] = "paint_" .. self.Colors[col][2] .. self.Sizes[sz][2]
        end
    end
end

-----------------------------
--  Trace Eye Tracking
-----------------------------
function Paint:TraceEye(client)
    local eyePos = client:EyePos()
    return util.TraceLine({
        start = eyePos,
        endpos = eyePos + client:EyeAngles():Forward() * self.TraceDistance,
        mask = MASK_SHOT,
        filter = client
    })
end

-----------------------------
-- Live and saved decals
-----------------------------
if CLIENT then
    local function CanSeePaint()
        local client = LocalPlayer()
        return IsValid(client) and VIP:GetVIPLevel(client) >= 1
    end

    local function DrawPaint(pos, normal, colorID, sizeID)
        local decal = Paint.Sprites[colorID] and Paint.Sprites[colorID][sizeID]
        if decal then
            util.Decal(decal, pos + normal, pos - normal)
        end
    end

    NETWORK:GetNetworkMessage("PaintDecal", function(_, data)
        if not CanSeePaint() then return end
        DrawPaint(data[1], data[2], data[3], data[4])
    end)

    NETWORK:GetNetworkMessage("PaintLoad", function(_, points)
        if not CanSeePaint() then return end

        for i = 1, #points do
            local p = points[i]
            DrawPaint(Vector(p[1], p[2], p[3]), Vector(p[4], p[5], p[6]), p[7], p[8])
        end
    end)
end
