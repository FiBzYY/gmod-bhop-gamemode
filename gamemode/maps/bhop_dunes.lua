local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("game_text")) do 
        local pos = ent:GetPos()

        if pos[1] == -14.7119 and pos[2] == -14.5811 and pos[3] == -14232 then 
            ent:SetKeyValue("spawnflags", "0")
        end
    end
end

return MAP