local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("info_teleport_destination")) do 
		if ent:GetName() == "begin" then 
			ent:Remove()
		end
	end

	for _, ent in ipairs(ents.FindByClass("trigger_push")) do 
		local pos = ent:GetPos()

		if pos[1] == -8560 and pos[2] == 2448 and pos[3] == 432 then 
			ent:SetKeyValue("speed", "4750")
		end
	end

	for _, ent in ipairs(ents.FindByClass("trigger_multiple")) do 
		local pos = ent:GetPos()

		if pos[1] == -8536 and pos[2] == 2400 and pos[3] == 129 then 
			ent:SetPos(Vector(-8536, 2400, 131))
		end
	end
end

return MAP