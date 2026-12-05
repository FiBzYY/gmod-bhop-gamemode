--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: strafe/cl_perfprinter.lua
		desc: perfect Jump Tracker by fibzy
---------------------------------------------------------------------------]]

local gB_OnGround, gB_Jumped, gI_LandingTick = {}, {}, {}

local setting_jumptracker = CreateClientConVar("bhop_perfprinter", "0", true, false, "Toggle the Jump Tracker for scrolling")
local settings_jumptrackerdisplay = CreateClientConVar("bhop_perfprinter_hud", "0", true, false, "Toggle the Jump Tracker HUD for scrolling")

local function DisplayJumpTicks(diff)
    if setting_jumptracker:GetBool() then
        UTIL:AddMessage("Timer", "Jump tick difference: " .. diff)
    end
end

function Track:PerfPrinter(client, cmd)
    if (not settings_jumptrackerdisplay:GetBool() and not setting_jumptracker:GetBool()) or not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK then
        gB_OnGround[client] = nil
        gB_Jumped[client] = nil
        gI_LandingTick[client] = nil
        return
    end

    local bOnGround = client:IsOnGround()

    if bOnGround and not gB_OnGround[client] then 
        gI_LandingTick[client] = cmd:TickCount()
    elseif not bOnGround and gB_OnGround[client] and gB_Jumped[client] and client:GetVelocity()[3] > 0 then
        local diff = cmd:TickCount() - gI_LandingTick[client]
        DisplayJumpTicks(diff)

        client.scrolljumps = (client.scrolljumps or 0) + 1
        client.scrollperfs = (client.scrollperfs or 0) + (diff == 1 and 1 or 0)
    end

    gB_Jumped[client] = bOnGround and cmd:KeyDown(IN_JUMP)
    gB_OnGround[client] = bOnGround
end