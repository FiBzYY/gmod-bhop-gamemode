--[[------------------------------------------------------------------------
    Bunny Hop
        file by: justa

        file: modules/sv_boosterfix.lua
        desc: Booster fix
---------------------------------------------------------------------------]]

local lower, match = string.lower, string.match
local explode, concat = string.Explode, table.concat
local abs, max, ceil, sqrt = math.abs, math.max, math.ceil, math.sqrt
local IsValid = IsValid

local gravityOutputs = {onstarttouch = true, onendtouch = true, ontrigger = true}
local boosterClasses = {trigger_multiple = true, trigger_once = true}
local gravityCvar = GetConVar("sv_gravity")
local delayEpsilon = 2 ^ -23 -- Single-precision epsilon used by the native queue.

local function GravityAcceleration(client, value)
	if value == 0 or value == 1 then
		local info = TIMER.StyleInfo[TIMER:GetStyle(client)]
		value = info and info.gravitymultiplier or 1
	end

	return gravityCvar:GetFloat() * value
end

local function ReadBoost(value)
	local x, y, z = match(lower(value), "^%s*basevelocity%s+(%S+)%s+(%S+)%s+(%S+)%s*$")
	return tonumber(x), tonumber(y), tonumber(z)
end

local function DebugBooster(client, message, ...)
	local debug = client.boosterdebug
	if not debug then return end

	if RealTime() > debug.expires or debug.lines >= 60 then
		client.boosterdebug = nil
		client:PrintMessage(HUD_PRINTCONSOLE, "[boosterfix] Capture ended.\n")
		return
	end

	debug.lines = debug.lines + 1
	message = string.format(message, ...)
	client:PrintMessage(HUD_PRINTCONSOLE, "[boosterfix] " .. message .. "\n")
	print("[boosterfix p=" .. client:EntIndex() .. "] " .. message)
end

function MAP:ProcessBoosterOutput(ent, key, value)
	key = lower(key)
	if not gravityOutputs[key] or not boosterClasses[ent:GetClass()] then return end

	local separator = string.find(value, "\27", 1, true) and "\27" or (string.find(value, ",", 1, true) and "," or ":")
	local output = explode(separator, value)
	if #output ~= 5 or lower(output[1]) ~= "!activator" or lower(output[2]) ~= "addoutput" then return end

	local delay = tonumber(output[4])
	local x, y, z = ReadBoost(output[3])
	if key == "onendtouch" and delay == 0 and x == 0 and y == 0 and z and z > 0 then
		-- Mark the actual EndTouch output, keeping its order, delay and fire count.
		-- AcceptInput alone cannot distinguish it from StartTouch on the same brush.
		output[2] = "BoosterVelocity"
		ent.boosteroutputs = (ent.boosteroutputs or 0) + 1
		return concat(output, separator)
	end

	local gravity = tonumber(match(lower(output[3]), "^gravity%s+([^%s]+)%s*$"))
	if not gravity or not delay or delay < 0 then return end

	ent.boostergravityoutputs = ent.boostergravityoutputs or {}
	ent.boostergravityoutputs[#ent.boostergravityoutputs + 1] = {
		phase = key, value = gravity, delay = delay, count = output[5]
	}

	ent.boosteroutputs = (ent.boosteroutputs or 0) + 1

	-- The native queue keeps ownership of delays and checkpoint restoration.
	-- Without it, keep the existing per-player delay scaling fallback.
	output[2] = "BoosterGravityChange"
	output[3] = gravity .. " " .. key
	if not eventqueuefix and delay > 0 then
		output[2] = "BoosterGravity"
		output[3] = gravity .. " " .. delay .. " " .. key
		output[4] = "0"
	end

	return concat(output, separator)
end

local function GetGravityPulse(caller, value, phase)
	local outputs = IsValid(caller) and caller.boostergravityoutputs
	if phase ~= "onendtouch" or not outputs or #outputs ~= 2 then return end

	local first, reset
	for _, output in ipairs(outputs) do
		if output.phase ~= phase then return end
		if output.value == value and value < 0 and output.delay == 0 then first = output end
		if output.value >= 0 and output.delay > 0 then reset = output end
	end

	if first and reset and first.count == reset.count then return reset end
