local MAP = {}

local multiplePositionsToRemove = {
    Vector(10016, -11776, -3095),
    Vector(10048, -12092, -2847),
    Vector(10048 -12356 -2527)

}

local pushPositionsToRemove = {
    Vector(10000, -12340, -2487),
    Vector(9968, -12096, -2735)
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_multiple")) do 
        if table.HasValue(multiplePositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end

    for _, ent in pairs(ents.FindByClass("trigger_push")) do 
        if table.HasValue(multiplePositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP