local styleID = 3
local band = bit.band

local styleInfo = {
	name = "hsw",
	shortName = "HSW",
	displayName = "Half-Sideways",
	description = "You can only use your A and D keys while holding W, S is disallowed.",
	commands = {"hsw", "halfsideways", "half-sideways"}
}

function styleInfo.restrictInput(fmove, smove, buttons)
	if band(buttons, IN_BACK) > 0 then
		if band(buttons, IN_MOVELEFT) > 0 or band(buttons, IN_MOVERIGHT) > 0 then
			fmove, smove = 0, 0
		end
	end

	if fmove == 0 or smove == 0 then smove = 0 end

	return fmove, smove
end

return styleID, styleInfo