end

local function GetBoosterReference(client, caller)
	local interval = engine.TickInterval()
	local mins, maxs = caller:WorldSpaceAABB()
	local jump = client:GetJumpPower()
	local step = interval * client:GetLaggedMovementValue()
	local gravity = GravityAcceleration(client, client:GetGravity())

	if gravity <= 0 or step <= 0 then return end

	-- Standing jumps retain StartGravity's half tick; crouched jumps replace Z.
	local takeoff = jump - (client:Crouching() and 0 or gravity * step * 0.5)
	local floor = mins[3] + 1 / 32 -- Source's resting hull clearance.
	local height = max(0, maxs[3] - floor)
	local remaining = takeoff * takeoff - 2 * gravity * height
	if takeoff <= 0 or remaining <= 0 then return end

	-- Normalize at the top crossing. Rounding up to an EndTouch tick removes
	-- up to another tick of jump speed, lowering both basevelocity and gravity
	-- boosts. The launch calculation accounts for the actual exit height.
	return floor + height, sqrt(remaining), gravity
end

local function IsBoosterEdge(caller, pos, velocity)
	local _, top = caller:WorldSpaceAABB()
	return velocity[3] <= 0 or pos[3] < top[3]
end

local function IsBoosterSlope(caller)
	local mins, maxs = caller:WorldSpaceAABB()
	local x, y = (mins[1] + maxs[1]) * 0.5, (mins[2] + maxs[2]) * 0.5
	local trace = util.TraceLine({
		start = Vector(x, y, maxs[3] + Movement.LandingHeight),
		endpos = Vector(x, y, mins[3] - Movement.LandingHeight),
		filter = caller,
		mask = MASK_PLAYERSOLID_BRUSHONLY,
		collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
	})

	return trace.Hit and not trace.StartSolid and trace.HitNormal[3] > 0 and trace.HitNormal[3] < 1
end

local function GetBoosterLaunch(client, caller, boost, pos, velocity)
	local slope = IsBoosterSlope(caller)
	local edge = IsBoosterEdge(caller, pos, velocity)
	-- A slope's global top is not the exit height beneath this player.
	if slope then edge = velocity[3] <= 0 end

	local impulse = boost * (1 + engine.TickInterval() * 0.5)
	if edge and client.boosterslide == false then return end
	if not edge and client.boosterrng == false then return impulse + velocity[3] end

	if slope then
		-- Preserve the slope takeoff instead of normalizing it as a tall flat pad.
		local launch = impulse + (edge and client:GetJumpPower() or velocity[3])
		DebugBooster(client, "base slope caller=%d edge=%s incoming-vz=%.6f impulse=%.6f launch-vz=%.6f", caller:EntIndex(), tostring(edge), velocity[3], impulse, launch)
		return launch
	end

	-- Both fixes use one reference: RNG correction includes successful top exits,
	-- while slide correction also supplies the hop missed when leaving an edge.
	local referenceZ, jump, gravity = GetBoosterReference(client, caller)
	if not referenceZ then return impulse + (edge and client:GetJumpPower() or velocity[3]) end

	local launch = impulse + jump
	DebugBooster(client, "base reference caller=%d edge=%s reference-z=%.6f reference-vz=%.6f uncorrected-apex=%.6f target-apex=%.6f", caller:EntIndex(), tostring(edge), referenceZ, jump, pos[3] + max(0, impulse + velocity[3])^2 / (2 * gravity), referenceZ + launch * launch / (2 * gravity))

	-- Match that natural apex from the edge's actual height without moving feet.
	return sqrt(max(0, launch * launch + 2 * gravity * (referenceZ - pos[3])))
end

