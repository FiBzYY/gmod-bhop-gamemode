local styleID = 22

local styleInfo = {
	name = "unreal",
	shortName = "UNRL",
	displayName = "Unreal",
	description = "Double-tap a direction to dodge, tap jump near the apex to double jump, and shoot nearby surfaces to boost. Prespeed allowed.",
	commands = {"unreal", "u"},
	prespeed = true,

	-- shavit-unreal's default modified pistol boost (Glock and USP).
	unreal = {range = 130, horizontal = 2000, vertical = 2000, modified = true}
}

return styleID, styleInfo
