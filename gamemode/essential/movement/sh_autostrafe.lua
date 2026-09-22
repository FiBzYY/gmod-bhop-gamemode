--[[--------------------------------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: essential/movement/sh_autostrafe.lua
		desc: Auto-Strafe
		DOTO: cmd:GetMouseX() seems to not work as well need to rework this like the CS:S code
		Use Core. if for Vector(16, 16, 2) for x, y and Core. z 64
-----------------------------------------------------------------------------------------------------]]

-----------------------------
-- Cache
-----------------------------
local sideSpeed = GetConVar("cl_sidespeed")
local speedFloat = sideSpeed:GetFloat()

local MOVETYPE_NOCLIP = MOVETYPE_NOCLIP
local IN_MOVELEFT, IN_MOVERIGHT = IN_MOVELEFT, IN_MOVERIGHT
local MOVETYPE_LADDER = MOVETYPE_LADDER
local ba, bn, bo = bit.band, bit.bnot, bit.bor
local u_tr, maxhull, minhull, znrm = util.TraceHull, Vector(16, 16, 2), Core.HullMin, Core.MinStandableZNrm
local tr = { mins = minhull, maxs = maxhull, mask = MASK_PLAYERSOLID }

-----------------------------
-- Predicted Auto Strafer
-----------------------------
function Movement:AutoStrafeSync(client, data, cmd, onGround)
	if not IsValid(client) then return end

    local style = TIMER:GetStyle(client)
    local info = TIMER.StyleInfo[style]

    if not info or not info.autostrafe then  
	    return
    end

	local moveType = client:GetMoveType()
	if moveType == MOVETYPE_NONE or moveType == MOVETYPE_NOCLIP or moveType == MOVETYPE_LADDER or client:WaterLevel() >= 2 then return end

	local mouseX = cmd:GetMouseX()
	if onGround or mouseX == 0 or Movement:IsSurfing(client, data) then return end

	local buttons = data:GetButtons()

	if mouseX > 0 then 
		data:SetSideSpeed(speedFloat)
		buttons = ba(buttons, bn(IN_MOVELEFT))
		buttons = bo(buttons, IN_MOVERIGHT)
	else
		data:SetSideSpeed(-speedFloat)
		buttons = ba(buttons, bn(IN_MOVERIGHT))
		buttons = bo(buttons, IN_MOVELEFT)
	end

	data:SetButtons(buttons)
end

function Movement:IsSurfing(client, data)
    local pos = data:GetOrigin()

    tr.start = pos
    tr.endpos = pos - Vector(0, 0, 64)
    tr.filter = client

    local trace = u_tr(tr)

    if not trace.Hit then 
        return false
    end

    return trace.HitNormal[3] < znrm
end