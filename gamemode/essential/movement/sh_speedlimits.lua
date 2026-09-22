--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: essential/movement/sh_speedlimits.lua
		desc: handles movement speed limits usefull for CS:S stamina
--------------------------------------------------------------------------------------]]

local sqrt = math.sqrt
local DuckFactor = Core.DuckSpeedFactor
local WalkSpeed, DuckSpeed = Core.WalkSpeed, Core.DuckWalkSpeed

--------------------------------------
-- Handle Ducking Speed Crop
-- desc: Limit crouching input speeds
---------------------------------------
function Movement:HandleDuckingSpeedCrop(client, fmove, smove, umove, crouching)
	if crouching then
		local f = DuckFactor

		fmove = fmove * f
		smove = smove * f
		umove = umove * f
	end

	return fmove, smove, umove
end

-------------------------------------------
-- Check Parameters
-- desc: Limit input speeds by maxspeed
--------------------------------------------
function Movement:CheckParameters(client, data, fmove, smove, umove)
	local maxspeed = data:GetMaxSpeed()
	local maxspeedSqr = maxspeed * maxspeed

	local spd = fmove * fmove + smove * smove + umove * umove

	if spd ~= 0 and spd > maxspeedSqr then
		local magnitude = sqrt(spd)
		local ratio = maxspeed / magnitude

		fmove = fmove * ratio
		smove = smove * ratio
		umove = umove * ratio

		data:SetForwardSpeed(fmove)
		data:SetSideSpeed(smove)
		data:SetUpSpeed(umove)
	end

	return fmove, smove, umove
end

-----------------------------
-- Snap Crouch Speed
-- desc: Instant duck speed
-----------------------------
function Movement:SnapCrouchSpeed(client, data, onGround)
	if not onGround then data:SetMaxClientSpeed(WalkSpeed) end
	if onGround then data:SetMaxClientSpeed(WalkSpeed) end
	if data:KeyDown(IN_DUCK) then data:SetMaxClientSpeed(DuckSpeed) end
end