local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("info_teleport_destination")) do 
        if ent:GetName() == "1_start" then 
            ent:SetPos(Vector(1936, 9552, 332))
            ent:SetAngles(Angle(0, 0, 0))
        end
    end
end

return MAP