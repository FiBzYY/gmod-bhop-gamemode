local MAP = {}

local t1 = Vector(15090, 6272, 744)
local t2 = Vector(14034, 6272, 744)

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
		if ent:GetPos() == t1 or ent:GetPos() == t2 then 
			ent:Remove()
		end
	end

    for _, ent in ipairs(ents.FindByClass("env_shake")) do 
        ent:Remove()
    end
end

return MAP