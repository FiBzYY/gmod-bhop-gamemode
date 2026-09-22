local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("func_button")) do 
		v:Remove()
	end

	for k, v in pairs(ents.FindByClass("func_door")) do 
		local pos = v:GetPos()

		if pos[1] == -6784 and pos[2] == -6808 and pos[3] == 528 then 
			v:Remove()
		end
	end

end

return MAP