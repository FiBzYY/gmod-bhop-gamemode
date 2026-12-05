local MAP = {}

function MAP:InitPostEntity()
    local removeDoors = { door_left = true, door_right = true, lvl2_door = true }

    for _, ent in ipairs(ents.FindByClass("func_door")) do 
        if removeDoors[ent:GetName()] then
            ent:Remove()
        end
    end
end

return MAP