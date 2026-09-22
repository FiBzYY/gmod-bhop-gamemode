local MAP = {}

function MAP:InitPostEntity()
	for k,v in pairs(ents.FindByClass("func_door")) do 
		if v:GetName() == "ture" then 
			v:Remove()
		end
	end
end

return MAP