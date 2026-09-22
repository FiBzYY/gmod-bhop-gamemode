local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
		if ent:GetPos() == Vector(0, -404.5, -136) then 
			ent:Remove()
		end
	end

	for _, ent in ipairs(ents.FindByClass("func_door")) do 
		local name = ent:GetName()
		if name == "gate1" or name == "gate2" then 
			ent:Fire("Open")
		end
	end
end

return MAP