local function QueueBoosterFix(client, caller, value)
	local x, y, boost = ReadBoost(value)
	if x ~= 0 or y ~= 0 or not boost or boost <= 0 then return end
	if not IsValid(caller) or not boosterClasses[caller:GetClass()] then return end

	local velocity = client:GetInternalVariable("m_vecVelocity")
	local base = client:GetBaseVelocity()
	DebugBooster(client, "endtouch caller=%d boost=%.3f velocity-z=%.3f base-z=%.3f enabled=%s", caller:EntIndex(), boost, velocity[3], base[3], tostring(client.boosterfix ~= false))

	if client.boosterfix == false or not client:Alive() or client:IsBot() then return end
	if client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 or client:GetNWBool("checkpointHeld", false) then
		DebugBooster(client, "skip: movement state")
		return
	end

	-- Another AcceptInput hook may have blocked or replaced the native output.
	if abs(base[3] - boost) > max(1, boost) * 0.000001 then
		DebugBooster(client, "skip: native AddOutput did not set this basevelocity")
		return
	end

	local pos = client:GetPos()
	local launch = GetBoosterLaunch(client, caller, boost, pos, velocity)
	if not launch then return end

	client.boosterpending = {
		boost = boost, pos = pos, caller = caller:EntIndex(),
		launch = launch,
		style = TIMER:GetStyle(client), mode = TIMER:GetMode(client)
	}
end

local function QueueBoosterGravity(client, caller, gravity, phase)
	client.boosterpending = nil
	LJStats:Invalidate(client, "booster")
	SSJTop.InvalidRun[client] = true

	client.boostergravitypending = {
		caller = caller, value = gravity, phase = phase, pos = client:GetPos(),
		ambiguous = client.boostergravitypending ~= nil,
		style = TIMER:GetStyle(client), mode = TIMER:GetMode(client)
	}

	DebugBooster(client, "gravity queued caller=%d value=%.6f phase=%s", IsValid(caller) and caller:EntIndex() or -1, gravity, phase)
end

local function ApplyBoosterGravity(client, data)
	local change = client.boostergravitypending
	client.boostergravitypending = nil
	if not change then return end

	if TIMER:GetStyle(client) ~= change.style or TIMER:GetMode(client) ~= change.mode then return end

	local pulse = client.boosterpulse
	client.boosterpulse = nil
	local step = engine.TickInterval() * client:GetLaggedMovementValue()
	local pos, velocity = data:GetOrigin(), data:GetVelocity()
	local restore = GetGravityPulse(change.caller, change.value, change.phase)
	local caller = IsValid(change.caller) and change.caller:EntIndex() or -1
	local usable = client.boosterfix ~= false and (client.boosterrng ~= false or client.boosterslide ~= false) and client:Alive() and client:GetMoveType() == MOVETYPE_WALK and client:WaterLevel() < 2 and not change.ambiguous and pos == change.pos

	if usable and pulse and pulse.caller == change.caller and pulse.restore == change.value then
		local gravity = GravityAcceleration(client, change.value)
		local rise = pulse.apex - pos[3]
		-- An older reset may interrupt a newer pulse. Keep that native behaviour.
		if pulse.elapsed + step * 0.5 >= pulse.duration and gravity > 0 and rise > 0 then
			velocity[3] = sqrt(2 * gravity * rise)

			data:SetVelocity(velocity)
			DebugBooster(client, "gravity reset caller=%d elapsed=%.6f expected=%.6f target-apex=%.6f velocity-z=%.6f", caller, pulse.elapsed, pulse.duration, pulse.apex, velocity[3])

			if client.boosterdebug then client.boostercheck = caller end
		end
	elseif usable and not pulse and restore and step > 0 then
		local edge = IsBoosterEdge(change.caller, pos, velocity)
		local referenceZ, referenceVelocity = GetBoosterReference(client, change.caller)
		local gravity = GravityAcceleration(client, change.value)
		local resetGravity = GravityAcceleration(client, restore.value)
		local correct = edge and client.boosterslide ~= false or not edge and client.boosterrng ~= false

		if referenceZ and gravity < 0 and resetGravity > 0 and correct then
			-- Match the native module's delay quantization, including player timescale.
			local interval = engine.TickInterval()
			local delayTicks = ceil((restore.delay - delayEpsilon) / interval)
			local duration = ceil(delayTicks / client:GetLaggedMovementValue()) * step
			local finalVelocity = referenceVelocity - gravity * duration
			local finalZ = referenceZ + referenceVelocity * duration - gravity * duration * duration * 0.5
			local apex = finalZ + finalVelocity * finalVelocity / (2 * resetGravity)

			-- Compensate the entry height without moving the player or changing the
			-- map's pulse duration. The reset validates the resulting trajectory again.
			local offset = (resetGravity - gravity) * duration
			local energy = (referenceVelocity + offset)^2 + 2 * resetGravity * (referenceZ - pos[3])
			if energy > 0 then
				local before = velocity[3]
				velocity[3] = sqrt(energy) - offset

				data:SetVelocity(velocity)

				client:SetGroundEntity(NULL)
				client:RemoveFlags(FL_ONGROUND)

				client.boosterpulse = {
					caller = change.caller, gravity = change.value, restore = restore.value,
					duration = duration, elapsed = 0, apex = apex, step = step,
					style = change.style, mode = change.mode, edge = edge, worldgravity = gravityCvar:GetFloat()
				}

				DebugBooster(client, "gravity start caller=%d gravity=%.6f duration=%.6f entry-z=%.6f before-vz=%.6f launch-vz=%.6f reference-z=%.6f reference-vz=%.6f target-apex=%.6f", caller, change.value, duration, pos[3], before, velocity[3], referenceZ, referenceVelocity, apex)
			end
		end
	end

	-- All queued gravity changes become visible before either gravity half-step.
	-- Only the last change in a command affects physics, as with native inputs.
	client:SetGravity(change.value)
