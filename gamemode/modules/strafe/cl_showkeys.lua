--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/strafe/cl_showkeys.lua
		desc: Show Keys tracking
---------------------------------------------------------------------------]]

showkeys_pos = CreateClientConVar("bhop_showkeys_position", 1, true, false, "Toggle showkeys pos", 1, 2)
showkeys = CreateClientConVar("bhop_showkeys", "0", true, false, "Toggle showkeys display")
showkeys_interval = CreateClientConVar("bhop_showkeys_interval", 10, true, false, "Update interval in ticks", 1, 100)

local interval = (1 / engine.TickInterval()) * (showkeys_interval:GetInt() / 100)

cvars.AddChangeCallback("bhop_showkeys_interval", function(_, _, new)
    interval = (1 / engine.TickInterval()) * (tonumber(new) / 100)
end)

-----------------------------
-- Internal State
-----------------------------
keytick, lastYawkeys, lastButtons, yawDiff, buttons, text = 0, 0, 0, 0, 0, ""

local ba, lp = bit.band, LocalPlayer 
local IN_FORWARD, IN_JUMP, IN_BACK, IN_DUCK = IN_FORWARD, IN_JUMP, IN_BACK, IN_DUCK
local IN_MOVELEFT, IN_LEFT, IN_RIGHT = IN_MOVELEFT, IN_LEFT, IN_RIGHT

-----------------------------
-- Key Mapping
-----------------------------
local function GetKeyDisplay(btn, condition)
    return (ba(btn, condition) > 0) and true or false 
end

----------------------------------------
-- Normalize Angle
----------------------------------------
local function norm(i) if i > 180 then i = i - 360 elseif i < -180 then i = i + 360 end return i end 

-- Use command input for the local player and the shared spectator cache for an observed player or replay bot.
function GetShowKeysData()
    local client = lp()
    if not IsValid(client) then return client, 0 end

    if client:GetObserverMode() ~= OBS_MODE_NONE then
        local target = client:GetObserverTarget()
        if not IsValid(target) or not target:IsPlayer() then
            return client, 0
        end

        return target, Movement:GetStrafeButtons(target)
    end

    return client, buttons or 0
end

function TrackKeys(client, cmd)
    if not showkeys:GetBool() then return end
    if not client:Alive() then return end

    buttons = cmd:GetButtons()

    local yaw = cmd:GetViewAngles()[2]
    yawDiff = norm(yaw - lastYawkeys)

    lastYawkeys = yaw

    local old = client.oldButtons or 0
    client.keypresses = client.keypresses or 0

    if ba(buttons, IN_MOVELEFT) > 0 and ba(old, IN_MOVELEFT) == 0 then 
        client.keypresses = client.keypresses + 1
    end

    if ba(buttons, IN_MOVERIGHT) > 0 and ba(old, IN_MOVERIGHT) == 0 then 
        client.keypresses = client.keypresses + 1
    end

    client.oldButtons = buttons
end