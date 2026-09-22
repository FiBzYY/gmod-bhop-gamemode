local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("phys_motor")) do 
		v:Remove()
	end

	for k, v in pairs(ents.FindByClass("func_physbox")) do 
		v:Remove()
	end
end

return MAP