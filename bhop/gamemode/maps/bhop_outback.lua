local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("func_door")) do 
		if v:GetName() == "door_level2" then 
			v:Remove()
		end
	end
end

return MAP