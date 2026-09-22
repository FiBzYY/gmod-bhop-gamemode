local MAP = {}

function MAP:InitPostEntity()
	for k, v in pairs(ents.FindByClass("trigger_teleport")) do
		local p = v:GetPos()
		if p.y == 127.5 and p.z == 172.5 and (p.x < -216 and p.x > -232) then
			v:Remove()
		end
	end
end

return MAP