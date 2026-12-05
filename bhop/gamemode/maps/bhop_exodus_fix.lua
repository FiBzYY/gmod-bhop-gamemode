local MAP = {}

local teleportPositionsToRemove = {
    Vector(-9204, 6800, 2657),
    Vector(-8960, 3320, 609)
}

local multiplePositionsToRemove = {
    Vector(-9204, 6800, 2657),
    Vector(-8960, 3320, 609)
}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == Vector(6560, 5112, 7412) then 
			v:SetKeyValue("target","13")
		end
	end

	for k, v in pairs(ents.FindByClass("func_brush")) do 
		if v:GetName() == "aokilv6" then 
			v:SetName("disabled")
		end
	end

	for k, v in pairs(ents.FindByClass("env_sprite")) do 
		v:Remove()
	end

	for k, v in pairs(ents.FindByClass("func_breakable_surf")) do 
		v:Remove()
	end

    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end

    for _, ent in pairs(ents.FindByClass("trigger_multiple")) do 
        if table.HasValue(multiplePositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end
	
	local remove = { te34 = true, asffg1166 = true, tempbbreakk = true, bbreakk = true }
	for _, ent in ipairs(ents.GetAll()) do 
		if remove[ent:GetName()] then 
			ent:Remove()
		end
	end

	for _, v in ipairs(ents.FindByClass("func_door")) do 
		if v:GetName() == "hatc1" then 
			v:Fire("Open")
		end
	end

	for _, ent in ipairs(ents.FindByClass("trigger_teleport")) do
		local pos = ent:GetPos()

		if pos[1] == -7776 and pos[2] == -3741 and pos[3] == -8256 then 
			ent:SetPos(Vector(-7776, -3734, -8256))
		elseif pos[1] == -3872 and pos[2] == 1106 and pos[3] == 7604 then 
			ent:SetPos(Vector(-3872, 1112, 7604))
		end
	end

	for _, v in ipairs(ents.FindByClass("func_door_rotating")) do 
		local pos = v:GetPos()

		if pos[1] == -9064 and pos[2] == -906 and pos[3] == -5322 then 
			v:Fire("Open")
		end

		if pos[1] == -8896 and pos[2] == -1602 and pos[3] == -7920 then 
			v:Fire("Open")
		end
	end

	for _, ent in ipairs(ents.FindByClass("trigger_teleport")) do 
		local pos = ent:GetPos()

		if pos[1] == -6752.01 and pos[2] == -4928 and pos[3] == 3992.5 then 
			ent:SetKeyValue("target", "2d")
		end
	end

	local p = ents.Create("ent_block")
	p:SetPos(Vector(-328, 11992, 4703))
	p.min = Vector(-2, -2, -1.5)
	p.max = Vector(2, 2, 1)
	p:Spawn()
			
	p = ents.Create("ent_block")
	p:SetPos(Vector(-296, 12095, 4703))
	p.min = Vector(-2, -2, -1.5)
	p.max = Vector(2, 2, 1)
	p:Spawn()
			
	p = ents.Create("ent_block")
	p:SetPos(Vector(-655, 12151, 4703))
	p.min = Vector(-2, -2, -1.5)
	p.max = Vector(2, 2, 1)
	p:Spawn()
			
	p = ents.Create("ent_block")
	p:SetPos(Vector(-815, 11920, 4703))
	p.min = Vector(-2, -2, -1.5)
	p.max = Vector(2, 2, 1)
	p:Spawn()
			
	p = ents.Create("ent_block")
	p:SetPos(Vector(-815, 11808, 4703))
	p.min = Vector(-2 ,-2, -1.5)
	p.max = Vector(2, 2, 1)
	p:Spawn()
			
	p = ents.Create("ent_block")
	p:SetPos(Vector(-911, 11840, 4703))
	p.min = Vector(-2, -2, -1.5)
	p.max = Vector(2, 2, 1)
	p:Spawn()
			
	p = ents.Create("ent_block")
	p:SetPos(Vector(-1071, 11840, 4703))
	p.min = Vector(-2, -2, -1.5)
	p.max = Vector(2, 2, 1)
	p:Spawn()
end

return MAP

--[[
add:
{
	"model" "*87"
	"origin" "-576 12032 4660.5"
	"spawnflags" "9"
	"target" "ham10"
	"StartDisabled" "0"
	"classname" "trigger_teleport"
}
}--]]