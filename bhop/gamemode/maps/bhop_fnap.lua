local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

function MAP:EntityKeyValue(ent, key, value)
	if ent:GetClass() == "trigger_multiple" then 
		if key == "OnTrigger" or key == "OnStartTouch" then 
			local target, input, param, delay, refire = string.match(value, "([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)")

			if not delay then return end

			local d = tonumber(delay)
			if not d then return end

			if d and d <= 0.1 then 
				return target .. "," .. input .. "," .. param .. "," .. 3 .. "," .. refire
			end
		end
	end
end

return MAP