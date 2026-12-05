--[[----------------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: essential/movement/sh_speedlimits.lua
		desc: handles movement speed limits useful for CS:S stamina
--------------------------------------------------------------------------------------]]

local sqrt = math.sqrt
local DuckFactor = Movement.DuckSpeedFactor
local WalkSpeed, DuckSpeed = Movement.WalkSpeed, Movement.DuckWalkSpeed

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

-----------------------------
-- Cap Ground Speed
-- desc: limits ground speeds
-----------------------------
function Movement:CapGroundSpeed(client, data, style)
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]
    local velCap = info.velocitycap

    if style == 6 and velCap and velCap > 0 then
        local vel = data:GetVelocity()
        local speed2D = vel:Length2D()

        if speed2D > velCap then
            local scale = velCap / speed2D
            vel[1] = vel[1] * scale
            vel[2] = vel[2] * scale
            data:SetVelocity(vel)
        end
    end
end