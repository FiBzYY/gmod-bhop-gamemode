local styleID = 1

local styleInfo = {
	name = "n",
	shortName = "N",
	displayName = "Normal",
	description = "All keys allowed.",
	commands = {"n", "normal", "auto", "autohop"},
	mv = Movement.MovementType == 3 and 32.75 or (Movement.MovementType == 1 and 32.8 or Movement.Gain)
}

return styleID, styleInfo