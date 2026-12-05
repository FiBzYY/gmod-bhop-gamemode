--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: cl_init.lua
		desc: client files and client player spawn setup.
---------------------------------------------------------------------------]]

-- [[ Files ]] --
local Load, LoadFolder = include("sh_init.lua")

Load("essential/network/sh_network.lua")
Load("essential/sh_lang.lua")
Load("essential/utilities/sh_utilities.lua")
Load("essential/utilities/sh_drawzone.lua", "cl_")
Load("essential/utilities/sh_mathvectors.lua")
Load("essential/utilities/sh_messages.lua")
Load("essential/utilities/sh_vipformat.lua", "cl_")
Load("essential/sh_config.lua")
Load("shared.lua", "sh_")
Load("essential/network/cl_network.lua")
Load("essential/timer/sh_timer.lua")

Load("essential/sh_movement.lua")
LoadFolder("essential/movement", {"sh_strafing.lua", "sh_input.lua"})
LoadModulesFromFolder("settings", {"sh_settings.lua"})
Load("essential/sh_crosshair.lua")
Load("essential/zones/sh_zonegeometry.lua")
Load("essential/zones/cl_zoneeditor.lua")

-- Theme definitions and UI helpers must exist before panels register.
LoadFolder("userinterface", {"cl_settings.lua", "cl_themes.lua", "cl_theme.lua", "cl_ui.lua", "cl_hud.lua", "cl_crosshair.lua", "cl_menu.lua"})
LoadFolder("userinterface/numbered")

-- cl_menu.lua owns the remaining menu item includes.
Load("userinterface/menuitems/ui_profile.lua")
Load("userinterface/menuitems/ui_reportoptions.lua")

LoadModulesFromFolder("admin", {"sh_admin.lua"})
Load("userinterface/scoreboards/cl_default.lua")
LoadModulesFromFolder("movementfixes", {"sh_prediction.lua"})
LoadModulesFromFolder("vip", {"sh_vip.lua"})
LoadModulesFromFolder("vip/paint", {"sh_paint.lua"})
LoadModulesFromFolder("gap")
LoadModulesFromFolder("path", {"sh_path.lua", "cl_path.lua"})
Load("userinterface/chatbox/cl_chatbox.lua")
Load("essential/timer/cl_replaycontrols.lua")

-- ShowHidden consumes the table returned by luabsp before registering render hooks.
Load("modules/showhidden/sh_init.lua")
ShowHidden.luabsp = Load("modules/showhidden/luabsp.lua", "cl_")
Load("modules/showhidden/cl_init.lua")
Load("modules/showhidden/cl_lang.lua")
Load("modules/bash/cl_bash.lua")
LoadModulesFromFolder("strafe", {"cl_offsets.lua", "cl_nulls.lua"})
LoadModulesFromFolder("misc")
Load("modules/sh_multi_hops.lua")

-----------------------------
--  Cvars
-----------------------------
local setting_anticheats = CreateClientConVar("bhop_anticheats", "0", true, false, "Shows anti-cheat timer zones.")
local setting_wepspammer = CreateClientConVar("bhop_autoshoot", "0", true, false, "Enables auto spam shooting.")
local settings_landing_mode = CreateClientConVar("bhop_landing_mode", "0", true, false, "CSS Landing Mode types.", 0, 2)

-- Sounds
local setting_gunsounds = CreateClientConVar("bhop_gunsounds", "1", true, false, "Enables if you want to hear gun sounds.")
local settings_footsteps = CreateClientConVar("bhop_footstep_mode", "0", true, true, "Player footstep sounds", 0, 3)
local setting_falldamgesound = CreateClientConVar("bhop_falldamagesound", "0", true, false, "Plays a sound when player slams into the ground at high speeds.")
local setting_chatsound = CreateClientConVar("bhop_chatsound", "0", true, false, "Plays a sound in chat when a message is typed.")

-- Perf
local settings_water = CreateClientConVar("bhop_water_toggle", "1", true, false, "Toggles if you want to see water reflections.")
local settings_3dsky = CreateClientConVar("bhop_3dsky_toggle", "1", true, false, "Toggles if you want to see 3D Sky boxes.")

-- View
local setting_fov = CreateClientConVar("bhop_fov", "0", true, true, "Allow for cutsom FOV higher then the game can allow.")
local setting_viewpunch = CreateClientConVar("bhop_viewpunch", "1", true, false, "Viewpunch when a player slams into the ground.")
local settings_viewthird = CreateClientConVar("bhop_viewthird", "0", true, false, "View in thirdperson.")
local settings_flipweapons = CreateClientConVar("bhop_flipweapons", 0, true, false, "Flips weapon view models.", 0, 1)
local setting_showplayers = CreateClientConVar("bhop_showplayers", 1, true, false, "Shows bhop players", 0, 1)

-- Timer
local setting_stages = CreateClientConVar("bhop_stages", "1", true, false, "Show timer stage zones.")
local setting_zones = CreateClientConVar("bhop_zones", "1", true, false, "Show timer zones.")

-- Movement
local setting_upjump = CreateClientConVar("bhop_upjump_noclip", "0", true, false, "Moves the player upward while pressing jump.")
local setting_smoothnoclip = CreateClientConVar("bhop_smoothnoclip", "0", true, false, "Enables smoooth noclipping close to CS:S.")

local fovDesired = GetConVar("fov_desired")

-- Cache
local ba, oldbts = bit.band, {}
local IN_ATTACK, TEAM_SPECTATOR = IN_ATTACK, TEAM_SPECTATOR
local lp, hook_Add, Vector = LocalPlayer, hook.Add, Vector
local pairs, ipairs = pairs, ipairs
local table_insert, string_find, string_lower = table.insert, string.find, string.lower

local Iv, ma, ft, tonumber, clamp, ct = IsValid, math.abs, FrameTime, tonumber, math.Clamp, CurTime
local blue, white, teamcolour, speccolur, spacingcolour = Color(0, 200, 200), color_white, Color(30, 160, 40), Color(189, 195, 199), Color(200, 200, 200)
local unsetcolour = Vector(-1, 0, 0)

local CSSPlayerSize = 1.03125
local classicCameraDistance = 0.5 * Core.RobloxToSourceScale

local MovementType = Movement.MovementType
local startTurnYaw, startTurnMouse
local turnMouseYaw = GetConVar("m_yaw")

local function BlockStartTurn(client, cmd)
    return Iv(client) and (cmd:KeyDown(IN_LEFT) or cmd:KeyDown(IN_RIGHT)) and Movement:ShouldBlockTurn(client)
end

-----------------------------
--  Remove default messages
-----------------------------
function GM:ChatText(ind, name, text, id)
	if id == "joinleave" then return true end 
end

-- Keep the base driving/player-class command overrides disabled.
function GM:CreateMove(cmd)
    local client = lp()
    local blocked = BlockStartTurn(client, cmd)
    if blocked then
        -- Source has already applied keyboard yaw before CreateMove.
        local angles = cmd:GetViewAngles()
        angles[2] = math.NormalizeAngle((startTurnYaw or client:EyeAngles()[2]) + (startTurnMouse or 0))
        cmd:SetViewAngles(angles)
    end

    Movement:BuildCheckpointCommand(cmd)
    if MovementType == 3 then
        Movement:BuildInputCommand(cmd, SysTime(), blocked)
    end

    if Iv(client) and client:GetNWBool("checkpointHeld", false) then
        cmd:SetViewAngles(client:GetNWAngle("checkpointAngles"))
        cmd:SetMouseX(0)
        cmd:SetMouseY(0)
    end

    local view = MovementType == 3 and Movement:GetInputView(client) or cmd:GetViewAngles()
    startTurnYaw = Iv(client) and client:Alive() and view[2] or nil
    startTurnMouse = nil
end

local function GetRobloxFOV()
    local fov = setting_fov:GetFloat()
    if fov <= 0 then fov = fovDesired:GetFloat() end

    return clamp(fov, 1, 120)
end

-----------------------------
-- GM:InputMouseApply
-----------------------------
function GM:InputMouseApply(cmd, x, y, ang)
    local client = lp()
    if Iv(client) and client:GetNWBool("checkpointHeld", false) then
        local angles = client:GetNWAngle("checkpointAngles")
        ang[1], ang[2], ang[3] = angles[1], angles[2], angles[3]
        cmd:SetViewAngles(angles)
        cmd:SetMouseX(0)
        cmd:SetMouseY(0)
        return true
    end

    -- x already includes sensitivity; retain the full mouse delta, not the
    -- rounded GetMouseX value, when removing keyboard yaw in CreateMove.
    startTurnMouse = (startTurnMouse or 0) - x * turnMouseYaw:GetFloat()

    if MovementType == 3 then
        return Movement:ApplyInputMouse(cmd, x, y, ang, SysTime())
    end
end

-----------------------------
--  Main Chat
-----------------------------
function GM:OnPlayerChat(client, text, bTeam, bDead)
	if not Iv(client) or not client:IsPlayer() then return end
	if client.ChatMuted then return true end 

	local tab = {}
	if bTeam then 
		table_insert(tab, teamcolour)
		table_insert(tab, "(TEAM) ")
	end

	if client:Team() == TEAM_SPECTATOR then 
		table_insert(tab, speccolur)
		table_insert(tab, "*SPEC* ")
	end

	local placement, rankName, rankColor = TIMER:GetRank(client)
	local style = TIMER:GetStyle(client)
	local mode = (ma(TIMER:GetMode(client)) > 1 and 2 or 1)
	local hasVIPTag = false
	local VIPTag = client:GetNWString("VIPTag", "")
	local VIPTagColor = client:GetNWVector("VIPTagColor", unsetcolour)

    -- Spacing
	if VIP:IsTier(client, 1, 2) and VIPTag ~= "" and VIPTagColor[1] >= 0 then 
		table_insert(tab, UTIL:VectorToColor(VIPTagColor))
		table_insert(tab, VIPTag)
		table_insert(tab, spacingcolour)
		table_insert(tab, " | ")
		hasVIPTag = true
	end

    -- Non VIP Tag Custom Names
	if not hasVIPTag then
		if placement == 1 then 
			for _, v in ipairs(TIMER:Rainbow(TIMER.UniqueRanks[mode][style])) do 
				table_insert(tab, v) 
			end
		elseif client:SteamID() == "STEAM_0:0:713873548" then 
			for _, v in ipairs(TIMER:Rainbow("Franchise")) do 
				table_insert(tab, v) 
			end
		else
			table_insert(tab, rankColor)
			table_insert(tab, rankName)
		end
		table_insert(tab, spacingcolour)
		table_insert(tab, " | ")
	end

    -- Custom VIP Names
    tab = UTIL:FormatChatName(tab, client)

	table_insert(tab, color_white)
	table_insert(tab, ": ")

    UTIL:FormatChatText(tab, client, text)

	chat.AddText(unpack(tab))

    -- Play sound
    if setting_chatsound:GetBool() then 
        surface.PlaySound(Core.ChatSound)
    end

	return true
end

local function RobloxFOVToSourceFOV(vfov)
    return math.deg(2 * math.atan(math.tan(math.rad(vfov) * 0.5) * (4/3)))
end

-----------------------------
--  Calc View
-----------------------------
function GM:CalcView(client, pos, angles, fov, znear, zfar)
    local viewPunch, customFov, thirdView = setting_viewpunch:GetBool(), setting_fov:GetFloat(), settings_viewthird:GetBool()

    if client == lp() and GetViewEntity() == client then
        if client:GetNWBool("checkpointHeld", false) then
            angles = client:GetNWAngle("checkpointAngles")
        elseif MovementType == 3 then
            angles = Movement:GetInputView(client) or angles
        end
    end

	local newAngles = angles
	local drawclient = false
    local sourceFov = fovDesired:GetInt()

    local target = client:GetObserverTarget()
    if client:GetObserverMode() == OBS_MODE_IN_EYE and Iv(target) and target:IsPlayer() and target:IsBot() then
        fov = target:GetFOV()
    else
        fov = sourceFov < 100 and sourceFov or (customFov > 0 and customFov or fov)
    end

    Movement.rustviewstatus = "inactive"
    if MovementType == 3 and not thirdView then
        if client == lp() and GetViewEntity() == client and client:Alive() then
            pos, Movement.rustviewstatus = Movement:GetRustView(client, pos)
            -- ClassicCamera: focus - look direction * zoom. Keep Source's eye height as the focus.
            -- pos = pos - angles:Forward() * classicCameraDistance
        end
    end

    if not thirdView and client == lp() and GetViewEntity() == client then
        if client:GetObserverMode() == OBS_MODE_NONE then
            pos, znear = Movement:ClipCeilingView(client, pos, fov, znear)
        elseif client:GetObserverMode() == OBS_MODE_IN_EYE and Iv(target) and target:IsPlayer() then
            pos, znear = Movement:ClipCeilingView(target, pos, fov, znear)
        end
    end

	-- Third person
	if thirdView then 
		pos = pos - angles:Forward() * 50 + angles:Up() * 10
		local look = (client:GetPos() + angles:Up() * 50 - pos)

		look:Normalize()
		newAngles = look:Angle()
		drawclient = true
	end

	-- View Punch
    if not viewPunch then 
        newAngles.r = 0
    end

    return {origin = pos, angles = newAngles, fov = fov, znear = znear, zfar = zfar, drawviewer = drawclient}
end

-----------------------------
-- Get Motion Blur Values
-----------------------------
function GM:GetMotionBlurValues(h, v, f, r)
    if MovementType == 3 then return 0, 0, 0, 0 end
    local client = lp()
    if not IsValid(client) then return h, v, f, r end
    local vel = client:GetVelocity()
    local z = vel[3]

    -- Do CS:S Motion Blur
    if z < -300 then 
        local fall = clamp(ma(z) / 2500, 0, 1)
        f = fall * 0.08
    else
        f = 0
    end

    return h, v, f, r
end

-----------------------------
-- Adjust Sensitivity
-----------------------------
function GM:AdjustMouseSensitivity(default) end

-----------------------------
-- GM:OnEntityCreated
-- desc: Hulls need to load outside of InitPostEntity 
-- since it doesnt reload on tabing out of game
-----------------------------
function GM:OnEntityCreated()
    local client = lp()
    if Iv(client) then 
        Core:MovementSetup(client) 
    end
end

-----------------------------
-- GM:InitPostEntity
-----------------------------
function GM:InitPostEntity()
    theme.InitializeSelections()

    -- Apply local settings once, not for every networked entity on join.

    if MovementType ~= 3 then
        RunConsoleCommand("cl_cmdrate", 100)
        RunConsoleCommand("cl_updaterate", 100)
        RunConsoleCommand("cl_interp", 0.03125)
        RunConsoleCommand("cl_smooth", 1)
        RunConsoleCommand("cl_smoothtime", 0.1)
        RunConsoleCommand("mat_bloomscale", 0.2)
        RunConsoleCommand("cl_wpn_sway_scale", 1)
    else
        RunConsoleCommand("cl_cmdrate", 100)
        RunConsoleCommand("cl_updaterate", 100)
        RunConsoleCommand("cl_interp", 0.05)
        RunConsoleCommand("cl_smooth", 0)
        RunConsoleCommand("cl_smoothtime", 0)
        RunConsoleCommand("mat_bloomscale", 0.2)
        RunConsoleCommand("cl_wpn_sway_scale", 1)
    end

    -- Remove hooks
    Core.RemoveUselessHooks()

    -- Misc
    Hints:UpdateHintTimer()
    Core.StartMuteMusic()
    Paint:InitDecals()

    -- UPJump Noclip
    NETWORK:StartNetworkMessage(false, "bhop_upjump_noclip", setting_upjump:GetBool())

    -- Landing Mode
    NETWORK:StartNetworkMessage(false, "bhop_landing_mode", settings_landing_mode:GetInt())

    -- Smooth Noclip
    NETWORK:StartNetworkMessage(false, "bhop_smoothnoclip", setting_smoothnoclip:GetBool())

    -- Lang
    NETWORK:StartNetworkMessage(false, "RequestLang")

    -- Water
    local toggle = GetConVar("bhop_water_toggle"):GetInt()
    local draw = (toggle == 1) and 0 or 1

    RunConsoleCommand("r_waterdrawrefraction", draw)
    RunConsoleCommand("r_waterdrawreflection", draw)

    -- 3D Sky
    local toggle = GetConVar("bhop_3dsky_toggle"):GetInt()
    local draw = (toggle == 1) and 1 or 0

    RunConsoleCommand("r_3dsky", draw)

    -- FOV Warning message
    local sourceFov = fovDesired:GetInt()
    if sourceFov < 90 then 
        UTIL:AddMessage("Settings", L("fov_too_low"))
    end
end

-----------------------------
-- Show players
-----------------------------
local function VisibilityCallback(CVar, Previous, New)
	if tonumber(New) == 1 then 
		for _, ent in pairs(ents.FindByClass("env_spritetrail") ) do 
			ent:SetNoDraw(false)
		end
		for _, ent in pairs(ents.FindByClass("beam")) do 
			ent:SetNoDraw(false)
		end
	else 
		for _, ent in pairs(ents.FindByClass("env_spritetrail")) do 
			ent:SetNoDraw(true)
		end
		for _, ent in pairs(ents.FindByClass("beam")) do 
			ent:SetNoDraw(true)
		end
	end
end
cvars.AddChangeCallback("bhop_showplayers", VisibilityCallback)

-- Player Visibility
local function PlayerVisiblityCheck(client)
    if setting_showplayers:GetInt() ~= 0 then return end 
    if client == lp() then 
        if not settings_viewthird:GetBool() then return true end
        return
    end

    return true
end

-----------------------------
-- GM:PrePlayerDraw
-----------------------------
function GM:PrePlayerDraw(client)
    return PlayerVisiblityCheck(client)
end

-----------------------------
-- GM:PostPlayerDraw
-----------------------------
function GM:PostPlayerDraw(client)
    if not IsValid(client) or not client:Alive() then return end
    if client:GetModelScale() == CSSPlayerSize then return end

    client:SetModelScale(CSSPlayerSize)
end

-----------------------------
-- GM:PlayerStepSoundTime
-----------------------------
function GM:PlayerStepSoundTime(client, iType, bWalking)
	local fStepTime = Core.DefaultMaxSpeed
	local fMaxSpeed = client:GetMaxSpeed()

	if iType == STEPSOUNDTIME_NORMAL or iType == STEPSOUNDTIME_WATER_FOOT then
		if fMaxSpeed <= 100 then
			fStepTime = 400
		elseif fMaxSpeed <= 300 then
			fStepTime = 300
		else
			fStepTime = 300
		end
	elseif iType == STEPSOUNDTIME_ON_LADDER then
		fStepTime = 350
	elseif iType == STEPSOUNDTIME_WATER_KNEE then
		fStepTime = 600
	end

	if client:Crouching() then
		fStepTime = fStepTime + 1500
	end

	return fStepTime
end

-----------------------------
-- Entity Emit Sound
-----------------------------
function GM:EntityEmitSound(data)
    local snd = data.SoundName
    local osnd = data.OriginalSoundName

    if snd == "common/wpn_moveselect.wav" then 
        return false
    end

	-- Gun sounds
    if osnd and string_find(osnd, "Weapon_", 1, true) then 
        if string_find(osnd, ".Single", 1, true) then 
            if GetConVar("bhop_gunsounds"):GetInt() ~= 1 then 
                return false
            end
        end
    end

	-- Hit Sounds
    if osnd and string_find(osnd, "bulletimpact", 1, true) then 
        if GetConVar("bhop_gunsounds"):GetInt() ~= 1 then 
            return false
        end
    end

	-- Spamming sounds
    if snd and string_find(snd, "pl_shell", 1, true) then 
        if GetConVar("bhop_gunsounds"):GetInt() ~= 0 then 
            return false
        end
    end
end

-----------------------------
-- GM:PlayerFootstep
-----------------------------
function GM:PlayerFootstep(client, pos, foot, sound, volume, rf)
    local mode = settings_footsteps:GetInt()
    local isLocal = (client == lp())
    local tick = engine.TickCount()

    -- Fix repeated sounds
    if client.lastFootstepTick and tick - client.lastFootstepTick <= 2 then 
        return true
    end

    client.lastFootstepTick = tick

    -- Modes
    if mode == 0 then return false end
    if mode == 1 then return true end

    if mode == 2 then 
        if not isLocal then return true end
        return false
    end

    if mode == 3 then 
        if isLocal then return true end
        return false
    end

    return false
end

-----------------------------
-- Toggle Anticheats
-----------------------------
concommand.Add("_toggleanticheats", function(client, command, args)
	local acs = GetConVar("bhop_anticheats")
	acs:SetInt(acs:GetInt() == 1 and 0 or 1)
end)

-----------------------------
-- Toggle Stages
-----------------------------
concommand.Add("_togglestages", function(client, command, args)
	local stgs = GetConVar("bhop_stages")
	stgs:SetInt(stgs:GetInt() == 1 and 0 or 1)
end)

concommand.Add("_togglegunsounds", function()
	local gunshots = GetConVar("bhop_gunsounds")
	gunshots:SetInt(gunshots:GetInt() == 1 and 0 or 1)
end)

-----------------------------
-- Flip Weapons
-----------------------------
cvars.AddChangeCallback("bhop_flipweapons", function(cvar, prev, new)
	local bool = new == "1"
	if Iv(lp()) then 
		for k, v in pairs(lp():GetWeapons()) do 
			v.ViewModelFlip = not bool 
		end 
	end 
end)

concommand.Add("bhop_showplayers_toggle", function(client)
	lp():ConCommand("bhop_showplayers "..(setting_showplayers:GetInt() == 0 and 1 or 0))
end)

-----------------------------
--  Weapon Spammer
-----------------------------
function Track:WeaponSpammer(client, cmd)
    if not setting_wepspammer:GetBool() then return end 

    if not Iv(client) or not client:Alive() or client:Team() == TEAM_SPECTATOR then return end 

    local buttons = cmd:GetButtons()
    oldbts[client] = oldbts[client] or 0

    if ba(oldbts[client], IN_ATTACK) ~= 0 and ba(buttons, IN_ATTACK) ~= 0 then 
        cmd:RemoveKey(IN_ATTACK)
    end

    oldbts[client] = cmd:GetButtons()
end

-----------------------------
--  GM:StartCommand
-----------------------------
function GM:StartCommand(client, cmd)
    if client ~= lp() then return end 

    -- Observed trainers consume the target's samples, never spectator commands.
    Track:UpdateTrainerTarget()
    if client:GetObserverMode() ~= OBS_MODE_NONE then return end

    -- Sample physical keys before nulls resolves the command.
    Track:KeyTiming(client, cmd)

    if client:GetMoveType() == MOVETYPE_NOCLIP then return end 

    -- Resolve key transitions even when this command is skipped by the trainers.
    Movement:Nulls(client, cmd)

    if cmd:CommandNumber() == 0 or cmd:TickCount() == 0 then return end

    -- Data
	local vel = client:GetVelocity()
	local vel2d = vel:Length2D()
    local ang = cmd:GetViewAngles()[2]

    -- Spammer
    Track:WeaponSpammer(client, cmd)

    -- Perf Printer
    Track:PerfPrinter(client, cmd)

    -- Autostrafe creates its input later in SetupMove.
    local info = TIMER.StyleInfo[TIMER:GetStyle(client)]
    if not info or not info.autostrafe then
        Track:Offsets(client, cmd)
        Track:Keys(client, cmd)
    end

    -- Gap
    Track:Gap(client, cmd)

    -- Edge Helper
    Track:EdgeHelper(client, cmd)

    -- Deadzone input family
    Track:DeadZones(client, cmd)

    -- Peak height
    Track:PeakHeight(client, cmd)

    -- MMod
    Track:MModStrafeTrainer(client, cmd, vel, vel2d, ang)

    -- justa
	Track:StrafeTrainer(client, cmd, vel, vel2d, ang)
end

------------------------------------------
--  GM:PostDrawTranslucentRenderables
------------------------------------------
function GM:PostDrawTranslucentRenderables(depth, skybox, skybox3D)
    -- Render Edit Zones
    Render:ZEditZones()

    -- Render Gap
    Render:Gap()

    -- Render Edge Helper
    Render:DrawEdgeHelper()

    -- Render Landing
    Render:LandingPrediction()

    -- Render Deadzones
    Render:DeadZones(depth, skybox)

    -- Render Replay Path
    Render:ReplayPath(depth, skybox3D)
end

-----------------------------
--  GM:PostCleanupMap
-----------------------------
function GM:PostCleanupMap()
    Core.EndMuteMusic()
end

-----------------------------
-- Upjump noclip
-----------------------------
cvars.AddChangeCallback("bhop_upjump_noclip", function(_, _, new)
    NETWORK:StartNetworkMessage(false, "bhop_upjump_noclip", tobool(new))
end)

-----------------------------
-- Smooth noclip
-----------------------------
cvars.AddChangeCallback("bhop_smoothnoclip", function(_, _, new)
    NETWORK:StartNetworkMessage(false, "bhop_smoothnoclip", tobool(new))
end)

-----------------------------
-- Landing Mode
-----------------------------
cvars.AddChangeCallback("bhop_landing_mode", function(_, old, new)
    if old == new then return end

    local mode = tonumber(new) or 0

    NETWORK:StartNetworkMessage(false, "bhop_landing_mode", mode)

    local modes = { [0] = "Disabled", [1] = "CS:S Landing", [2] = "LandFix (Haze)" }

    UTIL:AddMessage("Timer", color_white, "Landing Mode: ", UTIL.Colour["Timer"], modes[mode] or "Unknown")
end, "LandingModeChanged")

-----------------------------
--  Water Toggles
-----------------------------
cvars.AddChangeCallback("bhop_water_toggle", function(_, _, newValue)
    local toggle = tonumber(newValue)
    local draw = (toggle == 1) and 0 or 1

    RunConsoleCommand("r_waterdrawrefraction", draw)
    RunConsoleCommand("r_waterdrawreflection", draw)
end, "bhop_water_toggle_update")

-----------------------------
--  3dSky Toggles
-----------------------------
cvars.AddChangeCallback("bhop_3dsky_toggle", function(_, _, newValue)
    local toggle = tonumber(newValue)
    local draw = toggle == 1 and 1 or 0

    RunConsoleCommand("r_3dsky", draw)
end, "bhop_3dsky_toggle_update")