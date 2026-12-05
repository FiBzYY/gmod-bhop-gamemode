local styleID = 5

local styleInfo = {
	name = "aonly",
	shortName = "A",
	displayName = "A-Only",
	description = "You can only use your A key.",
	commands = {"aonly", "a", "amode"}
}

function styleInfo.restrictInput(fmove, smove)
	if smove > 0 then smove = 0 end
	return 0, smove
end

return styleID, styleInfo