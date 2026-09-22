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
function Paint:TraceEye(client, out)
    if not IsValid(client) then return end 

    local eyePos, angles = client:EyePos(), client:EyeAngles() 
    local tr = util.TraceLine({
        start = eyePos,
        endpos = eyePos + angles:Forward() * Paint.TraceDistance,
        mask = MASK_SHOT,
        filter = function(ent)
            return ent ~= client
        end
    })

    if tr.Hit and out then 
        out.x = tr.HitPos.x
        out.y = tr.HitPos.y
        out.z = tr.HitPos.z
    end

    return tr
end

-----------------------------
--  Add Paint
-----------------------------
function Paint:AddPaint(client, colorID, sizeID)
    if colorID == 0 or not Paint.Sprites[colorID] then 
        colorID = math.random(1, #Paint.Colors)
    end

    if sizeID == 0 then 
        sizeID = math.random(1, #self.Sizes - 1)
    end

    local tr = self:TraceEye(client)
    if not tr or not tr.Hit then return end 

    NETWORK:StartNetworkMessage(nil, "PaintDecal", tr.HitPos, tr.HitNormal, colorID, sizeID)
end

-----------------------------
--  Networking
-----------------------------
if CLIENT then 
    NETWORK:GetNetworkMessage("PaintDecal", function(_, data)
        local client = LocalPlayer()
        local level = client:GetNWInt("vipLevel", 0)

        if level < 1 then return end

        local pos, normal = data[1], data[2] 
        local colorID, sizeID = data[3], data[4] 
        local decal = Paint.Sprites[colorID] and Paint.Sprites[colorID][sizeID]

        if decal then 
            util.Decal(decal, pos + normal, pos - normal)
        end
    end)
end