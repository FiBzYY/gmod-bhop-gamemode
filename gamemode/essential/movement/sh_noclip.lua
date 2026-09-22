--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: essential/movement/sh_noclip.lua
		desc: Custom noclip overwrites.
--------------------------------------------------------------------------------------]]

local ZeroAng, ij, id, is = Angle(0, 0, 0), IN_JUMP, IN_DUCK, IN_SPEED
local frametime = FrameTime

-----------------------------------------
-- Custom Noclip speed
-----------------------------------------
function Movement:NoclipSpeed(client, data)
    local walk, shift, duck = client:GetNWInt("noclipwalk", 1000), client:GetNWInt("noclipshift", 3000), client:GetNWInt("noclipduck", 500)
    local isSmooth = client.smoothnoclip

	if isSmooth then 
		walk = client:GetNWInt("noclipwalk", 1000) * 1.6
	end

	-- Keys
    if data:KeyDown(is) then 
        walk = shift
    elseif data:KeyDown(id) then 
        walk = duck
    end

	-- Angles
    local ang = data:GetMoveAngles()
    local f, r = ang:Forward(), ang:Right()
    local wish = f * data:GetForwardSpeed() + r * data:GetSideSpeed()
	local wishspd = wish:Length()

	-- wishspeed
	if wishspd > 0 then wish = wish / wishspd end

    if data:KeyDown(ij) then 
        wish[3] = 1
    elseif data:KeyDown(id) and not isSmooth then 
        wish[3] = -1
    end

	-- Default
    if not isSmooth then 
        local vel = wish * walk

        data:SetVelocity(vel)
        data:SetOrigin(data:GetOrigin() + frametime() * vel)
        return
    end

    local vel = data:GetVelocity()
	local dot = vel:Dot(wish)
	local addspeed = walk - dot

	if addspeed > 0 then 
		local accelspeed = walk * frametime() * 5
		if accelspeed > addspeed then accelspeed = addspeed end

		vel:Add(wish * accelspeed)
	end

	-- Smoothing
    local spd = vel:Length()
    if spd > 0 then 
        local maxspeed = walk
        local friction, speedmult = 4, 0.4

        local control = spd < (maxspeed * speedmult) and (maxspeed * speedmult) or spd
        local drop = control * friction * frametime()

        local newspeed = spd - drop
        if newspeed < 0 then newspeed = 0 end

        vel = vel * (newspeed / spd)
    end

    data:SetVelocity(vel)
    data:SetOrigin(data:GetOrigin() + frametime() * vel)
end

-----------------------------
-- Prepare Noclip Movement
-----------------------------
function Movement:PrepareNoclip(client, data, getMoveType)
	if getMoveType == MOVETYPE_NOCLIP then 
		if not client.customNoclip then 
			client.customNoclip = true
			client:SetNotSolid(true)
			client:SetSolid(SOLID_NONE)
		end

		client:SetViewPunchAngles(ZeroAng)
		client:SetGroundEntity(NULL)

		Movement:NoclipSpeed(client, data)

		return true
	elseif client.customNoclip then 
		client.customNoclip = nil
		client:SetNotSolid(false)
		client:SetSolid(SOLID_BBOX)
	end

	return false
end