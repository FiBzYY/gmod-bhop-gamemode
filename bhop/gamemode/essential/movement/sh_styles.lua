--[[----------------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential/movement/sh_movementstyles.lua
		desc: The file that handles all movement styles.
--------------------------------------------------------------------------------------]]

-- Boost timing
local BOOST_AMOUNT, BOOST_COST, ENERGY_REGEN, BOOST_DELAY, BOOST_UPAMOUNT = 400, 30, 20, 0.1, 2.8

-- Cache
local sqrt, fl, ct, clamp = math.sqrt, math.floor, CurTime, math.Clamp
local mw, ij, mn = MOVETYPE_WALK, IN_JUMP, MOVETYPE_NOCLIP

-- Config
local MovementType = Movement.MovementType

-----------------------------
-- Stripping movements
-----------------------------
function Movement:StrippingMovements(client, data, style, getMoveType, onGround, fmove, smove, umove, crouching)
	if getMoveType == mn then
		return fmove, smove, umove
	end

	local info = TIMER.StyleInfo[style]

	-- Style-specific caps such as Scroll are handled inside
	-- their setupMove so they aren't applied twice.
	if MovementType == 2 then
		fmove, smove, umove = self:CheckParameters(client, data, fmove, smove, umove)
	end

	-- Style restrictions only apply in the air.
	if not onGround and info then
		if info.restrictInput then
			fmove, smove = info.restrictInput(fmove, smove, data:GetButtons(), data:GetMoveAngles()[2], data:GetVelocity())
		end

		if info.setupMove then
			return info.setupMove(client, data, fmove, smove, umove, crouching)
		end
	end

	return fmove, smove, umove
end

-----------------------------
--  Gravity Style
-----------------------------
function Movement:GravityChange(client, style)
    if not IsValid(client) then return end

    local info = TIMER.StyleInfo[style]
    local desired = (info and info.gravitymultiplier) or 1

    local current = client:GetGravity()
    local curRounded = fl(current * 100) / 100
    local desRounded = fl(desired * 100) / 100

    -- Round it or breaks boosters
    if curRounded ~= desRounded then 
        if current == 0 or current == 1 then 
            client:SetGravity(desired)
        end
    end
end

-----------------------------
-- Jump Velocity
-----------------------------
function Movement:JumpVelocity(client, data, onGround)
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]

    if not info or not info.jumpvelocity then
	    return
    end

    if onGround and data:KeyDown(IN_JUMP) and not client.JumpedThisFrame then 
        client.JumpedThisFrame = true
    elseif not onGround then 
        client.JumpedThisFrame = false
    end

    if client.JumpedThisFrame and onGround then 
        local velocity = client:GetVelocity()
        local speed = sqrt(velocity[1]^2 + velocity[2]^2)

        if speed ~= 0 then 
    	    if info then 
                velocityMultiplier = info.velocitymultiplier
		        minVelocity = info.minvelocity
	        end

            if velocityMultiplier ~= 0 then 
                velocity[1] = velocity[1] * velocityMultiplier
                velocity[2] = velocity[2] * velocityMultiplier
            end

            if minVelocity ~= 0 and speed < minVelocity then 
                local factor = (speed / minVelocity)
                velocity[1] = velocity[1] / factor
                velocity[2] = velocity[2] / factor
            end

            -- Since mv:SetVelocity we use client:SetVelocity for speed updates
            local state = SERVER and client.lj
            if state then LJStats:CheckMovement(client) end

            client:SetVelocity(velocity - client:GetVelocity())

            -- Allow this exact style impulse, after checking for an existing map boost.
            if state then state.styleboost = client:GetBaseVelocity() end
        end
    end
end

-----------------------------
-- Energy Boost
-----------------------------
function Movement:EnergyBoost(client, data)
    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]

    if not info or not info.energyboost then
	    return
    end

    local currentTime = ct()

    -- Init energy
    client.energy = client.energy or 100
    client.energyLast = client.energyLast or currentTime
    client.nextBoost = client.nextBoost or 0

    -- Regen
    local diff = currentTime - client.energyLast

    if diff > 0 then 
        client.energy = clamp(client.energy + (diff * ENERGY_REGEN), 0, 100)
        client.energyLast = currentTime
    end

    -- Conditions
    if not client:KeyPressed(IN_ATTACK) then return end 
    if client.InStartZone then return end 

    -- Delay
    if currentTime < client.nextBoost then return end

    -- Enough energy?
    if client.energy < BOOST_COST then return end

    -- Consume energy
    client.energy = client.energy - BOOST_COST
    client.nextBoost = currentTime + BOOST_DELAY

    -- Boost
    local vel = data:GetVelocity()
    local forward = data:GetMoveAngles():Forward()

    data:SetVelocity(Vector(vel[1] + (forward[1] * BOOST_AMOUNT), vel[2] + (forward[2] * BOOST_AMOUNT), vel[3] + (forward[3] * BOOST_UPAMOUNT * BOOST_AMOUNT)))
end