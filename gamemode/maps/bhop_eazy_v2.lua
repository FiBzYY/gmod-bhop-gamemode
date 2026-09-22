local MAP = {}

function MAP:InitPostEntity()
	for _, v in pairs(ents.FindByClass("func_breakable")) do 
		v:Fire("Break")
	end
end

return MAP