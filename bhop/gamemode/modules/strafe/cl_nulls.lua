--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/strafe/cl_nulls.lua
		desc: Nulls with different options
---------------------------------------------------------------------------]]

local IN_MOVELEFT, IN_MOVERIGHT, IN_FORWARD, IN_BACK = 512, 1024, 8, 16
local bn, ba, bo = bit.bnot, bit.band, bit.bor

local settings_nulls = CreateClientConVar("bhop_nulls", "1", true, false, "Allow opposing movement keys", 0, 4)
local settings_release_forward_onjump = CreateClientConVar("bhop_release_forward_onjump", "0", true, false, "Toggle release forward onjump.")
local settings_autojump = CreateClientConVar("bhop_autojump", "0", true, false, "Toggle autojumping.")

local sideSpeed = GetConVar("cl_sidespeed")
local speedFloat = sideSpeed:GetFloat()

-- Nulls
function Movement:Nulls(client, cmd)
    local mode = settings_nulls:GetInt()
    local autojump = settings_autojump:GetBool()
    local release_forward_onjump = settings_release_forward_onjump:GetBool()
    local btns = cmd:GetButtons()
    local OnGround = client:IsOnGround()
    local oldbtns = client.lastButtons or 0 -- data:GetOldButtons()
    local buttonMovement = Movement.MovementType == 3

    -- Keep physical input history before resolving the command buttons.
    client.lastButtons = btns

    local moveLeft = ba(btns, IN_MOVELEFT) ~= 0
    local moveRight = ba(btns, IN_MOVERIGHT) ~= 0
    local moveForward = ba(btns, IN_FORWARD) ~= 0
    local moveBack = ba(btns, IN_BACK) ~= 0
    local jumpPressed = ba(btns, IN_JUMP) ~= 0 and ba(oldbtns, IN_JUMP) == 0

    -- Track newest side key
    if moveLeft and ba(oldbtns, IN_MOVELEFT) == 0 then 
        client.lastSide = -1
    end

    if moveRight and ba(oldbtns, IN_MOVERIGHT) == 0 then 
        client.lastSide = 1
    end

    -- Track newest forward key
    if moveForward and ba(oldbtns, IN_FORWARD) == 0 then 
        client.lastForward = 1
    end

    if moveBack and ba(oldbtns, IN_BACK) == 0 then 
        client.lastForward = -1
    end

    if mode == 0 then return false end
    if mode == 2 and OnGround then return false end

    -- A + D
    if moveLeft and moveRight then 
        cmd:SetSideMove(client.lastSide == 1 and speedFloat  or -speedFloat )
        if buttonMovement then
            btns = ba(btns, bn(client.lastSide == 1 and IN_MOVELEFT or IN_MOVERIGHT))
        end
    end

    -- W + S
    if moveForward and moveBack then 
        cmd:SetForwardMove(client.lastForward == 1 and speedFloat  or -speedFloat)
        if buttonMovement then
            btns = ba(btns, bn(client.lastForward == 1 and IN_BACK or IN_FORWARD))
        end
    end

    -- W Release
    if release_forward_onjump and TIMER:GetStyle(client) == 1 and ba(btns, IN_JUMP) ~= 0 and moveForward then
        btns = ba(btns, bn(IN_FORWARD))

        if moveBack then 
            btns = bo(btns, IN_BACK)
            cmd:SetForwardMove(-speedFloat)
        else
            cmd:SetForwardMove(0)
        end
    end

    -- Low Jump
    if mode == 3 then 
        if jumpPressed then 
            client.lowJumpTicks = 5
        end

        if client.lowJumpTicks and client.lowJumpTicks > 0 then 
            client.lowJumpTicks = client.lowJumpTicks - 1

            btns = bo(btns, IN_DUCK)
        end
    end

    -- Long Jump
    if mode == 4 and ba(btns, IN_JUMP) ~= 0 then 
        btns = bo(btns, IN_DUCK)
        btns = ba(btns, bn(IN_FORWARD))
        btns = ba(btns, bn(IN_BACK))
    end

    -- Auto jump
    if autojump then 
        if jumpPressed then 
            client.jumpToggle = not client.jumpToggle
        end

        if client.jumpToggle then 
            btns = bo(btns, IN_JUMP)
            if buttonMovement then
                btns = ba(btns, bn(bo(IN_FORWARD, IN_BACK)))
            end
            cmd:SetForwardMove(0)
        end
    end

    cmd:SetButtons(btns)
end