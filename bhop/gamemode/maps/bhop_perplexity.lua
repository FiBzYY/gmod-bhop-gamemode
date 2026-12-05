local MAP = {}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("prop_physics")) do 
        ent:Remove()
    end
end

return MAP