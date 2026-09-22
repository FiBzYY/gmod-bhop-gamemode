--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: essential/movement/sh_stamina.lua
		desc: CS:S Style stamina system.
        DOTO: Not fully insync with client side after landing
--------------------------------------------------------------------------------------]]

-- Stamina
local LastStam = LastStam or {}
local JumpPending = JumpPending or {}
local VelMod, Stam, jumpedThisFrame = {}, {}, {}
local lastGround, groundCount = {}, {}

hook.Add("EntityRemoved", "Movement.StaminaCleanup", function(client)
    LastStam[client], JumpPending[client], VelMod[client], Stam[client] = nil, nil, nil, nil
    jumpedThisFrame[client], lastGround[client], groundCount[client] = nil, nil, nil
end)

local ft, sqrt, pow, mp, og, ba = FrameTime, math.sqrt, math.pow, math.pow, FL_ONGROUND, bit.band
local STAMINA_MAX, STAMINA_COST_JUMP = Core.Max, Core.CostJump
local STAMINA_RECOVER_RATE, STAMINA_RATIO_BASE, STAMINA_RATIO_LIFT = Core.RecoverRate, Core.RatioBase, Core.RatioLift

local MaxSpeed, basejump = Core.MaxSpeed, Core.BaseJumpHeight

-----------------------------
-- Reduce Timers
-----------------------------
function Movement:ReduceTimers(client)
    local stam = Stam[client] or STAMINA_RATIO_LIFT
    local frame_ms = 1000 * ft()

    if stam > 0 then 
        stam = stam - frame_ms
        if stam < 0 then 
            stam = 0
        end
    end

    return stam
end

-----------------------------
-- Stamina Move
-----------------------------
function Movement:StaminaMove(client, data)
    if not IsValid(client) or client:IsBot() then return end
	if client:WaterLevel() > 1 then return end

	-- Safety
    if not IsFirstTimePredicted() then return end

    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]

    if not info or not info.stamina then
	    return
    end

    -- Ground
    local ground = client:GetGroundEntity()
    local groundEnt = ground ~= NULL or client:IsFlagSet(og)
    local onGround = groundEnt

    -- Input
    local buttons = data:GetButtons()
    local old = data:GetOldButtons()
    local keyJump = ba(buttons, IN_JUMP) ~= 0
    local pressedJump = keyJump and ba(old, IN_JUMP) == 0
    local velm = VelMod[client] or 1

    if not groundEnt then 
        groundCount[client] = 0
    end

	-- Maxspeed
    if onGround then 
        groundCount[client] = (groundCount[client] or 0) + 1
        data:SetMaxSpeed(MaxSpeed * velm)
    end

    local realGround = groundEnt and (groundCount[client] or 0) > 1
    local stam = self:ReduceTimers(client)

	-- WalkMove
    if stam > 0 and realGround and not keyJump then 
        local flRatio = (STAMINA_MAX - ((stam / 1000) * STAMINA_RECOVER_RATE)) / STAMINA_MAX
        local ref = 1 / STAMINA_RATIO_BASE
        local ratio = ft() / ref
        flRatio = pow(flRatio, ratio)

        local vel = data:GetVelocity()
        vel[1] = vel[1] * flRatio
        vel[2] = vel[2] * flRatio

        data:SetVelocity(vel)
    end

	-- On Jump
    if pressedJump and groundEnt then 
        local flRatio = 1

        if stam > 0 then 
            flRatio = (STAMINA_MAX - ((stam / 1000) * STAMINA_RECOVER_RATE)) / STAMINA_MAX
        end

        -- Using SetJumpPower seems to fix prediction lag on higher ping
        client:SetJumpPower(basejump * flRatio)
        JumpPending[client] = true
    end

	-- Recover
    if JumpPending[client] then 
        JumpPending[client] = false
        stam = (STAMINA_COST_JUMP / STAMINA_RECOVER_RATE) * 1000
    end

    local vel = data:GetVelocity()
    local speed2D = sqrt(mp(vel[1], 2) + mp(vel[2], 2))

	if info then 
		velCap = info.velocitycap
	end

	-- 400Vel Cap
    if groundEnt and style == 6 and speed2D > 0 and velCap ~= 0 then 
        local scale = velCap / speed2D
        if scale < 1 then 
            vel[1] = vel[1] * scale
            vel[2] = vel[2] * scale
            data:SetVelocity(vel)
        end
    end

	-- VelMod
    if onGround then 
        if velm < 1 then 
            velm = velm + ft() / 3
        end

        if velm > 1 then velm = 1 end 
        VelMod[client] = velm
    end

	-- Store it
    lastGround[client] = groundEnt
    Stam[client] = stam
end