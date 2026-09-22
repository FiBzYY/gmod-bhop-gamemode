local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("func_door")) do 
        local pos = ent:GetPos()

        if pos[1] == -1873 and pos[2] == 6655 and pos[3] == 1137 then 
            ent:Remove()
        elseif pos[1] == -1873 and pos[2] == 6729 and pos[3] == 1137 then 
            ent:Remove()
        end
    end

    for _, ent in ipairs(ents.FindByClass("func_precipitation")) do 
        ent:Remove()
    end
end

return MAP