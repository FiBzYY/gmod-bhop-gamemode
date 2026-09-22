--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa edited by fibzy

		file: cl_init.lua
		desc: client files and client player spawn setup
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
LoadFolder("essential/movement", {"sh_strafing.lua" })
LoadModulesFromFolder("settings", {"sh_settings.lua"})
Load("essential/zones/cl_zoneeditor.lua")

-- Theme definitions and UI helpers must exist before panels register.
LoadFolder("userinterface", {"cl_settings.lua", "cl_themes.lua", "cl_theme.lua", "cl_ui.lua", "cl_hud.lua", "cl_menu.lua"})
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
local setting_fov = CreateClientConVar("bhop_fov", "0", true, false, "Allow for cutsom FOV higher then the game can allow.")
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
local setting_absolutesens = CreateClientConVar("bhop_absolutesens", "1", true, false, "Keep StrafesNET angular sensitivity independent of FOV.", 0, 1)
local setting_vsensmul = CreateClientConVar("bhop_vsensmul", "1", true, false, "StrafesNET pitch sensitivity multiplier.", 0)
local setting_inputdebug = CreateClientConVar("bhop_input_debug", "0", false, false, "Report mouse callback timing once per second.", 0, 1)
local setting_inputtrace = CreateClientConVar("bhop_input_trace", "0", false, false, "Trace four numbered commands per input debug report.", 0, 1)

local fovDesired = GetConVar("fov_desired")

-- Cache
local ba, oldbts = bit.band, {}
local IN_ATTACK, TEAM_SPECTATOR = IN_ATTACK, TEAM_SPECTATOR
local lp, hook_Add, Vector = LocalPlayer, hook.Add, Vector
local pairs, ipairs = pairs, ipairs
local table_insert, string_find, string_lower = table.insert, string.find, string.lower

local Iv, ma, ft, tonumber, clamp, ct = IsValid, math.abs, FrameTime, tonumber, math.Clamp, CurTime
local blue, white, teamcolour, speccolur, spacingcolour = Color(0, 200, 200), color_white, Color(30, 160, 40), Color(189, 195, 199), Color(200, 200, 200)
local hexCache, nameCache = {}, {}

local playerSize, RUST_NEAR_Z = 1.03125, 6.4
local viewTrace = {mins = Vector(-2, -2, -2), maxs = Vector(2, 2, 2), mask = MASK_SOLID}
local TraceHull = util.TraceHull

local MovementType = Core.MovementType

-----------------------------
--  Remove default messages
-----------------------------
function GM:ChatText(ind, name, text, id)
	if id == "joinleave" then return true end 
end

-- Keep the base driving/player-class command overrides disabled.
function GM:CreateMove(cmd)
end

local m_pitch = GetConVar("m_pitch")
local NormalizeAngle, AngleDifference = math.NormalizeAngle, math.AngleDifference
local tan, rad = math.tan, math.rad
local MOUSE_SCALE = math.deg(1 / 128) * 0.06
local inputState = {samples = {}}
local inputDebug

