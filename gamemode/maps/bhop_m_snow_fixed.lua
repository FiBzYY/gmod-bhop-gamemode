local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("trigger_teleport")) do 
        local pos = ent:GetPos()

        if pos[1] == -44 and pos[2] == -384.5 and pos[3] == -496 then 
            ent:Remove()
        end
    end
end

return MAP