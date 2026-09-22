local MAP = {}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("ambient_generic")) do 
        ent:Remove()
    end

    for _, ent in pairs(ents.FindByClass("env_soundscape")) do 
        ent:Remove()
    end

    for _, ent in pairs(ents.FindByClass("trigger_soundscape")) do 
        ent:Remove()
    end

    for _, ent in pairs(ents.FindByClass("ambient_generic")) do 
        ent:Remove()
    end

    for _, ent in pairs(ents.FindByClass("env_soundscape_triggerable")) do 
        ent:Remove()
    end
end

return MAP