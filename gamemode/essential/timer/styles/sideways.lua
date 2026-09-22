local styleID = 2

local styleInfo = {
	name = "sw",
	shortName = "SW",
	displayName = "Sideways",
	description = "You can only use your W and S keys.",
	commands = {"sw", "sideways", "sways"}
}

function styleInfo.restrictInput(fmove, smove)
	return fmove, 0
end

return styleID, styleInfo