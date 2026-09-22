--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam) edited by fibzy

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
local legitCap, legitMV, legitAA, legitCAA, eAA = Core.LegitCap, Core.LegitGain, Core.LegitAirAccelerate, Core.LegitCrouchAirAccelerate, Core.EasyScrollAccelerate
local MV, AA, MVSwift, MaxSpeed, DuckFactor = Core.Gain, Core.AirAccelerate, Core.SwiftGain, Core.MaxSpeed, Core.DuckSpeedFactor

-----------------------------
--  Movement CFG Cache
-----------------------------
local MovementType = Core.MovementType
local FixStairSnap, FastCrouchRecover, FixOldCB = Core.FixDownStairSnap, Core.FastCrouchSpeedRecover, Core.FixOldCrouchBoost

----------------------------------------
-- Movement Table
----------------------------------------
Movement = Movement or {}

-----------------------------------------------------------------
-- Firstly, the pre movement function that facilitates movement.
-----------------------------------------------------------------
function GM:SetupMove(client, data, cmd)
	local teleported
	if SERVER then 
		-- Checkpoint teleports are committed atomically on this movement tick.
		local checkpointAngles
		checkpointAngles, teleported = Checkpoints:ProcessPendingTeleport(client, data, cmd)

		-- Timer
		if not teleported then 
			TIMER:RunTime(client, data, cmd)
		end

		-- Always record the movement sample. On a teleport tick the checkpoint
		-- code has already rewound the replay and supplies the matching angle.
		BOT:RecordFrame(client, data, checkpointAngles)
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

	-- They're not alive?
	if not client:Alive() then return end 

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

	-- Get Style and Mode
	local style, mode = TIMER:GetStyle(client), TIMER:GetMode(client)

	-- Get Speed
	local velocity, velocity2d = data:GetVelocity(), data:GetVelocity():Length2D()

	-- Apply Movement
	Movement:AutoHop(client, data, ApplyAutoHop, style, btns, getMoveType, onGround)
	Movement:AutoStrafeSync(client, data, cmd, onGround)
	Movement:Sync(client, getMoveType, ang, data:GetSideSpeed(), data:GetButtons())

	if not teleported then 
		Movement:CSSLanding(client, data)
	end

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

	-- RNGFix
	tick[client] = (tick[client] or 0) + 1
	teleportedSeq[client] = false 

	-- Reuse the applied air velocity for RNGFix prediction.
	local airVelocity
	if MovementType == 3 and getMoveType == mw and not onGround then
		airVelocity = Movement:TickRustAir(client, data, cmd)
	end

	Movement:DoPreTickChecks(client, data, cmd, onGround, groundEnt, airVelocity)

	-- StrafesNET Movement branch
	if MovementType == 3 and not airVelocity then
		Movement:TickRustAir(client, data, cmd)
	end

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

	-- Apply Stamina
	Movement:StaminaMove(client, data)

	-- Speed Tracking
	Movement:TopSpeed(client, data, velocity2d)

	-- Now if they're not on the ground we need to make an air strafe occur 
	if ApplyAirMove and MovementType ~= 3 then
		Movement:AirMove(client, data, mv, aa, fmove, smove, right, forward, wishspeed, wishvel, client.velocity2D, velocity, style, onGround, ang, lagged)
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

	-- If this is a local file, and the player isn't themselves don't run this function.
	if lp and client ~= lp() then return end

	-- They're not alive?
	if not client:Alive() then return end 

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
	-- Downhill SlopeFix
	Movement:PlayerPostThink(client)

	return false
end

------------------------------------
-- Whenever a player hits the ground 
------------------------------------
function GM:OnPlayerHitGround(client, inWater, float, speed)
	if inWater or float then return end

	-- Multi Hops
	Core:MPHops(client)

	-- RNGFix last landing
	lastLand[client] = tick[client]
end
