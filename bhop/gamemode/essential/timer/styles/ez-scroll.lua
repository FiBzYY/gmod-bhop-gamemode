local styleID = 18

local styleInfo = {
	name = "e",
	shortName = "EZ",
	displayName = "EZ Scroll",
	description = "Auto bunnyhopping is disabled, stamina is disabled.",
	commands = {"e", "ez", "easyscroll", "ezscroll", "easy", "eazy"},
	mv = 32.4,
	aa = 100,
	airaccel = 100 -- StrafesNET cap on velocity added per tick.
}

return styleID, styleInfo