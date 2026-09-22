local MAP = {}

function MAP:InitPostEntity()
	for _, ent in ipairs(ents.FindByClass("trigger_multiple")) do
		local pos = ent:GetPos()

		if pos[1] == -10392 and pos[2] == 9056 and pos[3] == -4691.56 then 
			ent:Remove()
		end
	end
end

return MAP