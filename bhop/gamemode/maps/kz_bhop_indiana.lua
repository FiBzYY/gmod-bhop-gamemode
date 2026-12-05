local MAP = {}

local rem = Vector(4312, 3600, -3780)

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == rem then 
			v:Remove()
		end
	end
end

return MAP