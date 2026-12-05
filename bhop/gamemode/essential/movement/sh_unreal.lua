--[[------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy, adapted from rtldg's shavit-unreal 1.2.

		file: essential/movement/sh_unreal.lua
		desc: https://github.com/rtldg/unrealphys/blob/master/addons/sourcemod/scripting/shavit-unreal.sp
---------------------------------------------------------------------------]]

local band, max = bit.band, math.max
local CurTime, IsValid, TraceLine = CurTime, IsValid, util.TraceLine

-- Player DT slots: Float 3..6, Int 3..4, Bool 7..12 and Vector 0..2.
-- Keep command history and shot impulses in predicted state, not Lua fields.
local DODGE_READY, TAP_TIME, FORWARD, SIDE = 3, 4, 5, 6
local BUTTONS, TAP_KEY = 3, 4
local ACTIVE, CAN_DODGE, WAIT_GROUND, JUMPED, BOOSTED = 7, 8, 9, 10, 11
local DODGING = 12
local BOOST_POS, BOOST_PENDING, BOOST_ORIGIN = 0, 1, 2

function Movement:GetUnrealConfig(client)
	if not IsValid(client) or not client:IsPlayer() then return end
	local info = TIMER.StyleInfo[TIMER:GetStyle(client)]
	return info and info.unreal
end

function Movement:GetUnrealState(client)
	if not self:GetUnrealConfig(client) then return end
	local now = CurTime()

	return {
		active = client:GetDTBool(ACTIVE),
		cooldown = max(0, client:GetDTFloat(DODGE_READY) - now),
		tapage = now - client:GetDTFloat(TAP_TIME),
		forward = client:GetDTFloat(FORWARD), side = client:GetDTFloat(SIDE),
		buttons = client:GetDTInt(BUTTONS), tapkey = client:GetDTInt(TAP_KEY),
		candodge = client:GetDTBool(CAN_DODGE), waiting = client:GetDTBool(WAIT_GROUND),
		jumped = client:GetDTBool(JUMPED), boosted = client:GetDTBool(BOOSTED),
		dodging = client:GetDTBool(DODGING),
		boostpos = client:GetDTVector(BOOST_POS), pending = client:GetDTVector(BOOST_PENDING),
		origin = client:GetDTVector(BOOST_ORIGIN)
	}
end

function Movement:SetUnrealState(client, state)
	local now = CurTime()
	client:SetDTBool(ACTIVE, state and state.active or false)
	client:SetDTFloat(DODGE_READY, now + (state and state.cooldown or 0))
	client:SetDTFloat(TAP_TIME, now - (state and state.tapage or 1))
	client:SetDTFloat(FORWARD, state and state.forward or 0)
	client:SetDTFloat(SIDE, state and state.side or 0)
	client:SetDTInt(BUTTONS, state and state.buttons or 0)
	client:SetDTInt(TAP_KEY, state and state.tapkey or 0)
	client:SetDTBool(CAN_DODGE, state and state.candodge or false)
	client:SetDTBool(WAIT_GROUND, state and state.waiting or false)
	client:SetDTBool(JUMPED, state and state.jumped or false)
	client:SetDTBool(BOOSTED, state and state.boosted or false)
	client:SetDTBool(DODGING, state and state.dodging or false)
	client:SetDTVector(BOOST_POS, state and state.boostpos or vector_origin)
	client:SetDTVector(BOOST_PENDING, state and state.pending or vector_origin)
	client:SetDTVector(BOOST_ORIGIN, state and state.origin or vector_origin)
end

local function TraceFilter(ent)
	return not ent:IsPlayer() and not ent:IsWeapon()
end

local function InvalidateJumpStats(client)
	if not SERVER then return end
	LJStats:Invalidate(client, "unreal boost")
	SSJTop.InvalidRun[client] = true
end

-- Called by the actual predicted pistol shot, even when bullet effects are off.
function Movement:UnrealShoot(client, weapon)
	local config = self:GetUnrealConfig(client)

	if not config or not client:Alive() or client:IsBot() then return end
	if client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 or client:GetNWBool("checkpointHeld", false) then return end

	local class = weapon:GetClass()
	if class ~= "weapon_glock" and class ~= "weapon_usp" then return end

	local pos = client:GetShootPos()
	if client:GetDTBool(BOOSTED) and pos == client:GetDTVector(BOOST_POS) then return end
	local trace = TraceLine({
		start = pos, endpos = pos + client:GetAimVector() * config.range,
		mask = MASK_PLAYERSOLID_BRUSHONLY, filter = TraceFilter
	})

	if not trace.Hit or trace.StartSolid or trace.HitSky then return end

	local push = pos - trace.HitPos
	if config.modified then push:Normalize() end
	push[1] = push[1] * config.horizontal
	push[2] = push[2] * config.horizontal
	push[3] = push[3] * config.vertical

	-- Weapon processing follows movement. Consume the shot on the next command
	-- in both realms, before RNGFix predicts that command's velocity.
	client:SetDTVector(BOOST_PENDING, client:GetDTVector(BOOST_PENDING) + push)
	client:SetDTVector(BOOST_ORIGIN, client:GetPos())
	client:SetDTVector(BOOST_POS, pos)
	client:SetDTBool(BOOSTED, true)
	client:SetDTBool(ACTIVE, true)

	InvalidateJumpStats(client)
end

local function Dodge(client, data, cmd, key, velocity, onGround)
	local angles = Angle(0, cmd:GetViewAngles()[2], 0)
	local direction = (key == IN_MOVERIGHT or key == IN_MOVELEFT) and angles:Right() or angles:Forward()
	if key == IN_MOVELEFT or key == IN_BACK then direction:Mul(-1) end

	if not onGround then
		local pos = data:GetOrigin()
		local trace = TraceLine({
			start = pos, endpos = pos - direction * 30,
			mask = MASK_PLAYERSOLID_BRUSHONLY, filter = TraceFilter
		})
		if not trace.Hit or trace.StartSolid or trace.Fraction >= 1 then return false end
	end

	velocity[1] = velocity[1] + direction[1] * 400
	velocity[2] = velocity[2] + direction[2] * 400

	-- The initial 251 Z clears Source's ground check; FinishMove settles to 150.
	-- This keeps the original two-part dodge without a wall-clock timer.
	velocity[3] = 251
	client:SetGroundEntity(NULL)
	client:RemoveFlags(FL_ONGROUND)
	client:SetDTBool(CAN_DODGE, false)
	client:SetDTBool(WAIT_GROUND, true)
	client:SetDTBool(DODGING, true)
	return true
end

function Movement:UnrealMove(client, data, cmd)
	if not self:GetUnrealConfig(client) or not client:Alive() or client:IsBot()
		or client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 then
		if client:GetDTBool(ACTIVE) then self:SetUnrealState(client) end
		return
	end

	if cmd:CommandNumber() == 0 then return end
	client:SetDTBool(ACTIVE, true)

	local now = CurTime()
	local buttons = cmd:GetButtons() -- Before AutoHop changes the movement buttons.
	local forward, side = cmd:GetForwardMove(), cmd:GetSideMove()
	local onGround = client:IsOnGround()
	local velocity = data:GetVelocity()
	local changed = false
	local push = client:GetDTVector(BOOST_PENDING)

	if push:LengthSqr() > 0 then
		client:SetDTVector(BOOST_PENDING, vector_origin)
		-- A map teleport between the shot and movement must not store the impulse.
		if data:GetOrigin():DistToSqr(client:GetDTVector(BOOST_ORIGIN)) < 0.001 then
			velocity:Add(push)
			changed = true
			if velocity[3] > 0 then
				client:SetGroundEntity(NULL)
				client:RemoveFlags(FL_ONGROUND)
				onGround = false
			end
		end
	end

	if onGround then
		client:SetDTBool(CAN_DODGE, true)
		client:SetDTBool(JUMPED, false)
		if client:GetDTBool(WAIT_GROUND) then
			client:SetDTBool(WAIT_GROUND, false)
			client:SetDTFloat(DODGE_READY, now + 0.3)
		end
	end

	if client:GetDTBool(CAN_DODGE) and now >= client:GetDTFloat(DODGE_READY) then
		local lastForward, lastSide = client:GetDTFloat(FORWARD), client:GetDTFloat(SIDE)
		local key

		if lastSide <= 0 and side > 0 then key = IN_MOVERIGHT
		elseif lastSide >= 0 and side < 0 then key = IN_MOVELEFT
		elseif lastForward <= 0 and forward > 0 then key = IN_FORWARD
		elseif lastForward >= 0 and forward < 0 then key = IN_BACK end

		if key then
			if client:GetDTInt(TAP_KEY) == key and now - client:GetDTFloat(TAP_TIME) < 0.2 then
				if Dodge(client, data, cmd, key, velocity, onGround) then
					changed, onGround = true, false
				end
			end
			client:SetDTInt(TAP_KEY, key)
			client:SetDTFloat(TAP_TIME, now)
		end
	end

	if not onGround and not client:GetDTBool(JUMPED)
		and band(buttons, IN_JUMP) ~= 0 and band(client:GetDTInt(BUTTONS), IN_JUMP) == 0
		and velocity[3] >= -60 and velocity[3] <= 90 then
		velocity[3] = 290
		client:SetDTBool(JUMPED, true)
		changed = true
		if SERVER then TIMER:SetJumps(client, TIMER:GetJumps(client) + 1) end
	end

	client:SetDTFloat(FORWARD, forward)
	client:SetDTFloat(SIDE, side)
	client:SetDTInt(BUTTONS, buttons)

	if changed then
		data:SetVelocity(velocity)
		InvalidateJumpStats(client)
	end
end

function Movement:FinishUnrealMove(client, data)
	if not client:GetDTBool(DODGING) then return end
	client:SetDTBool(DODGING, false)

	if not self:GetUnrealConfig(client) or client:IsOnGround() or client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 then return end
	local velocity = data:GetVelocity()

	-- Keep a ceiling collision rather than applying another upward impulse.
	if velocity[3] <= 0 then return end
	velocity[3] = 150
	data:SetVelocity(velocity)
end

if SERVER then
	function Movement:GiveUnrealWeapon(client)
		if not self:GetUnrealConfig(client) or not client:Alive() or client:IsBot() then return end

		local class = client.unrealweapon == "weapon_usp" and "weapon_usp" or "weapon_glock"
		local weapon = client:GetWeapon(class)

		if not IsValid(weapon) then
			client.WeaponPickup = true
			weapon = client:Give(class)
			client.WeaponPickup = nil
		end

		if not IsValid(weapon) then return end
		if class == "weapon_glock" then weapon:SetDTInt(0, 0) end

		weapon:SetClip1(weapon:GetMaxClip1())
		client:SelectWeapon(class)
	end
end