local function RecordInput(cmd, x, y, ang, time)
    if not setting_inputdebug:GetBool() or not inputDebug then return end

    local now, frame = SysTime(), FrameNumber()
    local data = inputDebug
    local trace, sample
    if setting_inputtrace:GetBool() then
        sample = {time = now, game = CurTime(), unpredicted = time}
    end

    if data.pending then
        data.pending.following = now
        data.pending = nil
    end

    if sample and cmd:CommandNumber() ~= 0 and #data.trace < 4 then
        trace = {
            command = cmd:CommandNumber(), tick = cmd:TickCount(), frame = frame,
            time = now, game = sample.game, unpredicted = sample.unpredicted,
            enginetick = engine.TickCount(), interval = engine.TickInterval(),
            previous = data.time, x = x, y = y, yaw = ang[2]
        }
        data.trace[#data.trace + 1] = trace
        data.pending = trace
    end

    if data.time then
        local gap = (now - data.time) * 1000
        data.gapmin = data.gapmin and math.min(data.gapmin, gap) or gap
        data.gapmax = data.gapmax and math.max(data.gapmax, gap) or gap
        data.gapsum = data.gapsum + gap
        data.gaps = data.gaps + 1
    end

    data.calls = data.calls + 1
    if x == 0 and y == 0 then data.zero = data.zero + 1 end
    if frame == data.frame then data.sameframe = data.sameframe + 1 end
    if cmd:CommandNumber() == 0 then data.cmdzero = data.cmdzero + 1 end

    data.time, data.frame = now, frame
    data.x, data.y = x, y
    data.command, data.tick = cmd:CommandNumber(), cmd:TickCount()
    return trace, sample
end

local function TraceSample(trace, sample, input, rebased)
    if not sample then return end

    local data = inputDebug
    local samples = data.samples
    local last = samples[#samples]
    if rebased or (last and sample.unpredicted < last.unpredicted) then
        samples = {}
        data.samples = samples
        last = nil
    end

    sample.pitch, sample.yaw = input.pitch, input.yaw
    if last and last.unpredicted == sample.unpredicted then
        samples[#samples] = sample
    else
        samples[#samples + 1] = sample
    end

    while #samples > 2 and samples[2].unpredicted < sample.unpredicted - engine.TickInterval() * 4 do
        table.remove(samples, 1)
    end

    if not trace then return end

    trace.latest, trace.rebased = NormalizeAngle(input.yaw), rebased
    -- Independently check the tick sample against the yaw written to the command.
    trace.target = trace.tick * trace.interval
    trace.coverage = "outside-history"
    if trace.tick == 0 then
        trace.coverage = "no-command-tick"
        return
    end

    for i = 2, #samples do
        local a, b = samples[i - 1], samples[i]
        if a.unpredicted <= trace.target and trace.target <= b.unpredicted and a.unpredicted < b.unpredicted then
            local fraction = (trace.target - a.unpredicted) / (b.unpredicted - a.unpredicted)
            trace.coverage = "bracketed"
            trace.a, trace.b, trace.fraction = a, b, fraction
            trace.targetsys = a.time + (b.time - a.time) * fraction
            trace.targetyaw = NormalizeAngle(a.yaw + (b.yaw - a.yaw) * fraction)
            return
        end
    end
end

local function TraceCommand(event, cmd)
    if not setting_inputdebug:GetBool() or not setting_inputtrace:GetBool() or not inputDebug then return end

    local number = cmd:CommandNumber()
    if number == 0 then return end

    for _, trace in ipairs(inputDebug.trace) do
        -- Keep the first observation; prediction may revisit a command.
        if trace.command == number and not trace[event] then
            trace[event] = SysTime()
            trace[event .. "yaw"] = cmd:GetViewAngles()[2]
            trace[event .. "game"] = CurTime()
            trace[event .. "unpredicted"] = UnPredictedCurTime()
            return trace
        end
    end
end

hook_Add("CreateMove", "MovementInputTrace", function(cmd)
    TraceCommand("create", cmd)
end)

hook_Add("SetupMove", "MovementInputTrace", function(client, data, cmd)
    if client ~= lp() or not inputDebug then return end

    -- Match one prediction pass, clearing the pending record even on repeated commands.
    inputDebug.movement = nil
    local trace = TraceCommand("move", cmd)
    if not trace or MovementType ~= 3 then return end

    trace.beforevelocity = data:GetVelocity()
    inputDebug.movement = trace
end)

hook_Add("Move", "MovementInputTrace", function(client, data)
    if client ~= lp() or not inputDebug then return end
    local trace = inputDebug.movement
    if not trace or trace.steporigin then return end

    -- SetupMove has applied the strafe; engine position integration follows Move.
    trace.steporigin = data:GetOrigin()
    trace.stepvelocity = data:GetVelocity()
    trace.stepgame = CurTime()
    trace.stepdt = FrameTime() * client:GetLaggedMovementValue()
    trace.stepair = client:GetMoveType() == MOVETYPE_WALK and not client:IsOnGround() and client:WaterLevel() == 0
end)

hook_Add("FinishMove", "MovementInputTrace", function(client, data)
    if client ~= lp() or not inputDebug then return end
    local trace = inputDebug.movement
    inputDebug.movement = nil
    if not trace or not trace.steporigin then return end

    trace.finishorigin = data:GetOrigin()
    trace.finishvelocity = data:GetVelocity()
    trace.finishair = client:GetMoveType() == MOVETYPE_WALK and not client:IsOnGround() and client:WaterLevel() == 0
end)

local function TraceTime(time)
    return time and string.format("%.6f", time) or "missing"
end

hook_Add("Think", "MovementInputDebug", function()
    if not setting_inputdebug:GetBool() then
        inputDebug = nil
        return
    end

    local now, frame = SysTime(), FrameNumber()
    local data = inputDebug
    if data and now - data.start < 1 then return end

    if data then
        print(string.format("[input] window=%.3fs frames=%d calls=%d zero=%d sameframe=%d cmd0=%d tick_ms=%.3f",
            now - data.start, frame - data.startframe, data.calls, data.zero,
            data.sameframe, data.cmdzero, engine.TickInterval() * 1000))

        if data.calls > 0 then
            print(string.format("[input] gap_ms min/avg/max=%.3f/%.3f/%.3f last: t=%.6f age_ms=%.3f frame=%d cmd=%d tick=%d x=%.3f y=%.3f",
                data.gapmin or 0, data.gaps > 0 and data.gapsum / data.gaps or 0, data.gapmax or 0,
                data.time, (now - data.time) * 1000, data.frame, data.command, data.tick, data.x, data.y))
        end

        for _, trace in ipairs(data.trace) do
            print(string.format("[input trace] cmd=%d tick=%d frame=%d previous=%s mouse=%s following=%s create=%s move_first=%s curtime=%.6f x=%.3f y=%.3f",
                trace.command, trace.tick, trace.frame, TraceTime(trace.previous), TraceTime(trace.time),
                TraceTime(trace.following), TraceTime(trace.create), TraceTime(trace.move), trace.game, trace.x, trace.y))
            print(string.format("[input trace] yaw incoming=%s sampled=%s written=%s create=%s move=%s",
                TraceTime(trace.yaw), TraceTime(trace.sampled), TraceTime(trace.out), TraceTime(trace.createyaw), TraceTime(trace.moveyaw)))
            if trace.activetick then
                print(string.format("[input active] cmd=%d tick=%d target=%s mode=%s count=%d oldest=%s newest=%s",
                    trace.command, trace.activetick, TraceTime(trace.activetarget), trace.mode, trace.count,
                    TraceTime(trace.oldest), TraceTime(trace.newest)))
                print(string.format("[input active] m0=%s m1=%s fraction=%s result_time=%s yaw0=%s yaw1=%s",
                    TraceTime(trace.m0), TraceTime(trace.m1), TraceTime(trace.activefraction), TraceTime(trace.resulttime),
                    TraceTime(trace.yaw0), TraceTime(trace.yaw1)))
            end
            print(string.format("[input target] cmd=%d ticktime=%s engine_tick=%d input_game=%s input_unpredicted=%s move_game=%s move_unpredicted=%s coverage=%s rebased=%s",
                trace.command, TraceTime(trace.target), trace.enginetick, TraceTime(trace.game), TraceTime(trace.unpredicted),
                TraceTime(trace.movegame), TraceTime(trace.moveunpredicted), trace.coverage or "inactive", tostring(trace.rebased)))
            if trace.a then
                print(string.format("[input target] a_unpredicted=%s b_unpredicted=%s a_sys=%s b_sys=%s fraction=%.6f target_sys=%s age_ms=%.3f span_ms=%.3f yaw_sample=%s yaw_latest=%s",
                    TraceTime(trace.a.unpredicted), TraceTime(trace.b.unpredicted), TraceTime(trace.a.time), TraceTime(trace.b.time),
                    trace.fraction, TraceTime(trace.targetsys), (trace.time - trace.targetsys) * 1000,
                    (trace.b.time - trace.a.time) * 1000,
                    TraceTime(trace.targetyaw), TraceTime(trace.latest)))
            end
            if trace.finishorigin then
                -- Horizontal displacement avoids gravity; collisions/boosters can still affect it.
                local dx = trace.finishorigin[1] - trace.steporigin[1]
                local dy = trace.finishorigin[2] - trace.steporigin[2]
                local before, applied, dt = trace.beforevelocity, trace.stepvelocity, trace.stepdt
                local oldX, oldY = dx - before[1] * dt, dy - before[2] * dt
                local newX, newY = dx - applied[1] * dt, dy - applied[2] * dt
                local target = trace.activetarget or trace.target
                print(string.format("[input physics] cmd=%d target=%s step_game=%s dt_ms=%.3f clock_gap_ms=%s air=%s",
                    trace.command, TraceTime(target), TraceTime(trace.stepgame), dt * 1000,
                    TraceTime(target and (trace.stepgame - target) * 1000), tostring(trace.stepair and trace.finishair)))
                print(string.format("[input physics] delta_xy=(%.6f,%.6f) before_xy=(%.6f,%.6f) applied_xy=(%.6f,%.6f) final_xy=(%.6f,%.6f) old_error=%.6f new_error=%.6f",
                    dx, dy, before[1], before[2], applied[1], applied[2], trace.finishvelocity[1], trace.finishvelocity[2],
                    math.sqrt(oldX * oldX + oldY * oldY), math.sqrt(newX * newX + newY * newY)))
            end
            if trace.view then
                print(string.format("[input view] cmd=%d sys=%s game=%s unpredicted=%s yaw_view=%s yaw_latest=%s yaw_command=%s",
                    trace.command, TraceTime(trace.view), TraceTime(trace.viewgame), TraceTime(trace.viewunpredicted),
                    TraceTime(trace.viewyaw), TraceTime(trace.viewlatest), TraceTime(trace.viewcommand)))
            end
        end
    end

    -- Report from Think so a complete absence of mouse callbacks is visible too.
    inputDebug = {
        start = now, startframe = frame, calls = 0, zero = 0, sameframe = 0, cmdzero = 0,
        gapsum = 0, gaps = 0, time = data and data.time, frame = data and data.frame, trace = {},
        samples = setting_inputtrace:GetBool() and data and data.samples or {}
    }
end)

local function GetRobloxFOV()
    local fov = setting_fov:GetFloat()
    if fov <= 0 then fov = fovDesired:GetFloat() end

    return clamp(fov, 1, 120)
end

local function UseInputDelay(client)
    return MovementType == 3 and Iv(client) and client:Alive() and client:GetObserverMode() == OBS_MODE_NONE and GetViewEntity() == client and not settings_viewthird:GetBool()
end

local function SampleInput(samples, time)
    local count = #samples
    if count == 0 then return nil, nil, nil, nil, "empty" end

    -- Read timestamped mouse inputs without changing them or extrapolating.
    local a = samples[1]
    if time < a.time then return a, a, nil, nil, "oldest" end
    if time == a.time then return a, a, a, 0, "exact" end

    for i = 2, count do
        local b = samples[i]
        if time <= b.time then
            local frac = (time - a.time) / (b.time - a.time)
            return {
                time = time,
                pitch = a.pitch + (b.pitch - a.pitch) * frac,
                yaw = a.yaw + (b.yaw - a.yaw) * frac
            }, a, b, frac, "bracketed"
        end
        a = b
    end

    return a, a, nil, nil, "latest"
end

-----------------------------
-- GM:InputMouseApply
-----------------------------
function GM:InputMouseApply(cmd, x, y, ang)
    local now = UnPredictedCurTime()
    local trace, sample = RecordInput(cmd, x, y, ang, now)

    if not UseInputDelay(lp()) then
        if inputState.current then inputState = {samples = {}} end
        return
    end

    -- Rebase after an external angle change, such as a restart or teleport.
    local rebased = inputState.commandYaw == nil or AngleDifference(ang[2], inputState.commandYaw) ~= 0
    if rebased then
        inputState = {samples = {}}
    end

    -- Source already scales x/y by sensitivity; 1.2 matches the old 0.06 with bhop sensitivity 1.2.
    local scale = MOUSE_SCALE
    if not setting_absolutesens:GetBool() then
        -- FOV slope is tan(FOV / 2); normal view uses Zoom = 1.
        scale = scale * tan(rad(GetRobloxFOV() - 10) * 0.5)
    end

    local pitchScale = scale * setting_vsensmul:GetFloat()
    if m_pitch:GetFloat() < 0 then pitchScale = -pitchScale end

    -- Each record is the mouse orientation at an explicit input timestamp.
    local previous = inputState.current
    local current = {
        time = now,
        pitch = clamp(ang[1] + y * pitchScale, -80, 80),
        yaw = (previous and previous.yaw or ang[2]) - x * scale
    }

    inputState.current = current
    TraceSample(trace, sample, current, rebased)

    -- Keep yaw unwrapped so interpolation can cross +/-180 without reversing.
    local samples = inputState.samples
    local last = samples[#samples]
    if last and now < last.time then
        samples = {}
        inputState.samples = samples
        last = nil
    end

    if last and last.time == now then
        samples[#samples] = current
    else
        samples[#samples + 1] = current
    end

    -- Bound retained history even when only frame callbacks are arriving.
    local interval = engine.TickInterval()
    while #samples > 2 and samples[2].time < now - interval * 4 do
        table.remove(samples, 1)
    end

    -- Frame callbacks accumulate live mouse yaw; movement keeps the last tick yaw.
    local yaw = inputState.commandYaw or current.yaw
    local tick = cmd:TickCount()
    if trace then
        trace.activetick, trace.mode = tick, "held"
        trace.count = #samples
        trace.oldest, trace.newest = samples[1].time, samples[#samples].time
    end

    if cmd:CommandNumber() ~= 0 and tick > 0 then
        local target = tick * interval
        local sampled, a, b, fraction, mode = SampleInput(samples, target)
        if sampled then yaw = sampled.yaw end
        if trace then
            -- Report the actual lookup, separately from the diagnostic history.
            trace.activetarget, trace.mode, trace.activefraction = target, mode, fraction
            trace.resulttime = sampled and sampled.time
            trace.m0, trace.m1 = a and a.time, b and b.time
            trace.yaw0, trace.yaw1 = a and NormalizeAngle(a.yaw), b and NormalizeAngle(b.yaw)
        end
    end

    ang[1] = current.pitch
    ang[2] = NormalizeAngle(yaw)
    ang[3] = 0
    cmd:SetViewAngles(ang)

    -- Read back the stored angle so float conversion does not look like a reset.
    inputState.commandYaw = cmd:GetViewAngles()[2]

    if trace then
        trace.sampled, trace.out = NormalizeAngle(yaw), inputState.commandYaw
    end
    return true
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
    local vecZ = Vector(-1, 0, 0)
	local VIPTag = client:GetNWString("VIPTag", "")
	local VIPTagColor = client:GetNWVector("VIPTagColor", vecZ)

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
			local placement, rankName, rankColor = TIMER:GetRank(client, style, mode)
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

    -- Custom VIP Chat Text
	if VIP:IsTier(client, 1, 2) then 
		local chatStart = client:GetNWVector("VIPChatS", vecZ)
		local chatEnd = client:GetNWVector("VIPChatE", vecZ)
		local flatChat = client:GetNWVector("VIPChat", vecZ)

		if chatStart[1] >= 0 and chatEnd[1] >= 0 then 
			tab = UTIL:GenerateGradient(tab, text, client, "VIPChatS", "VIPChatE")
		elseif flatChat[1] >= 0 then 
			table_insert(tab, UTIL:VectorToColor(flatChat))
			table_insert(tab, text)
		else
			table_insert(tab, color_white)
			table_insert(tab, text)
		end
	else 
		table_insert(tab, color_white)
		table_insert(tab, text)
	end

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

	local newAngles = angles
	local drawclient = false
    local sourceFov = fovDesired:GetInt()

    -- StrafesNET View
    if MovementType == 3 then
        -- Roblox FOV to source - 10 so you get about your source FOV
        fov = RobloxFOVToSourceFOV(GetRobloxFOV() - 10)

        if UseInputDelay(client) then
            -- Display the latest mouse yaw while commands use historical yaw.
            local yaw = angles[2]
            if inputState.commandYaw ~= nil then
                yaw = NormalizeAngle(yaw + AngleDifference(inputState.current.yaw, inputState.commandYaw))
            end

            angles = Angle(clamp(angles[1], -80, 80), yaw, angles[3])
            newAngles = angles

            if setting_inputdebug:GetBool() and setting_inputtrace:GetBool() and inputDebug then
                for _, trace in ipairs(inputDebug.trace) do
                    -- First view after the observed movement call, not a simulation timestamp.
                    if trace.move and not trace.view then
                        trace.view, trace.viewgame, trace.viewunpredicted = SysTime(), CurTime(), UnPredictedCurTime()
                        trace.viewyaw = yaw
                        trace.viewlatest = inputState.current and NormalizeAngle(inputState.current.yaw)
                        trace.viewcommand = inputState.commandYaw
                    end
                end
            end

            -- StrafesNET scale: 0.5 studs ~= 5.5 Source units.
            local distance = 5.5
            pos = pos - angles:Forward() * distance
        else
            if inputState.current then inputState = {samples = {}} end
        end
    else
        if inputState.current then inputState = {samples = {}} end
        fov = sourceFov < 100 and sourceFov or (customFov > 0 and customFov or fov)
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
    if client:GetModelScale() == playerSize then return end

    client:SetModelScale(playerSize)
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
local function WeaponSpammer(client, cmd)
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

    -- Sample physical keys before nulls resolves the command.
    TrackKeyTiming(client, cmd)

    if cmd:CommandNumber() == 0 or cmd:TickCount() == 0 then return end

    if client:GetMoveType() == MOVETYPE_NOCLIP then return end 

    -- Resolve both axes before the gauge and trainers read the buttons.
    Movement:Nulls(client, cmd)

    -- Data
	local vel = client:GetVelocity()
	local vel2d = vel:Length2D()
    local ang = cmd:GetViewAngles()[2]

    -- Spammer
    WeaponSpammer(client, cmd)

    -- Perf Printer
    PerfPrinter(client, cmd)

    -- Offsets
    TrackOffset(client, cmd)

    -- Showkeys
    TrackKeys(client, cmd)

    -- Gap
    GapTracker(client, cmd)

    -- Edge Helper
    EdgeHelper(client, cmd)

    -- Landing Prediction
    LandingPrediction(client, cmd)

    -- Deadzone input family
    TrackDeadzones(client, cmd)

    -- Peak height
    PeakHeight(client, cmd)

    -- Roblox
    RobloxGaugeMeter(client, cmd, vel, vel2d)

    -- MMod
    MModStrafeTrainer(client, cmd, vel, vel2d, ang)

    -- justa
	StrafeTrainer(client, cmd, vel, vel2d, ang)
end

------------------------------------------
--  GM:PostDrawTranslucentRenderables
------------------------------------------
function GM:PostDrawTranslucentRenderables(depth, skybox)
    -- Draw Edit Zones
    ZEditZones()

    -- Draw Gap
    Gap:DrawGap()

    -- Draw Edge Helper
    DrawEdgeHelper()

    -- Draw Landing
    DrawLanding()

    -- Draw Deadzones
    DrawDeadzones(depth, skybox)

    -- Draw Replay Path
    PATH:DrawReplayPath()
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
