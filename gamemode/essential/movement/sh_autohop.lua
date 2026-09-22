--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: justa edited by fibzy

		file: essential/movement/sh_autohop.lua
		desc: Auto hop movement that handles normal style movement.
--------------------------------------------------------------------------------------]]

local MovementType, FixCrouchAutoHopStop = Core.MovementType, Core.FixCrouchStop
local ml, ij = MOVETYPE_LADDER, IN_JUMP
local bn, ba = bit.bnot, bit.band

-----------------------------
-- Perfect Auto Hop
-----------------------------
function Movement:AutoHop(client, data, ApplyAutoHop, style, buttons, getMoveType, onGround)
	if style ~= 6 and style ~= 7 and style ~= 18 then 
		if getMoveType == MOVETYPE_NOCLIP then 
			if not client.upjump_noclip then 
				data:SetButtons(ba(buttons, bn(ij)))
			end

			return
		end

		-- New Autohop
		if FixCrouchAutoHopStop or MovementType ~= 1 then
			if ApplyAutoHop then 
				data:SetOldButtons(ba(buttons, bn(ij)))
			end

			return
		end

		-- Old Autohop
		if ba(buttons, ij) > 0 and client:WaterLevel() < 2 and getMoveType ~= ml and not onGround then 
			data:SetButtons(ba(buttons, bn(ij)))
		end
	end
end
