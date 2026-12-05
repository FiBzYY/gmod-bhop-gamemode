--[[-------------------------------------------------------------------------
	a gamemode by justa/fibzy

		file: shared.lua
		desc: main shared file, setup mainly for storing values
---------------------------------------------------------------------------]]

-- GM Setup
GM.Name = "Bunny Hop"
GM.DisplayName = "Bunny Hop"
GM.Author = "FiBzY"
GM.SecondAuthor = "justa"

local sqrt, Vector, Color, Iv = math.sqrt, Vector, Color, IsValid
local RD, TC = UTIL.Colour["Server"], UTIL.Colour["Timer"]
local TEAM_SPECTATOR, MOVETYPE_WALK = TEAM_SPECTATOR, MOVETYPE_WALK

if SERVER and UTIL and UTIL.Print then 
	UTIL:Print(nil, "Server", "Refreshing gamemode...")
end

-- Cache model
util.PrecacheModel(Core.PlayerModel)

Track = {}
Render = {}

-----------------------------
-- Entity cleanup
-----------------------------
function GM:EntityRemoved(ent)
    if Strafe then Strafe[ent] = nil end

    -- shared loads before the movement helpers in both realms.
    if not Movement then return end
    if Movement.ClearPrediction then Movement:ClearPrediction(ent) end
end

---------------------------------
-- Apply client movement Setup
---------------------------------
function Core:MovementSetup(client)
    if not Iv(client) then return end

	-- CS:S Hulls
	if not Movement.CSSCrouchOffset then 
		client:SetHull(Movement.HullMin, Movement.HullStand)
		client:SetHullDuck(Movement.HullMin, Movement.HullDuck)
		client:SetViewOffset(Movement.ViewStand)
		client:SetViewOffsetDucked(Movement.ViewDuck)
	else
		client:SetHull(Movement.HullMin, Movement.HullStand)
		client:SetHullDuck(Movement.HullMin, Vector(Movement.HullStand[1], Movement.HullStand[2], -0.5 * (Movement.HullStand[3] - Movement.HullDuck[3]) + Movement.HullStand[3]))
		client:SetViewOffset(Movement.ViewStand)
		client:SetViewOffsetDucked(Movement.ViewDuck)
	end

    -- Walk Speeds
    client:SetSlowWalkSpeed(Movement.SlowWalkSpeed)
	client:SetRunSpeed(Movement.WalkSpeed)
    client:SetWalkSpeed(Movement.WalkSpeed)
    client:SetMaxSpeed(Movement.MaxSpeed)

    -- Crouch Speeds
	client:SetCrouchedWalkSpeed(Movement.DuckSpeedFactor)
	client:SetDuckSpeed(Movement.DuckSpeed)
	client:SetUnDuckSpeed(Movement.UnDuckSpeed)

    -- Jump Height
    client:SetJumpPower(Movement.JumpHeight)

    -- No Collide
	client:SetNoCollideWithTeammates(true)
	client:SetAvoidPlayers(false)
    client:SetCustomCollisionCheck(true)
    client:DrawShadow(false)
end

-----------------------------
-- Player Use
-----------------------------
function GM:PlayerUse(client)
	if not client:Alive() then return false end
	if game.GetMap() == "bhop_cobblestone" then return false end
	if client:Team() == TEAM_SPECTATOR then return false end
	if client:GetMoveType() ~= MOVETYPE_WALK then return false end
	
	return true
end

function GM:ShouldCollide(Ent1, Ent2)
	return true 
end

-----------------------------
-- Disable bullet decals
-----------------------------
local setting_nodecals = CreateClientConVar("bhop_disabledecals", "0", true, false)
function GM:EntityFireBullets(ent, data)
	if setting_nodecals:GetBool() then return false end
    if ent:IsPlayer() then 
        data.Callback = function(attacker, tr, dmginfo)
            return {effects = false}
        end
    end
end

function GM:MouthMoveAnimation() return nil end
function GM:GrabEarAnimation() return nil end

function GM:PreRegisterSWEP(swep, class)
	if not swep.Primary then return end 
	if not swep.Primary.Recoil then return end 

	swep.Primary.Recoil = 0
end

-- Unused hooks
function GM:StartMove() end
function GM:ShowTeam() end

-- Showhidden Int Load
ShowHidden = ShowHidden or {}
ShowHidden.Refresh = (ShowHidden.Refresh ~= nil)