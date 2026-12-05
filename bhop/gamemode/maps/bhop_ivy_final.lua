local MAP = {}

function MAP:InitPostEntity()
	for _, ent in ipairs(ents.FindByClass("func_illusionary")) do
		local pos = ent:GetPos()

		if pos[1] == -11947.9 and pos[2] == -8222.5 and pos[3] == -927.01 then
			ent:Remove()
		end
	end
end

return MAP