local MAP = {}

function MAP:InitPostEntity()
	for k,v in pairs(ents.FindByClass("env_entity_maker")) do 
		v:Remove()
	end

	for k,v in pairs(ents.FindByClass("path_track")) do 
		v:Remove()
	end

    for _, ent in ipairs(ents.FindByClass("trigger_push")) do 
        local pos = ent:GetPos()

        if pos[1] == -1696 and pos[2] == -2816 and pos[3] == 1075.99 then
            ent:SetKeyValue("speed", "1850")
        end
    end
end

return MAP