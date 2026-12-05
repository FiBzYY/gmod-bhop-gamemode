local MAP = {}

function MAP:InitPostEntity()
	for _, ent in ipairs(ents.FindByClass("trigger_multiple")) do
		local pos = ent:GetPos()

		if pos[1] == -7358 and pos[2] == -2264 and pos[3] == 2032 then 
			ent:SetPos(Vector(-7294, -2264, 2032))
		end
	end
end

return MAP