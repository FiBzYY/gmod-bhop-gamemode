local styleID = 9

local styleInfo = {
	name = "swift",
	shortName = "Swift",
	displayName = "Swift",
	description = "You go 50% faster than usual.",
	commands = {"swift", "fast", "fastmode"},
	mv = Core.MovementType == 3 and 48.75 or 49.2
}

return styleID, styleInfo
