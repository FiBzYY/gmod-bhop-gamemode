local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == Vector(7872, -3008, 172) or v:GetPos() == Vector(8784, -2560, 144) then 
			v:Remove()
		end
	end
end

return MAP