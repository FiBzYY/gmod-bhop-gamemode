local MAP = {}

local mi = Vector(-9968, 5196, -377)
local ma = Vector(-9789, 5652, -256)

function MAP:InitPostEntity()
	local hullsize = ents.Create("ent_hull")
	local mid = (mi + ma) / 2
	hullsize:SetPos(mid)
	hullsize.min = mi
	hullsize.max = ma
	hullsize.height = 28
	hullsize:Spawn()
end

return MAP