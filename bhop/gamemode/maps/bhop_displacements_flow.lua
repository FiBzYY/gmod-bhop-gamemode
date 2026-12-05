local MAP = {}

local teleports = {
    ["0 -1888 232"] = Vector(0, -1888, 302),
    ["-6976 -64 649"] = Vector(-6976, -64, 719),
    ["-544 9888 232"] = Vector(-544, 9888, 302),
    ["1504 -4608 -2056"] = Vector(1504, -4608, -1986),
    ["7168 -3840 -2816"] = Vector(7168, -3840, -2746),
    ["351.469 -4608 -2056"] = Vector(351.469, -4608, -1986),
    ["-11552 -14848 -6904"] = Vector(-11552, -14848, -6834),
    ["-13312 -14720 -6900"] = Vector(-13312, -14720, -6830),
    ["-9600 -9984 -6900"] = Vector(-9600, -9984, -6830)
}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("info_teleport_destination")) do 
        local pos = ent:GetPos()
        local key = pos[1] .. " " .. pos[2] .. " " .. pos[3]

        if teleports[key] then 
            ent:SetPos(teleports[key])
        end
    end
end

return MAP