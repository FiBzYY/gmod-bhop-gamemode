local styleID = 4

local styleInfo = {
	name = "wonly",
	shortName = "W",
	displayName = "W-Only",
	description = "You can only use your W key.",
	commands = {"wonly", "w", "wmode"}
}

function styleInfo.restrictInput(fmove, smove)
	if fmove < 0 then fmove = 0 end

	return fmove, 0
end

return styleID, styleInfo