end

function Movement:ClearBoosterState(client, applyGravity)
	-- Ordinary teleports cancel the correction, not an already delivered map input.
	if applyGravity and client.boostergravitypending then client:SetGravity(client.boostergravitypending.value) end

	client.boosterpending = nil
	client.boostergravitypending = nil
	client.boostercheck = nil
	client.boosterrestore = nil
	client.boosterpulse = nil
end

function Movement:GetBoosterState(client)
	if not client.boosterpending and not client.boostergravitypending and not client.boosterpulse then return end
	return table.Copy({velocity = client.boosterpending, gravity = client.boostergravitypending, pulse = client.boosterpulse})
end

function Movement:ApplyBoosterFix(client, data, teleported, checkpointTeleport)
	if teleported then
		local restored = checkpointTeleport and client.boosterrestore
		self:ClearBoosterState(client, not checkpointTeleport)

		if restored then
			client.boosterpending, client.boostergravitypending, client.boosterpulse = restored.velocity, restored.gravity, restored.pulse
		end
	end

	local pulse = client.boosterpulse
	if pulse and (client.boosterfix == false or (pulse.edge and client.boosterslide == false)
		or (not pulse.edge and client.boosterrng == false) or not client:Alive()
		or client:GetMoveType() ~= MOVETYPE_WALK or TIMER:GetStyle(client) ~= pulse.style
		or TIMER:GetMode(client) ~= pulse.mode or abs(client:GetGravity() - pulse.gravity) > 0.000001
		or gravityCvar:GetFloat() ~= pulse.worldgravity or (pulse.lastpos and data:GetOrigin() ~= pulse.lastpos)
		or (pulse.lastvelocity and abs(data:GetVelocity()[3] - pulse.lastvelocity) > 0.05)
		or abs(engine.TickInterval() * client:GetLaggedMovementValue() - pulse.step) > 0.000001) then
		DebugBooster(client, "gravity tracking cancelled before movement: player or trajectory changed")
		client.boosterpulse = nil
	end

	ApplyBoosterGravity(client, data)

	pulse = client.boosterpulse
	if pulse then
		pulse.velocity = data:GetVelocity()[3]
		pulse.pos = data:GetOrigin()[3]
	end

	local pending = client.boosterpending
	client.boosterpending = nil
	if not pending then return end

	if data:GetOrigin() ~= pending.pos then
		DebugBooster(client, "cancel caller=%d: position changed/teleport", pending.caller)
		return
	end

	if client.boosterfix == false or not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK
		or client:WaterLevel() > 1 or client:GetNWBool("checkpointHeld", false)
		or TIMER:GetStyle(client) ~= pending.style or TIMER:GetMode(client) ~= pending.mode then
		DebugBooster(client, "cancel caller=%d: player state changed", pending.caller)
		return
	end

	-- The input can arrive before or after CheckMovingGround. Consume any Z
	-- basevelocity still waiting for StartGravity, otherwise it would boost twice.
	local base = client:GetBaseVelocity()
	local baseZ = base[3]

	if baseZ ~= 0 then
		if abs(baseZ - pending.boost) > max(1, pending.boost) * 0.000001 then
			DebugBooster(client, "cancel caller=%d: basevelocity replaced (%.3f)", pending.caller, baseZ)
			return
		end

		base[3] = 0

		if not client:SetSaveValue("m_vecBaseVelocity", base) then
			DebugBooster(client, "cancel caller=%d: could not consume basevelocity", pending.caller)
			return
		end
	end

	local velocity = data:GetVelocity()
	local before = velocity[3]
	client.boosterpulse = nil -- A separate velocity booster changes this trajectory.

	-- Use the remaining jump speed at a natural exit, not full takeoff power.
	velocity[3] = pending.launch

	client:SetGroundEntity(NULL)
	client:RemoveFlags(FL_ONGROUND)
	data:SetVelocity(velocity)

	DebugBooster(client, "apply caller=%d boost=%.3f before-z=%.6f pending-base-z=%.3f launch-z=%.6f", pending.caller, pending.boost, before, baseZ, velocity[3])
	if client.boosterdebug then client.boostercheck = pending.caller end
