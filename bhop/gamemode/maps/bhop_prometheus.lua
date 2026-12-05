local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("trigger_multiple")) do 
        local pos = ent:GetPos()

        if pos[1] == 477 and pos[2] == -3581.5 and pos[3] == 9234.5 then 
            ent:SetPos(Vector(477, -3517.5, 9234.5))
        end
    end
end

return MAP