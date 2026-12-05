local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("trigger_multiple")) do 
        local pos = ent:GetPos()

        if pos[1] == 8800 and pos[3] == -2172.5 then 
            ent:Remove()
        end
    end
end

return MAP