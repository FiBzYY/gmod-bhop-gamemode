local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == Vector(-239.61, -9416, -13452) then 
			v:Remove()
		end
	end
end

return MAP