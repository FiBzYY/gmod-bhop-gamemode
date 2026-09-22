--[[----------------------------------------------------
   Bunny Hop
		by: fibzy

		file: sv_commands.lua
		desc: Handles all commands for Bunny Hop.
        DOTO: sh_lang for this
----------------------------------------------------]]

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
local CW, Nof, TC, ST = color_white, UTIL.Colour["Notification"], UTIL.Colour["Timer"], UTIL.Colour["Server"]

-- Ticks
local tickcount = engine.TickCount
local tickrate = 1 / engine.TickInterval()
local confirmTicks = 300 * tickrate -- 5 mins in ticks

-----------------------------
--  Register Commands
-----------------------------
function Command:Register(aliases, func, description, syntax)
    for _, alias in ipairs(aliases) do 
        self.Functions[alias] = {func}
    end

    -- Store metadata once for the main command
    self.Metadata[aliases[1]] = {Aliases = aliases, Description = description or "No description provided.", Syntax = syntax or "<none>"}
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

    GSV:Print(client, "The command \"", ST, mainCommand, color_white, "\" was not found on the server.")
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
                    local value = raw

                    if argData.typ == "player" then 
	                    if isstring(raw) then 
		                    value = UTIL:FindPlayer(raw)
		                    if istable(value) then value = value[1] end 

		                    if not IsValid(value) then 
			                    Admin:Print(client, "Usage: " .. Admin:GetUsageString(cmd))
			                    return
		                    end
	                    elseif IsValid(raw) then 
		                    value = raw
	                    end

                        elseif argData.typ == "integer" or argData.typ == "time" then 
                            value = tonumber(raw)
                        end

                        if value == nil then 
                            if argData.default == "self" then 
                                value = client
                            elseif argData.typ == "player" then 
                                Admin:Print(client, "Usage: " .. Admin:GetUsageString(cmd))
                                return
                            elseif argData.default ~= nil then 
                                value = argData.default
                            end
                        end

                        insert(parsedArgs, value)
                    end

				cmd.func(client, unpack(parsedArgs))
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
        local wep = IsValid(client:GetActiveWeapon()) and client:GetActiveWeapon():GetClass() or "weapon_usp"
        client.ReceiveWeapons = not not wep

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

        client.ReceiveWeapons = nil

        if wep and client:HasWeapon(wep) then 
            client:SelectWeapon(wep)
        end
    else
        UTIL:Print(client, "You're in spectator. Use !spectate to exit.")
    end
end

-----------------------------
--  Handle Restart
-----------------------------
function Command:HandleRestart(client)
    if not IsValid(client) then return end
    local currentFOV = client.GetFOV and client:GetFOV() or nil

    client:SetNWBool("inPractice", false)

    local inPractice = client:GetNWInt("inPractice", false)
    local hasTimer = client.startTick and not client.finished and not inPractice
    local timeElapsed = client.startTick and (tickcount() - client.startTick) or 0

    if hasTimer and timeElapsed > confirmTicks then 
        local now = ct()

        -- If not confirmed OR expired
        if not client.resetConfirm or now > client.resetConfirm then 
            TIMER:Print(client,"You're over 5 minutes into your run! Type this command again within 4s to ", TC, "confirm", color_white, " a reset.")

            client.resetConfirm = now + 4
            return
        end
    end

    client.resetConfirm = nil

    if client.ihatemain and TIMER:GetMode(client) ~= 1 then
        return self:Style(client, {tostring(TIMER:GetStyle(client)), "1"})
    end

    self:Restart(client, currentFOV)
end

-----------------------------
-- Restart Style Command
-----------------------------
function Command:Style(client, args)
    local styleID = tonumber(args[1]) or TIMER:GetStyleID(args[1]) 
    if not styleID then return end 

    local mode = tonumber(args[2]) or (client.ihatemain and 1 or TIMER:GetMode(client))

    if mode >= 2 then
        local bonusID = mode - 1

        if not Zones.Spawns["bStart"] or not Zones.Spawns["bStart"][bonusID] then
            TIMER:Print(client, color_white, "This map has no ", TC, "Bonus Start Zone", color_white, ".")
            return
        end
    end

    -- Already this style + mode?
    if client.style == styleID and client.mode == mode then
        TIMER:Print(client, "Your style is already set to ", TC, TIMER:GetFullStateByStyleMode(styleID, mode), color_white, ".")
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
            UTIL:Print(client, "Server", "Checkpoints have been cleared due to a style or mode change.")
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
        return UTIL:Print(client, "Notification", "You need to be playing to", Nof, " receive a weapon", color_white, ".")
    end

    local class = weapon
    local display = string.gsub(class, "^weapon_", "")

    if not string.StartWith(class, "weapon_") then
        class = "weapon_" .. class
    end

    if client:HasWeapon(class) then
        return UTIL:Print(client, "Notification", "You already have this ", Nof, "weapon", color_white, ".")
    end

    client.WeaponPickup = true

    local ent = client:Give(class)

    client.WeaponPickup = nil

    if not IsValid(ent) and not client:HasWeapon(class) then
        return UTIL:Print(client, "Notification", "Failed to give weapon ", Nof, display, color_white, ".")
    end

    client:SelectWeapon(class)

    UTIL:Print(client, "Notification", "You have equipped a ", Nof, display, color_white, ".")
end

function Command:NoClip(client)
    client:ConCommand("noclip")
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
        self:Style(client, {style, "1"})
        -- Segmented bool
        client:SetNWBool("segmented", TIMER:IsSegmented(client))

    end, "Switch back to Main mode (Mode 1)", "")
end

-----------------------------
-- Show commands in console
-----------------------------
Command:Register({"listhelp", "consolelistcommands", "consolelistcommands"}, function(client, args)
    GSV:Print(client, "A list of commands and their usages have been printed to your console.")

    -- Show specific command if asked
    if #args > 0 then 
        local lookup = string.lower(args[1])
        for main, data in pairs(Command.Metadata) do 
            if table.HasValue(data.Aliases, lookup) or main == lookup then 
                UTIL:PrintToConsole(client, "\nCommand: ", main, "\n")
                UTIL:PrintToConsole(client, "\tAliases: ", table.concat(data.Aliases, ", "), "\n")
                UTIL:PrintToConsole(client, "\tUsage: ", data.Syntax, "\n")
                UTIL:PrintToConsole(client, "\tDescription: ", data.Description, "\n")

                return
            end
        end

        MsgC(Color(255, 100, 100), "Command '" .. args[1] .. "' not found.\n")
        return
    end

    -- Print all commands
    for main, data in SortedPairs(Command.Metadata) do 
        UTIL:PrintToConsole(client, "\nCommand: ", main, "\n")
        UTIL:PrintToConsole(client, "\tAliases: ", table.concat(data.Aliases, ", "), "\n")
        UTIL:PrintToConsole(client, "\tUsage: ", data.Syntax, "\n")
        UTIL:PrintToConsole(client, "\tDescription: ", data.Description, "\n")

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

    for styleID, data in pairs(BOT.BotData or {}) do 
        local info = BOT.BotInfo[styleID]

        if info and info.Mode then 
            send[info.Mode] = send[info.Mode] or {}
            send[info.Mode][info.Style] = {time = info.Time, name = info.Name}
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
	if #args > 0 then 
		local Type = args[1]
        if Type == "color" or Type == "colour" then 
            if #args ~= 4 then 
                return UTIL:Print(client, "Notification", "Usage: !crosshair color r g b")
            end

            local r = tonumber(args[2])
            local g = tonumber(args[3])
            local b = tonumber(args[4])

            if not r or not g or not b then 
                return UTIL:Print(client, "Notification", "RGB values must be numbers.")
            end

            NETWORK:StartNetworkMessage(client, "ToggleCrosshair", {bhop_cross_color_r = r, bhop_cross_color_g = g, bhop_cross_color_b = b})
		elseif Type == "length" then 
			if #args ~= 2 or not tonumber(args[2]) then 
				return UTIL:Print(client, "Notification", "You need to supply 2 parameters: !crosshair length number.")
			end
				
            NETWORK:StartNetworkMessage(client, "ToggleCrosshair", {bhop_cross_length = tonumber(args[2])})
		elseif Type == "gap" then 
			if #args ~= 2 or not tonumber(args[2]) then
				return UTIL:Print(client, "Notification", "You need to supply 2 parameters: !crosshair gap number.")
			end
				
            NETWORK:StartNetworkMessage(client, "ToggleCrosshair", {bhop_cross_gap = tonumber(args[2])})
        elseif Type == "thick" then 
            if #args ~= 2 or not tonumber(args[2]) then
                return UTIL:Print(client, "Notification", "You need to supply 2 parameters: !crosshair thick number.")
            end

            NETWORK:StartNetworkMessage(client, "ToggleCrosshair", { bhop_cross_thick = tonumber(args[2])})
        elseif Type == "opacity" then 
            if #args ~= 2 or not tonumber(args[2]) then 
                return UTIL:Print(client, "Notification", "You need to supply 2 parameters: !crosshair opacity number - Where number is [0-255]")
            end

            NETWORK:StartNetworkMessage(client, "ToggleCrosshair", {bhop_cross_opacity = tonumber(args[2])})
        elseif Type == "default" then 
            NETWORK:StartNetworkMessage(client, "ToggleCrosshair", {bhop_cross_color_r = 0, bhop_cross_color_g = 255, bhop_cross_color_b = 0, bhop_cross_length = 1, bhop_cross_gap = 1, bhop_cross_thick = 0, bhop_cross_opacity = 255})
        elseif Type == "random" then 
            NETWORK:StartNetworkMessage(client, "ToggleCrosshair", {bhop_cross_color_r = rand(0, 255), bhop_cross_color_g = rand(0, 255), bhop_cross_color_b = rand(0, 255), bhop_cross_length = rand(1, 50), bhop_cross_gap = rand(1, 35), bhop_cross_thick = rand(0, 10), bhop_cross_opacity = rand(70, 255)})
        else
            UTIL:Print(client, "Notification", "Available commands: color [red green blue], length [scalar], gap [scalar], thick [scalar], opacity [alpha], default, random.")
        end
	else 
        NETWORK:StartNetworkMessage(client, "ToggleCrosshair")
	end
end, "Changes weapon crosshair settings.")

-----------------------------
--  Remove Weapons
-----------------------------
Command:Register({"g", "remove", "strip", "stripweapons"}, function(client, args)
    if not client.Spectating and not client:IsBot() then 
        client:StripWeapons()
    else
        UTIL:Print(client, "Notification", "You need to be playing to ", Nof, "remove", color_white, " your weapons.")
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
        return Admin:Print(client, "You don't have access to this command.")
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
-- Practice Timescale
-----------------------------
local function ResetPracticeTimescale(client, name, previous, value)
    if value ~= false or not client.practicetimescale then return end

    client.practicetimescale = nil
    client.timescale = 1
    client:SetLaggedMovementValue(1)

    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "timescale", 1)
end

Command:Register({"ts", "timescale"}, function(client, args)
    if not TIMER:IsPractice(client) then
        TIMER:Print(client, "Timescale is only available in practice.")
        return
    end

    local scale = tonumber(args[1])
    if not scale or scale ~= scale or scale < 0.1 or scale > 2 then
        TIMER:Print(client, "Usage: !ts <0.1 to 2>. Use !ts 1 for normal speed.")
        return
    end

    -- Reset at the flag change, before a valid timer or checkpoint uses the scale.
    client:SetNWVarProxy("inPractice", ResetPracticeTimescale)
    client.practicetimescale = true
    client.timescale = scale
    client:SetLaggedMovementValue(scale)

    NETWORK:StartNetworkMessage(nil, "UpdateSingleVar", client, "timescale", scale)
    TIMER:Print(client, "Practice timescale set to " .. scale .. ".")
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

    UTIL:Print(client, "Notification", "You have " .. (client.ShowHud and "enabled" or "disabled") .. " your hud.") 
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

    local map = string.lower(table.concat(args, " "))

    -- Allow:
    -- !nominate asko
    -- !nominate bhop_asko
    if not string.StartWith(map, "bhop_") then 
        map = "bhop_" .. map
    end

    if MV and MV:MapExists(map) and MV:IsAvailable(map) then 
        MV:Nominate(client, map)
    else
        UTIL:Print(client, "Server", "This map does not exist, not added or not zoned. Please contact an ", SERVER, "administrator", color_white, " if you feel this is incorrect.")
    end
end, "Nominate a map or open the nomination menu.")

