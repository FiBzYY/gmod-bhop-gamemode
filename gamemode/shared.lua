--[[-------------------------------------------------------------------------
	a gamemode by justa
		file: shared.lua
		desc: main shared file, setup mainly for storing values
---------------------------------------------------------------------------]]

-- GM Setup --
GM.Name = "Bunny Hop"
GM.DisplayName = "Bunny Hop"
GM.Author = "FiBzY"

local sqrt, Vector, Color, Iv = math.sqrt, Vector, Color, IsValid
local RD, TC = UTIL.Colour["Server"], UTIL.Colour["Timer"]
local TEAM_SPECTATOR, MOVETYPE_WALK = TEAM_SPECTATOR, MOVETYPE_WALK

if SERVER and UTIL and UTIL.Print then 
	UTIL:Print(nil, "Server", "Refreshing gamemode...")
end

-- Cache model
util.PrecacheModel(Core.PlayerModel)

-------------------------------
-- CORE Apply Movement Setup
-------------------------------
function Core:MovementSetup(client)
    if not Iv(client) then return end

	-- CS:S Hulls
	if not Core.CSSCrouchOffset then 
		client:SetHull(Core.HullMin, Core.HullStand)
		client:SetHullDuck(Core.HullMin, Core.HullDuck)
		client:SetViewOffset(Core.ViewStand)
		client:SetViewOffsetDucked(Core.ViewDuck)
	else
		client:SetHull(Core.HullMin, Core.HullStand)
		client:SetHullDuck(Core.HullMin, Vector(Core.HullStand[1], Core.HullStand[2], -0.5 * (Core.HullStand[3] - Core.HullDuck[3]) + Core.HullStand[3]))
		client:SetViewOffset(Core.ViewStand)
		client:SetViewOffsetDucked(Core.ViewDuck)
	end

    -- Walk Speeds
    client:SetSlowWalkSpeed(Core.SlowWalkSpeed)
	client:SetRunSpeed(Core.WalkSpeed)
    client:SetWalkSpeed(Core.WalkSpeed)
    client:SetMaxSpeed(Core.MaxSpeed)

    -- Crouch Speeds
	client:SetCrouchedWalkSpeed(Core.DuckSpeedFactor)
	client:SetDuckSpeed(Core.DuckSpeed)
	client:SetUnDuckSpeed(Core.UnDuckSpeed)

    -- Jump Height
    client:SetJumpPower(Core.JumpHeight)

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

local setting_disable_anims = CreateClientConVar("bhop_disable_anims", "1", true, false)

local IdleActivity = ACT_HL2MP_IDLE
local MainStand = ACT_MP_STAND_IDLE

local IdleActivityTranslate = {
    [ACT_MP_STAND_IDLE] = IdleActivity,
    [ACT_MP_WALK] = IdleActivity + 1,
    [ACT_MP_RUN] = IdleActivity + 2,
    [ACT_MP_CROUCH_IDLE] = IdleActivity + 3,
    [ACT_MP_CROUCHWALK] = IdleActivity + 4,
    [ACT_MP_ATTACK_STAND_PRIMARYFIRE] = IdleActivity + 5,
    [ACT_MP_ATTACK_CROUCH_PRIMARYFIRE] = IdleActivity + 5,
    [ACT_MP_RELOAD_STAND] = IdleActivity + 6,
    [ACT_MP_RELOAD_CROUCH] = IdleActivity + 6,
    [ACT_MP_JUMP] = ACT_HL2MP_JUMP_SLAM,
    [ACT_MP_SWIM] = IdleActivity + 9,
    [ACT_LAND] = ACT_LAND
}

function GM:TranslateActivity(ply, act)
    if not isnumber(act) then 
        act = ACT_MP_STAND_IDLE
    end

    local newact = ply:TranslateWeaponActivity(act)
    if setting_disable_anims:GetBool() then 
        if act == newact then
            return IdleActivityTranslate[act] or IdleActivity
        end

        return newact
    end

    if act == newact then 
        return IdleActivityTranslate[act]
    end

    return newact
end

function GM:CalcMainActivity(ply, vel)
    if setting_disable_anims:GetBool() then 
        return MainStand, -1
    end

    return self.BaseClass.CalcMainActivity(self, ply, vel)
end

-- Unused hooks
function GM:StartMove() end
function GM:ShowTeam() end

-- Showhidden Int Load
ShowHidden = ShowHidden or {}
ShowHidden.Refresh = (ShowHidden.Refresh ~= nil)