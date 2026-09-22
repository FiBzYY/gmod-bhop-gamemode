local MAP = {}

function MAP:InitPostEntity()
	for _,ent in pairs(ents.FindByClass("func_door")) do 
		ent:Remove()
	end

	for _,ent in pairs(ents.FindByClass("func_door_rotating")) do 
		ent:Remove()
	end
end

return MAP