end

function Movement:FinishBoosterFix(client, data)
	local pulse = client.boosterpulse
	if pulse then
		local gravity = GravityAcceleration(client, pulse.gravity)
		local expected = pulse.velocity - gravity * pulse.step
		local expectedZ = pulse.pos + pulse.velocity * pulse.step - gravity * pulse.step * pulse.step * 0.5
		-- A ceiling, landing, teleport or another movement force must not be
		-- undone by the later reset. Never force a player through a collision.
		if client:IsOnGround() or client:WaterLevel() > 1
			or abs(data:GetVelocity()[3] - expected) > 0.05 or abs(data:GetOrigin()[3] - expectedZ) > 1 / 32 then
			DebugBooster(client, "gravity tracking cancelled: z=%.6f expected-z=%.6f velocity-z=%.6f expected-vz=%.6f ground=%s water=%d", data:GetOrigin()[3], expectedZ, data:GetVelocity()[3], expected, tostring(client:IsOnGround()), client:WaterLevel())
			client.boosterpulse = nil
		else
			pulse.elapsed = pulse.elapsed + pulse.step
			pulse.lastpos = data:GetOrigin()
			pulse.lastvelocity = data:GetVelocity()[3]
		end
	end

	local caller = client.boostercheck
	client.boostercheck = nil
	if not caller then return end

	local gravity = GravityAcceleration(client, client:GetGravity())
	local velocity, pos = data:GetVelocity()[3], data:GetOrigin()[3]
	local apex = gravity > 0 and pos + max(0, velocity)^2 / (2 * gravity) or pos

	DebugBooster(client, "finish caller=%d velocity-z=%.6f position-z=%.6f apex=%.6f ground=%s", caller, velocity, pos, apex, tostring(client:IsOnGround()))
end

