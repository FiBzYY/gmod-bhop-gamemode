--[[local MAP = {}

function MAP:InitPostEntity()
	local _, Type = debug.getupvalue(player_manager.RegisterClass, 1)
	Type.player_bhop.WalkSpeed = 260
end

return MAP--]]