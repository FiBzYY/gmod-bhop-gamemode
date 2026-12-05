local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("trigger_push")) do 
        local pos = ent:GetPos()

        if pos[1] == 4816 and pos[2] == -840 and pos[3] == 523.5 then 
            ent:SetKeyValue("speed", "2500")
        end
    end
end

return MAP