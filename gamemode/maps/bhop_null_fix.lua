local MAP = {}
local teleportPositionsToRemove = {Vector(-4208, 1023.81, 913)}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP