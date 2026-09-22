local MAP = {}

function MAP:InitPostEntity()
	for _, v in ipairs(ents.FindByClass("func_wall_toggle")) do 
		v:Remove()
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