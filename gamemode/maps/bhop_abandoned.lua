local MAP = {}

local doorsPositionsToRemove = {
    Vector(4415, 550, -319.51),
    Vector(4415, 510, -319.51)
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("func_door")) do 
        if table.HasValue(doorsPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP