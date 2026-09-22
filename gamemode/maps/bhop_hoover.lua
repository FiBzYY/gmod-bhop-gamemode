local MAP = {}

local teleportPositionsToRemove = {
    Vector(1093.8, -2308.58, -2321.78),
    Vector(1555.67, -2361.05, -2300.28),
    Vector(1730.83, -2626.82, -2339.28)
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP