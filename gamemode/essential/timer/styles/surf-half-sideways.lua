local styleID = 16
local band = bit.band

local styleInfo = {
	name = "shsw",
	shortName = "SHSW",
	displayName = "Surf Half-Sideways",
	description = "You can only use your W and A keys while holding W, D is disallowed.",
	commands = {"shsw", "surf-halfsideways"}
}

function styleInfo.restrictInput(fmove, smove, buttons)
	if band(buttons, IN_FORWARD) > 0 and band(buttons, IN_MOVELEFT) == 0 then
		fmove, smove = 0, 0
	end

	if band(buttons, IN_FORWARD) == 0 and band(buttons, IN_BACK) == 0 then
		smove = 0
	end

	return fmove, smove
end

return styleID, styleInfo