--[[----------------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential/movement/sh_stamina.lua
		desc: CS:S Style stamina system.
--------------------------------------------------------------------------------------]]

local ft, pow, ba = FrameTime, math.pow, bit.band
local STAMINA_MAX, STAMINA_COST_JUMP = Movement.Max, Movement.CostJump
local STAMINA_RECOVER_RATE, STAMINA_RATIO_BASE, STAMINA_RATIO_LIFT = Movement.RecoverRate, Movement.RatioBase, Movement.RatioLift

local MaxSpeed, basejump = Movement.MaxSpeed, Movement.BaseJumpHeight

-- Player DT Float 0 stores stamina milliseconds; Bool 0 tracks stamina ownership.
-- These values rewind with prediction, unlike ordinary Lua tables.
local STAMINA_VALUE, STAMINA_ACTIVE = 0, 0

function Movement:ClearStamina(client)
    client:SetDTFloat(STAMINA_VALUE, STAMINA_RATIO_LIFT)
    client:SetDTBool(STAMINA_ACTIVE, false)
    client:SetJumpPower(Movement.JumpHeight)
end

-----------------------------
-- Reduce Timers
-----------------------------
function Movement:ReduceTimers(client)
    local stam = client:GetDTFloat(STAMINA_VALUE)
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

    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]

    if not info or not info.stamina then
        if client:GetDTBool(STAMINA_ACTIVE) then
            self:ClearStamina(client)
        end

        return
    end

    client:SetDTBool(STAMINA_ACTIVE, true)

    -- Run on every prediction pass using the restored stamina value.
    local stam = self:ReduceTimers(client)
    client:SetDTFloat(STAMINA_VALUE, stam)

    if client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 then
        client:SetJumpPower(basejump)
        return
    end

    local onGround = client:GetGroundEntity() ~= NULL

    -- Input
    local buttons = data:GetButtons()
    local old = data:GetOldButtons()
    local keyJump = ba(buttons, IN_JUMP) ~= 0
    local pressedJump = keyJump and ba(old, IN_JUMP) == 0

    local flRatio = 1
    if stam > 0 then
        flRatio = (STAMINA_MAX - ((stam / 1000) * STAMINA_RECOVER_RATE)) / STAMINA_MAX
    end

    -- Source applies the jump itself; RNGFix must see this same power in SetupMove.
    client:SetJumpPower(basejump * flRatio)

    if not onGround then return end

    data:SetMaxSpeed(MaxSpeed)

    -- A held jump that cannot retrigger still receives ground slowdown.
    if stam > 0 and not pressedJump then
        local ratio = pow(flRatio, ft() * STAMINA_RATIO_BASE)
        local vel = data:GetVelocity()
        vel[1] = vel[1] * ratio
        vel[2] = vel[2] * ratio

        data:SetVelocity(vel)
    end

    if pressedJump then
        client:SetDTFloat(STAMINA_VALUE, (STAMINA_COST_JUMP / STAMINA_RECOVER_RATE) * 1000)
    end
end