local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("filter_activator_name")) do 
        ent:SetKeyValue("filtername", "AllowBoost")
    end
end

return MAP