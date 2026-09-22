local styleID = 6

local styleInfo = {
	name = "400vel",
	shortName = "400",
	displayName = "400 Velocity",
	description = "Auto bunnyhopping is disabled, stamina is enabled and speed is limited to 400.",
	commands = {"400vel", "vel400", "400", "l400"},
	capSideSpeed = true,
	stamina = true,
	mv = 32.4,
	aa = 100,
	airaccel = 100, -- StrafesNET cap on velocity added per tick.
	velocitycap = 400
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