--[[-----------------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: essential/sh_movement.lua
		desc: The main file movement that facilitates movement function.
--------------------------------------------------------------------------------------]]

-----------------------------
-- Cache core funcs
-----------------------------
local lp = LocalPlayer
local Iv, Vector, TickInterval = IsValid, Vector

-----------------------------
-- Math
-----------------------------
local lp, Iv, mw, ij, mn = LocalPlayer, IsValid, MOVETYPE_WALK, IN_JUMP, MOVETYPE_NOCLIP
local fl, sqrt, ba = math.floor, math.sqrt, bit.band

-----------------------------
-- Input / movement
-----------------------------
local IN_MOVELEFT, IN_MOVERIGHT, IN_DUCK = 512, 1024, 4

-----------------------------
--  Movement Cache
-----------------------------
local legitCap, legitMV, legitAA, legitCAA, eAA = Movement.LegitCap, Movement.LegitGain, Movement.LegitAirAccelerate, Movement.LegitCrouchAirAccelerate, Movement.EasyScrollAccelerate
local MV, AA, MVSwift, MaxSpeed, DuckFactor = Movement.Gain, Movement.AirAccelerate, Movement.SwiftGain, Movement.MaxSpeed, Movement.DuckSpeedFactor

-----------------------------
--  Movement CFG Cache
-----------------------------
local MovementType = Movement.MovementType
local FixStairSnap, FastCrouchRecover, FixOldCB = Movement.FixDownStairSnap, Movement.FastCrouchSpeedRecover, Movement.FixOldCrouchBoost

function Movement:ShouldBlockTurn(client, pos)
	if not client:Alive() or client:IsBot() or client:GetMoveType() ~= MOVETYPE_WALK or not client:IsOnGround() then return false end

	local mode = math.abs(TIMER:GetMode(client))
	local p1, p2, polygon

	if SERVER then
		local runtime = Zones.Runtime
		local zone
		if runtime then
			if mode >= 2 then
				zone = runtime.bStart and runtime.bStart[mode - 1]
			else
				zone = runtime.start
			end
		end
		if not zone then return false end
		p1, p2, polygon = zone.min, zone.max, zone.polygon
	else
		if not ZEdit or not ZEdit.List then return false end
		for id, zone in pairs(ZEdit.List) do
			if (mode < 2 and zone[3] == "start") or (mode >= 2 and zone[3] == "bStart" and zone[4] == mode - 1) then
				p1, p2 = zone[1], zone[2]
				local shape = Zones.Shapes and Zones.Shapes[id]
				polygon = shape and shape.shape
				break
			end
		end
		if not p1 then return false end
	end

	pos = pos or client:GetPos()
	local mins, maxs = client:GetCollisionBounds()

	for axis = 1, 3 do 
		if pos[axis] + maxs[axis] < math.min(p1[axis], p2[axis]) or pos[axis] + mins[axis] > math.max(p1[axis], p2[axis]) then return false end
	end

	-- A polygon's enclosing box can contain space outside the start zone.
	if polygon then
		return Zones:PolygonContains(polygon, math.min(p1[3], p2[3]), math.max(p1[3], p2[3]), pos, mins, maxs)
	end

	return true
end

local function HoldCheckpoint(client, data, cmd)
	if not client:GetNWBool("checkpointHeld", false) then return false end

	local angles = client:GetNWAngle("checkpointAngles")
	data:SetOrigin(client:GetNWVector("checkpointPos"))

	-- Move skips physics while held, so the saved velocity can stay intact.
	data:SetVelocity(client:GetNWVector("checkpointVelocity"))
	data:SetMoveAngles(angles)
	data:SetButtons(client:GetNWInt("checkpointButtons", 0))
	data:SetForwardSpeed(0)
	data:SetSideSpeed(0)
	data:SetUpSpeed(0)

	if cmd then
		cmd:SetViewAngles(angles)
		cmd:SetMouseX(0)
		cmd:SetMouseY(0)
		client:SetEyeAngles(angles)
	end

	return true
