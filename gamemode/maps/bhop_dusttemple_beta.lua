local MAP = {}

local rotatingPositionsToRemove = {
    Vector(7553, -63, 592),
    Vector(7625, -63, 592),
    Vector(7697, -63, 592),
    Vector(7769, -63, 592),
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("func_door_rotating")) do 
        if table.HasValue(rotatingPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP