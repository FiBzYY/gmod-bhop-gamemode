local MAP = {}
local sf, sl, tn, sb = string.find, string.lower, tonumber, string.sub

function MAP:EntityKeyValue(ent, key, value)
	if sb(key, 1, 2) == "On" and sf(value, "ShowHudHint") then 
		ent.r = true
	end

	if key == "OnMapSpawn" and value == "command,Command,exec bhopmist4.cfg,0,-1" then 
		return ""
	end
end

return MAP