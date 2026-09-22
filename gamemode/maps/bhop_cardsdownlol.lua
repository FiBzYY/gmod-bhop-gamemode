local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

function MAP:EntityKeyValue(ent, key, value)
	if ent:GetClass() == "trigger_push" then 
		if sf(sl(key), "speed") then 
			if tn(value) == 800 then 
				return "2500"
			end
		end
	end
end

return MAP