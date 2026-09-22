local MAP = {}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("unknown_entity")) do 
        ent:Remove()
    end
end

return MAP