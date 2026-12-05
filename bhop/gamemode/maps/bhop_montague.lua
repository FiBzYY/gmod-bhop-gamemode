local MAP = {}

local teleportPositionsToRemove = {
    Vector(-5504, 3264, 1873.5)
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_multiple")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP