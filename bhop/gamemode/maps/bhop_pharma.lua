local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == Vector(-1728.12, 3695.96, -1183.5) then 
			v:Remove()
		end
	end

	for k, v in pairs(ents.FindByClass("trigger_multiple")) do 
		if v:GetPos() == Vector(-1728.12, 3695.96, -1183.5) then 
			v:Remove()
		end
	end
end