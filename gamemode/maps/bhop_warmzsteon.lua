local MAP = {}

function MAP:EntityKeyValue(ent, key, value)
	if ent:GetClass() == "trigger_multiple" then 
		if key == "OnEndTouch" then 
			if value == "!activator,AddOutput,basevelocity 0 0 500,0,-1" then 
				return "!activator,AddOutput,basevelocity 0 0 510,0,-1"
			end
		end
	end
end

return MAP