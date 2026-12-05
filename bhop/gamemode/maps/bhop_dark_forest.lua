local MAP = {}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("env_fade")) do 
        ent:Remove()
    end

    for _, ent in pairs(ents.FindByClass("logic_relay")) do 
        ent:Remove()
    end

    for _, ent in pairs(ents.FindByClass("logic_case")) do 
        ent:Remove()
    end

    for _, ent in pairs(ents.FindByClass("logic_timer")) do 
        ent:Remove()
    end
end

return MAP