-----------------------------
--  Show/Hide Players
-----------------------------
Command:Register({"show", "hide", "showplayers", "hideplayers"}, function(client, args)
    local key = args.Key and string.lower(args.Key) or "" 

    if sub(key, 1, 4) == "show" then 
        client:ConCommand("bhop_showplayers 1")
        UTIL:Print(client, "Notification", "You can now see players!")
    elseif sub(key, 1, 4) == "hide" then 
        client:ConCommand("bhop_showplayers 0")
        UTIL:Print(client, "Notification", "All players are now hidden.")
    else
        UTIL:Print(client, "Notification", "Invalid command. Use !show or !hide")
    end
end, "Toggle bhop player visibility.")

-----------------------------
--  Toggle Spectator
-----------------------------
Command:Register({"showspec", "hidespec", "togglespec"}, function(client, args)
    client:ConCommand("bhop_hidespec_toggle")
    TIMER:Print(client, "Spectator hud visibility changed.")
end, "Toggles spec HUD visibility.")

-----------------------------
--  Toggle Chat visibility
-----------------------------
Command:Register({"chat", "togglechat", "hidechat", "showchat"}, function(client, args)
    TIMER:Print(client, "Chat visibility has been changed.")
end, "Toggles Chat HUD visibility.")

-----------------------------
--  Anticheats
-----------------------------
Command:Register({"acs", "anticheats", "showanticheats", "toggleanticheats", "toggleacs"}, function(client, args)
    local curVal = client:GetInfoNum("bhop_anticheats", 0) 
    local newVal = (curVal == 0) and 1 or 0

    client:ConCommand("bhop_anticheats " .. newVal)

    if newVal == 1 then 
        TIMER:Print(client, "Anticheats are now visible.")
    else
        TIMER:Print(client, "Anticheats are now hidden.")
    end
end, "Toggles anti-cheat visibility.")

-----------------------------
--  Gun Sounds
-----------------------------
Command:Register({"gunsounds", "shotsounds", "weaponsounds"}, function(client)
    client:ConCommand("_togglegunsounds")

	UTIL:Print(client, "Notification", "You have toggled gunsounds.")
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

Command:Register({"ihate!main"}, function(client)
    client.ihatemain = not client.ihatemain
    client:SetPData("jcs_ihatemain", client.ihatemain and "1" or "0")

    if client.ihatemain then
        TIMER:Print(client, "Automatic main mode enabled. !r and style commands return to main; !b selects bonus.")
    else
        TIMER:Print(client, "Default mode behaviour restored. Use !main to return to main.")
    end
end, "Toggle whether restart and style commands return to main mode.")

--------------------------------------------
-- Add a custom point point
--------------------------------------------
Command:Register({"setspawn", "spawnpoint", "ss", "spawn"}, function(client)
	if SETSPAWN:IsValidSpot(client) then 
		SETSPAWN:Set(client)
	else
		TIMER:Print(client, "You must be on the ground and not spectating!")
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
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "1"})
end, "Switch back to Normal mode.")

-----------------------------
-- Bonus Mode 1
-----------------------------
Command:Register({ "b", "bonus", "b1", "bonus1"}, function(client)
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "2"})
end, "Switch to Bonus 1 mode.")

-----------------------------
-- Bonus Mode 2
-----------------------------
Command:Register({"bonus2", "b2"}, function(client)
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "3"})
end, "Switch to Bonus 2 mode.")

