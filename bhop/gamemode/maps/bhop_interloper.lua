local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("point_viewcontrol")) do 
		ent:Remove()
	end

	for _, ent in pairs(ents.FindByClass("logic_relay")) do 
		ent:Remove()
	end

	for _, ent in pairs(ents.FindByClass("info_teleport_destination")) do 
		if ent:GetName() == "spawm" then 
			ent:Remove()
		end
	end
end

return MAP