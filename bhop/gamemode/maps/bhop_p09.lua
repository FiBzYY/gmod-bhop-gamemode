local MAP = {}

function MAP:InitPostEntity()
    local pos = ent:GetPos()

    if pos[1] == -9216 and pos[2] == -8408 and pos[3] == -5184 then 
        ent:SetPos(Vector(-8960, -8392, -5184))
    end
end

return MAP