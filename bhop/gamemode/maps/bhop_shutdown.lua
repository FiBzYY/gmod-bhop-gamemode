local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("info_teleport_destination")) do 
		if ent:GetName() == "hub" then 
			ent:Remove()
		end
	end
end

return MAP