local MAP = {}

local doorsToRemove = {
    Vector(-93, 1697.5, 50),
    Vector(-58, 1697.5, 50)
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("func_door")) do 
        if table.HasValue(doorsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP