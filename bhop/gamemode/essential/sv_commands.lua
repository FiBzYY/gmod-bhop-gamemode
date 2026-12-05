--[[---------------------------------------------------------------
   Bunny Hop
		file by: fibzy

		file: sv_commands.lua
		desc: Handles all commands for Bunny Hop.
------------------------------------------------------------------]]

Command = Command or {}
Command.Functions = {}
Command.Metadata = Command.Metadata or {}
SpawnAngles = {}

-----------------------------
--  Cooldown System
-----------------------------
local commandCooldowns, cooldownTime = {}, 0

-- Cache
local insert, explode, lower, sub, sf, fo = table.insert, string.Explode, string.lower, string.sub, string.find, string.format
local ct, ipairs, tonumber, rand = CurTime, ipairs, tonumber, math.random

-- Colours
local Nof, TC, ST = UTIL.Colour["Notification"], UTIL.Colour["Timer"], UTIL.Colour["Server"]

-- Ticks
local tickcount = engine.TickCount
local tickrate = 1 / engine.TickInterval()
local confirmTicks = Core.RestartMessageTime * 60 * tickrate

-----------------------------
--  Register Commands
-----------------------------
function Command:Register(aliases, func, description, syntax)
    for _, alias in ipairs(aliases) do 
        self.Functions[alias] = {func}
    end

    -- Store metadata once for the main command
    self.Metadata[aliases[1]] = {Aliases = aliases, Description = description or "command_no_description", Syntax = syntax or "<none>"}
end

function Command:GetDescription(name, data, client)
    local key = "menu_command_" .. name
    local description = L(key, client)
    if description ~= key then return description end

    local style = TIMER:GetStyleID(name)
    local info = style and TIMER.StyleInfo[style]
    if info and data.Description == "Switch to style " .. info.displayName then
        return L("menu_command_style", client, {style = info.displayName})
    end

    for _, command in ipairs(Admin.commands or {}) do
        if table.HasValue(command.prefixes or {}, name) and data.Description == command.title then
            key = "menu_admin_" .. command.prefixes[1]
            description = L(key, client)
            if description ~= key then return description end
            break
        end
    end

    return data.Description == "command_no_description" and L(data.Description, client) or data.Description
end

-----------------------------
-- Weapon Blacklist
-----------------------------
local WeaponBlacklist = { ["weapon_cs_base"] = true }

-----------------------------
-- Register Weapon Commands
-----------------------------
function Command:GetFunction(cmd)
    local data = self.Functions[cmd]

    if data then 
        return data
    end

    local class = "weapon_" .. cmd

    if WeaponBlacklist[class] then 
        return
    end

    if weapons.GetStored(class) then 
        return {
            function(client)
                self:GiveWeapon(client, class)
            end
        }
    end
end

-----------------------------
--  Trigger Commands
-----------------------------
function Command:Trigger(client, command, text)
    local mainCommand, commandArgs = command, {}

    if sf(command, " ", 1, true) then
        local splitData = explode(" ", command)

        mainCommand = splitData[1]
        commandArgs.Upper = {}

        for i = 2, #splitData do
            insert(commandArgs, splitData[i])
            insert(commandArgs.Upper, explode(" ", text)[i])
        end
    end

    local data = self:GetFunction(mainCommand)
    local func = data and data[1]

    commandArgs.Key = mainCommand

    local sid = client:SteamID()

    commandCooldowns[sid] = commandCooldowns[sid] or {}

    local lastUsed = commandCooldowns[sid][mainCommand] or 0

    if ct() < lastUsed + cooldownTime then
        return
    end

    commandCooldowns[sid][mainCommand] = ct()

    if func then
        return func(client, commandArgs)
    end

    GSV:Print(client, LANG:Chat("command_not_found", client, {command = mainCommand}, {highlight = ST}))
end

-----------------------------
--  Setup Commands
-----------------------------
function Command:Setup(client, text, team)
    if not text or text == "" then return "" end
    local command = lower(text:Trim())

    local prefix = sub(command, 1, 1)
    if prefix == "!" or prefix == "/" or prefix == "." then 
        local stripped = sub(command, 2)
        if stripped:StartWith("b") or stripped:StartWith("bonus") then 
            local styleName = stripped

            if styleName:StartWith("bonus") then 
                styleName = sub(styleName, 6)
            else
                styleName = sub(styleName, 2)
            end

            local styleID = TIMER:GetStyleID(styleName)
            if styleID then 
                self:Style(client, {tostring(styleID), "2"})
                return ""
            end
        end

        if self and self.Trigger then 
            local reply = self:Trigger(client, stripped, text)
            return type(reply) == "string" and reply or ""
        end
    end

    return text
end

-----------------------------
--  Admin Commands
-----------------------------
function Command:SyncFromAdmin()
	for _, cmd in ipairs(Admin.commands or {}) do 
		for _, alias in ipairs(cmd.prefixes or {}) do 
			self:Register({alias}, function(client, rawArgs)
				local parsedArgs = {}

                for i, argData in ipairs(cmd.arguments or {}) do 
                    local raw = rawArgs[i]
                    if argData.remainder and raw then
                        raw = table.concat(rawArgs, " ", i)
                    end

                    local value = raw

                    if argData.typ == "player" then 
	                    if isstring(raw) then 
		                    value = UTIL:FindPlayer(raw)
		                    if istable(value) then value = value[1] end 

		                    if not IsValid(value) then 
			                    Admin:Print(client, L("command_usage", client, {usage = Admin:GetUsageString(cmd)}))
			                    return
		                    end
	                    elseif IsValid(raw) then 
		                    value = raw
	                    end

                        elseif argData.typ == "time" then
                            value = Admin:ParseTime(raw or argData.default)
                            if not value then
                                return Admin:Print(client, "Enter a valid ban duration, such as 30, 30m, 1h or forever.")
                            end
                        elseif argData.typ == "integer" then
                            value = tonumber(raw)
                        end

                        if value == nil then 
                            if argData.default == "self" then 
                                value = client
                            elseif argData.typ == "player" then 
                                Admin:Print(client, L("command_usage", client, {usage = Admin:GetUsageString(cmd)}))
                                return
                            elseif argData.default ~= nil then 
                                value = argData.default
                            end
                        end

                        parsedArgs[i] = value
                    end

				cmd.func(client, unpack(parsedArgs, 1, #cmd.arguments))
			end, cmd.title, cmd.help_text)
		end
	end
end

-----------------------------
--  Manually run a command
-----------------------------
function Command:Run(client, cmd, args)
    local funcData = self.Functions[cmd]
    if not funcData then return end 

    local func = funcData[1] 
    if not func then return end 

    return func(client, args or {})
end

-----------------------------
--  Restart player
-----------------------------
function Command:Restart(client)
    self:CancelReset(client)

    if client.Spectating then 
        local watching = client:GetObserverTarget()

        client:SetTeam(Core.PlayerTeam.Bunnyhopper)
        client.Spectating = false
        client:SetNWInt("Spectating", 0)

        if TIMER.StopSpectate then
            TIMER:StopSpectate(client, watching)
        else
            client:UnSpectate()
        end
    end

    -- Store old angles
    SpawnAngles[client:SteamID()] = client:EyeAngles() 

    if client:Team() ~= TEAM_SPECTATOR then 
        local wep = IsValid(client:GetActiveWeapon()) and client:GetActiveWeapon():GetClass()

        -- Marked as false
        client.noclipDirty, client.hasLandedInStart, client.InStartZone = false, false, false
        client:Spawn()
        client.resetTicks = 1
        client.instantCSSStart = true
        client.TouchingTrigger = false
        client.wasTouchingTrigger = false
        client.InStartZone = false
        client.badStart = false
        client.groundTicks = 0
        client.airTicks = 0
        client.keypresses = 0

        NETWORK:StartNetworkMessage(false, "UpdateMultiVar", client, {"keypresses"}, {0})

        if client.spawnedOutside then 
            TIMER:Disable(client)
        end

        if wep and client:HasWeapon(wep) then 
            client:SelectWeapon(wep)
        end
    else
        UTIL:Print(client, "Notification", L("command_spectator_restart", client))
    end
end

-----------------------------
--  Confirm actions that abandon a long run
-----------------------------
function Command:CancelReset(client, keepConfirm)
    if not keepConfirm then
        client.resetConfirm = nil
        client.resetAction = nil
    end

    if not client.resetPending then return end

    client.resetPending = nil
    NETWORK:StartNetworkMessage(client, "resetConfirm", false)
end

local function IsResetRun(client, pending)
    return client:Alive() and client.running and not client.Spectating and not client.finished
        and client:GetObserverMode() == OBS_MODE_NONE and client:GetMoveType() ~= MOVETYPE_NOCLIP
        and not client:GetNWBool("inPractice", false) and client.startTick == pending.startTick
        and client.running == pending.running
        and client.style == pending.style and client.mode == pending.mode and ct() <= pending.ready + 4
end

function Command:ConfirmRunAction(client, action, options)
    if client.resetPending then
        if client.resetPending.action == action then return false end
        self:CancelReset(client)
    end

    local hasTimer = client:Alive() and client.running and not client.Spectating and client.startTick
        and not client.finished and not client:GetNWBool("inPractice", false)
    local timeElapsed = client.startTick and (tickcount() - client.startTick) or 0

    if not hasTimer or timeElapsed <= confirmTicks then
        self:CancelReset(client)
        return true
    end

    local now = ct()
    if client.resetAction ~= action or not client.resetConfirm or now > client.resetConfirm then
        TIMER:Print(client, LANG:Chat("command_" .. action .. "_confirm", client, {minutes = Core.RestartMessageTime}, {highlight = TC}))
        client.resetAction = action
        client.resetConfirm = now + 4
        return false
    end

    local ready = now + 2
    client.resetPending = {
        action = action, options = options, ready = ready, startTick = client.startTick,
        running = client.running, style = client.style, mode = client.mode
    }
    NETWORK:StartNetworkMessage(client, "resetConfirm", true, ready, action)
    return false
end

function Command:HandleRestart(client, confirmed, keepMode)
    if not IsValid(client) then return end

    local mode = math.abs(not keepMode and client.ihatemain and 1 or TIMER:GetMode(client))
    local spawn = Zones.Spawns["start"]
    if mode >= 2 then
        spawn = Zones.Spawns["bStart"] and Zones.Spawns["bStart"][mode - 1]
    end

    if not spawn then
        self:CancelReset(client)
        TIMER:Print(client, LANG:Chat("command_restart_no_start", client))
        return
    end

    if not confirmed and not self:ConfirmRunAction(client, "restart", {keepMode = keepMode}) then return end

    self:CancelReset(client)
    client:SetNWBool("inPractice", false)

    if not keepMode and client.ihatemain and TIMER:GetMode(client) ~= 1 then
        return self:Style(client, {tostring(TIMER:GetStyle(client)), "1"})
    end

    self:Restart(client)
end

NETWORK:GetNetworkMessage("resetConfirm", function(client, data)
    local pending = client.resetPending
    if not pending or data[2] ~= pending.ready or data[3] ~= pending.action then return end
    if pending.confirmed then return end

    if not IsResetRun(client, pending) then
        return Command:CancelReset(client)
    end

    if data[1] ~= true then
        -- Releasing cancels the hold, not the original four-second retry window.
        return Command:CancelReset(client, true)
    end

    if ct() < pending.ready then
        return Command:CancelReset(client)
    end

    if pending.action == "restart" then
        Command:HandleRestart(client, true, pending.options.keepMode)
    elseif pending.action == "spectate" then
        Command:Spectate(client, pending.options.target, true)
    elseif pending.action == "noclip" then
        -- Consume approval in PlayerNoClip so the normal engine toggle still runs.
        pending.confirmed = true
        Command:NoClip(client)
    end
end)

hook.Add("StartCommand", "RestartConfirm", function(client)
    local pending = client.resetPending
    if pending and not IsResetRun(client, pending) then
        Command:CancelReset(client)
    end
end)

-----------------------------
-- Restart Style Command
-----------------------------
function Command:Style(client, args, restart)
    local styleID = tonumber(args[1]) or TIMER:GetStyleID(args[1]) 
    if not styleID then return end 

    local mode = tonumber(args[2]) or (client.ihatemain and 1 or TIMER:GetMode(client))

    if mode >= 2 then
        local bonusID = mode - 1

        if not Zones.Spawns["bStart"] or not Zones.Spawns["bStart"][bonusID] then
            TIMER:Print(client, LANG:Chat("command_bonus_missing", client, nil, {highlight = TC}))
            return
        end
    end

    -- Already this style + mode?
    if client.style == styleID and client.mode == mode then
        if restart then
            return self:HandleRestart(client, false, true)
        end

        TIMER:Print(client, LANG:Chat("command_style_current", client, {style = TIMER:GetFullStateByStyleMode(styleID, mode)}, {highlight = TC}))
        return
    end

    -- Clear checkpoints when the style or course changes
    local oldMode = TIMER:GetMode(client)
    local oldStyle = TIMER:GetStyle(client)

    -- Ignore segmented flag
    local oldModeID = math.abs(oldMode)
    local newModeID = math.abs(mode)

    -- Only clear if the actual mode/style changes
    if oldStyle ~= styleID or oldModeID ~= newModeID then 
        if Checkpoints:Clear(client) then
            UTIL:Print(client, "Server", L("command_checkpoints_cleared", client))
        end
    end

    -- Save styles
    client:SetPData("jcs_style", styleID)
    client:SetPData("jcs_mode", mode)

    -- Segmented bool
    client:SetNWBool("segmented", mode < 0)

    -- Load style
    PLAYER:LoadStyle(client, styleID, mode)

    -- Restart fully
    Command:Restart(client)
end

-----------------------------
--  Give a Weapon
-----------------------------
function Command:GiveWeapon(client, weapon)
    if not IsValid(client) or not client:IsPlayer() then
        return
    end

    if client.Spectating or client:Team() == TEAM_SPECTATOR then
        return UTIL:Print(client, "Notification", unpack(LANG:Chat("command_weapon_playing", client, nil, {highlight = Nof})))
    end

    local class = weapon
    local display = string.gsub(class, "^weapon_", "")

    if not string.StartWith(class, "weapon_") then
        class = "weapon_" .. class
    end

    if client:HasWeapon(class) then
        return UTIL:Print(client, "Notification", unpack(LANG:Chat("command_weapon_owned", client, nil, {highlight = Nof})))
    end

    client.WeaponPickup = true

    local ent = client:Give(class)

    client.WeaponPickup = nil

    if not IsValid(ent) and not client:HasWeapon(class) then
        return UTIL:Print(client, "Notification", unpack(LANG:Chat("command_weapon_failed", client, {weapon = display}, {highlight = Nof})))
    end

    client.spawnweapon = class
    client:SelectWeapon(class)

    UTIL:Print(client, "Notification", unpack(LANG:Chat("command_weapon_equipped", client, {weapon = display}, {highlight = Nof})))
end

function Command:NoClip(client)
    client:ConCommand("noclip")
end

function Command:HandleNoClip(client, desiredState)
    if not desiredState then
        self:CancelReset(client)
        return true
    end

    local pending = client.resetPending
    local confirmed = pending and pending.action == "noclip" and pending.confirmed and IsResetRun(client, pending)
    if not confirmed and not self:ConfirmRunAction(client, "noclip") then return false end

    self:CancelReset(client)
    LJStats:Invalidate(client, "noclip")
    TIMER:NoClip(client)
    return true
end

-----------------------------
--  Command Aliases
-----------------------------
function Command:InitAliases()
    if not TIMER or not TIMER.StyleInfo then return end

    for id, data in ipairs(TIMER.StyleInfo) do
        local aliases = data.commands

        for _, alias in ipairs(aliases) do 
            self:Register({alias}, function(client)
                local mode = client.ihatemain and 1 or TIMER:GetMode(client)
                if not mode or mode == 0 then mode = 1 end
                self:Style(client, { tostring(id), tostring(mode) })
            end, "Switch to style " .. data.displayName, "<styleID>")
        end
    end

    self:Register({"main"}, function(client)
        local style = tostring(TIMER:GetStyle(client))
        self:Style(client, {style, "1"}, true)
        -- Segmented bool
        client:SetNWBool("segmented", TIMER:IsSegmented(client))

    end, "Switch back to Main mode (Mode 1)", "")
end

-----------------------------
-- Unreal pistol preference
-----------------------------
local function SetUnrealWeapon(client, class)
    client.unrealweapon = class
    client:SetPData("jcs_unrealweapon", class)
    Movement:GiveUnrealWeapon(client)
    TIMER:Print(client, "Your Unreal pistol is now ", TC, class == "weapon_usp" and "USP" or "Glock", color_white, ".")
end

Command:Register({"unrealglock"}, function(client)
    SetUnrealWeapon(client, "weapon_glock")
end, "Use the Glock for Unreal style.")

Command:Register({"unrealusp"}, function(client)
    SetUnrealWeapon(client, "weapon_usp")
end, "Use the USP for Unreal style.")

-----------------------------
-- Show commands in console
-----------------------------
Command:Register({"listhelp", "consolelistcommands", "consolelistcommands"}, function(client, args)
    GSV:Print(client, L("command_help_printed", client))

    -- Show specific command if asked
    if #args > 0 then 
        local lookup = string.lower(args[1])
        for main, data in pairs(Command.Metadata) do 
            if table.HasValue(data.Aliases, lookup) or main == lookup then 
                UTIL:PrintToConsole(client, L("command_help_entry", client, {
                    command = main,
                    aliases = table.concat(data.Aliases, ", "),
                    usage = data.Syntax == "<none>" and LANG:GetPhrase("command_no_arguments", client) or data.Syntax,
                    description = Command:GetDescription(main, data, client)
                }))

                return
            end
        end

        UTIL:PrintToConsole(client, L("command_help_missing", client, {command = args[1]}))
        return
    end

    -- Print all commands
    for main, data in SortedPairs(Command.Metadata) do 
        UTIL:PrintToConsole(client, L("command_help_entry", client, {
            command = main,
            aliases = table.concat(data.Aliases, ", "),
            usage = data.Syntax == "<none>" and LANG:GetPhrase("command_no_arguments", client) or data.Syntax,
            description = Command:GetDescription(main, data, client)
        }))

    end
end, "List all commands in console.")

-----------------------------
--  Register !revote
-----------------------------
Command:Register({"revote", "menurtv"}, function(client, args)
    MV:SendRevoteMenu(client)
end, "Opens map vote menu.")

-----------------------------
--  Register !revoke
-----------------------------
Command:Register({"revoke", "removevote"}, function(client, args)
    MV:Revoke(client)
end, "Revoke the map vote.")

-----------------------------
--  Register !replay Menu
-----------------------------
Command:Register({"replay", "botmenu", "replaymenu"}, function(client, args)
    local send = {}

    for key in pairs(BOT.BotData or {}) do
        local info = BOT.BotInfo[key]

        if BOT:HasReplay(key) and info.Mode and info.Style then
            send[info.Mode] = send[info.Mode] or {}
            send[info.Mode][info.Style] = {time = info.Time, name = info.Name or info.SteamID or "Unknown"}
        end
    end

    UI:SendToClient(client, "replay", send)
end, "Opens replay menu to change styles.")

-----------------------------
--  Register !replaycontrols Menu
-----------------------------
Command:Register({"replaycontrols", "botcontrols", "replaymenuinfo"}, function(client, args)
    NETWORK:StartNetworkMessage(client, "botcontrols_menu")
end, "Opens replay controls to pause/rewind/play.")

-----------------------------
--  Main Menu
-----------------------------
Command:Register({"menu", "options"}, function(client, args)
	client:ConCommand("bhop_menu")
end, "Opens the main menu.")

-----------------------------
--  Crosshair
-----------------------------
Command:Register({"crosshair", "cross", "togglecrosshair", "togglecross", "setcross"}, function(client, args)
    NETWORK:StartNetworkMessage(client, "CrosshairCommand", args)
end, "Opens the crosshair editor or changes crosshair settings.", "[menu / color / size / gap / thickness / dot / outline / default]")

-----------------------------
--  Remove Weapons
-----------------------------
Command:Register({"g", "remove", "strip", "stripweapons"}, function(client, args)
    if not client.Spectating and not client:IsBot() then 
        client.spawnweapon = false
        client:StripWeapons()
    else
        UTIL:Print(client, "Notification", unpack(LANG:Chat("command_weapon_remove_playing", client, nil, {highlight = Nof})))
    end
end, "Removes all weapons.")

-----------------------------
--  Style Menu
-----------------------------
Command:Register({"styles", "menustyles", "style", "mode", "bhop", "modes"}, function(client, args)
	UI:SendToClient(client, "style")
end, "Switch your movement style via menu.")

-----------------------------
--  Main WR Menu
-----------------------------
Command:Register({"wr", "records"}, function(client, args)
    -- Did they include a map name argument?
    if args[1] then
        local mapname = string.lower(args[1])
        mapname = string.Trim(mapname)
        mapname = string.gsub(mapname, "%.bsp$", "")
        UI:SendToClient(client, "wr", mapname)
    else
        UI:SendToClient(client, "wr")
    end
end, "Opens world records list for a specific map.")

-----------------------------
-- Open Menu
-----------------------------
local function RecentOpen(client, args)
    NETWORK:StartNetworkMessage(client, "recentrecords")
end
Command:Register({"recent", "recentwrs"}, RecentOpen)

-----------------------------
--  Main Top Players Menu
-----------------------------
Command:Register({"top", "toplayers"}, function(client, args)
	UI:SendToClient(client, "top")
end, "Opens the top ranking list.")

-----------------------------
-- SSJ Leaderboard
-----------------------------
Command:Register({"ssjtop", "ssjrecords", "topssj"}, function(client, args)
	UI:SendToClient(client, "ssjtop")
end, "Opens the SSJTop record list.")

-----------------------------
-- LJ Leaderboard
-----------------------------
Command:Register({"ljtop", "longjumptop", "toplj"}, function(client, args)
	UI:SendToClient(client, "ljtop")
end, "Opens the LJTop record list.")

-----------------------------
-- Admin Menu
-----------------------------
Command:Register({"adminmenu", "admin"}, function(client, args)
    local default_access = "admin"
    if not Admin:CheckAccess(client, {access = default_access}) then 
        return Admin:Print(client, L("command_access_denied", client))
    end

    UI:SendToClient(client, "adminmenu")
end, "Opens the admin menu.")

-----------------------------
-- SSJ Menu
-----------------------------
Command:Register({"ssj", "s6j", "sj", "ssjmenu", "justascool"}, function(client, args)
	UI:SendToClient(client, "ssj")
end, "Opens the SSJ menu for settings.")

-----------------------------
-- Checkpoint Menu Command
-----------------------------
-- Remove the previous menu entry when this file is reloaded.
Command.Metadata.checkpoints = nil
Command:Register({"cp", "checkpoints", "cps", "checkpoint"}, function(client, args)
    UI:SendToClient(client, "checkpoints")

    if TIMER:IsSegmentedMode(client) then 
        client:SetNWBool("segmented", true)
    end

    if client.checkpoints then 
        UI:SendToClient(client, "checkpoints", true, Checkpoints:GetCurrent(client), #client.checkpoints)
    end

    if client.time or not client:GetNWBool("inPractice", false) then end 
end, "Opens the checkpoint numbered ui.")

-----------------------------
-- Save Checkpoint
-----------------------------
Command:Register({"save"}, function(client)
    local checkpoint = Checkpoints:Save(client)
    if not checkpoint then return end

    UTIL:Print(client, "Timer", unpack(LANG:Chat("command_checkpoint_saved", client, {checkpoint = checkpoint}, {highlight = TC})))
end, "Save a checkpoint at your current position.")

-----------------------------
-- Teleport to Checkpoint
-----------------------------
Command:Register({"teleport"}, function(client)
    Checkpoints:Teleport(client)
end, "Teleport to your selected checkpoint.")

-----------------------------
-- Practice Timescale
-----------------------------
local function ResetPracticeTimescale(client, name, previous, value)
    if value ~= false or not client.practicetimescale then return end

    client.practicetimescale = nil
    client.timescale = 1
    client:SetLaggedMovementValue(1)

    if eventqueuefix then
        eventqueuefix.SetEventsTimescale(client, 1)
    end

    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "timescale", 1)
end

Command:Register({"ts", "timescale"}, function(client, args)
    if not TIMER:IsPractice(client) then
        TIMER:Print(client, L("command_timescale_practice", client))
        return
    end

    local scale = tonumber(args[1])
    if not scale or scale ~= scale or scale < 0.1 or scale > 2 then
        TIMER:Print(client, L("command_timescale_usage", client))
        return
    end

    -- Reset at the flag change, before a valid timer or checkpoint uses the scale.
    client:SetNWVarProxy("inPractice", ResetPracticeTimescale)
    client.practicetimescale = true
    client.timescale = scale
    client:SetLaggedMovementValue(scale)

    if eventqueuefix then
        eventqueuefix.SetEventsTimescale(client, scale)
    end

    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "timescale", scale)
    TIMER:Print(client, L("command_timescale_set", client, {scale = scale}))
end, "Change your timescale while in practice.", "<0.1 to 2>")

-----------------------------
-- Strafe Trainer
-----------------------------
Command:Register({"trainer", "strafetrainer", "ilovejustasomuch"}, function(client, args)
	UI:SendToClient(client, "trainer")
end, "Opens the strafe trainer menu.")

-----------------------------
-- Landing Display
-----------------------------
Command:Register({"hit"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleLandingPrediction")
end, "Toggle landing prediction.")

-----------------------------
-- Gauge Display
-----------------------------
Command:Register({"gauge", "g"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleGauge")
end, "Toggle the strafe gauge.")

-----------------------------
-- Timer Difference
-----------------------------
Command:Register({"diff"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleTimeDiff")
end, "Toggle the timer difference HUD.")

-----------------------------
-- Jump Sounds
-----------------------------
Command:Register({"jumpsounds"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleJumpSounds")
end, "Toggle jumping and footstep sounds.")

-----------------------------
-- Theme Menu
-----------------------------
Command:Register({"theme", "hud", "thememanger", "edithud", "hudedit", "sethud"}, function(client, args)
	UI:SendToClient(client, "hud")
end, "Opens the theme menu.")

Command:Register({"showgui", "showhud", "hidegui", "hidehud", "togglegui", "togglehud"}, function(client, args)
    client.ShowHud = not client.ShowHud
    client:ConCommand("bhop_hud " .. (client.ShowHud and "1" or "0")) 

    UTIL:Print(client, "Notification", L(client.ShowHud and "command_hud_enabled" or "command_hud_disabled", client))
end, "Enable or disable your whole hud.")

-----------------------------
-- Ranks Menu
-----------------------------
Command:Register({"ranks", "rank", "listranks", "ranking", "ranklist"}, function(client, args)
	UI:SendToClient(client, "ranks")
end, "Opens the menu to see ranking overview.")

-----------------------------
-- My Maps beaten
-----------------------------
Command:Register({"mapsbeat", "beatlist", "listbeat", "mapsdone", "mapscompleted", "beat", "done", "completed", "howgoodami"}, function(client, args)
	-- UI:SendToClient(client, "mymapsbeat")
end, "Opens the menu to see your maps beaten.")

-----------------------------
-- My WRs
-----------------------------
Command:Register({"mywr", "mywrs", "wr1", "wr#1", "wrcount", "wrcounter", "countwr", "wramount"}, function(client, args)
	UI:SendToClient(client, "mywrs")
end, "Opens the menu to see your wrs.")

-----------------------------
-- Show Sync
-----------------------------
Command:Register({"sync", "showsync", "sink", "strafe", "monitor"}, function(client)
	TIMER:ToggleSyncState(client)
end, "Toggle sync state.")

-----------------------------
-- Sync Update Interval
-----------------------------
Command:Register({"syncrate"}, function(client, args)
	TIMER:SetSyncRate(client, args[1])
end, "Change your sync HUD update interval in seconds.", "<0.1 to 10>")

-----------------------------
-- Nominate Menu
-----------------------------
Command:Register({"nominate", "nominatemenu", "maps", "nom"}, function(client, args)
    if not args or #args == 0 then 
        UI:SendToClient(client, "nominate")
        return
    end

    local map = MV and MV:FindMap(table.concat(args, " "))

    if map then
        MV:Nominate(client, map)
    else
        UTIL:Print(client, "Server", unpack(LANG:Chat("command_nominate_missing", client, nil, {highlight = ST})))
    end
end, "Nominate a map or open the nomination menu.")

-----------------------------
--  Show/Hide Players
-----------------------------
Command:Register({"show", "hide", "showplayers", "hideplayers"}, function(client, args)
    local key = args.Key and string.lower(args.Key) or "" 

    if sub(key, 1, 4) == "show" then 
        client:ConCommand("bhop_showplayers 1")
        UTIL:Print(client, "Notification", L("command_players_shown", client))
    elseif sub(key, 1, 4) == "hide" then 
        client:ConCommand("bhop_showplayers 0")
        UTIL:Print(client, "Notification", L("command_players_hidden", client))
    else
        UTIL:Print(client, "Notification", L("command_players_usage", client))
    end
end, "Toggle bhop player visibility.")

-----------------------------
--  Toggle Spectator
-----------------------------
Command:Register({"showspec", "hidespec", "togglespec"}, function(client, args)
    client:ConCommand("bhop_hidespec_toggle")
    TIMER:Print(client, L("command_spectator_hud", client))
end, "Toggles spec HUD visibility.")

-----------------------------
--  Toggle Chat visibility
-----------------------------
Command:Register({"chat", "togglechat", "hidechat", "showchat"}, function(client, args)
    TIMER:Print(client, L("command_chat_visibility", client))
end, "Toggles Chat HUD visibility.")

-----------------------------
--  Map Target Names
-----------------------------
Command:Register({"showtargetname"}, function(client)
    client.showtargetname = not client.showtargetname
    TIMER:Print(client, "Target name messages " .. (client.showtargetname and "enabled." or "disabled."))

    if client.showtargetname then
        TIMER:Print(client, string.format("Current map targetname: %q, classname: %q",
            FindMetaTable("Entity").GetName(client), client:GetClass()))
    end
end, "Show map targetname/classname changes and checkpoint saves/restores.")

-----------------------------
--  Anticheats
-----------------------------
Command:Register({"acs", "anticheats", "showanticheats", "toggleanticheats", "toggleacs"}, function(client, args)
    local curVal = client:GetInfoNum("bhop_anticheats", 0) 
    local newVal = (curVal == 0) and 1 or 0

    client:ConCommand("bhop_anticheats " .. newVal)

    if newVal == 1 then 
        TIMER:Print(client, L("command_anticheats_shown", client))
    else
        TIMER:Print(client, L("command_anticheats_hidden", client))
    end
end, "Toggles anti-cheat visibility.")

-----------------------------
--  Gun Sounds
-----------------------------
Command:Register({"gunsounds", "shotsounds", "weaponsounds"}, function(client)
    client:ConCommand("_togglegunsounds")

	UTIL:Print(client, "Notification", L("command_gunsounds_toggled", client))
end, "Toggles gun sounds.")

-----------------------------
-- Style Changer
-----------------------------
Command:Register({"stylechanger", "schanger"}, function(client, args)
	Command:Style(client, args)
end, "Switch your movement style. !style stylename mode", "<style> [mode]")

-------------------------------------------------
-- Chat Command
-------------------------------------------------
Command:Register({"restart", "r", "respawn"}, function(client, args)
    Command:HandleRestart(client)
end, "Restart to the start zone.", "<restart>")

Command:Register({"autorestart"}, function(client)
    UI:SendToClient(client, "autorestart")
end, "Choose when your timer automatically restarts.")

Command:Register({"ihate!main"}, function(client)
    client.ihatemain = not client.ihatemain
    client:SetPData("jcs_ihatemain", client.ihatemain and "1" or "0")

    if client.ihatemain then
        TIMER:Print(client, L("command_main_enabled", client))
    else
        TIMER:Print(client, L("command_main_disabled", client))
    end
end, "Toggle whether restart and style commands return to main mode.")

--------------------------------------------
-- Add a custom point point
--------------------------------------------
Command:Register({"setspawn", "spawnpoint", "ss", "spawn"}, function(client)
	if SETSPAWN:IsValidSpot(client) then 
		SETSPAWN:Set(client)
	else
		TIMER:Print(client, L("command_spawn_invalid", client))
	end
end, "Set a spawn point.")

--------------------------------------------
-- Remove set spawn
--------------------------------------------
Command:Register({"removess", "delspawn", "removespawn", "delss", "ssdel"}, function(client)
	SETSPAWN:Remove(client)
end, "Remove your spawn point.")

--------------------------------------------
-- Switchers like !normal, !bonus1, !bonus2
--------------------------------------------
Command:Register({"normal", "n"}, function(client)
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "1"}, true)
end, "Switch back to Normal mode.")

-----------------------------
-- Bonus Mode 1
-----------------------------
Command:Register({ "b", "bonus", "b1", "bonus1"}, function(client)
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "2"}, true)
end, "Switch to Bonus 1 mode.")

-----------------------------
-- Bonus Mode 2
-----------------------------
Command:Register({"bonus2", "b2"}, function(client)
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "3"}, true)
end, "Switch to Bonus 2 mode.")

-----------------------------
-- Bonus Mode 3
-----------------------------
Command:Register({"bonus3", "b3"}, function(client)
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "4"}, true)
end, "Switch to Bonus 3 mode.")

-----------------------------
-- Segmented Mode -1
-----------------------------
Command:Register({"seg", "segment", "segmented"}, function(client, args)
    local mode = TIMER:GetMode(client) or 1
    local segMode = -math.abs(mode)

    Command:Style(client, {tostring(TIMER:GetStyle(client)), tostring(segMode)})
    if IsValid(client) then
        UI:SendToClient(client, "checkpoints")

        if TIMER:IsSegmentedMode(client) then 
            client:SetNWBool("segmented", true)
        end

        if client.checkpoints then 
            UI:SendToClient(client, "checkpoints", true, Checkpoints:GetCurrent(client), #client.checkpoints)
        end

        if client.time or not client:GetNWBool("inPractice", false) then end 
    end
end, "Switch to Segmented version of your current mode.")

-----------------------------
-- Bonus Segmented Mode -2
-----------------------------
Command:Register({"segbonus", "sb", "bseg"}, function(client, args)
    Command:Style(client, { tostring(TIMER:GetStyle(client)), "-2" })

    if IsValid(client) then 
        UI:SendToClient(client, "checkpoints")

        if TIMER:IsSegmentedMode(client) then 
            client:SetNWBool("segmented", true)
        end

        if client.checkpoints then 
            UI:SendToClient(client, "checkpoints", true, Checkpoints:GetCurrent(client), #client.checkpoints)
        end

        if client.time or not client:GetNWBool("inPractice", false) then end 
    end
end, "Switch to Segmented Bonus 1 mode.")

-----------------------------
-- Bonus Segmented Mode -3
-----------------------------
Command:Register({"segbonus2", "sb2", "bseg2"}, function(client, args)
    Command:Style(client, { tostring(TIMER:GetStyle(client)), "-3" })
    if IsValid(client) then 
        UI:SendToClient(client, "checkpoints")

        if TIMER:IsSegmentedMode(client) then 
            client:SetNWBool("segmented", true)
        end

        if client.checkpoints then
            UI:SendToClient(client, "checkpoints", true, Checkpoints:GetCurrent(client), #client.checkpoints)
        end

        if client.time or not client:GetNWBool("inPractice", false) then end 
    end
end, "Switch to Segmented Bonus 2 mode.")

-----------------------------
-- Map Vote
-----------------------------
Command:Register({"rtv", "mapvote"}, function(client, args)
    if MV and MV.Vote then 
        MV:Vote(client)
    end
end, "Vote to start the map vote")

-----------------------------
-- Time left
-----------------------------
Command:Register({"timeleft", "remaining"}, function(client, args)
    UTIL:Print(client, "Server", unpack(LANG:Chat("command_timeleft", client, {time = TIMER:GetFormatted(GetGlobalFloat("timeleft", 0) - CurTime())}, {highlight = Nof})))
end, "Displays how much time is left on the map")

-----------------------------
-- Mute Map Music
-----------------------------
Command:Register({"stopsound", "mutemusic", "nosound", "nomusic", "mapmusic", "music"}, function(client, args)
    NETWORK:StartNetworkMessage(client, "ToggleMapMusic")
end, "Mute soundscape music")

-----------------------------
-- Goto zones
-----------------------------
Command:Register({"teleportto", "tpto", "goto", "tele"}, function(client, args)
    if not client:GetNWInt("inPractice", false) then 
        UTIL:Print(client, "Notification", unpack(LANG:Chat("command_teleport_practice", client, nil, {highlight = Nof})))
        return
    end

    if #args > 0 then 
        local searchTerm = string.lower(args[1])
        for _, p in pairs(player.GetAll()) do 
            if string.find(string.lower(p:Name()), searchTerm, 1, true) then 
                -- Block teleporting to yourself
                if p == client then 
                    UTIL:Print(client, "Notification", L("command_teleport_self", client))
                    return
                end

                client:SetPos(p:GetPos())
                client:SetEyeAngles(p:EyeAngles())
                client:SetLocalVelocity(Vector(0, 0, 0))
                UTIL:Print(client, "Notification", unpack(LANG:Chat("command_teleport_player", client, {player = p:Name()}, {highlight = Nof})))
                return
            end
        end
        UTIL:Print(client, "Notification", L("command_player_not_found", client, {player = args[1]}))
    else
        UTIL:Print(client, "Notification", L("command_player_missing", client))
    end
end, "Teleport to a player")

-----------------------------
-- Teleport Commands
-----------------------------
Command:Register({"start", "gostart", "gotostart", "tpstat"}, function(client, args)
    if not client:GetNWInt("inPractice", false) then 
        client.spawnedOutside = true
        TIMER:Disable(client)
    end

    -- Get spawn info for normal start
    local spawn = Zones.Spawns["start"]
    if spawn then 
        local pos = Zones:GetSpawnPoint(spawn)
        client:SetPos(pos)
        TIMER:Print(client, LANG:Chat("command_teleport_normal_start", client, nil, {highlight = TC}))
    else
        TIMER:Print(client, LANG:Chat("command_missing_normal_start", client, nil, {highlight = TC}))
    end
end, "Teleport to the Normal Start Zone.")

-----------------------------
-- Teleport to End Zone
-----------------------------
Command:Register({"end", "goend", "gotoend", "tpend"}, function(client, args)
    if not client:GetNWInt("inPractice", false) then 
        client.spawnedOutside = true
        TIMER:Disable(client)
    end

    client.blockStart = true

    -- Get spawn info for normal start
    local spawn = Zones.Spawns["end"]
    if spawn then 
        local pos = Zones:GetSpawnPoint(spawn)
        client:SetPos(pos)
        TIMER:Print(client, LANG:Chat("command_teleport_normal_end", client, nil, {highlight = TC}))
    else
        TIMER:Print(client, LANG:Chat("command_missing_normal_end", client, nil, {highlight = TC}))
    end
end, "Teleport to Normal End Start Sone.")

-----------------------------
-- Teleport to Bonus Start Zone
-----------------------------
Command:Register({"bonusstart", "gobstart", "gotobonusstart", "tpbonustart"}, function(client, args)
    if not client:GetNWInt("inPractice", false) then 
        client.spawnedOutside  = true
        TIMER:Disable(client)
    end

    local spawn = Zones.Spawns["bStart"] and Zones.Spawns["bStart"][1]

    if spawn then 
        local pos = Zones:GetSpawnPoint(spawn)
        client:SetPos(pos)
        TIMER:Print(client, LANG:Chat("command_teleport_bonus_start", client, nil, {highlight = TC}))
    else
        TIMER:Print(client, LANG:Chat("command_missing_bonus_start", client, nil, {highlight = TC}))
    end
end, "Teleport to Bonus 1 Start Zone.")

-----------------------------
-- Teleport to Bonus End Zone
-----------------------------
Command:Register({"bonusend", "gobend", "gotobend", "tptobend", "bend"}, function(client, args)
    if not client:GetNWInt("inPractice", false) then 
        client.spawnedOutside = true
        TIMER:Disable(client)
    end

    client.blockStart = true

    local spawn = Zones.Spawns["bEnd"] and Zones.Spawns["bEnd"][1]

    if spawn then 
        local pos = Zones:GetSpawnPoint(spawn)
        client:SetPos(pos)
        TIMER:Print(client, LANG:Chat("command_teleport_bonus_end", client, nil, {highlight = TC}))
    else
        TIMER:Print(client, LANG:Chat("command_missing_bonus_end", client, nil, {highlight = TC}))
    end
end, "Teleport to Bonus 1 End Zone.")

-----------------------------
-- Replay Save
-----------------------------
Command:Register({"replaysave", "saverun", "savereplay"}, function(client, args)
    if not Admin:CheckAccess(client, {access = "admin"}) then 
        return Admin:Print(client, L("command_access_denied", client))
    end

    if BOT and BOT.SaveData then
        BOT:SaveData(function(success)
            if not IsValid(client) then return end
            Admin:Print(client, L(success and "command_replays_saved" or "command_replay_save_failed", client))
        end)
    end
end, "Admin only save the replay.")

-----------------------------
-- Silly Commands
-----------------------------
Command:Register({"tutorial", "tut", "howto", "helppls", "plshelp", "justashelp"}, function(client, args)
   	UI:SendToClient(client, "tutorial")
end, "Opens tutorial menu.")

-----------------------------
-- Rules Menu
-----------------------------
Command:Register( {"rules", "serverrules", "motd"}, function(client, args)
   	UI:SendToClient(client, "rules")
end, "Opens server rules menu.")

-----------------------------
-- Report
-----------------------------
Command:Register({"report"}, function(client, args)
    NETWORK:StartNetworkMessage(client, "ReportMenu")
end, "Send a report to admins.")

-----------------------------
-- Bot replaced with replay
-----------------------------
Command:Register( {"bot"}, function(client, args)
    UTIL:Print(client, "Replay", L("command_bot_renamed", client))
end, "Does nothing, renamed command to replay.")

-----------------------------
-- My Rank Command
-----------------------------
Command:Register({"myrank", "rankstats", "nextrank"}, function(client, args)
    PLAYER:GetRankData(client, function(rank)
        if not rank then return PLAYER:Print(client, L("command_rank_missing", client)) end
        local placement, total, myPoints = rank.placement, #rank.leaderboard, rank.points
        -- Rank resolution
        local rankID, rankName, rankColor = TIMER:GetRankByPlacement(placement, total, myPoints)

        -- Figure out next progression placement or points
        local neededText = ""
        if placement <= 100 then
            if placement == 1 then
                neededText = L("command_rank_highest", client)
            else
                for i, data in ipairs(TIMER.PlacementRanks) do
                    local minP, maxP, rName, rCol = unpack(data)
                    if placement >= minP and placement <= maxP then
                        -- Instead of looking down the list we look up
                        local prevRank = TIMER.PlacementRanks[i - 1]
                        if prevRank then
                            neededText = L("command_rank_placement_needed", client, {placement = prevRank[2], rank = prevRank[3]})
                        end
                        break
                    end
                end
            end
        else
            for _, data in ipairs(TIMER.PointRanks) do
                local minPts, maxPts, rName, rCol = unpack(data)
                if myPoints >= minPts and myPoints < maxPts then
                    neededText = L("command_rank_points_needed", client, {points = maxPts - myPoints})
                    break
                end
            end
        end

        -- Print
        UTIL:Print(client, "Timer", unpack(LANG:Chat("command_rank", client, {player = client:Name(), placement = placement, total = total, points = string.Comma(myPoints), needed = neededText}, {highlight = rankColor})))
    end)
end, "Displays My Rank Info.")

Command:Register({"rankline", "rankprogress", "next"}, function(client, args)
    PLAYER:GetRankData(client, function(rank)
        if not rank then return PLAYER:Print(client, L("command_rank_missing", client)) end
        local line = PLAYER:BuildRankLine(client, rank.leaderboard, rank.placement, rank.points)
        PLAYER:Print(client, line)
    end)
end, "Shows your rank progression to next player.")

-----------------------------
-- LJ Stats Menu
-----------------------------
Command:Register({"lj", "ljstats", "longjump"}, function(client, args)
    local enabled = not SETTING:Get(client, "lj_enabled")
    SETTING:Set(client, "lj_enabled", enabled)

    UTIL:Print(client, "Notification", L(enabled and "command_lj_enabled" or "command_lj_disabled", client))
end, "Toggles to see LJ Stats.")

Command:Register({"ljsettings", "ljs"}, function(client, args)
    UI:SendToClient(client, "ljsettings")
end, "Opens the longjump settings menu.")

Command:Register({"ljhelp"}, function(client, args)
    UI:SendToClient(client, "ljhelp")
end, "Explains longjump stats and commands.")

Command:Register({"ljpanel"}, function(client, args)
    local enabled = not SETTING:Get(client, "lj_hud")
    SETTING:Set(client, "lj_hud", enabled)

    UTIL:Print(client, "Notification", "LJ panel " .. (enabled and "enabled." or "disabled."))
end, "Toggles the longjump result panel.")

Command:Register({"ljsound", "ljsounds"}, function(client, args)
    local enabled = not SETTING:Get(client, "lj_sound")
    SETTING:Set(client, "lj_sound", enabled)

    UTIL:Print(client, "Notification", "LJ sounds " .. (enabled and "enabled." or "disabled."))
end, "Toggles longjump distance sounds.")

-----------------------------
-- Toggle Telefix
-----------------------------
Command:Register({"telefix", "tfix"}, function(client, args)
    if not client.TeleFix then client.TeleFix = {Enabled = true} end
    client.TeleFix.Enabled = not client.TeleFix.Enabled
    client.PendingTeleDest = nil

    UTIL:Print(client, "Notification", L(client.TeleFix.Enabled and "command_telefix_enabled" or "command_telefix_disabled", client))
end, "Toggle the telehop direction fix on or off.")

-----------------------------
-- New maps
-----------------------------
Command:Register({"newmaps", "newestmap"}, function(client, args)
    MAP:GetNewMaps(client)
end, "Opens the new map list numbered ui.")

-----------------------------
-- Water toggle
-----------------------------
Command:Register({"water", "fixwater", "reflection", "refraction"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleWaterFX")
end, "Toggle water refraction/reflection on/off.")

-----------------------------
-- Clear Decals
-----------------------------
Command:Register({"decals", "blood", "shots", "removedecals"}, function(client)
    NETWORK:StartNetworkMessage(client, "ClearDecals")
end, "Clear decals.")

-----------------------------
-- LandFix toggle
-----------------------------
Command:Register({"landfix"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleLandFix")
end, "Toggle land fix.")

-----------------------------
-- Clear Decals
-----------------------------
Command:Register({"playernames", "playername", "player", "playertag", "targetids", "targetid", "labels"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleTargetIDs")
end, "Toggle player names.")

-----------------------------
-- Vip Names
-----------------------------
Command:Register({"vipnames", "disguise", "disguises", "reveal"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleReveal")
end, "Toggle player names.")

-----------------------------
-- Auto hold space
-----------------------------
Command:Register({"space", "spacetoggle", "holdtoggle"}, function(client)
    UTIL:Print(client, "Notification", L("command_unavailable", client))
end, "Toggle auto space hold.")

-----------------------------
-- 3dsky toggle
-----------------------------
Command:Register({"3dsky", "sky"}, function(client)
    NETWORK:StartNetworkMessage(client, "Toggle3dSkyFX")
end, "Toggle 3dsky box.")

-----------------------------
-- Edge Helper
-----------------------------
Command:Register({"edgehelper", "kzhelper"}, function(client, args)
    NETWORK:StartNetworkMessage(client, "ToggleEdgeHelper")
end, "Toggle edge helper box display.")

-----------------------------
-- Auto hold space
-----------------------------
Command:Register({"showkeys", "seekeys", "keys"}, function(client)
    NETWORK:StartNetworkMessage(client, "ToggleShowKeys")
end, "Toggle show keys.")

-----------------------------
-- Fov Command
-----------------------------
Command:Register({"fov", "viewfov", "fovchanger"}, function(client, args)
    local value = tonumber(args[1] or "")
    if not value then 
         UTIL:Print(client, "Notification", L("command_fov_invalid", client))
        return
    end

    if value > 179 then 
         UTIL:Print(client, "Notification", L("command_fov_high", client, {fov = value}))
        return
    elseif value < 1 then 
         UTIL:Print(client, "Notification", L("command_fov_low", client))
        return
    end

    client:ConCommand("bhop_fov " .. value)
    UTIL:Print(client, "Notification", unpack(LANG:Chat("command_fov_set", client, {fov = value}, {highlight = Nof})))
end, "Changes your fov.")

-----------------------------
-- Flip weapons
-----------------------------
Command:Register({"flip", "leftweapon", "leftwep", "lefty", "flipwep", "flipweapon"}, function(client)
    client.WeaponsFlipped = not client.WeaponsFlipped
    client:ConCommand("bhop_flipweapons " .. (client.WeaponsFlipped and "1" or "0")) 

    UTIL:Print(client, "Notification", L(client.WeaponsFlipped and "command_weapons_enabled" or "command_weapons_disabled", client))
end, "Flip your weapons to the other hand")

-----------------------------
-- Open Discord URL
-----------------------------
Command:Register({"discord", "opendiscord"}, function(client)
    NETWORK:StartNetworkMessage(client, "OpenDiscord")
end, "Opens the Discord link.")

-----------------------------
-- Open Steam Group URL
-----------------------------
Command:Register({"steamgroup", "group"}, function(client)
    NETWORK:StartNetworkMessage(client, "OpenSteamGroup")
end, "Opens the Steam Group link.")

-----------------------------
-- Request map
-----------------------------
Command:Register({"request", "requestmap", "iwantitjusta"}, function(client, args)
    if not IsValid(client) then return end 

    local mapname = args[1]

    -- Check if they typed anything at all
    if not mapname or mapname == "" then 
        UTIL:Print(client, "Server", L("command_request_usage", client, {syntax = "<mapname>"}))
        return
    end

    -- Clean and lowercase mapname
    mapname = string.gsub(mapname, "%.bsp$", ""):lower()

    -- Check for proper prefix
    if not string.StartWith(mapname, "bhop_") then 
        if string.StartWith(mapname, "kz_") then 
            UTIL:Print(client, "Server", L("command_request_kz", client)) -- lolz
        else
            UTIL:Print(client, "Server", L("command_request_prefix", client))
        end
        return
    end

    -- Check if map already exists in /maps folder
    local files = file.Find("maps/*.bsp", "GAME")
    for _, v in ipairs(files) do 
        local cleaned = string.gsub(v, "%.bsp$", ""):lower()
        if cleaned == mapname then 
            UTIL:Print(client, "Server", L("command_request_exists", client))
            return
        end
    end

    -- SQL
    local steamid = client:SteamID() 
    local name = client:Name() 

    -- Duplicate request check
    local dupeCheck = fo("SELECT id FROM bhop_maprequest WHERE steamid = %s AND mapname = %s", SQL:Escape(steamid), SQL:Escape(mapname))

    SQL:Start(dupeCheck, function(results)
        if results and #results > 0 then 
            UTIL:Print(client, "Server", L("command_request_duplicate", client))
            return
        end

        -- Insert the request
        local query = fo("INSERT INTO bhop_maprequest (steamid, name, mapname, requestdate) VALUES (%s, %s, %s, CURRENT_TIMESTAMP)", SQL:Escape(steamid), SQL:Escape(name), SQL:Escape(mapname))

        SQL:Start(query, function()
            UTIL:Print(client, "Server", L("command_request_sent", client, {map = mapname}))
        end)
    end)
end, "Request a map to add to the server.")

-----------------------------
-- Gamemode credits
-----------------------------
Command:Register({"about", "info", "credits", "author", "owner"}, function(client)
    local white = color_white
    local prefix = {white, L("command_about_author", client)}

    local author1 = TIMER:Rainbow(Core.SecondAuthor or L("command_unknown_author", client))
    local author2 = TIMER:Rainbow(Core.Author or L("command_unknown_author", client))

    local msg = TIMER:ConcatTables(prefix, author1)
    msg = TIMER:ConcatTables(msg, {white, L("command_about_editor", client)})
    msg = TIMER:ConcatTables(msg, author2)

    UTIL:Print(client, "Notification", unpack(msg))
    UI:SendToClient(client, "credits")
end, "Opens the gamemode menu credits.")

-----------------------------
-- Gamemode Version
-----------------------------
Command:Register({"version", "gmver", "v"}, function(client)
	 UTIL:Print(client, "Notification", L("command_version", client, {version = Core.Version}))
end, "Opens the gamemode menu credits.")

-----------------------------
-- List Commands credits
-----------------------------
Command:Register({"help", "commands", "chatcommands", "commandsmenu"}, function(client)
     UI:SendToClient(client, "listallcommands")
end, "This will bring you to this menu.")

-----------------------------
-- VIP Extend
-----------------------------
Command:Register({"extend"}, function(client)
	if not IsValid(client) or not VIP:IsTier(client, 1, 2) then return end 

    MV:AdminExtend(client)
end, "This will allow VIP to auto extend.")

-----------------------------
-- Emote messages
-----------------------------
Command:Register({"emote", "me", "say"}, function(client)
     -- Admin.VIPProcess( ply, { "extend" } ))
end, "This will allow VIP to emote messages.")

-----------------------------
-- Map Points Command
-----------------------------
Command:Register({"map", "points", "mapdata", "mapinfo", "difficulty", "tier", "mymappoints"}, function(client, args)
    local mapName = args[1] or game.GetMap()
    if not MV:IsAvailable(mapName) then
        TIMER:Print(client, LANG:Chat("mapvote_unavailable", client, {map = mapName}, {highlight = TC}))
        return
    end

    local mode, style = TIMER:GetMode(client), TIMER:GetStyle(client)
    local mapCache = TIMER.FinishCache and TIMER.FinishCache[mapName]
    local finish = mapCache and mapCache[style] and mapCache[style][mode]
    local record = finish and finish.timesByUID and finish.timesByUID[client:SteamID()]
    local wr = finish and finish.wr
    local tier = TIMER:GetMapTier(mapName)

    if tier <= 0 then
        TIMER:Print(client, LANG:Chat("command_map_unranked", client, {map = mapName, tier = tier == TIMER.KZTier and "KZ" or L("command_map_tier", client, {tier = tier})}, {highlight = TC}))
        return
    end

    if not record or not wr or wr <= 0 then
        TIMER:Print(client, LANG:Chat("command_map_no_points", client, {map = mapName, tier = tier}, {highlight = TC}))
        return
    end

    local totalPlayers = finish.totalPlayers or table.Count(finish.timesByUID or {})
    local points, breakdown = PLAYER:CalculateMapPoints(tier, wr, record, totalPlayers, finish.owner == client:SteamID(), true)

    TIMER:Print(client, LANG:Chat("command_map_points", client, {map = mapName, points = points}, {highlight = TC}))
    TIMER:PrintPointBreakdown(client, breakdown)
end, "Show map details and points you got.")

-----------------------------
-- Map Maps Command
-----------------------------
Command:Register({"plays", "playcount", "timesplayed", "howoften", "overplayed"}, function(client, args)
    local mapName = args[1] or game.GetMap() 
    local mapData = MV:GetMapData(mapName) 
    local plays = mapData.plays or 0 

    GSV:Print(client, LANG:Chat("command_map_plays", client, {map = mapName, plays = plays}, {highlight = Nof}))
end, "Show map plays count.")

-----------------------------
-- Record Removal Arguments
-----------------------------
local function RemovalArguments(client, target, style, mode)
    if not Admin:HasAccessLevel(client, "admin") then return end
    if not isstring(target) or not (isstring(style) or isnumber(style)) then
        Admin:Print(client, L("command_removal_usage", client, {syntax = "<steamid> <style> <mode>"}))
        return
    end

    target = string.Trim(string.upper(target), '"')
    if target:match("^%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d$") then target = util.SteamIDFrom64(target) end
    style = tonumber(style) or TIMER:GetStyleID(style)
    mode = tonumber(mode)
    if not target:match("^STEAM_%d:[01]:%d+$") or not style or not TIMER:IsValidStyle(style)
        or not mode or mode ~= math.floor(mode) or mode == 0 or math.abs(mode) > 127 then
        Admin:Print(client, L("command_removal_invalid", client))
        return
    end

    return target, style, mode
end

-----------------------------
-- Remove Time Command
-----------------------------
function Command:RemoveTime(client, target, style, mode, expected)
    target, style, mode = RemovalArguments(client, target, style, mode)
    if not target then return end
    if not TIMER.FinishCacheReady or self.RemovingTime or TIMER.MapChanging or TIMER.RecordsFlushing or BOT.Saving or BOT.RemovingReplay then
        return Admin:Print(client, L("command_records_busy", client))
    end

    local map = game.GetMap()
    local c = TIMER.FinishCache[map] and TIMER.FinishCache[map][style] and TIMER.FinishCache[map][style][mode]
    local time = c and c.timesByUID[target]
    if not time or expected and expected ~= "" and expected ~= fo("%.17g", time) then
        return Admin:Print(client, L("command_time_changed", client))
    end

    local key = target .. "_" .. map .. "_" .. style .. "_" .. mode
    if TIMER.RecordSaveQueues[key] then
        return Admin:Print(client, L("command_time_saving", client))
    end

    local replay = BOT.BotInfo[style .. "_" .. mode]
    local removeReplay = time == c.wr and replay and replay.SteamID == target
    self.RemovingTime = true

    -- Keep a faster PB if it finishes while the deletion is in flight.
    local query = fo([[DELETE FROM bhop_times WHERE uid = %s AND style = %d AND mode = %d AND map = %s AND ROUND(time, 8) >= %.8f]],
        SQL:Escape(target), style, mode, SQL:Escape(map), time)
    SQL:Start(query, function()
        local pending = TIMER.PendingRecords and TIMER.PendingRecords[key]
        if pending and pending.best == time then TIMER.PendingRecords[key] = nil end

        local function refresh(message)
            TIMER:BuildFinishCache(function()
                TIMER:RecalculateMapPoints(map, style, mode)
                TIMER:BuildGlobalRankCache()
                TIMER:UpdateWRs(player.GetHumans())
                TIMER:SendRecordsToAll(nil, style, mode)
                UI:SendToClient(false, "InvalidateWRList", map, mode, style)
                TIMER:BuildGlobalWRCache(function()
                    for _, other in ipairs(player.GetHumans()) do
                        other.personalbest = other.personalbest or {}
                        other.personalbest[mode] = other.personalbest[mode] or {}
                        local records = TIMER.FinishCache[map] and TIMER.FinishCache[map][style] and TIMER.FinishCache[map][style][mode]
                        local best = records and records.timesByUID[other:SteamID()] or 0
                        other.personalbest[mode][style] = {best > 0 and TIMER:GetPlacement(records, best) or 0, best}
                        PLAYER:LoadBest(other)
                    end
                    self.RemovingTime = nil
                    if IsValid(client) then
                        Admin:Print(client, L("command_time_removed", client, {player = target, style = TIMER:GetFullStateByStyleMode(style, mode), message = message or ""}))
                        NETWORK:StartNetworkMessage(client, "AdminRecordsChanged")
                    end
                end)
            end)
        end

        if removeReplay and BOT.BotInfo[style .. "_" .. mode] == replay then
            BOT:RemoveReplay(style, mode, replay, function(success, err)
                refresh(err and " " .. L(err, client) or L(success and "command_matching_replay_removed" or "command_matching_replay_failed", client))
            end)
        else
            refresh()
        end
    end, function()
        self.RemovingTime = nil
        if IsValid(client) then Admin:Print(client, L("command_time_remove_failed", client)) end
    end)
end

-----------------------------
-- Remove Bot Replay Command
-----------------------------
function Command:RemoveBot(client, target, style, mode, expected)
    target, style, mode = RemovalArguments(client, target, style, mode)
    if not target then return end
    if TIMER.MapChanging or self.RemovingTime then return Admin:Print(client, L("command_records_saving", client)) end

    local info = BOT.BotInfo[style .. "_" .. mode]
    if not info or info.SteamID ~= target or not info.Time or info.Time <= 0
        or expected and expected ~= "" and expected ~= fo("%.17g", info.Time) then
        return Admin:Print(client, L("command_replay_changed", client))
    end

    BOT:RemoveReplay(style, mode, info, function(success, err)
        if not IsValid(client) then return end
        if not success then return Admin:Print(client, L(err, client)) end

        Admin:Print(client, L("command_replay_removed", client, {player = target, style = TIMER:GetFullStateByStyleMode(style, mode), message = err and " " .. L(err, client) or ""}))
        NETWORK:StartNetworkMessage(client, "AdminRecordsChanged")
    end)
end

-----------------------------
-- Noclip command
-----------------------------
Command:Register({"noclip", "freeroam", "clip", "wallhack"}, function(client)
    Command:NoClip(client)
end, "Enters noclip Mode.")

-----------------------------
-- Noclip Speed
-----------------------------
Command:Register({"noclipspeed", "nspeed", "ncspeed"}, function(client, args)
	local ty = args[1] or false 
	local spd = args[2] or false 

	-- Not enough arguments
	if not ty or not spd then 
		TIMER:Print(client, L("command_noclip_usage", client, {syntax = "<walk/shift/duck> <speed>"}))
		return
	end

	-- Invalid type
	if not table.HasValue({"walk", "shift", "duck"}, string.lower(ty)) then 
		TIMER:Print(client, L("command_noclip_type", client))
		return
	end

	-- Incorrect speed
	local speed = tonumber(spd)
	if not speed or speed < 0 or speed > 3500 then 
		TIMER:Print(client, L("command_noclip_speed", client))
		return
	end

	-- Save and apply
	local setting = "noclip" .. string.lower(ty)
	client:SetPData("jcs_" .. setting, speed)
	client:SetNWInt(setting, speed)

	-- Inform 
	TIMER:Print(client, L("command_noclip_set", client, {type = ty, speed = speed}))
end)

-----------------------------
-- Spectate Command
-----------------------------
function Command:Spectate(client, target, confirmed)
    if not IsValid(client) then return end

    -- Keep the selected entity through confirmation, even if its name changes.
    if target ~= nil and (not IsValid(target) or target == client or not target:Alive() or target.Spectating) then
        self:CancelReset(client)
        TIMER:Print(client, L("command_spectate_unavailable", client))
        return
    end

    if not client.Spectating and not confirmed
        and not self:ConfirmRunAction(client, "spectate", {target = target}) then return end

    self:CancelReset(client)

    if target then
        if not client.Spectating then
            client.Spectating = true
            client:SetNWInt("Spectating", 1)
            GAMEMODE:PlayerSpawnAsSpectator(client)
        end

        local steamID = target:IsBot() and "NULL" or target:SteamID()
        TIMER:NewById(client, steamID, nil, target:Name())
        TIMER:Checks(client)
    elseif client.Spectating then
        if TIMER:IsSegmentedMode(client) then
            client.segmentAwaitingResume = true
        end

        -- Leave spec mode
        self:Restart(client)

        client.Spectating = false
        client:SetNWInt("Spectating", 0)
    else
        -- Enter spec mode
        client.Spectating = true
        client:SetNWInt("Spectating", 1)

        GAMEMODE:PlayerSpawnAsSpectator(client)
        TIMER:ToggleSpectate(client)
        TIMER:Checks(client)
    end
end

Command:Register({"spectate", "spec", "watch", "view"}, function(client, args)
    local name = args[1] and string.lower(args[1])
    if name then
        local alive = TIMER.GetAlive and TIMER:GetAlive() or player.GetAll()
        for _, target in ipairs(alive) do
            if string.find(string.lower(target:Name()), name, 1, true) then
                return Command:Spectate(client, target)
            end
        end

        return UTIL:Print(client, "Notification", L("command_spectate_missing", client, {player = args[1]}))
    end

    Command:Spectate(client)
end, "Goto spectator mode.")

-----------------------------
-- Who Vote Command
-----------------------------
Command:Register({"rtvwho", "who", "whovoted"}, function(client, args)
    if MV and MV.Vote then 
        MV:Who(client) 
    end
end, "See the list of voted players.")

Command:Register({"checkvotes", "votecount"}, function(client)
    if MV and MV.Vote then 
	    MV:Check(client)
    end
end, "See the list of vote count.")

-----------------------------
--  Console Commands
-----------------------------
concommand.Add("spectate", function(client, cmd, args) Command:Run(client, "spec", args) end)
concommand.Add("drop", function(client) Command:Run(client, "remove", args) end)
concommand.Add("bhop_restart", function(client) Command:HandleRestart(client) end)
concommand.Add("bhop_checkpoint_save", function(client) Checkpoints:Save(client) end)
concommand.Add("bhop_checkpoint_next", function(client) Checkpoints:Next(client) end)
concommand.Add("bhop_checkpoint_prev", function(client) Checkpoints:Previous(client) end)
concommand.Add("bhop_checkpoint_del", function(client) Checkpoints:Delete(client) end)
concommand.Add("bhop_checkpoint_reset", function(client) Checkpoints:Reset(client) end)