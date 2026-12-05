local MAP = {}

-- These are route doors, not bhop platforms.
MAP.KeepDoors = {
	d1 = true,
	d2 = true,
	d3 = true,
	d4 = true,
	d5 = true,
	d6 = true,
	d7 = true,
	d8 = true
}

local brushes = {
	b1 = true,
	b2 = true,
	b3 = true,
	b4 = true,
	b5 = true,
	b6 = true,
	b7 = true,
	b8 = true
}

local doors = {
	b1 = "d7",
	b2 = "d8",
	b4 = "d5",
	b5 = "d6",
	b6 = "d3",
	b7 = "d1",
	b8 = "d2"
}

local keybutton, keylid
local keypos = Vector(-69.5, 1562.5, 21.5)
local lidpos = Vector(-64, 1570, 21)
-- The key is inside a world brush ending at Z = 23. Keep its use area above it.
local keymins = Vector(-6.5, -5.5, 2.5)
local keymaxs = Vector(6.5, 5.5, 6.5)

local function FindKey()
	keybutton, keylid = nil, nil

	for _, ent in ipairs(ents.FindByClass("func_button")) do
		if ent:GetPos() == keypos then
			keybutton = ent
			break
		end
	end

	for _, ent in ipairs(ents.FindByClass("func_door_rotating")) do
		if ent:GetPos() == lidpos then
			keylid = ent
			break
		end
	end
end

hook.Add("AcceptInput", "bhop_murder.Brushes", function(ent, input)
	if ent:GetClass() ~= "func_brush" or not brushes[ent:GetName()] then return end

	input = string.lower(input)
	if input ~= "enable" and input ~= "disable" then return end

	-- Keep collision in step with the original door outputs, including their delays.
	local enabled = input == "enable"
	ent:SetNotSolid(not enabled)
	ent:SetCollisionGroup(enabled and COLLISION_GROUP_NONE or COLLISION_GROUP_WORLD)
end)

hook.Add("FindUseEntity", "bhop_murder.Doors", function(client, ent)
	local pos = client:GetShootPos()
	local aim = client:GetAimVector() * 72

	-- Only offer the key once the lid is fully open; native Use keeps its outputs and cooldown.
	if IsValid(keybutton) and IsValid(keylid) and keylid:GetInternalVariable("m_toggle_state") == 0 then
		local hit = util.IntersectRayWithOBB(pos, aim, keypos, angle_zero, keymins, keymaxs)
		if hit then
			local trace = util.TraceLine({
				start = pos,
				endpos = hit,
				mask = MASK_PLAYERSOLID,
				filter = client
			})

			if not trace.Hit then return keybutton end
		end
	end

	if IsValid(ent) and not (ent:GetClass() == "func_brush" and doors[ent:GetName()]) then return end

	local trace = util.TraceLine({
		start = pos,
		endpos = pos + aim,
		mask = MASK_PLAYERSOLID,
		filter = client
	})

	local brush = trace.Entity
	if not IsValid(brush) or brush:GetClass() ~= "func_brush" then return end

	local name = doors[brush:GetName()]
	if not name then return end

	-- Select the door behind its clip; native Use still handles locks and outputs.
	local door = ents.FindByName(name)[1]
	if IsValid(door) and door:GetClass() == "func_door" then return door end
end)

local function FixLadders()
	for _, ent in ipairs(ents.FindByClass("func_brush")) do
		local pos = ent:GetPos()

		if pos == Vector(13053.5, 9376, 120) then
			-- Move the ladder face ahead of the playerclip at X = 13053.
			-- Keep the BSP collision so the brush retains its ladder contents.
			ent:SetPos(Vector(13051.5, 9376, 120))
		elseif pos == Vector(13912, 4819.5, -1666) then
			-- This ladder faces outward along -Y, ahead of the clip at Y = 4819.
			ent:SetPos(Vector(13912, 4817.5, -1666))
		elseif pos == Vector(13984.5, 5500, -1314) then
			-- This ladder faces outward along +X, ahead of the clip at X = 13985.
			ent:SetPos(Vector(13986.5, 5500, -1314))
		elseif pos == Vector(14504, 1885.5, -1952) then
			-- Move the ladder ahead of the nodraw wall at Y = 1885.
			ent:SetPos(Vector(14504, 1883.5, -1952))
		elseif pos == Vector(14546.5, 3252, -1040) then
			-- Move the ladder ahead of the nodraw wall at X = 14547.
			ent:SetPos(Vector(14548.5, 3252, -1040))
		end
	end
end

hook.Add("PostCleanupMap", "bhop_murder.Ladder", FixLadders)
hook.Add("PostCleanupMap", "bhop_murder.Key", FindKey)

function MAP:InitPostEntity()
	FixLadders()
	FindKey()

	-- This is a non jump ceiling trigger thats too low for gmod hulls
	for k, v in pairs(ents.FindByClass("trigger_teleport")) do 
		if v:GetPos() == Vector(13936, 5328, -1429) then 
			v:Remove()
		end
	end
end

return MAP
