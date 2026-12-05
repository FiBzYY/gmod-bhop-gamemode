local MAP = {}

local teleportPositionsToRemove = {
    Vector(10976, -5792, -424),
    Vector(10342, -4656, -672),
    Vector(9282, -6370, -244),
}


function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass( "func_breakable")) do 
		if v:GetPos() == Vector(-13016.5, -12933, 101.5) then 
			v:Remove()
		end
	end
	
	for k, v in pairs(ents.FindByClass("prop_physics_multiplayer")) do 
		v:Remove()
	end

	for k, v in pairs(ents.FindByClass("func_brush")) do 
		v:Remove()
	end

    for k, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
end

return MAP