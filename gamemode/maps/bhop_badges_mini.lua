local MAP = {}

function MAP:InitPostEntity()
	for _,ent in pairs(ents.FindByClass("weapon_glock")) do 
		ent:Remove()
	end
end

return MAP