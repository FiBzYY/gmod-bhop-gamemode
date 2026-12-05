local MAP = {}

local teleportPositionsToRemove = {
    Vector(6784, 5408, -31.5),
    Vector(8288, 6368, -30.5),
    Vector(8416, 8128, -31.5)
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP