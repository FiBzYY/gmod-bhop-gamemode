local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("info_teleport_destination")) do 
		if ent:GetName() == "spawn" then 
			ent:Remove()
		end
	end

    for _, ent in ipairs(ents.FindByClass("trigger_push")) do 
        local pos = ent:GetPos()

        if pos:DistToSqr(Vector(4304.03, 12336, 456)) < 1 then 
            ent:SetKeyValue("speed", "1750")
        end
    end
end

return MAP