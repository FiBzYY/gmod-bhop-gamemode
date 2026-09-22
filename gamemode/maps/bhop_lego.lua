local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("trigger_multiple")) do 
		if v:GetPos() == Vector(-264, 384, 232) or v:GetPos() == Vector(2304, -256, 512) then 
			v:Remove()
		end
	end

	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == Vector(-58.49, 267, 129) or v:GetPos() == Vector(2327.47, -32.36, 417) or v:GetPos() == Vector(1560, -584, 161) or v:GetPos() == Vector(1528, -712, 145) or v:GetPos() == Vector(1080, 88, 209) or v:GetPos() == Vector(1784, -9848, -2984) then 
			v:Remove()
		end
	end


	for k, v in pairs(ents.FindByClass("trigger_multiple")) do 
		if v:GetPos() == Vector(320, 1008, 280) or v:GetPos() == Vector(-1136, -6664, 616) or v:GetPos() == Vector(-1064, -8576, 744) or v:GetPos() == Vector(-1208, -8928, 808) or v:GetPos() == Vector(-3336, -9472, 424) or v:GetPos() == Vector(-3960, -13408, 488) or v:GetPos() == Vector(1848 -10200 -2496) or v:GetPos() == Vector(1848 -10200 -2496) then 
			v:Remove()
		end
	end

	for _, ent in ipairs(ents.FindByClass("trigger_push")) do 
		local pos = ent:GetPos()

		if pos[1] == -2240 and pos[2] == -10432 and pos[3] == 248 then 
			ent:SetKeyValue("speed", "3000")
		end
	end
end

return MAP