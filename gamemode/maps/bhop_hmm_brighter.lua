local MAP = {}

function MAP:InitPostEntity()
	for _, ent in ipairs(ents.GetAll()) do 
		local name = ent:GetName()

		if name == "d2"
		or name == "d4"
		or name == "d6"
		or name == "d8" then
			print(ent:GetClass(), name, ent:GetPos())
		end
	end
end

return MAP