end

-----------------------------------------------------------------
-- Firstly, the pre movement function that facilitates movement.
-----------------------------------------------------------------
function GM:SetupMove(client, data, cmd)
	if (data:KeyDown(IN_LEFT) or data:KeyDown(IN_RIGHT)) and Movement:ShouldBlockTurn(client, data:GetOrigin()) then
		cmd:RemoveKey(IN_LEFT + IN_RIGHT)
		data:SetButtons(ba(data:GetButtons(), bit.bnot(IN_LEFT + IN_RIGHT)))
	end

	if SERVER then
		Movement:StartSpectatorTrainerSample(client, data, cmd)
	end

	local teleported
	if SERVER then 
		-- Checkpoint teleports are committed atomically on this movement tick.
		local teleportAngles, holding
		teleportAngles, teleported, holding = Checkpoints:ProcessPendingTeleport(client, data, cmd)

		if holding then
			client.boosterpending = nil
			client.boostergravitypending = nil
			client.boosterpulse = nil
			client.boostercheck = nil
			HoldCheckpoint(client, data, cmd)
			if client.trainersample then client.trainersample.active = false end
			return
		end

		local checkpointTeleport = teleported

		if not teleported then
			teleportAngles, teleported = Core:MPHops(client, data)
		end

		-- Check ordinary teleport destinations now; checkpoint restores keep
		-- their saved timer state for this command.
		if not checkpointTeleport then
			local restartAngles = TIMER:RunTime(client, data, cmd)
			if restartAngles then
				teleportAngles, teleported = restartAngles, true
			end
		end

		if teleportAngles then
			-- These teleport paths already set move angles. Apply the same explicit
			-- camera event to the command before restoring the simulation camera.
			cmd:SetViewAngles(teleportAngles)
		end

		if teleported then
			Movement:StartSpectatorTrainerSample(client, data, cmd)
			if client.trainersample then client.trainersample.reset = true end
		end

		Movement:ApplyBoosterFix(client, data, teleported, checkpointTeleport)

		-- Record the destination and its matching angle before movement resumes.
		-- Checkpoint holds return above, leaving the replay at its rewound frame.
		BOT:RecordFrame(client, data, teleportAngles)
		BOT:ReplayRecord(client, data)

		-- SSJTop
		SSJTop:ValidateMoveType(client, data, cmd)

		-- Track Zone Ticks, Restart speeds
		Movement:TrackZoneTicks(client)
		Movement:RestartFix(client, data)
		Movement:TrackCrouchBoost(client, data)

		-- Sync and strafe display updates
		TIMER:UpdateSync(client)
	end

	-- If this is a local file, and the player isn't themselves don't run this function.
	if lp and client ~= lp() then return end 
	if HoldCheckpoint(client, data, cmd) then return end

	if CLIENT then
		Movement:RobloxGaugeMeter(client)
	end

	-- They're not alive?
	if not client:Alive() then
		if SERVER then LJStats:Reset(client) end
		return
	end

	Movement:UnrealMove(client, data, cmd)

	-- Slope Jump & Telehop fixes
	Movement:NonJump_Slopefix(client, data)
	Movement:DoMeiTeleFix(client, data)

	-- Is bot?
	local isBot = client:IsBot()

	-- Not valid?
	if not Iv(client) or isBot then return end 

	-- Get buttons
	local btns, obtns = data:GetButtons(), data:GetOldButtons()

	-- Get Movement types
	local getMoveType, ang, onGround = client:GetMoveType(), data:GetMoveAngles(), client:IsOnGround()
	local groundEnt = client:GetGroundEntity()

	-- Is Jumping?
	local canJump = client:WaterLevel() < 2 and getMoveType ~= MOVETYPE_LADDER and groundEnt ~= NULL
	local wantToJump = ba(btns, ij) > 0
	local isJumped = ba(obtns, ij) > 0
	local ApplyAutoHop = canJump and wantToJump and isJumped
    local ApplyAirMove = groundEnt == NULL

	-- Get Style and Mode
	local style, mode = TIMER:GetStyle(client), TIMER:GetMode(client)

	-- Get Speed
	local velocity, velocity2d = data:GetVelocity(), data:GetVelocity():Length2D()

	-- Apply Movement
	Movement:AutoHop(client, data, ApplyAutoHop, style, btns, getMoveType, onGround)
	Movement:AutoStrafeSync(client, data, cmd, onGround, teleported)

	ang = data:GetMoveAngles()

	local info = TIMER.StyleInfo[style]
	local syncAngles = ang

	if info and info.autostrafe then
		-- Keys follow this command's turn; only movement uses the previous angle.
		syncAngles = cmd:GetViewAngles()
		if CLIENT then
			Track:Offsets(client, cmd, data)
			Track:Keys(client, cmd, data)
		else
			-- RecordFrame already advanced the frame before autostrafe ran.
			BOT:ButtonRecord(client, data, (BOT.Frame[client] or 1) - 1)
		end
	end

	Movement:Sync(client, getMoveType, syncAngles, data:GetSideSpeed(), data:GetButtons())
	Movement:CSSLanding(client, data, teleported)

	-- Apply New Crouch Boost
	if MovementType ~= 1 or FixOldCB then
		Movement:CrouchBoost(client, onGround, ApplyAutoHop, wantToJump)
	end

	-- Sync
	Movement:MonitorInput(client, data, cmd, data:GetButtons(), ang)

	-- Snap Crouch Recover
	if FastCrouchRecover then 
		Movement:SnapCrouchSpeed(client, data, onGround)
	end

	-- Stamina must set this command's jump power before RNGFix predicts the jump.
	Movement:StaminaMove(client, data)

	-- Limit ground speeds
    if not ApplyAirMove then 
		Movement:CapGroundSpeed(client, data, style)
	end

	if SERVER then
		LJStats:SetupMove(client, data, teleported)
	end

	-- RNGFix
	tick[client] = (tick[client] or 0) + 1
	teleportedSeq[client] = false 

	-- Apply one strafe impulse before Source integrates position, then reuse it for RNGFix.
	local airVelocity
	if ApplyAirMove and MovementType == 3 then
		airVelocity = Movement:BuildTickVelocity(client, data, cmd)
	end

	Movement:DoPreTickChecks(client, data, cmd, onGround, groundEnt, airVelocity)

	return false 
end

-----------------------------------------------------------------
-- Secondly, the main movement function that facilitates movement.
-----------------------------------------------------------------
function GM:Move(client, data)
	-- Is the client valid?
	if not Iv(client) then return end 

	-- If this is a local file, and the player isn't themselves don't run this function.
	if lp and client ~= lp() then return end
	if HoldCheckpoint(client, data) then return true end

	-- They're not alive?
	if not client:Alive() then return end 

	-- Energy Boost Style
	Movement:EnergyBoost(client, data)

	-- Get buttons
	local btns, obtns = data:GetButtons(), data:GetOldButtons()

	-- AA and MV
	local aa, mv

	-- Flow movement force
	if MovementType == 1 then
		aa, mv = 500, 32.8
	else
		aa, mv = AA, MV
	end

	-- Get Movement types
	local getMoveType, ang, onGround = client:GetMoveType(), data:GetMoveAngles(), client:IsOnGround()
	local groundEnt, wantsJump, crouching = client:GetGroundEntity(), data:KeyDown(ij), client:Crouching()

	-- Is Jumping?
	local canJump = client:WaterLevel() < 2 and getMoveType ~= MOVETYPE_LADDER and groundEnt ~= NULL
	local wantToJump = ba(btns, ij) > 0
    local ApplyAirMove = groundEnt == NULL

	-- Get Style and Mode
	local style, mode = TIMER:GetStyle(client), TIMER:GetMode(client)

	-- Get Speed
	local velocity, velocity2d = data:GetVelocity(), data:GetVelocity():Length2D()
	client.velocity2D = fl(data:GetVelocity():Length2D() + 0.5)

	-- SetFlags adds 500 automaticity for Flow Source Movement
	local forward, right = ang:Forward(), ang:Right()
    local fmove, smove, umove = data:GetForwardSpeed(), data:GetSideSpeed(), data:GetUpSpeed()
	local currentScale, lagged = client:GetGravity(), client:GetLaggedMovementValue()

	-- Stamina
	Movement:JumpVelocity(client, data, onGround)

	-- Gravity Styles
    Movement:GravityChange(client, style)

	-- Stairs Fix
	if FixStairSnap then 
		Movement:StepSizeUnits(client, data)
	end

	-- Old Movement
	if MovementType == 1 and not FixOldCB then
		Movement:OldCrouchBoost(client, onGround)
	end

	-- Alter Movement
	fmove, smove, umove = Movement:StrippingMovements(client, data, style, getMoveType, onGround, fmove, smove, umove, crouching)

	-- Style overrides
	local info = TIMER.StyleInfo[style]

	if info then 
		aa = info.aa or aa
		mv = info.mv or mv
	end

	-- Speed Tracking
	Movement:TopSpeed(client, data, velocity2d)

	-- Old Flow Movement
	if MovementType == 1 then 
		Movement:BuildFlowMove(client, data, mv, aa, fmove, smove, right, forward, wishspeed, wishdir, client.velocity2D, velocity, style, onGround, ang, lagged)
	end

	-- Now if they're not on the ground we need to make an air strafe occur 
	if ApplyAirMove and MovementType ~= 3 and MovementType ~= 1 then
		Movement:BuildAirMove(client, data, mv, aa, fmove, smove, right, forward, wishspeed, wishvel, client.velocity2D, velocity, style, onGround, ang, lagged)
	end

	-- Noclip Movement
	return Movement:PrepareNoclip(client, data, getMoveType)
end

-----------------------------------------------------------------
-- Thirdly, the movement after Move is called
-----------------------------------------------------------------
function GM:FinishMove(client, data)
	-- Is the client valid?
	if not Iv(client) then return end 

	if SERVER then
		Movement:SendSpectatorTrainers(client)
	end

	-- If this is a local file, and the player isn't themselves don't run this function.
	if lp and client ~= lp() then return end
	if HoldCheckpoint(client, data) then return end

	if client:Alive() and not client:IsBot() then
		Movement:FinishUnrealMove(client, data)
		Movement:FinishCSSLanding(client, data)

		if SERVER then
			LJStats:FinishMove(client, data)
			Movement:FinishBoosterFix(client, data)
		end
	end

	if CLIENT then
		if client:GetObserverMode() == OBS_MODE_NONE then
			-- Use this tick's completed position and strafe velocity for !hit.
			Track:LandingPrediction(client, data)
		end

		Movement:StoreRustView(client, data)
		Movement:UpdateRobloxGauge()
	end

	-- They're not alive?
	if not client:Alive() then return end 

	if SERVER and not client:IsBot() then
		-- Keep the movement result before map triggers can relocate the player.
		client.zoneendpos = data:GetOrigin()
	end

	local onGround = client:IsOnGround()

	-- View Updates
	if client:GetMoveType() ~= mn then
		Movement:InstallView(client, data)
	end

	return false
end

-----------------------------------------------------------------
-- Forthly, the movement after FinishMove is called
-----------------------------------------------------------------
function GM:PlayerPostThink(client)
	if client:GetNWBool("checkpointHeld", false) then return end

	-- Downhill SlopeFix
	Movement:PlayerPostThink(client)

	return false
end

------------------------------------
-- Whenever a player hits the ground 
------------------------------------
function GM:OnPlayerHitGround(client, inWater, float, speed)
	if inWater or float then return end

	-- Door boosters; platform teleports are handled in SetupMove.
	if SERVER then Core:BoostPlatform(client) end

	-- RNGFix last landing
	lastLand[client] = tick[client]
end