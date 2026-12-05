local styleID = 17

local styleInfo = {
	name = "speedrun",
	shortName = "Speed",
	displayName = "Speedrun",
	description = "You can gain alot of speed on every jump landing.",
	commands = {"speedrun", "speed"},

	jumpvelocity = true,
	velocitymultiplier = 1.2,
	minvelocity = 747
}

return styleID, styleInfo