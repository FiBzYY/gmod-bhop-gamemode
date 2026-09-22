local MAP = {}

local brushesPositionsToRemove = {
    Vector(-13314, 3456, 64)
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("func_brush")) do 
        if table.HasValue(brushesPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP