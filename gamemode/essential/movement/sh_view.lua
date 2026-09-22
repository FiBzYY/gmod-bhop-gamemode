--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam) edited by fibzy

		file: essential/movement/sh_view.lua
		desc: The main file view that facilitates movement.
--------------------------------------------------------------------------------------]]

local util_TraceHull, util_TraceLine, mm = util.TraceHull, util.TraceLine, math.min
local Iv, Vector = IsValid, Vector
local IN_DUCK, FL_DUCKING = IN_DUCK, FL_DUCKING

-----------------------------
-- Hulls / movement
-----------------------------
local HullStand, ViewStand, ViewDuck, HullDuck = Core.HullStand, Core.ViewStand, Core.ViewDuck, Core.HullDuck
local HullMin, HullMax, EyeClearance = Core.HullMin, Core.HullMax, Core.EyeClearance

-----------------------------
--  Movement CFG Cache
-----------------------------
local FixCrouchSnap = Core.FixCrouchSnap

------------------------------------
-- Ducking States
------------------------------------
function Movement:FullyDucked(client, data)
	return data:KeyDown(IN_DUCK) and client:IsFlagSet(FL_DUCKING)
end

function Movement:Ducking(client, data)
	return data:KeyDown(IN_DUCK) and not client:IsFlagSet(FL_DUCKING)
end

function Movement:UnDucking(client, data)
	return not data:KeyDown(IN_DUCK) and client:IsFlagSet(FL_DUCKING)
end

function Movement:NotDucked(client, data)
	return not self:Ducking(client, data) and not self:FullyDucked(client, data) and not self:UnDucking(client, data)
end

-----------------------------------------
-- Install View Collisions
-----------------------------------------
function Movement:InstallView(client, data)
    if not Iv(client) or not client:Alive() then return end

    local origin = data:GetOrigin()
    local posX, posY, posZ = origin:Unpack()

    local ducked = client:Crouching()
    local hull = ducked and HullDuck or HullStand
    local view = ducked and ViewDuck or ViewStand

    local hullZ, viewZ = hull[3], view[3]
    local startZ = posZ + hullZ
    local endZ = startZ + (viewZ - hullZ) + EyeClearance
	local mins = Vector(HullMin[1], HullMin[2], HullMin[3])
	local maxs = Vector(HullMax[1], HullMax[2], HullMax[3])

	-- Trace
    local tr = util_TraceHull({
        start = Vector(posX, posY, startZ),
        endpos = Vector(posX, posY, endZ),
        mins = mins, maxs = maxs,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT,
        filter = function(ent)
            if ent == client then return false end
            if ent:IsPlayer() then return false end
            return true
        end,
    })

	-- fraction
	if tr.Fraction < 1 then 
		local hitZ = startZ + (endZ - startZ) * tr.Fraction
		local newOffsetZ = hitZ - posZ - EyeClearance
		local est = startZ + (endZ - startZ) * tr.Fraction - posZ - EyeClearance
		local offset = client:GetCurrentViewOffset()

		-- Is Ducked?
		if ducked then
			offset[3] = est
		else
			offset[3] = mm(est, offset[3])
		end

		client:SetCurrentViewOffset(offset)
	else
		if not FixCrouchSnap then 
			if self:NotDucked(client, data) then 
				client:SetCurrentViewOffset(ViewStand)
			elseif self:FullyDucked(client, data) then
				client:SetCurrentViewOffset(ViewDuck)
			end
		end
	end
end