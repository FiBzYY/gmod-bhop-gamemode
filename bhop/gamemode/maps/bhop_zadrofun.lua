local MAP = {}

local teleportPositionsToRemove = {
    Vector(-1448, 0, 80),
    Vector(-936, 0, 80),
    Vector(-472, 0, 80),
    Vector(40, 0, 80),
    Vector(600, 0, 80),
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end

    for _, ent in pairs(ents.FindByClass("func_rotating")) do 
        ent:Remove()
    end
end

return MAP