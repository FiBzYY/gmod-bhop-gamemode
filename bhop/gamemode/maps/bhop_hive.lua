local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("func_door")) do 
        -- ent:Fire("Open")
    end
end

function MAP:EntityKeyValue(ent, key, value)
    if ent:GetClass() ~= "func_door" then return end

    if key == "targetname" then 
        if value == "hexawand1" or value == "hexawand2" then 
            ent.IsHexaDoor = true
        end

    elseif key == "spawnpos" and ent.IsHexaDoor then 
        return "1"
    end
end

return MAP