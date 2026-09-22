local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("func_brush")) do 
		if v:GetPos() == Vector(8512, -2736, -10300) or v:GetPos() == Vector(8512, -2736, -10300) then 
			v:Remove()
		end
	end

	for k, v in pairs(ents.FindByClass("trigger_push")) do 
		if v:GetPos() == Vector(8512, -2736, -10298) then 
			v:Remove()
		end
	end
end