local styleID = 1

local styleInfo = {
	name = "n",
	shortName = "N",
	displayName = "Normal",
	description = "All keys allowed.",
	commands = {"n", "normal", "auto", "autohop"},
	mv = Core.MovementType == 3 and 32.8 or (Core.MovementType == 1 and 32.8 or Core.Gain)

	-- No airaccel means no per-tick StrafesNET acceleration cap.
	-- Gravity 1
}

return styleID, styleInfo
