local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
		if ent:GetPos() == Vector(-1032, -2696.5, -455) then 
			ent:SetKeyValue("target", "level_redcorridor7")
		elseif ent:GetPos() == Vector(-6947, -3655.5, -455) then 
			ent:SetKeyValue("target", "level_greencorridor3")
		end
	end

	for _, v in ipairs(ents.FindByClass("func_tracktrain")) do 
		v:Remove()
	end

	for _, v in ipairs(ents.FindByClass("trigger_teleport")) do 
		local pos = v:GetPos()

		if pos[1] == -6947 and pos[2] == -3655.5 and pos[3] == -455 or pos[1] == -1032 and pos[2] == -2696.5 and pos[3] == -455 then 
			v:Remove()
		end
	end
end

function MAP:EntityKeyValue(ent, key, value)
	if ent:GetClass() == "func_rotating" then 
		if key == "spawnflags" and value == "513" then 
			return "512"
		end
	end
end

return MAP