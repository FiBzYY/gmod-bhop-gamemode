local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByName("particle_stars")) do 
        ent:Remove()
    end
end

return MAP