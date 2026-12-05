local MAP = {}

function MAP:InitPostEntity()
	for _, ent in ipairs(ents.FindByClass("info_teleport_destination")) do 
		local name = ent:GetName()
		if name == "3" then 
			ent:SetPos(Vector(377, 3776, 373))
		elseif name == "6" then 
			ent:SetPos(Vector(4944, 6672, -6346))
		elseif name == "8" then 
			ent:SetPos(Vector(11066, -6744, -6484))
		end
	end
end

return MAP