-----------------------------
-- Bonus Mode 3
-----------------------------
Command:Register({"bonus3", "b3"}, function(client)
    Command:Style(client, {tostring(TIMER:GetStyle(client)), "4"})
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
    UTIL:Print(client, "Server", "There is ", Nof, TIMER:GetFormatted(GetGlobalFloat("timeleft", 0) - CurTime()), color_white, " remaining.") 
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
Command:Register({"tp", "tpto", "goto", "teleport", "tele"}, function(client, args)
    if not client:GetNWInt("inPractice", false) then 
        UTIL:Print(client, "Notification", "You must ", Nof, "disable", color_white, " your timer, use noclip to allow teleportation first.")
        return
    end

    if #args > 0 then 
        local searchTerm = string.lower(args[1])
        for _, p in pairs(player.GetAll()) do 
            if string.find(string.lower(p:Name()), searchTerm, 1, true) then 
                -- Block teleporting to yourself
                if p == client then 
                    UTIL:Print(client, "Notification", "You cannot teleport to yourself.")
                    return
                end

                client:SetPos(p:GetPos())
                client:SetEyeAngles(p:EyeAngles())
                client:SetLocalVelocity(Vector(0, 0, 0))
                UTIL:Print(client, "Notification", "You have been teleported to ", Nof, p:Name(), color_white, ".")
                return
            end
        end
        UTIL:Print(client, "Notification", "Could not find the player you are looking for " .. args[1])
    else
        UTIL:Print(client, "Notification", "Could not find the player you are looking for.")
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
        TIMER:Print(client, "You were teleported to ", TC, "Normal Start Zone", color_white, ".")
    else
        TIMER:Print(client, "No ", TC, "Normal Start Zone", color_white, " was found.")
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
        TIMER:Print(client, "You were teleported to ", TC, "Normal End Zone", color_white, ".")
    else
        TIMER:Print(client, "No ", TC, "Normal End Zone", color_white, " was found.")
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
        TIMER:Print(client, "You were teleported to ", TC, "Bonus 1 Start Zone", color_white, ".")
    else
        TIMER:Print(client, "No ", TC, "Bonus 1 Start Zone", color_white, " was found.")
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
        TIMER:Print(client, "You were teleported to ", TC, "Bonus 1 End Zone", color_white, ".")
    else
        TIMER:Print(client, "No ", TC, "Bonus 1 End Zone", color_white, " was found.")
    end
end, "Teleport to Bonus 1 End Zone.")

-----------------------------
-- Replay Save
-----------------------------
Command:Register({"replaysave", "saverun", "savereplay"}, function(client, args)
    if not Admin:CheckAccess(client, {access = "admin"}) then 
        return Admin:Print(client, "You don't have access to this command.")
    end

    if BOT and BOT.SaveData then
        BOT:SaveData(function(success)
            if not Iv(client) then return end
            Admin:Print(client, success and "Replays saved." or "Replay save failed. Please retry.")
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
    UTIL:Print(client, "Replay", "This command has been removed, please do !replay")
end, "Does nothing, renamed command to replay.")

-----------------------------
-- My Rank Command
-----------------------------
Command:Register({"myrank", "rankstats", "nextrank"}, function(client, args)
    PLAYER:GetRankData(client, function(rank)
        if not rank then return PLAYER:Print(client, "No rank data found.") end
        local placement, total, myPoints = rank.placement, #rank.leaderboard, rank.points
        -- Rank resolution
        local rankID, rankName, rankColor = TIMER:GetRankByPlacement(placement, total, myPoints)

        -- Figure out next progression placement or points
        local neededText = ""
        if placement <= 100 then
            if placement == 1 then
                neededText = " You are already the highest placement rank."
            else
                for i, data in ipairs(TIMER.PlacementRanks) do
                    local minP, maxP, rName, rCol = unpack(data)
                    if placement >= minP and placement <= maxP then
                        -- Instead of looking down the list we look up
                        local prevRank = TIMER.PlacementRanks[i - 1]
                        if prevRank then
                            neededText = " You need to reach placement " .. prevRank[2] .. " to become " .. prevRank[3] .. "."
                        end
                        break
                    end
                end
            end
        else
            for _, data in ipairs(TIMER.PointRanks) do
                local minPts, maxPts, rName, rCol = unpack(data)
                if myPoints >= minPts and myPoints < maxPts then
                    neededText = " Points needed for next rank are " .. (maxPts - myPoints) .. "."
                    break
                end
            end
        end

        -- Print
        UTIL:Print(client, "Timer", client:Name(), color_white, " is ranked ", rankColor, tostring(placement) .. "/" .. tostring(total), color_white, " with ", rankColor, string.Comma(myPoints), color_white, " points.", neededText)
    end)
end, "Displays My Rank Info.")

Command:Register({"rankline", "rankprogress", "next"}, function(client, args)
    PLAYER:GetRankData(client, function(rank)
        if not rank then return PLAYER:Print(client, "No rank data found.") end
        local line = PLAYER:BuildRankLine(client, rank.leaderboard, rank.placement, rank.points)
        PLAYER:Print(client, line)
    end)
end, "Shows your rank progression to next player.")

-----------------------------
-- LJ Stats Menu
-----------------------------
Command:Register({"lj", "ljstats"}, function(client, args)
    if not client.ljen then 
        client.ljen = true
        UTIL:Print(client, "Notification", "LJStats Enabled.")
    else
        client.ljen = false
        UTIL:Print(client, "Notification", "LJStats Disabled.")
    end
end, "Toggles to see LJ Stats.")

-----------------------------
-- Toggle Telefix
-----------------------------
Command:Register({"telefix", "tfix"}, function(client, args)
    if not client.TeleFix then client.TeleFix = {Enabled = true} end
    client.TeleFix.Enabled = not client.TeleFix.Enabled

    UTIL:Print(client, "Notification", "You have " .. (client.TeleFix.Enabled and "enabled" or "disabled") .. " telefix modifications.")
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
    UTIL:Print(client, "Notification", "This commmand has not added yet.")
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
         UTIL:Print(client, "Notification", "Invalid FOV value. Example !fov 120")
        return
    end

    if value > 179 then 
         UTIL:Print(client, "Notification", "FOV " .. value .. "° isn't possible. Max allowed is 179°.")
        return
    elseif value < 1 then 
         UTIL:Print(client, "Notification", "That’s way too low. Minimum FOV is 1°.")
        return
    end

    client:ConCommand("bhop_fov " .. value)
    UTIL:Print(client, "Notification", color_white, "Set your view FOV to ", Nof, tostring(value), "°.")
end, "Changes your fov.")

-----------------------------
-- Flip weapons
-----------------------------
Command:Register({"flip", "leftweapon", "leftwep", "lefty", "flipwep", "flipweapon"}, function(client)
    client.WeaponsFlipped = not client.WeaponsFlipped
    client:ConCommand("bhop_flipweapons " .. (client.WeaponsFlipped and "1" or "0")) 

    UTIL:Print(client, "Notification", "You have " .. (client.WeaponsFlipped and "flipped" or "unflipped") .. " your weapons.") 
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
        UTIL:Print(client, "Server", "Usage: !request <mapname>")
        return
    end

    -- Clean and lowercase mapname
    mapname = string.gsub(mapname, "%.bsp$", ""):lower()

    -- Check for proper prefix
    if not string.StartWith(mapname, "bhop_") then 
        if string.StartWith(mapname, "kz_") then 
            UTIL:Print(client, "Server", "This ain't a KZ server, try a proper bunny hop map") -- lolz
        else
            UTIL:Print(client, "Server", "Map name must start with 'bhop_' to be valid for this gamemode.")
        end
        return
    end

    -- Check if map already exists in /maps folder
    local files = file.Find("maps/*.bsp", "GAME")
    for _, v in ipairs(files) do 
        local cleaned = string.gsub(v, "%.bsp$", ""):lower()
        if cleaned == mapname then 
            UTIL:Print(client, "Server", "That map already exists on the server!")
            return
        end
    end

    -- SQL
    local steamid = client:SteamID() 
    local name = client:Name() 

    -- Duplicate request check
    local dupeCheck = fo("SELECT id FROM bhop_maprequest WHERE steamid = %s AND mapname = %s", SQLStr(steamid), SQLStr(mapname))

    SQL:Start(dupeCheck, function(results)
        if results and #results > 0 then 
            UTIL:Print(client, "Server", "You've already requested that map.")
            return
        end

        -- Insert the request
        local query = fo("INSERT INTO bhop_maprequest (steamid, name, mapname, requestdate) VALUES (%s, %s, %s, NOW())", SQLStr(steamid), SQLStr(name), SQLStr(mapname))

        SQL:Start(query, function()
            UTIL:Print(client, "Server", "Map request sent for: ", mapname)
        end)
    end)
end, "Request a map to add to the server.")

-----------------------------
-- Gamemode credits
-----------------------------
Command:Register({"about", "info", "credits", "author", "owner"}, function(client)
    local white = color_white
    local prefix = {white, "Gamemode by: "}

    local author1 = TIMER:Rainbow(Core.SecondAuthor or "Unknown")
    local author2 = TIMER:Rainbow(Core.Author or "Unknown")

    local msg = TIMER:ConcatTables(prefix, author1)
    msg = TIMER:ConcatTables(msg, {white, " Edited by "})
    msg = TIMER:ConcatTables(msg, author2)

    UTIL:Print(client, "Notification", unpack(msg))
    UI:SendToClient(client, "credits")
end, "Opens the gamemode menu credits.")

-----------------------------
-- Gamemode Version
-----------------------------
Command:Register({"version", "gmver", "v"}, function(client)
	 UTIL:Print(client, "Notification", "Gamemode is running Version: ", tonumber(Core.Version))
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
    local mode, style = TIMER:GetMode(client), TIMER:GetStyle(client)
    local mapCache = TIMER.FinishCache and TIMER.FinishCache[mapName]
    local finish = mapCache and mapCache[style] and mapCache[style][mode]
    local record = finish and finish.timesByUID and finish.timesByUID[client:SteamID()]
    local wr = finish and finish.wr
    local tier = TIMER:GetMapTier(mapName)

    if tier == TIMER.KZTier then
        TIMER:Print(client, color_white, "Map ", TC, mapName, color_white, " is KZ and awards no map points.")
        return
    end

    if not record or not wr or wr <= 0 then
        TIMER:Print(client, color_white, "No points awarded yet on ", TC, mapName, color_white, " (Tier ", TC, tostring(tier), color_white, ")")
        return
    end

    local totalPlayers = finish.totalPlayers or table.Count(finish.timesByUID or {})
    local points, breakdown = PLAYER:CalculateMapPoints(tier, wr, record, totalPlayers, finish.owner == client:SteamID(), true)
    TIMER:Print(client, color_white, "Your map points on ", TC, mapName, color_white, " are ", TC, tostring(points), color_white, ".")
    TIMER:PrintPointBreakdown(client, breakdown)
end, "Show map details and points you got.")

-----------------------------
-- Map Maps Command
-----------------------------
Command:Register({"plays", "playcount", "timesplayed", "howoften", "overplayed"}, function(client, args)
    local mapName = args[1] or game.GetMap() 
    local mapData = MV:GetMapData(mapName) 
    local plays = mapData.plays or 0 

    GSV:Print(client, Nof, mapName, color_white, " has ", Nof, tostring(plays), color_white, " plays.")
end, "Show map plays count.")

-----------------------------
-- Is SteamID?
-----------------------------
local function IsSteamID(str)
    if not isstring(str) then return false end
    return string.match(str, "^STEAM_%d:%d:%d+$") ~= nil or string.match(str, "^%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d$") ~= nil
end

-----------------------------
-- Parse Style
-----------------------------
local function ParseStyle(input)
    local style = tonumber(input)
    if style then return style end

    style = TIMER:GetStyleID(input)
    return style
end

-----------------------------
-- Remove Time Command
-----------------------------
Command:Register({"removetime"}, function(client, args)
    local defaultAccess = "admin"

    if not Admin:CheckAccess(client, {access = defaultAccess}) then 
        return Admin:Print(client, "You don't have access to this command.")
    end

    local target = string.upper(args[1] or "")
    local styleArg = args[2]
    local mode = tonumber(args[3])

    if target == "" or not styleArg or not mode then 
        return TIMER:Print(client, "Usage: !removetime <steamid> <style> <mode>")
    end

    local style = ParseStyle(styleArg)

    if not style then 
        return TIMER:Print(client, "Invalid style.")
    end

    local query = fo([[DELETE FROM bhop_times WHERE uid = %s AND style = %d AND mode = %d AND map = %s]], SQL:Escape(target), style, mode, SQL:Escape(game.GetMap()))

    SQL:Start(query, function(res)
        local key = target .. "_" .. game.GetMap() .. "_" .. style .. "_" .. mode
        if TIMER.PendingRecords then TIMER.PendingRecords[key] = nil end

        TIMER:BuildFinishCache(function()
            TIMER:BuildGlobalRankCache()
            TIMER:UpdateWRs(player.GetHumans())
        end)
        TIMER:BuildGlobalWRCache()

        TIMER:Print(client, "Removed time for ", target, " style ", tostring(style), " mode ", tostring(mode))
    end)
end)

-----------------------------
-- Remove Bot Replay Command
-----------------------------
Command:Register({"removebot"}, function(client, args)
    local defaultAccess = "admin"

    if not Admin:CheckAccess(client, {access = defaultAccess}) then
        return Admin:Print(client, "You don't have access to this command.")
    end

    local target = string.upper(args[1] or "")
    local styleArg = args[2]
    local mode = tonumber(args[3])

    if target == "" or not styleArg or not mode then
        return TIMER:Print(client, "Usage: !removebot <steamid> <style> <mode>")
    end

    -- Trim accidental quotes
    target = string.Trim(target, [["]])

    local style = ParseStyle(styleArg)

    if not style then 
        return TIMER:Print(client, "Invalid style.")
    end

    if not IsSteamID(target) then 
        return TIMER:Print(client, "Invalid SteamID.")
    end

    local query = fo([[DELETE FROM bhop_replays WHERE steam = %s AND style = %d AND mode = %d AND map = %s]], SQL:Escape(target), style, mode, SQL:Escape(game.GetMap()))

    SQL:Start(query, function()
        TIMER:Print(client, "Removed replay for ", target, " style ", tostring(style), " mode ", tostring(mode))
    end)
end, "Remove replay bot.")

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
		TIMER:Print(client, "Not enough arguments specified. (!noclipspeed <walk/shift/duck> <speed>)")
		return
	end

	-- Invalid type
	if not table.HasValue({"walk", "shift", "duck"}, string.lower(ty)) then 
		TIMER:Print(client, "Incorrect type. (Types: walk/shift/duck)")
		return
	end

	-- Incorrect speed
	local speed = tonumber(spd)
	if not speed or speed < 0 or speed > 3500 then 
		TIMER:Print(client, "Incorrect speed, enter a value from 0-3500.")
		return
	end

	-- Set
	client:SetNWInt("noclip" .. string.lower(ty), speed) 

	-- Inform 
	TIMER:Print(client, "Noclip type " .. ty .. " speed changed to " .. speed)
end)

-----------------------------
-- Spectate Command
-----------------------------
Command:Register({"spectate", "spec", "watch", "view"}, function(client, args)
	local name = args[1] and string.lower(args[1])
	local alive = TIMER.GetAlive and TIMER:GetAlive() or player.GetAll()

	-- They typed a name go spectate target
	if name then 
		for _, p in ipairs(alive) do 
			if string.find(string.lower(p:Name()), name, 1, true) then 
				local steamID = p:IsBot() and "NULL" or p:SteamID()

				if not client.Spectating then 
					client.Spectating = true
					client:SetNWInt("Spectating", 1)

					GAMEMODE:PlayerSpawnAsSpectator(client)
				end

				TIMER:NewById(client, steamID, nil, p:Name())
				TIMER:Checks(client)
				return
			end
		end

		return UTIL:Print(client, "Notification", "Couldn't find player or bot matching " .. args[1])
	end

	-- No args
	if client.Spectating then 
        if TIMER:IsSegmentedMode(client) then 
            client.segmentAwaitingResume = true
		end

		-- Leave spec mode
		Command:Restart(client)

		client.Spectating = false
		client:SetNWInt("Spectating", 0)
	else
		-- Enter spec mode
		client.Spectating = true
		client:SetNWInt("Spectating", 1)

		GAMEMODE:PlayerSpawnAsSpectator(client)
		TIMER:ToggleSpectate(client)
        TIMER:FixSpectators(client)
		TIMER:Checks(client)
	end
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
concommand.Add("bhop_checkpoint_tele", function(client) Checkpoints:Teleport(client) end)
concommand.Add("bhop_checkpoint_next", function(client) Checkpoints:Next(client) end)
concommand.Add("bhop_checkpoint_prev", function(client) Checkpoints:Previous(client) end)
concommand.Add("bhop_checkpoint_del", function(client) Checkpoints:Delete(client) end)
concommand.Add("bhop_checkpoint_reset", function(client) Checkpoints:Reset(client) end)
