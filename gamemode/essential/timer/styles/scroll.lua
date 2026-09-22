local styleID = 7

local styleInfo = {
	name = "s",
	shortName = "S",
	displayName = "Scroll",
	description = "Auto bunnyhopping is disabled, stamina is enabled.",
	commands = {"s", "scroll", "lscroll", "legit", "l"},
	capSideSpeed = true,
	stamina = true,
	mv = 32.4,
	aa = 100,
	airaccel = 100 -- StrafesNET cap on velocity added per tick.
}

function styleInfo.setupMove(client, data, fmove, smove, umove, crouching)
	-- Flow uses huge movement commands (10500).
	-- Scroll should use normal Source-style command values.
	fmove = math.Clamp(fmove, -500, 500)
	smove = math.Clamp(smove, -500, 500)

	data:SetForwardSpeed(fmove)
	data:SetSideSpeed(smove)

	fmove, smove, umove = Movement:HandleDuckingSpeedCrop(client, fmove, smove, umove, crouching)
	fmove, smove, umove = Movement:CheckParameters(client, data, fmove, smove, umove)

	return fmove, smove, umove
end

return styleID, styleInfo