local function AcceptInput(client, input, activator, caller, data)
	input = lower(input)
	if input == "boostergravitychange" and isstring(data) then
		local gravity, phase = match(data, "^(%S+)%s+(%S+)$")
		gravity = tonumber(gravity)
		if not gravity then return true end
		if client:IsPlayer() and client.boosterfix ~= false and (client.boosterrng ~= false or client.boosterslide ~= false)
			and client:Alive() and not client:IsBot() and client:GetMoveType() == MOVETYPE_WALK then
			QueueBoosterGravity(client, caller, gravity, phase)
		else
			client:Input("AddOutput", activator, caller, "gravity " .. gravity)
		end
		return true
	end

	if input == "boostervelocity" and isstring(data) then
		-- This output has already passed through the map/eventqueuefix queue.
		-- Input forwards it synchronously, preserving native behaviour when off.
		client:Input("AddOutput", activator, caller, data)
		if client:IsPlayer() then QueueBoosterFix(client, caller, data) end

		return true
	end

	if not client:IsPlayer() then
		-- Handle maps which add EndTouch outputs through I/O after spawning.
		if input == "addoutput" and isstring(data) then
			local key, value = match(data, "^%s*(%S+)%s+(.+)$")
			local replacement = key and MAP:ProcessBoosterOutput(client, key, value)
			if replacement then
				client:Input(input, activator, caller, key .. " " .. replacement)
				return true
			end
		end
		return
	end

	if input == "teleported" then
		Movement:ClearBoosterState(client, true)
		return
	end

	if not isstring(data) then return end

	-- Observe booster inputs even when the optional correction is off.
	if input == "addoutput" then
		local key = match(lower(data), "^%s*(%S+)")
		if key == "basevelocity" or key == "gravity" then
			client.boosterpending = nil
			client.boosterpulse = nil
			if key == "gravity" then client.boostergravitypending = nil end
			LJStats:Invalidate(client, "booster")
			SSJTop.InvalidRun[client] = true
			DebugBooster(client, "input caller=%d value=%s", IsValid(caller) and caller:EntIndex() or -1, data)
		end
	end

	if input == "boostergravity" then
		local gravity, delay, phase = match(data, "^(%S+)%s+(%S+)%s+(%S+)$")
		if not phase then gravity, delay = match(data, "^(%S+)%s+(%S+)$") end
		gravity, delay = tonumber(gravity), tonumber(delay)
		if not gravity or not delay or delay <= 0 then return true end

		local scale = eventqueuefix and 1 or client:GetLaggedMovementValue()
		if scale <= 0 then scale = 1 end
		if phase then
			client:Fire("BoosterGravityChange", gravity .. " " .. phase, delay / scale, activator, caller)
		else
			client:Fire("AddOutput", "gravity " .. gravity, delay / scale, activator, caller)
		end

		return true
	end
end
hook.Add("AcceptInput", "boosterfix.acceptinput", AcceptInput)

local function ClearBoosterFix(client)
	Movement:ClearBoosterState(client)
end

hook.Add("PlayerSpawn", "boosterfix.spawn", ClearBoosterFix)
hook.Add("PlayerDeath", "boosterfix.death", ClearBoosterFix)

local function AddCommand()
	Command:Register({"boosterfix", "fixboosters", "booster", "bfix"}, function(client, arguments)
		if arguments[1] == "debug" then
			client.boosterdebug = {expires = RealTime() + 30, lines = 0}
			local outputs = 0
			for class in pairs(boosterClasses) do
				for _, ent in ipairs(ents.FindByClass(class)) do
					outputs = outputs + (ent.boosteroutputs or 0)
				end
			end
	
			DebugBooster(client, "capture: enabled=%s rng=%s slide=%s marked-outputs=%d interval=%.9f scale=%.6f; 30 seconds / 60 lines", tostring(client.boosterfix ~= false), tostring(client.boosterrng ~= false), tostring(client.boosterslide ~= false), outputs, engine.TickInterval(), client:GetLaggedMovementValue())
			TIMER:Print(client, "Booster diagnostics started. Repeat the booster hit, then check your console.")
			return
		end

		-- Finish an input already delivered by the map before changing the options.
		if client.boostergravitypending then client:SetGravity(client.boostergravitypending.value) end
		if arguments[1] == "rng" or arguments[1] == "slide" then
			local option = "booster" .. arguments[1]
			client[option] = client[option] == false
			ClearBoosterFix(client)
			TIMER:Print(client, "Booster " .. arguments[1] .. " correction " .. (client[option] and "enabled" or "disabled")
				.. ". Booster fix is " .. (client.boosterfix ~= false and "enabled" or "disabled") .. ".")
			return
		end

		client.boosterfix = client.boosterfix == false
		ClearBoosterFix(client)

		TIMER:Print(client, "Booster modifications have now been " .. (client.boosterfix == false and "disabled" or "enabled") .. ".")
	end)
end
hook.Add("Initialize", "boosterfix.addcommand", AddCommand)
