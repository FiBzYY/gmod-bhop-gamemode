local MAP = {}

function MAP:InitPostEntity()
	for _, ent in pairs(ents.FindByClass( "trigger_teleport")) do 
		if ent:GetPos() == Vector(-11605.5, -6637, 11193.5) then 
			v:Remove()
		end
	end
end

return MAP