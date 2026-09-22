local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

local poles = {
	Vector(65, 1842, -3),
	Vector(180, 1778, -3),
	Vector(292, 1737, -3),
	Vector(413, 1710.01, -3),
	Vector(551, 1712, -3),
	Vector(659.44, 1757.48, -3),
	Vector(750, 1823, -3),
	Vector(846, 1905, -3),
	Vector(977, 1905, -3)
}

function MAP:InitPostEntity()
	for _,ent in pairs(ents.FindByClass("func_breakable")) do 
		ent:Remove()
	end
	
	for _,ent in pairs(ents.FindByClass("trigger_once")) do 
		ent:Remove()
	end
end

function MAP:EntityKeyValue(ent, key, value)
	if ent:GetClass() == "func_rotating" then 
		if sf(sl(key), "maxspeed") then 
			return "0"
		elseif sf(sl(key), "fanfriction") then 
			return "0"
		elseif sf(sl(key), "spawnflags") then 
			return "1024"
		end
	end

    if key == "noise1" then 
        return "None (Silent)"
    end
end

return MAP