local MAP = {}

function MAP:InitPostEntity()
	for _, ent in ipairs(ents.FindByClass("func_door")) do 
		local pos = ent:GetPos()

		if pos[1] == -7696 and pos[2] == -8208 and pos[3] == 172 then 
			ent:Remove()
		end

		if pos[1] == -15544 and pos[2] == -10576 and pos[3] == 180 then 
			ent:Remove()
		end

		if pos[1] == -11840 and pos[2] == -3352 and pos[3] == 370 then 
			ent:Remove()
		end

		if pos[1] == -7680 and pos[2] == -1384 and pos[3] == 114 then 
			ent:Remove()
		end
	end

	for _, ent in ipairs(ents.FindByClass("func_areaportal")) do 
		ent:Fire("Open")
	end
end

return MAP