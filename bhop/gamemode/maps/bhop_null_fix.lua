local MAP = {}
local teleportPositionsToRemove = {Vector(-4208, 1023.81, 913), Vector(4576, 1056, 91), Vector(10624, 1416, 209), Vector(-1432, -320, 285), Vector(-1624, -456, 369)}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP