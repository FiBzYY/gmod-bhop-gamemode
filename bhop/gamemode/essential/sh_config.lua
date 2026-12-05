--[[--------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: essential/sh_config.lua
		desc: For setting up gamemode configuration feel free to tweak them.
-----------------------------------------------------------------------------]]

local sqrt = math.sqrt

-- Core Settings
Core = {
	-- Default set gamemode language
	DefaultLang = "en",

	-- Name of the gamemode
	Name = "bhop",

	-- Gamemode Version
	Version = 0.71, 

	-- Gamemode Authors
	Author = GM.Author,
	SecondAuthor = "justa",

	-- Server Name
    ServerName = GetHostName(),

	-- Models
	PlayerModel = "models/player/group01/male_01.mdl",
	ReplayModel = "models/player/kleiner.mdl",

	-- Default spawn weapon, e.g. "weapon_glock". "", false or "none" starts players unarmed.
	PlayerWeapon = "",

	-- Replay bot weapon. "", false or "none" leaves bots unarmed.
	DefaultBotWeapon = "weapon_glock",

	-- Default zone height
	ZoneHeight = 128,

	-- Allows to reset timer in while jumping limited by speed. (Recommended: 50)
	ZoneSpeedCap = 50,

	-- Links
	DiscordLink = "https://discord.gg/wsXEuZMsHe",
	SteamGroupLink = "https://steamcommunity.com/groups/GMVelocity",

	-- Maximuim spawning ammo clip value
	MaxAmmo = 999,

	-- Restart message time
	RestartMessageTime = 5,

	-- Admin force change time
	ForceChangeTime = 10,

	-- Default chat sound when gamemode messages is received.
	ChatSound = "common/talk.wav",

	RobloxToSourceScale = 11.2727,

	-- Player setup
	PlayerTeam = { Bunnyhopper = 1, Spectator = TEAM_SPECTATOR },
	PlayerJumps = {}
}

----------------------------------------
-- Movement Table
-- Note: Dont change this other then movement type unless you know what your doing
----------------------------------------
Movement = {
	-- Movement Settings
	-- 1: Flow Default (500 AA, Old 7.2 Flow movement)
	-- 2: Source Flow (Input speeds capped to maxspeed)
	-- 3: StrafesNET (Separate movement and input feel)
	MovementType = 1,

	-- Fix old crouch boost stopping. (Recommended)
	FixOldCrouchBoost = true,

	-- Source Flow Air Acceleration and shared movement settings.
	AirAccelerate = 1000, Accelerate = 5,
	Friction = 4, StopSpeed = 75,
	Gain = 32.8, Gravity = 800, JumpHeight = 290,
	
	-- Inputs
	SideMove = 500, ForwardMove = 500,
	BackMove = 500, UpMove = 320,

	-- Enable RNGFix prediction? (Recommended)
	RNGFix = true,

	-- How fast up you can hop up slope before you slide.
	NonJumpVelocityGmod = 165,

	-- Speed
	WalkSpeed = 250, MaxSpeed = 250,
	SlowWalkSpeed = 250, DefaultMaxSpeed = 320,
	MaxVelocity = 100000,

	-- Crouching instantly limits speed when true.
	FastCrouchSpeedRecover = false, 
	
	-- Fixes crouch stopping autohop with good ground timing. (Recommended)
	FixCrouchStop = true,

	-- Step Size
	FixDownStairSnap = true,

	-- CS:S Crouch Twitch
	CSSCrouchOffset = false,

	-- This fix fixing where crouching snaps fast if you dont come to a complete crouch.
	FixCrouchSnap = true,

	-- CS:S defined view values
	HullMin = Vector(-16, -16, 0), HullMax = Vector(16, 16, 0),
	HullDuck = Vector(16, 16, 45), HullStand = Vector(16, 16, 62),
	ViewDuck = Vector(0, 0, 47), ViewStand = Vector(0, 0, 64), EyeClearance = 12,

	-- SMod defined view values
	--[[HullMin = Vector(-16, -16, 0), HullMax = Vector(16, 16, 0),
	HullDuck = Vector(16, 16, 45), HullStand = Vector(16, 16, 62),
	ViewDuck = Vector(0, 0, 42), ViewStand = Vector(0, 0, 59), EyeClearance = 12,--]]

	-- Duck Speed
	DuckSpeed = 0.4, UnDuckSpeed = 0.2,
	DuckSpeedFactor = 0.6, DuckWalkSpeed = 0.6 * 250,

	-- How long you can pop up really fast after you land. (Recommended: 12)
	TicksOnGround = 12,

	-- Stamina recover values
	Max = 100, CostJump = 25,
	RecoverRate = 19, RatioThreshold = 100,
	RatioBase = 70, RatioLift = 0,

	-- Default Engine values
	BaseJumpHeight = sqrt(2 * 800 * 57), BaseGain = 30, StepSize = 18,
	NonJumpVelocity = 140, MinStandableZNrm = 0.7, LandingHeight = 2
}