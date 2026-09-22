local MAP = {}

function MAP:InitPostEntity()
    for _, ent in ipairs(ents.FindByClass("trigger_teleport")) do 
        local parent = ent:GetParent()

        if IsValid(parent) and (parent:GetName() == "vint2" or parent:GetName() == "vint5") then 
            ent:SetAngles(Angle(0, 45, 0))
        end
    end
end

function MAP:EntityKeyValue(ent, key, value)
    if ent:GetClass() == "func_rotating" then 
        if key == "targetname" then 
            if value == "vint1" or value == "vint2" or value == "vint3" or value == "vint4" or value == "vint5" or value == "vint6" then 
                ent.IsVint = true
            end

            if value == "vint2" or value == "vint5" then 
                ent.IsVint45 = true
            end
        elseif key == "spawnflags" and ent.IsVint then 
            return "192"
        elseif key == "angles" and ent.IsVint45 then 
            return "0 45 0"
        end
    end

	if ent:GetClass() == "trigger_teleport" then 
		if key == "parentname" then 
			ent.ParentName = value
		elseif key == "angles" and (ent.ParentName == "vint2" or ent.ParentName == "vint5") then 
			return "0 45 0"
		end
	end
end

return MAP