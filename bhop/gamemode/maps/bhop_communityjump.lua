local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("func_smokevolume")) do 
		v:Remove()
	end
end

function MAP:EntityKeyValue(ent, key, value)
    if ent:GetClass() == "trigger_multiple" then 
		if key == "OnTrigger" then 
			local check = string.match(value, "!activator,AddOutput,basevelocity 0 0 ")
			if check then 
				local new = string.gsub(value, "%d+", function(d)
					d = tn(d)
					if d > 0 then 
						return tostring(d + 80)
					end
				end)
				return new
			end
		end
	end
end

return MAP