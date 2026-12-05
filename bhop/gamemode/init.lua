--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: init.lua
		desc: load files and player spawn setup.
---------------------------------------------------------------------------]]

-- [[ Files ]] --
AddCSLuaFile("sh_init.lua")
local Load, LoadFolder = include("sh_init.lua")
Load("cl_init.lua")

-- Networking and utilities must exist before configuration and timer helpers.
Load("essential/network/sh_network.lua")
Load("essential/network/sv_network.lua")
Load("essential/sh_lang.lua")
Load("essential/utilities/sh_utilities.lua")
Load("essential/utilities/sh_mathvectors.lua")
Load("essential/utilities/sh_messages.lua")
Load("essential/utilities/sh_drawzone.lua", "cl_")
Load("essential/utilities/sh_vipformat.lua")
Load("essential/sh_config.lua")
Load("shared.lua", "sh_")
Load("essential/network/cl_network.lua")
Load("essential/sv_playerclass.lua")
Load("essential/timer/sh_timer.lua")

-- Movement owns the table extended by its helpers.
Load("essential/sh_movement.lua")
LoadFolder("essential/movement", {"sh_strafing.lua", "sh_input.lua"})
Load("essential/sv_map.lua")
Load("modules/sv_location.lua")
LoadModulesFromFolder("movementfixes", {"sv_tpfix.lua", "sh_prediction.lua"})
Load("modules/sv_triggers.lua")
Load("modules/sv_mapvote.lua")

LoadFolder("essential/timer", {"sv_notifications.lua", "sv_ranking.lua", "sv_sounds.lua", "sv_records.lua", "sv_timer.lua"})
LoadFolder("essential/zones", {"sh_zonegeometry.lua", "sv_zonepoints.lua"})
LoadModulesFromFolder("settings", {"sh_settings.lua"})
Load("essential/sh_crosshair.lua")
Load("modules/sv_bot.lua")
LoadModulesFromFolder("admin", {"sh_admin.lua", "sv_admin.lua", "sh_commands.lua"})
Load("essential/sv_commands.lua")
Load("modules/sv_setspawn.lua")
Load("essential/sv_database.lua")

-- SSJTop defines the state used by SSJ. Keep inactive sv_jac.lua out of startup.
for _, name in ipairs({"sv_ssjtop", "sv_ljtop", "sv_fjt", "sv_ssj", "sv_spectator"}) do
    Load("modules/" .. name .. ".lua")
end

LoadModulesFromFolder("vip", {"sh_vip.lua"})
LoadModulesFromFolder("vip/paint", {"sh_paint.lua"})
LoadModulesFromFolder("gap")
LoadModulesFromFolder("path", {"sh_path.lua"})

-- BSP rendering is client-only; the server only needs trigger tracking.
Load("modules/showhidden/sh_init.lua")
Load("modules/showhidden/sv_init.lua")
Load("modules/showhidden/luabsp.lua", "cl_")
Load("modules/showhidden/cl_init.lua")
Load("modules/showhidden/cl_lang.lua")

for _, name in ipairs({"sv_checkpoint", "sv_boosterfix", "sv_ljstats", "sh_multi_hops", "sv_stages", "sv_achievements"}) do
    Load("modules/" .. name .. ".lua")
end

-- Bash includes its own config, Discord helper and menu.
Load("modules/bash/sv_bash.lua")
Load("modules/bash/cl_bash.lua")
LoadModulesFromFolder("strafe")
LoadModulesFromFolder("misc")

-- Send UI files without executing them. Only the selected scoreboard is loaded.
LoadFolder("userinterface")
LoadFolder("userinterface/numbered")
LoadFolder("userinterface/menuitems")
Load("userinterface/scoreboards/cl_default.lua")
Load("userinterface/chatbox/cl_chatbox.lua")

-- Surf Fix Module
if util.IsBinaryModuleInstalled("surffix") then 
    require("surffix")
else
    UTIL:Print(nil, "Notification", "SurfFix module is missing, contact an Admin." )
end

-- EventQueueFix owns delayed map outputs and checkpoint trigger cooldowns.
-- Temporarily disabled on bhop_badges2 because it breaks a booster.
if game.GetMap() ~= "bhop_badges2" and not eventqueuefix then
    if util.IsBinaryModuleInstalled("eventqueuefix") then
        local loaded, err = pcall(require, "eventqueuefix")
        if not loaded then
            ErrorNoHalt("[EventQueueFix] Could not load the module; checkpoint event restoration is unavailable.\n" .. tostring(err) .. "\n")
        end
    else
        UTIL:Print(nil, "Notification", "EventQueueFix module is missing; checkpoints cannot restore pending map outputs.")
    end
end

-- Set Flags Module
local hasSetFlags = util.IsBinaryModuleInstalled("setflags")
if hasSetFlags then 
    require("setflags")
else
    UTIL:Print(nil, "Notification", "Movement speeds won't be configured properly due to missing SetFlags module.")
end

local cl_sidespeed = GetConVar("cl_sidespeed")
local cl_upspeed = GetConVar("cl_upspeed")
local cl_forwardspeed = GetConVar("cl_forwardspeed")
local cl_backspeed = GetConVar("cl_backspeed")

local convars = {cl_sidespeed, cl_upspeed, cl_forwardspeed, cl_backspeed}
for _, convar in ipairs(convars) do 
    if convar and convar.SetFlags then 
        convar:SetFlags(bit.band(convar:GetFlags(), bit.bnot(FCVAR_CHEAT)))
    end
end

-----------------------------
-- BHOP Cvars
-----------------------------

-- All movement types apply air acceleration in Lua.
RunConsoleCommand("sv_airaccelerate", "0.00")

-- Movement CVars
RunConsoleCommand("sv_stopspeed", Movement.StopSpeed)
RunConsoleCommand("sv_friction", Movement.Friction)
RunConsoleCommand("sv_accelerate", Movement.Accelerate)
RunConsoleCommand("sv_gravity", Movement.Gravity)
RunConsoleCommand("sv_sticktoground", "0")
RunConsoleCommand("sv_maxvelocity", Movement.MaxVelocity)

-- Side Speeds
if Movement.MovementType == 1 then
        -- Flow Default
        RunConsoleCommand("cl_sidespeed", "10000")
        RunConsoleCommand("cl_forwardspeed", "10000")
        RunConsoleCommand("cl_backspeed", "10000")
        RunConsoleCommand("cl_upspeed", "10000")
        RunConsoleCommand("sv_maxspeed", "10000")
    elseif Movement.MovementType == 3 then
        -- StrafesNET use the configured input speeds.
        RunConsoleCommand("cl_sidespeed", "10500")
        RunConsoleCommand("cl_forwardspeed", "10500")
        RunConsoleCommand("cl_backspeed", "10500")
        RunConsoleCommand("cl_upspeed", "10500")
        RunConsoleCommand("sv_maxspeed", "999999")
    else
    -- Source Flow use the configured input speeds.
    RunConsoleCommand("cl_sidespeed", Movement.SideMove)
    RunConsoleCommand("cl_forwardspeed", Movement.ForwardMove)
    RunConsoleCommand("cl_backspeed", Movement.BackMove)
    RunConsoleCommand("cl_upspeed", Movement.UpMove)
    RunConsoleCommand("sv_maxspeed", Movement.DefaultMaxSpeed)
end

----------------------
-- Velocity Content
----------------------
resource.AddWorkshop("3711874296")

-- Custom Fonts
resource.AddFile("resource/fonts/OpenSans-Regular.ttf")
resource.AddFile("resource/fonts/Verdana.ttf")
resource.AddFile("resource/fonts/MomIcons.ttf")

resource.AddFile("materials/bhop/tortoise.png")
resource.AddFile("materials/bhop/hare.png")

resource.AddFile("materials/bhop/gauge/background.png")
resource.AddFile("materials/bhop/gauge/needle.png")

-- Cache
local insert, explode, lower, sub, sf, fo = table.insert, string.Explode, string.lower, string.sub, string.find, string.format
local Iv, ct, ipairs, tonumber = IsValid, CurTime, ipairs, tonumber
local ents_FindByClass, ents_GetAll, game_GetMap = ents.FindByClass, ents.GetAll, game.GetMap
local util_SteamIDFrom64, os_time, tbl_has = util.SteamIDFrom64, os.time, table.HasValue
local mmax, ceil = math.max, math.ceil

-----------------------------
-- Whitelist Toggle CVar
-----------------------------
local setting_whitelist = CreateConVar("bhop_whitelist", "0", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Whitelist enabled")

-----------------------------
--  GM:PlayerSpawn
-----------------------------
function GM:PlayerSpawn(client)
    PLAYER:Spawn(client)
end

-----------------------------
-- GM:PlayerInitialSpawn
-----------------------------
function GM:PlayerInitialSpawn(client)
	PLAYER:Load(client)
end

-----------------------------
-- GM:PlayerDisconnected
-----------------------------
function GM:PlayerDisconnected(client)
    PLAYER:Disconnect(client) 
end

-----------------------------
-- GM:PlayerCanHearPlayersVoice
-----------------------------
function GM:PlayerCanHearPlayersVoice(listener, talker)
    if not Iv(talker) or not Iv(listener) then return end
    if talker.muted then return false end

    return true
end

-----------------------------
-- GM:PlayerCanPickupWeapon
-----------------------------
function GM:PlayerCanPickupWeapon(client, weapon)
	if not Iv(client) or not client:IsPlayer() then return false end
	if not Iv(weapon) then return false end
	if client:IsBot() and not client.WeaponPickup then return false end

	local class = weapon:GetClass()
	if client.WeaponPickup then 
		if client:HasWeapon(class) then return false end

		local ammo = weapon:GetPrimaryAmmoType()
		if ammo and ammo >= 0 then
			client:SetAmmo(Core.MaxAmmo, ammo)
		end

		return true
	end

	if SETTING:Get(client, "nogun") then return false end
	if client:HasWeapon(class) then return false end

	local ammo = weapon:GetPrimaryAmmoType()
	if ammo and ammo >= 0 then 
		client:SetAmmo(Core.MaxAmmo, ammo)
	end
	
	return true
end

-----------------------------
-- GM:EntityKeyValue
-----------------------------
function GM:KeyValueChecks(ent, key, value)
	if ent:GetClass() == "game_player_equip" then 
		if sub(key, 1, 4) == "ammo" or sub(key, 1, 6) == "weapon" or sub(key, 1, 5) == "item_" then
			return "1"
		end
	end
end

--------------------------------------------------
-- GM:AcceptInput
--------------------------------------------------
function GM:AcceptInput(ent, input, activator, caller, value)
    local id = lower(input)

    -- Some maps use classname for checkpoints instead of targetname.
    if id == "addoutput" and Iv(ent) and ent:IsPlayer() and ent.showtargetname and isstring(value) then
        local key, name = value:match("^%s*(%S+)%s+(.-)%s*$")
        key = key and lower(key)

        if key == "targetname" or key == "classname" then
            TIMER:Print(ent, "Target Name: " .. (name ~= "" and name or "(cleared)"))
        end
    end

    if not Iv(activator) or not activator:IsPlayer() then return end

    -- Mei Telefix
    if id == "teleported" then 
        Movement:ClearBoosterState(activator, true)
        LJStats:Invalidate(activator, "teleport")
        Movement:ClearAutoStrafe(activator)
        Movement:SetLandingState(activator)

        -- A teleport is not a swept movement segment through timer zones.
        activator.prevPos = nil
        activator.mpbhopblock, activator.mpbhoptime = nil, nil
        if Iv(caller) then 
            local targetName = caller:GetInternalVariable("target")

            if targetName then 
                local destination = ents.FindByName(targetName)[1]

                if Iv(destination) then 
                    activator.PendingTeleDest = destination
                end
            end
        end

        preTeleportVelocity[activator] = activator:GetVelocity()
        SSJTop.Teleported[activator] = true

        return
    end

    -- Push detect
    if id == "pushed" then
        LJStats:Invalidate(activator, "booster")
        SSJTop.InvalidRun[activator] = true
    end
end

-----------------------------
--  Freeze Physics Props
-----------------------------
function Core:FreezeProps()
    for _, ent in ipairs(ents.GetAll()) do 
        if IsValid(ent) then 
            local class = ent:GetClass()

            if class == "prop_physics" or class == "prop_physics_multiplayer" or class == "func_physbox" then 
                local phys = ent:GetPhysicsObject()

                if IsValid(phys) then 
                    phys:EnableMotion(false)
                    phys:Sleep()
                end
            end
        end
    end
end

-----------------------------
--  GM:PlayerNoClip
-----------------------------
function GM:PlayerNoClip(client, desiredState)
    return Command:HandleNoClip(client, desiredState)
end

-----------------------------
-- GM:OnPlayerJump
-----------------------------
function GM:OnPlayerJump(client)
    -- Client Jumps
    if Core.PlayerJumps[client] then 
        TIMER:SetJumps(client, Core.PlayerJumps[client] + 1)
    end

    LJStats:OnPlayerJump(client)
    FJT:OnPlayerJump(client)
    SSJ:OnPlayerJump(client)
end

-----------------------------
-- TIMER:Load
-----------------------------
function TIMER:Load()
    local loaded = 0
    local function loadRanks()
        loaded = loaded + 1
        if loaded == 3 then
            self:BuildGlobalRankCache()
        end
    end

	-- Zones
	Zones.Ready = false
	SQL:LoadZones(function(success)
		if success then 
			Zones:Setup()
			Zones.Ready = true
			loadRanks()
		end
	end)

    -- Load replays
    BOT:Setup()

	-- Timer Cache
    self:LoadBlacklist()
    self:BuildPlayerStats()
    self:CleanFulfilledRequests()
    self:BuildFinishCache(loadRanks)
    self:BuildGlobalWRCache()
	self:BuildStageFinishCache()
    self:LoadMapTiers(loadRanks)
    self:LoadNotifications()
    self:LoadSounds()
    self:LoadZoneSounds()
    self:LoadLJSounds()

    -- Spawn Points
    SETSPAWN:Load()

    -- Admins
    Admin:InitializeCommands()
    Admin:LoadAdmins()
    Admin:LoadBans()

    -- Whitelist
    WHITELIST:LoadFromDatabase()

	-- Map Vote
	MV:Load()
    MV:BuildMapCache()

    -- Commands
    Command:InitAliases()
    Command:SyncFromAdmin()

    -- MP Blocks
    MAP:SetupMap()
end

--------------------------------------------------
-- GM:InitPostEntity
--------------------------------------------------
function GM:InitPostEntity()
    -- Timer
    TIMER:Load()
    Paint:InitDecals()

    -- Fixes
    PLAYER:FixPushTriggers()
    PLAYER:FixTeleportEndTouch()
    PLAYER:CreateTeleportTriggers()
    PLAYER:FixTeleportStuck()
    PLAYER:ForceTeleportOutputs()

    -- Map Fixes
    local mapFunc = self.MapData.InitPostEntity
    if mapFunc then 
        mapFunc(self)
    end

    -- Freeze Props
    Core:FreezeProps()

    -- Cleanup
    MAP:CleanupMapEntities()
end

--------------------------------------------------
-- GM:EntityKeyValue
--------------------------------------------------
function GM:EntityKeyValue(ent, key, value)
    local mapFunc = self.MapData.EntityKeyValue
    local replacement

    -- Custom Map Fixes
    if mapFunc then
        replacement = mapFunc(self.MapData, ent, key, value)
    end

    MAP:SetupMapKeyValue(ent, key, replacement or value)

    return MAP:ProcessBoosterOutput(ent, key, replacement or value) or replacement
end

-----------------------------
-- GM:OnEntityCreated
-----------------------------
function GM:OnEntityCreated(ent)
    if not Iv(ent) then return end
    local class = ent:GetClass()

    -- Remove classes
    if class == "lua_run" then ent:Remove() end
    if class == "ammo_762mm" then ent:Remove() end
end

-----------------------------
-- GM:ShowHelp - F1
-----------------------------
function GM:ShowHelp(client)
	client:ConCommand("bhop_menu")
end

-----------------------------
-- GM:ShowTeam - F2
-----------------------------
function GM:ShowTeam(client)
	client:ConCommand("spectate_dialog")
end

-----------------------------
-- GM:ShowSpare1 - F3
-----------------------------
function GM:ShowSpare1(client)
	UI:SendToClient(client, "wr")
end

-----------------------------
-- GM:PlayerSay
-----------------------------
function GM:PlayerSay(client, text, team)
    -- Check if the player is gagged
    if client.gagged then return "" end

    -- AFK System
    client.MV.LastActivity = ct()
    if client.MV.Away then 
        MV:SetAFK(client, false)
    end

    local command = lower(text:Trim())

    -- RTV Command
    if command == "rtv" then 
        if MV and MV.Vote then 
            MV:Vote(client)
        else
            UTIL:Print(client, "Notification", "Map vote module is missing, contact an Admin." )
        end

        return ""
    end

    local commands = Command:Setup(client, text, team)
    return commands or text
end

-----------------------------
-- GM:StartCommand
-----------------------------
function GM:StartCommand(client, data)
    if client.loadpending and not data:IsForced() then
        PLAYER:SendJoinState(client)
    end

    -- Paint
    Paint:PaintDrawing(client, data)

    -- SSJ
    SSJ:HandleGround(client, data)

    -- SSJ Top
    SSJTop:TrackDuckState(client, data)

    -- Replay Buttons
    BOT:ButtonRecord(client, data)
end

-----------------------------
-- GM:KeyPress
-----------------------------
function GM:KeyPress(client, key)
    -- AFK System
    if not client.MV then 
        client.MV = {LastActivity = ct(), Away = false}
    end

    client.MV.LastActivity = ct()

    if client.MV.Away then 
        MV:SetAFK(client, false)
    end

    TIMER:OnPlayerKeyPress(client, key)
end

-----------------------------
-- GM:PlayerSwitchFlashlight
-----------------------------
function GM:PlayerSwitchFlashlight(client, enabled)
    local toggle = client:GetInfoNum("bhop_toggle_fullbright", 0)
    local fullbright = client:GetInfoNum("bhop_fullbright", 0)

    if toggle == 1 then 
        if enabled then 
            local val = fullbright == 0 and 1 or 0
            client:ConCommand("bhop_fullbright " .. val)
        end
        return false
    end

    if fullbright == 1 then 
        return false
    end
end

-----------------------------
-- GM:PlayerFootstep
-----------------------------
function GM:PlayerFootstep(client, pos, foot, sound, volume, rf)
    if not client:Alive() then return true end

    -- Filter server sounds by the listener's preference, keeping the engine's recipient filter.
    for _, listener in ipairs(rf:GetPlayers()) do
        local mode = listener:GetInfoNum("bhop_footstep_mode", 0)
        if mode == 1 or (mode == 2 and listener ~= client) or (mode == 3 and listener == client) then
            rf:RemovePlayer(listener)
        end
    end

    if rf:GetCount() > 0 then
        client:EmitSound(sound, 75, 100, volume, CHAN_BODY, 0, 0, rf)
    end

    return true
end

-----------------------------
-- GM:GetFallDamage
-----------------------------
function GM:GetFallDamage(client, speed)
    -- CS:S Falldamage
    if SETTING:Get(client, "falldamagesound") then 
        return mmax(0, ceil(0.2418 * speed - 141.75))
    end

    return 0
end

-----------------------------
-- Check Password fast kick
-----------------------------
function GM:CheckPassword(steamid64, ip, sv_password, cl_password, name)
    -- Convert SteamID properly
    local steamid = util_SteamIDFrom64 and util_SteamIDFrom64(steamid64) or steamid64

    -- We do this ourselves so sv_password can't bypass
    if sv_password and sv_password ~= "" then 
        if cl_password ~= sv_password then 
            return false, "Incorrect server password."
        end
    end

    -- BAN
    local ban = Admin.bans and Admin.bans[steamid]
    if ban then
        local now = os_time()

        -- Expired?
        if ban.time > 0 and (now - ban.added) >= ban.time then 
            Admin:UnbanPlayer(steamid)
        else
            local msg = "You are banned from this server."
            if ban.reason and #ban.reason > 0 then
                msg = msg .. "\nReason: " .. ban.reason
            end

            return false, msg
        end
    end

    -- Whitelisted?
    if setting_whitelist:GetBool() then 
        local allowed = tbl_has(get_list(), steamid)

        if not allowed then 
            UTIL:Notify(Color(255, 0, 0), "Whitelist", "DENY " .. steamid .. " (" .. (name or "unknown") .. ") — not whitelisted.")

            return false, "Sorry, this server is closed!"
        end
    end

    -- Allow Connection
    return true
end

-----------------------------
-- GM:EntityTakeDamage
-----------------------------
function GM:EntityTakeDamage(ent, dmg)
    if not ent:IsPlayer() then return end
    if not dmg:IsBulletDamage() then return end

    -- Remove Damage
    dmg:SetDamage(0)
end

-----------------------------
-- Remove unused hooks
-----------------------------
function GM:CanPlayerSuicide() return false end
function GM:PlayerShouldTakeDamage() return false end
function GM:PlayerCanHearPlayersVoice() return true end
function GM:IsSpawnpointSuitable() return true end
function GM:PlayerSpawnObject() return false end
function GM:GravGunPunt() return false end
function GM:PhysgunPickup() return false end
function GM:CanPlayerEnterVehicle() return false end
function GM:PlayerGiveSWEP() return false end
function GM:PlayerSpawnSWEP() return false end
function GM:PlayerSpawnSENT() return false end
function GM:PlayerSpawnNPC() return false end
function GM:PlayerSpawnVehicle() return false end
function GM:CanTool() return false end
function GM:CanProperty() return false end
function GM:PlayerDeathThink(client) end
function GM:PlayerSetModel() end
function GM:PlayerConnect() end
function GM:SetupPlayerVisibility(client) return end