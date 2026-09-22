local MAP = {}

local doors = {
	Vector(2116, 64, 68),
	Vector(4420, 64, 68),
	Vector(9668, 64, 68),
	Vector(12100, 64, 68),
	Vector(14140, 64, 68)
}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("func_door")) do 
		if table.HasValue(doors, v:GetPos()) then 
			v:Remove()
		end
	end

	for k, v in pairs(ents.FindByClass("func_breakable")) do 
		v:Remove()
	end
end

return MAP