local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass("func_dustcloud")) do 
		ent:Remove()
	end
end

return MAP