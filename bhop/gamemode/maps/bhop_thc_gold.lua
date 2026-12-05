local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("env_soundscape_triggerable")) do 
		v:Remove()
	end

	for k, v in pairs(ents.FindByClass("trigger_soundscape")) do 
		v:Remove()
	end
end

return MAP