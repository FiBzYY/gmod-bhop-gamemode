local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

function MAP:EntityKeyValue(ent, key, value)
	if ent:GetClass() == "trigger_push" then 
		if sf(sl(key), "speed") then 
			return tostring(tn(value) + 80)
		end
	end
end

return MAP