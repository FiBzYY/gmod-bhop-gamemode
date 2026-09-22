local MAP = {}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_multiple")) do 
        ent:Remove()
    end
end

return MAP