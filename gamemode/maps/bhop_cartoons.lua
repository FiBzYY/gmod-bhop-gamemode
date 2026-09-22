local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("env_lightglow")) do 
		v:Remove()
	end

	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == Vector(3280.64, -8403.5, -3587.5) then 
			v:Remove()
		end
	end
end

return MAP