local MAP = {}

local teleportPositionsToRemove = {
    Vector(12517.5, 10914.1, 97),
    Vector(12655.1, 11053.3, 113),
    Vector(12775, 10880.8, 129),
    Vector(12946.7, 10754.1, 145),
    Vector(13239.9, 10897.9, 177),
    Vector(13584.8, 10728.6, 209),
    Vector(13572.6, 11112.2, 209),
    Vector(13814.7, 10622.3, 241),
    Vector(13820.6, 11206.6, 241),
    Vector(14147.6, 10912.2, 304.51),
    Vector(14009.1, 10598.2, 257),
    Vector(14039, 11245.9, 257),
    Vector(5202.65, 13737, -895),
    Vector(5144.04, 13833.4, -863),
    Vector(5062.52, 13819.5, -831),
    Vector(5009.4, 13741, -799),
    Vector(2080.03, 13744, -703),
}

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP