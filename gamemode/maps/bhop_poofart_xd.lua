local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
		if ent:GetPos() == Vector(1367.01, -3248.99, -3623) then 
			ent:SetPos(Vector(1367.01, -3248.99, -3300))
		end
	end

	for _, ent in pairs(ents.FindByClass("func_door")) do 
		ent:SetKeyValue("speed", "0")
	end
end

return MAP