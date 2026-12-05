--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: userinterface/cl_hud.lua
		desc: displays timer huds with diffent types.
---------------------------------------------------------------------------]]

-----------------------------
-- Cvars
-----------------------------
local setting_hud = CreateClientConVar("bhop_hud", "1", true, false, "Shows the timer hud UI.")
local setting_defaultcrosshair = CreateClientConVar("bhop_default_crosshair", "0", true, false, "Shows the default game crosshair.", 0, 1)
local setting_momssj = CreateClientConVar("bhop_jhudmom", "0", true, false, "Shows Momentum hud type.")
local setting_kawaiijhud = CreateClientConVar("bhop_kawaiijhud", "0", true, false, "Shows Kawaii Clan hud type.")
local setting_timediff = CreateClientConVar("bhop_timediff", "1", true, false, "Shows the timer differece hud based on WR time.")
local setting_syncmode = CreateClientConVar("bhop_strafesync_mode", "0", true, false, "Controls strafe trainer types", 0, 4)
local setting_dynamicsync = CreateClientConVar("bhop_strafesync_dynamic", "0", true, false, "Shows the strafe sync dynamic mode.")
local setting_flipsync = CreateClientConVar("bhop_strafesync_flip", "0", true, false, "Flips the strafe sync display based direction of keys.")
local setting_gaincolsync = CreateClientConVar("bhop_strafesync_gaincolor", "0", true, false, "Shows strafe sync with gain colors.")
local setting_offsets = CreateClientConVar("bhop_offsets", "0", true, false, "Shows the offset hud.")
local settings_jumptrackerdisplay = CreateClientConVar("bhop_perfprinter_hud", "0", true, false, "Toggle the Jump Tracker HUD for scrolling")
local setting_fjthud = CreateClientConVar("bhop_fjthud", "0", true, false, "Shows the first jump tick hud.")
local setting_targetid = CreateClientConVar("bhop_targetids", "0", true, false, "Shows player names while looking at them.")
local setting_trys = CreateClientConVar("bhop_tryshud", "0", true, false, "Shows max trys count hud.")
local settings_landingfixhud = CreateClientConVar("bhop_landfixhud", "0", true, false, "LandFix hud.")
local setting_hiterrormeter = CreateClientConVar("bhop_hiterrormeter", "0", true, false, "Shows the early and late key press timing meter.")
local setting_robloxgauge = CreateClientConVar("bhop_gauge", "0", true, false, "Shows the roblox gauge. If it’s in the blue ur strafing too slow and red is too fast. Keep it in the middle as best as you can.")

-----------------------------
-- Cache locals
-----------------------------
local lp, ct, tbl = LocalPlayer, CurTime, table.insert
local timer_Simple, Color = timer.Simple, Color
local clamp, len = math.Clamp, string.len
local ipairs, type, find = ipairs, type, string.find
local abs, ceil, mx = math.abs, math.ceil, math.max
local fl, fo = math.floor, string.format
local syncOffset, syncGain, maxSegmentWidth, BUFFER = 0, 10, 0.25, 10
local shadow, col1 = Color(25, 25, 25), Color(142, 42, 42)
local fb, ik, lp = bit.band, input.IsKeyDown, LocalPlayer
local BOOST_COOLDOWN = 1

local cos, sin, rad = math.cos, math.sin, math.rad

local lastCheck, clients = ct()
local ts = TEAM_SPECTATOR
local Styles = {}

local duration_cvar = CreateClientConVar("bhop_ssj_fadeduration", 1.5, true, false, "Controls how long in seconds pass before SSJHud fades", 0, 10)
cvars.AddChangeCallback("bhop_ssj_fadeduration", function(cvar, old, new)
	duration = tonumber(new)
end)

-- Fading
alphaST = 0
local durationmom, last_jump, duration, alpha, durationst = 1.5, 0, duration_cvar:GetFloat(), 255, 1.5
local jumpMsg, jumpCol = "", color_white

-----------------------------
-- HUD funcs
-----------------------------
local DrawText, DrawRect, DrawOutlinedRect, draw_RoundedBox, ScissorRect = draw.SimpleText, surface.DrawRect, surface.DrawOutlinedRect, draw.RoundedBox, render.SetScissorRect
local SetDrawColor, GetTextSize = surface.SetDrawColor, surface.GetTextSize
local ScrW, ScrH = ScrW, ScrH

-- Neat :)
HUD = {}
HUD.Ids = {"Counter Strike: Source", "Flow Network", "Momentum", "Simple"}

-- Bar Hit Data
local BarHitMeterData = {
	JudgementLineThickness = 5,
	MinValue = 1,
	MaxValue = 8,
	Precision = 0.1,
	judgement_line_width = 20,
	max_concurrent_judgements = 50,
	centre_marker_size = 12,
	BaseBGThickness = 5,
	maxHitWindow = 100,
	floatingAverage = 0,
	averageStart = 0,
	averageTarget = 0,
	averageMoveStart = 0,
	judgements = {},
	judgementIndex = 1,
	judgementCount = 0,
	iconSize = 24
}

-- Bar Hit Fade
local BarHitMeterFadeIn = 0.1
local BarHitMeterFadeOut = 5
local BarHitMeterAlpha = 153
local BarHitMeterArrowMoveDuration = 0.8

-- Bar Hit Colours
local BarHitMeterBackground = Color(18, 18, 22, 220)
local BarHitMeterOutline = Color(7, 7, 9, 240)
local BarHitMeterOuter = Color(235, 175, 65, 235)
local BarHitMeterMiddle = Color(0, 255, 0, 235)
local BarHitMeterPerfect = Color(75, 190, 235, 245)
local BarHitMeterTick = Color(255, 255, 255, 190)
local BarHitMeterCentre = Color(115, 220, 255)
local BarHitMeterCentreInner = Color(255, 255, 105)

-- Get Bar Hit MeterAverage
local function GetBarHitMeterAverage(data, now)
	local progress = clamp((now - data.averageMoveStart) / BarHitMeterArrowMoveDuration, 0, 1)
	local remaining = 1 - progress
	local eased = 1 - remaining^5

	return data.averageStart + (data.averageTarget - data.averageStart) * eased
end

-- Themes
local sync = "Sync: N/A%"
local SSJStats = {"", 0, 0, false, false} 
local speedTarget, speedCurrent, nextSpeedSample
local speedSampleDelay = engine.TickInterval() * 12
local momentumSpeedColour = color_white
local simpleTime = {}

-- Blur
local blur = Material("pp/blurscreen")

-----------------------------
-- Raw Gain color
-----------------------------
local function ColorForGain(gain, alpha)
	if gain >= 80 then 
		return Color(0, 160, 200, alpha)
	elseif gain >= 70 then 
		return Color(0, 200, 0, alpha)
	elseif gain >= 60 then 
		return Color(220, 150, 0, alpha)
	else 
		return Color(200, 0, 0, alpha)
	end
end

-----------------------------
-- Momentum Speed Colour
-----------------------------
local function GetMomentumSpeedColour(client, speed, neutral, positive, negative)
	local now = ct()

	if speedTarget ~= client then
		speedTarget = client
		speedCurrent = speed
		nextSpeedSample = now + speedSampleDelay
	elseif now >= nextSpeedSample then
		speedCurrent = speed
		nextSpeedSample = now + speedSampleDelay
	end

	local diff = speed - speedCurrent
	if abs(diff) <= 0.05 then
		momentumSpeedColour = neutral
	else
		momentumSpeedColour = diff > -2 and positive or negative
	end

	return momentumSpeedColour
end

-- JHUD Speed values
local values = {
    [0] = {270, 273, 278},
    [2] = {368, 368, 377},
    [3] = {420, 450, 460},
    [4] = {510, 520, 536},
    [5] = {575, 585, 597},
	[6] = {628, 638, 653},
    [7] = {690, 702, 715},
    [8] = {738, 752, 768},
    [9] = {782, 798, 815},
    [10] = {823, 840, 860},
    [11] = {860, 878, 900},
    [12] = {895, 915, 940},
    [13] = {928, 950, 975},
    [14] = {958, 982, 1010},
    [15] = {988, 1015, 1045},
    [16] = {1015, 1045, 1080}
}

local setting_cutoffcolors = CreateClientConVar("bhop_speecolors", "6", true, false)
local speedColorLimit = setting_cutoffcolors:GetInt()

cvars.AddChangeCallback("bhop_speecolors", function(_, _, new)
    speedColorLimit = tonumber(new) or 6
end)

-----------------------------
-- Speed & Gain color
-----------------------------
local function GetJHUDSpeedColor(jumps, speed, gain, alpha)
    alpha = alpha or 255

	if jumps <= 0 then 
        return Color(255, 255, 255, alpha)
    end

    if values[jumps] and (jumps <= speedColorLimit or jumps == 16) then 
        local v = values[jumps]

		if speed <= v[1] then 
			return Color(200, 0, 0, alpha)
		elseif speed <= v[2] then 
			return Color(220, 150, 0, alpha)
		elseif speed <= v[3] then 
			return Color(0, 200, 0, alpha)
		else
			return Color(255, 255, 255, alpha)
		end
    end

	if gain >= 80 then 
		return Color(0, 160, 200, alpha)
	elseif gain >= 70 then 
		return Color(0, 200, 0, alpha)
	elseif gain >= 60 then 
		return Color(220, 150, 0, alpha)
	else
		return Color(200, 0, 0, alpha)
	end
end

-----------------------------
-- Diff color
-----------------------------
local function ColorForDiff(diff, alpha)
	alpha = alpha or 255

	if diff < 0 then 
		return Color(200, 0, 0, alpha)
	end

	if diff >= 85 then 
		return Color(0, 160, 255, alpha)
	elseif diff >= 30 then 
		return Color(0, 200, 0, alpha)
	else
		return Color(200, 0, 0, alpha)
	end
end

-----------------------------
-- Get Offset Color
-----------------------------
local function GetOffsetColor(offset)
	if offset > 0 then 
		return Color(255, 0, 0)
	elseif offset == 0 then 
		return Color(0, 255, 0)
	elseif offset == -1 then 
		return Color(255, 255, 255)
	elseif offset == -2 then
		return Color(0, 255, 0)
	elseif offset == -3 then 
		return Color(255, 165, 0)
	else 
		return Color(255, 0, 0)
	end
end

-----------------------------
-- Gain color
-----------------------------
local function GetRawGainColor(gain)
    if gain <= -5 then 
        return Color(211, 24, 24)
    elseif gain > 1.02 then 
        return Color(24, 150, 211)
    elseif gain > 0.99 then 
        return Color(87, 200, 255)
    elseif gain > 0.95 then 
        return Color(21, 152, 86)
    elseif gain > 0.85 then 
        return Color(248, 222, 74)
    elseif gain > 0.5 then 
        return Color(255, 255, 255)
    else
        return Color(220, 116, 13)
    end
end

-----------------------------
-- Get Colour in Percent
-----------------------------
local function GetColour(percent, alpha)
	local offset = abs(1 - percent)
	alpha = alpha or 255

	if offset < 0.05 then 
		return Color(0, 160, 200, alpha)
	elseif (0.05 <= offset) and (offset < 0.1) then 
		return Color(0, 200, 0, alpha)
	elseif (0.1 <= offset) and (offset < 0.25) then 
		return Color(220, 255, 0, alpha)
	elseif (0.25 <= offset) and (offset < 0.5) then 
		return Color(200, 150, 0, alpha)
	else 
		return Color(200, 0, 0, alpha)
	end
end

-----------------------------
-- Energy color
-----------------------------
local function GetEnergyColor(energy)
    if energy > 70 then 
        return Color(0, 255, 0)
    elseif energy > 30 then 
        return Color(255, 255, 0)
    else 
        return Color(255, 0, 0)
    end
end

-----------------------------
-- Get FJT Colour 
-----------------------------
local function GetFJTColour(ticks, alpha)
    alpha = alpha or 255

    if ticks >= 10 then
        return Color(200, 150, 0, alpha)
    elseif ticks >= 7 then
        return Color(220, 255, 0, alpha)
    elseif ticks >= 2 then
        return Color(0, 200, 0, alpha)
    elseif ticks <= -10 then
        return Color(200, 0, 0, alpha)
    elseif ticks <= -7 then
        return Color(220, 255, 0, alpha)
    elseif ticks <= -2 then
        return Color(0, 160, 200, alpha)
    end

    return Color(255, 255, 255, alpha)
end

-----------------------------
-- Tabled Themes
-----------------------------
HUD.Themes = {
	["hud.css"] = function(pl, data)
		local base = Color(20, 20, 20, 150)
		local theme = Theme:GetPreference("HUD")
		local text = theme["Colours"]["Text Colour"]
        local NOBG = theme["Toggles"] and theme["Toggles"]["Draw Background"]

		if data.strafe then 
			sync = data.sync or sync
			return
		end

		-- Speed
		local speed = TIMER:GetSpeedFormatted(pl)

		-- Strings
		local time, pb = L("timer_word"), L("hud_pb_label")
		local style, mode = TIMER:GetStyle(pl), TIMER:GetMode(pl)
		local stylename = TIMER:GetFullStateByStyleMode(style, mode)
		if pl:IsBot() then stylename = L("hud_bot_style", nil, {style = stylename}) end

		-- Personal best
		local personal = TIMER:GetFormatted(data.pb or 0, 1)

		-- Current Time
		local current = data.current < 0 and 0 or data.current
		local currentf = TIMER:GetFormatted(TIMER:GetTime(pl), 2)
		
		-- Jumps
		jumps = pl.jumps or 0

		-- Activity 
		local activity
		if pl.time then 
			activity = pl:IsBot() and 4 or 1
		elseif pl.InStartZone then 
			activity = 2
		else
			activity = 3
		end

		local padding = UI:Scale(100)
		local width

		if activity == 1 then 
			surface.SetFont("HUDTimer")
			local line2 = showdiff and wrdelta ~= "" and (time .. currentf .. wrdelta .. placetext) or (time .. currentf)
			local textWidth = GetTextSize(line2)
			width = textWidth + padding
		else 
			width = len(stylename) < 15 and UI:Scale(130) or UI:Scale(200)
			width = len(stylename) < 25 and width or UI:Scale(260)
		end

		local showdiff = setting_timediff:GetBool()
		local wrdelta, wrcolour = "", color_white
		if showdiff then wrdelta, wrcolour = TIMER:GetWRTimeDiff(pl, pl.wrtime, true, true) end

		local baseWidth = string.len(stylename) < 15 and UI:Scale(130) or UI:Scale(200)
		baseWidth = string.len(stylename) < 25 and width or UI:Scale(260)

		local width = baseWidth
		if showdiff and wrdelta ~= "" then
			width = width + UI:Scale(60)
		end

		local heightTbl = { UI:Scale(124), UI:Scale(64), UI:Scale(44), UI:Scale(84) }
		local height = heightTbl[activity]

		local xPos = (ScrW() / 2) - (width / 2)
		local yPos = ScrH() - height - UI:Scale(60) - (lp():Team() == TEAM_SPECTATOR and UI:Scale(50) or 0)

		if NOBG then 
			draw_RoundedBox(16, xPos, yPos, width, height, base)
		end

		local place = GetCurrentPlacement(current, style, mode)
        local placetext = " (#" .. place .. ")"

		-- HUD on the bottom
		if activity == 1 then 
			DrawText(stylename, "HUDTimer", ScrW() / 2, yPos + UI:Scale(20), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)		

			if showdiff and wrdelta ~= "" then 
				DrawText(time .. currentf .. wrdelta .. placetext, "HUDTimer", ScrW() / 2, yPos + UI:Scale(40), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)	
			else 
				DrawText(time .. currentf .. placetext, "HUDTimer", ScrW() / 2, yPos + UI:Scale(40), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			DrawText(L("hud_jumps", nil, {count = jumps or 0}), "HUDTimer", ScrW() / 2, yPos + UI:Scale(60), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			DrawText(L("hud_sync", nil, {sync = pl.sync or 0}), "HUDTimer", ScrW() / 2, yPos + UI:Scale(80), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			DrawText(L("hud_speed", nil, {speed = speed}), "HUDTimer", ScrW() / 2, yPos + UI:Scale(100), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		elseif activity == 2 then
			DrawText(L("hud_in_start_zone"), "HUDTimer", ScrW() / 2, yPos + UI:Scale(20), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			DrawText(L("hud_speed", nil, {speed = speed}), "HUDTimer", ScrW() / 2, yPos + UI:Scale(40), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		elseif activity == 3 then
			DrawText(L("hud_speed", nil, {speed = speed}), "HUDTimer", ScrW() / 2, yPos + UI:Scale(20), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		elseif activity == 4 then 
			DrawText(stylename, "HUDTimer", ScrW() / 2, yPos + UI:Scale(20), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)		
			DrawText(time .. currentf, "HUDTimer", ScrW() / 2, yPos + UI:Scale(40), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			DrawText(L("hud_speed", nil, {speed = speed}), "HUDTimer", ScrW() / 2, yPos + UI:Scale(60), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local wr, wrn 
		if (not TIMER.WorldRecord) or (not TIMER.WorldRecord[mode]) or (not TIMER.WorldRecord[mode][style]) then 
			wr = L("hud_no_time_recorded")
			wrn = ""
		else 
			wr = TIMER:GetFormatted(TIMER.WorldRecord[mode][style].time, 1)
			wrn = "(" .. TIMER.WorldRecord[mode][style].name .. ")"
		end

		-- Top 
		DrawText(L("hud_wr", nil, {time = wr, player = wrn}), "HUDTimerBig", 10, UI:Scale(6), text)
		DrawText(pb .. personal, "HUDTimerBig", 10, UI:Scale(34), text)	

		-- Spec 
		if lp():Team() == TEAM_SPECTATOR then 
			-- Draw big box
			SetDrawColor(base)
			DrawRect(0, ScrH() - UI:Scale(80), ScrW(), ScrH())

			-- Name
			local name = pl:Name()

			-- Bot?
			if pl:IsBot() then 
				name = pl.pb and L("hud_replay_name", nil, {style = TIMER:GetFullStateByStyleMode(pl.style, pl.mode), player = pl.name or L("waiting")}) or L("waiting")

				if pl:Nick() == "Multi-Style Replay" then 
					DrawText(L("change_replay_hint"), "HUDTimer", ScrW() - 20, ScrH() - UI:Scale(40), text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
				end
			end

			-- Did I press E 
			if ik(KEY_E) and (not lp().cane) and pl:IsBot() and pl:Nick() == "Multi-Style Replay" and (not lp():IsTyping()) then 
				lp():ConCommand("say !replay")
				lp().cane = true
				timer_Simple(1, function()
					lp().cane = false 
				end)
			end

			DrawText(name, "HUDTimer", ScrW() / 2, ScrH() - UI:Scale(40), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)		
		end	
	end,

	-- Flow Network
	["hud.flow"] = function(pl, data)
		-- Size
		local width = UI:Scale(230)
		local height = UI:Scale(95)

		-- Positions
		local xPos = UI:Scale(40)
		local yPos = UI:Scale(40)

		local theme = Theme:GetPreference("HUD")
		local BASE = theme["Colours"]["Secondary Colour"]
		local INNER = theme["Colours"]["Primary Colour"]
		local BAR = theme["Colours"]["Accent Colour"]
		local TEXT = theme["Colours"]["Text Colour"]
		local OUTLINE = theme["Toggles"]["Outlines"] and theme["Colours"]["Outlines Colour"] or Color(0, 0, 0, 0)
        local STRAFEHUD = theme["Toggles"] and theme["Toggles"]["Strafe HUD"]

		-- Strafe HUD?
		if STRAFEHUD then
			xPosHUD = xPos + UI:Scale(5)

			-- Height/Width is a bit different on this
			heightHUD = height + UI:Scale(35)
			widthHUD = width

			-- Easy calculations
			local x, y, w, h = 0, 0, 0, 0
			local data = Movement:GetStrafeData(pl)

			local MouseLeft, MouseRight = nil, nil
			if data.mouseL then 
				MouseLeft = col1
			elseif data.mouseR then 
				MouseRight = col1
			end

			SetDrawColor(BASE)
			DrawRect(ScrW() - xPosHUD - widthHUD, ScrH() - yPos - heightHUD, widthHUD + UI:Scale(5), heightHUD)

			-- Draw inners
			SetDrawColor(INNER)
			DrawRect(ScrW() - xPosHUD + UI:Scale(5) - widthHUD, ScrH() - yPos - (heightHUD - UI:Scale(5)), widthHUD - UI:Scale(5), UI:Scale(55))
			
			-- A
			x, y, w, h = ScrW() - xPosHUD + UI:Scale(5) - widthHUD, ScrH() - yPos - (heightHUD - UI:Scale(65)), (widthHUD / 2) - UI:Scale(5), UI:Scale(27)
			SetDrawColor(data.a and BAR or INNER)
			DrawRect(x, y, w, h)
			DrawText(L("key_a"), "HUDTimer", x + w/2, y + h/2, TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- D
			x, y = ScrW() - xPosHUD + UI:Scale(5) - widthHUD/2, ScrH() - yPos - (heightHUD - UI:Scale(65))
			SetDrawColor(data.d and BAR or INNER)
			DrawRect(x, y, w, h)
			DrawText(L("key_d"), "HUDTimer", x + w/2, y + h/2, TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- Left
			x, y = ScrW() - xPosHUD + UI:Scale(5) - widthHUD, ScrH() - yPos - (heightHUD - UI:Scale(97))
			SetDrawColor(data.mouseL and BAR or INNER)
			DrawRect(x, y, w, h)
			DrawText(L("move_left"), "HUDTimer", x + w/2, y + h/2, TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			
			-- Right
			x = ScrW() - xPosHUD + UI:Scale(5) - widthHUD/2
			SetDrawColor(data.mouseR and BAR or INNER)
			DrawRect(x, y, w, h)
			DrawText(L("move_right"), "HUDTimer", x + w/2, y + h/2, TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- Extra Keys
			x, y = ScrW() - xPosHUD + UI:Scale(15) - widthHUD, ScrH() - yPos - (heightHUD - UI:Scale(20))
			DrawText(L("hud_extras"), "HUDTimer", x, y, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Strafes
			DrawText(L("hud_strafes", nil, {count = pl.strafes or 0}), "HUDTimer", x, y + UI:Scale(23), TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			x = ScrW() - xPosHUD - UI:Scale(10)
			DrawText(L("menu_duck"), "HUDTimer", x, y, data.duck and BAR or TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			DrawText(L("jump"), "HUDTimer", x - UI:Scale(42), y, data.jump and BAR or TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			DrawText(L("key_s"), "HUDTimer", x - UI:Scale(88), y, data.s and BAR or TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			DrawText(L("key_w"), "HUDTimer", x - UI:Scale(108), y, data.w and BAR or TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			DrawText(L("hud_sync", nil, {sync = pl.sync or 0}), "HUDTimer", x, y + UI:Scale(23), TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

			-- Outlines
			SetDrawColor(OUTLINE)
			DrawOutlinedRect(ScrW() - xPosHUD - widthHUD, ScrH() - yPos - heightHUD, widthHUD + 5, heightHUD)
			DrawOutlinedRect(ScrW() - xPosHUD + 5 - widthHUD, ScrH() - yPos - (heightHUD - 5), widthHUD - 5, 55)
			DrawOutlinedRect(ScrW() - xPosHUD + 5 - widthHUD, ScrH() - yPos - (heightHUD - 65), (widthHUD / 2) - 5, 27)
			DrawOutlinedRect(ScrW() - xPosHUD + 5 - widthHUD/2, ScrH() - yPos - (heightHUD - 65), (widthHUD / 2) - 5, 27)
			DrawOutlinedRect(ScrW() - xPosHUD + 5 - widthHUD, ScrH() - yPos - (heightHUD - 97), (widthHUD / 2) - 5, 27)
			DrawOutlinedRect(ScrW() - xPosHUD + 5 - widthHUD/2, ScrH() - yPos - (heightHUD - 97), (widthHUD / 2) - 5, 27)
		end

		-- In spec
		if lp():Team() == TEAM_SPECTATOR then
			local ob = pl
			if IsValid(ob) and ob:IsPlayer() then
				local style = TIMER:GetStyle(ob)
				local stylename = TIMER:TranslateStyle(style)
				
				local header, pla
				if ob:IsBot() then
					header = L("hud_spectating_bot")
					pla = L("hud_spectating_style", nil, {player = ob.name or L("hud_no_time"), style = stylename})
				else
					header = L("hud_spectating")
					pla = ob:Name() .. " (" .. stylename .. ")"
				end

				DrawText(header, "HUDHeaderBig", ScrW() / 2, ScrH() - UI:Scale(58) - UI:Scale(40), Color(25, 25, 25), TEXT_ALIGN_CENTER)
				DrawText(header, "HUDHeaderBig", ScrW() / 2, ScrH() - UI:Scale(60) - UI:Scale(40), Color(214, 59, 43), TEXT_ALIGN_CENTER)
				DrawText(pla, "HUDHeader", ScrW() / 2, ScrH() - UI:Scale(18) - UI:Scale(40), Color(25, 25, 25), TEXT_ALIGN_CENTER)
				DrawText(pla, "HUDHeader", ScrW() / 2, ScrH() - UI:Scale(20) - UI:Scale(40), Color(255, 255, 255), TEXT_ALIGN_CENTER)
			end
		end

		-- Speed
		local speed = TIMER:GetSpeedFormatted(pl)

		-- Strings
		local time, pb = L("timer_word"), L("hud_pb_label")

		-- Personal best
		local personal = pl:IsBot() and pl.pb or data.pb 
		local personalf = TIMER:GetFormatted(personal, 1) .. data.recTp

		-- Current Time
		local current = data.current
		local currentf = TIMER:GetFormatted(current, 1) .. data.curTp

		-- Start Zone
		if pl:GetNWInt("inPractice", false) then 
			currentf = ""
			personalf = ""
			time = L("timer_disabled_hud")
			pb = L("practice_no_timer")
		elseif not pl.time then 
			currentf = ""
			personalf = ""
			time = L("timer_disabled_hud")
			pb = L("leave_zone_start_timer")
		end

		-- Draw base 
		SetDrawColor(BASE)
		DrawRect(xPos, ScrH() - yPos - UI:Scale(95), width, height)

		-- Draw inners
		SetDrawColor(INNER)
		DrawRect(xPos + UI:Scale(5), ScrH() - yPos - UI:Scale(90), width - 10, UI:Scale(55))
		DrawRect(xPos + UI:Scale(5), ScrH() - yPos - UI:Scale(30), width - 10, UI:Scale(25))

		-- Bar
		local cp = clamp(speed, 0, 3500) / 3500
		SetDrawColor(BAR)
		DrawRect(xPos + UI:Scale(5), ScrH() - yPos - UI:Scale(30), cp * UI:Scale(220), UI:Scale(25))

		-- Text
		DrawText(time, "HUDTimer", (currentf ~= "" and xPos + UI:Scale(12) or xPos + width / 2), ScrH() - yPos - UI:Scale(75), TEXT, (currentf != "" and TEXT_ALIGN_LEFT or TEXT_ALIGN_CENTER), TEXT_ALIGN_CENTER)
		DrawText(pb, "HUDTimer", (currentf ~= "" and xPos + UI:Scale(13) or xPos + width / 2), ScrH() - yPos - UI:Scale(50), TEXT, (currentf != "" and TEXT_ALIGN_LEFT or TEXT_ALIGN_CENTER), TEXT_ALIGN_CENTER)
		DrawText(L("hud_speed_units", nil, {speed = speed}), "HUDTimer", xPos + UI:Scale(115), ScrH() - yPos - UI:Scale(18), TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		DrawText(currentf, "HUDTimer", xPos + width - UI:Scale(12), ScrH() - yPos - UI:Scale(75), TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		DrawText(personalf, "HUDTimer", xPos + width - UI:Scale(12), ScrH() - yPos - UI:Scale(50), TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		-- Draw Outlines
		SetDrawColor(OUTLINE)
		DrawOutlinedRect(xPos, ScrH() - yPos - UI:Scale(95), width, height)
		DrawOutlinedRect(xPos + UI:Scale(5), ScrH() - yPos - UI:Scale(90), width - UI:Scale(10), UI:Scale(55))
		DrawOutlinedRect(xPos + UI:Scale(5), ScrH() - yPos - UI:Scale(30), width - UI:Scale(10), UI:Scale(25))
	end,

	["hud.momentum"] = function(pl, data)
		local width = UI:Scale(200) 
		local height = UI:Scale(100)
		local xPos = (ScrW() / 2) - (width / 2)
		local yPos = ScrH() - UI:Scale(90) - height

		local theme = Theme:GetPreference("HUD")
		local box = theme["Colours"]["Box Colour"]
		local tc = theme["Colours"]["Text Colour #1"]
		local tc2 = theme["Colours"]["Text Colour #2"]
		local su = theme["Colours"]["Speed Positive"]
		local sd = theme["Colours"]["Speed Negative"]
		local OUTLINE = theme["Toggles"]["Outlines"] and theme["Colours"]["Outlines Colour"] or Color(0, 0, 0, 0)
        local NOBG = theme["Toggles"] and theme["Toggles"]["Draw Background"]

		-- Speed
		local speed = TIMER:GetSpeedFormatted(pl)
		local speeddiff = pl:GetVelocity():Length2D()
		local speedcol = GetMomentumSpeedColour(pl, speeddiff, tc, su, sd)

		-- Strafe hud?
		local sync = pl.sync or 0
		if sync ~= 0 and type(sync) == 'number' then 
			local col = sync > 93 and su or tc 
			col = sync < 90 and sd or col
			col = sync == 0 and color_white or col

			DrawText(L("menu_sync"), "HUDTimerMedThick", ScrW() / 2, yPos + height + UI:Scale(10), tc, TEXT_ALIGN_CENTER)
			DrawText(sync, "HUDTimerKindaUltraBig", ScrW() / 2, yPos + height + UI:Scale(34), col, TEXT_ALIGN_CENTER)

			-- Sync bar thingy
			local barMaxWidth = width + UI:Scale(22)
			local barwidth = sync / 100 * barMaxWidth

			SetDrawColor(col)
			DrawRect(xPos - UI:Scale(10), ScrH() -  UI:Scale(24), barwidth, UI:Scale(16))
		end

		-- Needed
		local startDisabled = (not pl:GetNWInt("inPractice", false)) and (pl.time == false) and (not pl.InStartZone)

		-- Main box
		if NOBG then 
			SetDrawColor(box)
			DrawRect(xPos, yPos, width, height)
		end

		-- Outline 1
		SetDrawColor(OUTLINE)
		DrawOutlinedRect(xPos, yPos, width, height)

		-- Draw
		local speedY = yPos - UI:Scale(80)
		local ssjY = speedY + UI:Scale(22)

		DrawText(speed, "HUDTimerKindaUltraBig", ScrW() / 2, speedY, (pl:GetMoveType() == MOVETYPE_NOCLIP) and tc or speedcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if SSJStats and setting_momssj:GetBool() then 
            local x, y = ScrW() / 2, ScrH() / 2
            local offsetY = UI:ScaleFont(290)

			if (last_jump + durationmom < ct()) then 
				alpha = alpha - 0.5
			end 

			local colour = Color(255, 255, 255, alpha)
			local gain = SSJStats[3] or 0
			local speed = SSJStats[1] or 0
            local jumps = SSJStats[5] or 0

			local diffValue = ""
			if SSJStats[4] ~= nil then 
				diffValue = (SSJStats[2] > 0 and "+" or "") .. tostring(SSJStats[2])
			end

			if speed ~= 0 then 
				local displayText = tostring(speed)
				if diffValue ~= "" then 
					displayText = displayText
				end
				local colData = SSJStats[6]

				local col = colData and Color(colData[1], colData[2], colData[3], alpha) or Color(255, 255, 255, alpha)

				DrawText(displayText, "HUDTimerMed", ScrW() / 2, ssjY, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

            if jumps > 1 and gain ~= 0 then 
                offsetY = offsetY + UI:Scale(20)
                DrawText(L("hud_gain", nil, {gain = gain}), "HUDTimerMed", ScrW() / 2, ssjY + UI:Scale(20), ColorForGain(gain, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

		-- Time
		local status = L("hud_no_timer")
		local time = TIMER:GetTime(pl)

		if pl.time then status = TIMER:GetFormatted(time, 2) end
		if pl.finished then status = TIMER:GetFormatted(pl.finished, 2) end

		local showdiff = setting_timediff:GetBool()
		local wrdelta, wrcolour = "", color_white
		if showdiff then wrdelta, wrcolour = TIMER:GetWRTimeDiff(pl, pl.wrtime, true, false) end

		-- Print main timer
		DrawText(status, "HUDTimerKindaUltraBig", ScrW() / 2, yPos + UI:Scale(20), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- Stages
		if TIMER:GetMode(pl) > 0 and pl.lastStageID and pl.lastStageID > 0 then
			DrawText(L("hud_stage", nil, {stage = pl.lastStageID}), "HUDTimerDiff", ScrW() / 2, yPos + UI:Scale(42), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			DrawText(TIMER:GetFormatted(pl.stageTime or 0, 3), "HUDTimerDiff", ScrW() / 2, yPos + UI:Scale(62), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			local diffText, diffColor = TIMER:GetStageTimeDiff(pl, true)
			DrawText(diffText, "HUDTimerDiff", ScrW() / 2, yPos + UI:Scale(82), diffColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		if showdiff and wrdelta ~= "" then 
			DrawText(L("hud_wr_difference", nil, {difference = wrdelta}), "HUDTimerMed", ScrW() / 2, yPos - UI:Scale(105), wrcolour, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		if not pl:IsBot() then
			if pl.finished then
				DrawText(L("map_completed_hud"), "HUDTimer", ScrW() / 2, yPos - UI:Scale(14), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			elseif pl:GetNWInt("inPractice", false) then
				DrawText(L("practicing"), "HUDTimer", ScrW() / 2, yPos - UI:Scale(14), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			elseif pl.InStartZone then
				DrawText(L("menu_theme_zone_start"), "HUDTimer", ScrW() / 2, yPos - UI:Scale(14), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			elseif not pl.finished and TIMER:GetMode(pl) > 0 then
				local stageID = pl.stageID or 0
				local maxStages = pl.maxStages or 0
				local displayStage = (stageID > 0) and stageID or 1

				if pl:GetNWBool("StageStart", false) then 
					DrawText(L("hud_stage_start", nil, {stage = displayStage}), "HUDTimerMed", ScrW() / 2, yPos - UI:Scale(14), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				elseif maxStages > 1 then 
					DrawText(L("hud_stage_count", nil, {stage = displayStage, max = maxStages}), "HUDTimerMed", ScrW() / 2, yPos - UI:Scale(14), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end
			end
		end

		if (pl:IsBot()) and (not start) and (pl.time) and (pl.pb) then
			local per = ceil((TIMER:GetTime(pl) / pl.pb) * 100)
			DrawText(L("timer_progress", nil, {percent = per}), "HUDTimer", ScrW() / 2, yPos - UI:Scale(14), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		if pl:IsBot() then 
			DrawText(L(pl.status and "hud_replay_paused" or "hud_replay_playing", nil, {speed = pl.speed}), "HUDTimer", ScrW() / 2, yPos + height - 10, tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
		end 

		-- Top left map name & tier
		local mapName = game.GetMap()
		DrawText(L("hud_map", nil, {map = mapName, tier = tonumber(mapTier) == TIMER.KZTier and "KZ" or L("command_map_tier", nil, {tier = mapTier or 0})}), "HUDTimer", UI:Scale(10), UI:Scale(8), tc, TEXT_ALIGN_LEFT)

		-- Spectator?
		if lp():Team() == TEAM_SPECTATOR then 
			local name = pl:Nick()
			if pl:IsBot() then 
				name = pl.pb and L("hud_replay_name", nil, {style = TIMER:GetFullStateByStyleMode(pl.style, pl.mode), player = pl.name or L("waiting")}) or L("waiting")
				if pl:Nick() == "Multi-Style Replay" then 
					if setting_momssj:GetBool() then 
						DrawText(L("change_replay_hint"), "HUDTimer", ScrW() / 2, yPos - UI:Scale(110), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					else
						DrawText(L("change_replay_hint"), "HUDTimer", ScrW() / 2, yPos - UI:Scale(35), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					end
				end
			end

			-- Say there name 
			DrawText(L("hud_spectating"), "HUDTimerKindaUltraBig", ScrW() / 2, 30, tc2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			DrawText(name or L("waiting"), "HUDTimerKindaUltraBig", ScrW() / 2, 56, tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- Did I press E 
			if ik(KEY_E) and (not lp().cane) and pl:IsBot() and pl:Nick() == "Multi-Style Replay" and (not lp():IsTyping()) then 
				lp():ConCommand("say !replay")
				lp().cane = true
				timer_Simple(1, function()
					lp().cane = false 
				end)
			end
		end

		-- Personal best and WR
		local wr, wrn
		local mode = TIMER:GetMode(pl)
		local style = TIMER:GetStyle(pl)
		if (not TIMER.WorldRecord) or (not TIMER.WorldRecord[mode]) or (not TIMER.WorldRecord[mode][style]) then 
			wr = L("hud_no_time_recorded")
			wrn = ""
		else 
			wr = TIMER:GetFormatted(TIMER.WorldRecord[mode][style].time, 1)
			wrn = "(" .. TIMER.WorldRecord[mode][style].name .. ")"
		end

		-- Top 
		local personal = TIMER:GetFormatted(data.pb or 0, 1)
		DrawText(L("hud_world_record", nil, {time = wr, player = wrn}), "HUDTimer", UI:Scale(9), UI:Scale(28), tc)
		DrawText(L("hud_personal_best", nil, {time = personal}), "HUDTimer", UI:Scale(10), UI:Scale(48), tc)
	end,

	["hud.simple"] = function(pl, data)
		local theme = Theme:GetPreference("HUD")
		local tc = theme["Colours"]["Text Colour"]
		local wr, wrn
		local mode, style = TIMER:GetMode(pl), TIMER:GetStyle(pl)
		local isBot = pl:IsBot()

		if data.strafe then return end
		overwrite_ssj = false 

		if lp():Team() == TEAM_SPECTATOR then 
			local name = pl:Nick()
			if isBot then 
				name = pl.pb and L("hud_replay_name", nil, {style = TIMER:GetFullStateByStyleMode(pl.style, pl.mode), player = pl.name or L("waiting")}) or L("waiting")
				if pl:Nick() == "Multi-Style Replay" then 
					overwrite_ssj = L("change_replay_hint")
				end
			end

			-- Say there name 
			DrawText(L("hud_spectating"), "hud.simplefont", ScrW() / 2, UI:Scale(30), tc2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			DrawText(name or L("waiting"), "hud.simplefont", ScrW() / 2, UI:Scale(56), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- Did I press E 
			if ik(KEY_E) and (not lp().cane) and isBot and pl:Nick() == "Multi-Style Replay" and (not lp():IsTyping()) then 
				lp():ConCommand("say !replay")
				lp().cane = true
				timer_Simple(1, function()
					lp().cane = false 
				end)
			end
		end

		if (not TIMER.WorldRecord) or (not TIMER.WorldRecord[mode]) or (not TIMER.WorldRecord[mode][style]) then 
			wr = L("hud_no_time_recorded")
			wrn = ""
		else 
			wr = TIMER:GetFormatted(TIMER.WorldRecord[mode][style].time, 1)
			wrn = "(" .. TIMER.WorldRecord[mode][style].name .. ")"
		end

		-- Top 
		local personal = TIMER:GetFormatted(data.pb or 0, 1)
		DrawText(L("hud_map", nil, {map = game.GetMap(), tier = tonumber(mapTier) == TIMER.KZTier and "KZ" or L("command_map_tier", nil, {tier = mapTier or 0})}), "hud.simplefont", UI:Scale(10), UI:Scale(8), tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		DrawText(L("hud_world_record", nil, {time = wr, player = wrn}), "hud.simplefont", UI:Scale(9), UI:Scale(28), tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		DrawText(L("hud_personal_best", nil, {time = personal}), "hud.simplefont", UI:Scale(10), UI:Scale(48), tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local zonestatus = TIMER:GetFullState(pl)
		local placement, pb = TIMER:GetPersonalBest(pl)
		local speed = TIMER:GetSpeedFormatted(pl)
		placement = tonumber(placement) or 0

		local ranktext = " "
		local jumps = L("hud_jumps", nil, {count = pl.jumps or 0})
		local sync = L("hud_sync", nil, {sync = pl.sync or 0})
		local startDisabled = (not pl:GetNWInt("inPractice", false)) and (pl.time == false)

		if (not pl:GetNWInt("inPractice", false)) and (pl.time == false) then 
			zonestatus = L("menu_theme_zone_start")

			if not pl:IsBot() then 
				if placement <= 0 then 
					ranktext = " "
				else 
					ranktext = " "
				end 
				jumps = ""
				sync = ""
			end
		end

		if pl:GetNWInt("inPractice", false) then
			zonestatus = L("practicing")
		elseif pl.InStartZone then
			zonestatus = L("menu_theme_zone_start")
		end

		local function FadeWhite(alpha)
			return Color(255, 255, 255, alpha or 255)
		end

		if SSJStats[1] then 
			if (last_jump + durationmom < ct()) then 
				alpha = alpha - 0.5
			end 
			DrawText(SSJStats[1], "hud.simplefontsmall", ScrW() / 2, (ScrH() / 2) - UI:Scale(200), FadeWhite(alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		-- speed
		DrawText(L("hud_speed_units", nil, {speed = speed}), "hud.simplefont", ScrW() / 2, (ScrH() / 2) - UI:Scale(180), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		if SSJStats[4] then 
			local font = "hud.simplefontsmall"
			local y = (ScrH() / 2) - UI:Scale(160)
			local x = ScrW() / 2

			local gain = SSJStats[3] or 0
			local diffPercent = tostring(SSJStats[3]) .. "%"
			local diffValue = (SSJStats[2] > 0 and "+" or "") .. tostring(SSJStats[2])

			if (last_jump + durationmom < ct()) then 
				alpha = alpha - 0.5
			end 

			surface.SetFont(font)
			local openW = GetTextSize("(")
			local percentW = GetTextSize(diffPercent)
			local commaW = GetTextSize(", ")
			local diffW = GetTextSize(diffValue)
			local closeW = GetTextSize(")")

			local totalW = openW + percentW + commaW + diffW + closeW
			local startX = x - (totalW / 2)

			DrawText("(", font, startX, y, FadeWhite(alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			DrawText(diffPercent, font, startX + openW, y, ColorForGain(gain, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			DrawText(", ", font, startX + openW + percentW, y, FadeWhite(alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			DrawText(diffValue, font, startX + openW + percentW + commaW, y, ColorForDiff(SSJStats[2], alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			DrawText(")", font, startX + openW + percentW + commaW + diffW, y, FadeWhite(alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		-- cur time 
		local status = L("disabled")
		local time = TIMER:GetTime(pl)

		-- Checks
		if pl.time then status = TIMER:GetFormatted(time, 1) end

		if pl.finished and not pl.status then 
			status = TIMER:GetFormatted(pl.finished, 2)
			zonestatus = L("map_completed_hud")
		end

		local showdiff = setting_timediff:GetBool()
		local wrdelta, wrcolour = "", color_white
		if showdiff then wrdelta, wrcolour = TIMER:GetWRTimeDiff(pl, pl.wrtime, true, false) end

		local textFont = "hud.simplefont"
		local baseText = L("timer_time", nil, {
			status = status
		})

		local x, y = ScrW() / 2, ScrH() - UI:Scale(130)

		if showdiff and wrdelta ~= "" then 
			surface.SetFont(textFont)
			local fontSize, fontWeight = UI:ScaleFont(21), UI:ScaleFontWeight(900)

			-- Keep the current line only, and remeasure when its text or font changes.
			if simpleTime.size ~= fontSize or simpleTime.weight ~= fontWeight then
				simpleTime.size, simpleTime.weight = fontSize, fontWeight
				simpleTime.base, simpleTime.diff = nil, nil
				simpleTime.closeWidth, simpleTime.closeHeight = GetTextSize(")")
			end

			if simpleTime.base ~= baseText then
				simpleTime.base = baseText
				simpleTime.text = baseText .. " ("
				simpleTime.width, simpleTime.height = GetTextSize(simpleTime.text)
			end

			if simpleTime.diff ~= wrdelta then
				simpleTime.diff = wrdelta
				simpleTime.diffWidth, simpleTime.diffHeight = GetTextSize(wrdelta)
			end

			local totalW = simpleTime.width + simpleTime.diffWidth + simpleTime.closeWidth
			local startX = x - (totalW / 2)
			local wrX = startX + simpleTime.width

			-- SimpleText measures again; these chunks already have their dimensions.
			surface.SetTextColor(255, 255, 255, 255)
			surface.SetTextPos(ceil(startX), ceil(y - simpleTime.height / 2))
			surface.DrawText(simpleTime.text)

			surface.SetTextColor(wrcolour.r, wrcolour.g, wrcolour.b, wrcolour.a)
			surface.SetTextPos(ceil(wrX), ceil(y - simpleTime.diffHeight / 2))
			surface.DrawText(wrdelta)

			surface.SetTextColor(255, 255, 255, 255)
			surface.SetTextPos(ceil(wrX + simpleTime.diffWidth), ceil(y - simpleTime.closeHeight / 2))
			surface.DrawText(")")
		else 
			DrawText(baseText, textFont, x, y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local displayStage = (pl.lastStageID and pl.lastStageID > 0) and pl.stageID or 1 
		local diffText, diffColor = TIMER:GetStageTimeDiff(pl, true, false, 2)
		local baseText = L("timer_stage", nil, {
			stage = displayStage,
			max = pl.maxStages or 0,
			time = TIMER:GetFormatted(pl.stageTime or 0, 3)
		})

		local font = "hud.simplefont"
		local x, y = ScrW() / 2, ScrH() - UI:Scale(100)

		surface.SetFont(font)

		local baseW = GetTextSize(baseText)
		local diffW, closeW = 0, 0

		if diffText and diffText ~= "" then 
			diffW = GetTextSize(diffText)
			closeW = GetTextSize(")")
		end

		local totalW = baseW + diffW + closeW
		local startX = x - (totalW / 2)

		if TIMER:GetMode(pl) > 0 and pl.lastStageID and pl.lastStageID > 0 then
			DrawText(baseText, font, startX, y, tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			if diffText and diffText ~= "" then 
				DrawText(" (", font, startX + baseW, y, tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				DrawText(diffText, font, startX + baseW + GetTextSize(" ("), y, diffColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				DrawText(")", font, startX + baseW + GetTextSize(" (" .. diffText), y, tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end

			DrawText(zonestatus, "hud.simplefont", ScrW() / 2, ScrH() - UI:Scale(70), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else 
			DrawText(zonestatus, "hud.simplefont", ScrW() / 2, y, tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			if not pl:IsBot() then
				DrawText(ranktext, "hud.simplefont", ScrW() / 2, ScrH() - UI:Scale(70), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			elseif pl.time and pl.pb then
				local per = ceil((TIMER:GetTime(pl) / pl.pb) * 100)
				DrawText(L("timer_progress", nil, {percent = per}), "hud.simplefont", ScrW() / 2, ScrH() - UI:Scale(70), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		DrawText(pl:IsBot() and "" or sync, "hud.simplefont", ScrW() - UI:Scale(100), ScrH() - UI:Scale(70), tc, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)	
		DrawText(pl:IsBot() and "" or jumps, "hud.simplefont", UI:Scale(100), ScrH() - UI:Scale(70), tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)	
	end
}

-----------------------------
-- Capture Data for SSJ
-----------------------------
NETWORK:GetNetworkMessage("SSJ", function(_, data)
    local current = data[1]
    local difference = data[2]
    local gain = data[3]
    local prev = data[4]
    local jumps = data[5]

    local col = momentumSpeedColour
    local col2 = {col.r, col.g, col.b}

    SSJStats = {current, difference, gain, prev, jumps, col2}

    last_jump = ct()
    alpha = 255
end)

-----------------------------
-- Jump HUD
-----------------------------
function HUD:JHUD()
	if last_jump + duration < ct() then 
		alpha = alpha - 0.5
	end 

	local current, difference, gain, prev, jumps = unpack(SSJStats or {})
	local colour = GetJHUDSpeedColor(jumps or 0, current, gain or 0, alpha)

	if SETTING:Get(lp(), "ssj_hud") and prev and not setting_kawaiijhud:GetBool() then 
		DrawText(fl(prev), "HUDTimerKindaUltraBig", ScrW() / 2, (ScrH() / 2) - UI:Scale(140), Color(255, 255, 255, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		DrawText(gain .. "%", "HUDTimerKindaUltraBig", ScrW() / 2, (ScrH() / 2) - UI:Scale(60), Color(255, 255, 255, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	if current and not setting_kawaiijhud:GetBool() then 
		DrawText(current, "HUDTimerUltraBig", ScrW() / 2, (ScrH() / 2) - UI:Scale(100), colour, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	if setting_kawaiijhud:GetBool() and prev then 
		if jumps > 1 and jumps <= 6 then 
			DrawText(jumps .. ": " .. current, "HUDTimerUltraBig", ScrW() / 2, (ScrH() / 2) - UI:Scale(100), colour or Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		elseif jumps % 6 == 0 then 
			DrawText(jumps .. ": " .. gain .. "%", "HUDTimerUltraBig", ScrW() / 2, (ScrH() / 2) - UI:Scale(100), colour or Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			DrawText(gain .. "%", "HUDTimerUltraBig", ScrW() / 2, (ScrH() / 2) - UI:Scale(100), colour or Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) 
		end
	end

	if jumps == nil and current and setting_kawaiijhud:GetBool() then 
		DrawText(current, "HUDTimerUltraBig", ScrW() / 2, (ScrH() / 2) - UI:Scale(100), colour, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

-----------------------------
-- Display Strafe Trainer
-----------------------------
function HUD:DisplayTrainerHUD()
	if not IsValid(Track:GetTrainerTarget()) then return end
	if not strafetrainer:GetBool() then return end

	local now = ct()
	if TrainerlastUpdate then 
		if TrainerlastUpdate + 0.2 < now then 
			alphaST = alphaST - 0.5
		end
	end

	if GetConVar("bhop_strafetrainer_ground"):GetInt() == 1 then 
		alphaST = clamp(alphaST, 255, 255)
	else
		alphaST = clamp(alphaST, 0, 255)
	end

	local c = GetColour(CurrentTrainValue, alphaST)
	local x = ScrW() / 2 
	local y = (ScrH() / 2) + UI:Scale(100)

	local theme, id = Theme:GetPreference("HUD")
	if id == "hud.simple" then y = y + UI:Scale(80) end

	local w, size = UI:Scale(240), UI:Scale(4)
	local msize = size / 2
	local h, movething, spacing = UI:Scale(14), UI:Scale(22), UI:Scale(6)
	local endingval = fl(CurrentTrainValue * 100)

	SetDrawColor(c)

	if endingval >= 0 and endingval <= 200 then 
		local move = w * (CurrentTrainValue/2)
		DrawRect(x - (w / 2) + move, y - (movething/2) + (size / 2), size, movething)
	else 
		DrawText(L("invalid"), "HUDTimerKindaUltraBig", x, y, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	y = y + UI:Scale(32)
	DrawRect(x - (w / 2) + size, y, w - (size * 2), size)
	DrawRect(x - (w / 2), y - h, size, h + size)
	DrawRect(x + (w / 2) - size, y - h, size, h + size)
	DrawRect(x - (msize / 2), y + size, msize, h)
	DrawText("100", "HUDTimer", x, y + size + spacing + h, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	y = y - (UI:Scale(32) * 2)
	DrawRect(x - (w / 2) + size, y, w - (size * 2), size)
	DrawRect(x - (w / 2), y, size, h + size)
	DrawRect(x + (w / 2) - size, y, size, h + size)
	DrawRect(x - (msize / 2), y - h, msize, h)
	DrawText(endingval, "HUDTimer", x, y - h - spacing, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
end

-----------------------------
-- Bar Hit Error Meter
-----------------------------
function HUD:AddBarHitJudgement(errorMilliseconds)
	local data = BarHitMeterData
	local maxWindow = data.maxHitWindow
	local displayError = clamp(errorMilliseconds, -maxWindow, maxWindow)

	local now = ct()
	local currentAverage = GetBarHitMeterAverage(data, now)

	data.floatingAverage = data.floatingAverage * 0.9 + displayError * 0.1
	data.averageStart = currentAverage
	data.averageTarget = data.floatingAverage
	data.averageMoveStart = now
	data.judgements[data.judgementIndex] = {
		offset = displayError,
		rawOffset = errorMilliseconds,
		time = now
	}

	data.judgementIndex = data.judgementIndex + 1
	if data.judgementIndex > data.max_concurrent_judgements then 
		data.judgementIndex = 1
	end

	data.judgementCount = math.min(data.judgementCount + 1, data.max_concurrent_judgements)

	return true
end

-- Reset Bar Hit Meter
function HUD:ResetBarHitMeter()
	local data = BarHitMeterData

	data.floatingAverage = 0
	data.averageStart = 0
	data.averageTarget = 0
	data.averageMoveStart = 0
	data.judgements = {}
	data.judgementIndex = 1
	data.judgementCount = 0
end

local matTortoise = Material("bhop/tortoise.png", "smooth")
local matHare = Material("bhop/hare.png", "smooth")

-- Bar Hit Meter Display
function HUD:BarHitMeter(client, id)
	if not setting_hiterrormeter:GetBool() then return end
	client = Track:GetTrainerTarget()
	if not IsValid(client) then return end

	local data = BarHitMeterData
	local width = UI:Scale(300)
	local axisHeight = mx(UI:Scale(4), 1)
	local markerHeight = UI:Scale(data.judgement_line_width)
	local centreSize = UI:Scale(data.centre_marker_size)
	local segment = width / 6
	local iconSize = UI:Scale(data.iconSize)
	local x = (ScrW() - width) * 0.5
	local y = ScrH() - UI:Scale(id == "hud.simple" and 205 or 350)
	local padding = UI:Scale(5)
	local tickWidth = mx(UI:Scale(1), 1)
	local maxWindow = data.maxHitWindow
	local lineThickness = clamp(data.JudgementLineThickness, data.MinValue, data.MaxValue)

	if client:IsBot() then
		DrawText("Replay estimate", "HUDTimer", x + width * 0.5, y - markerHeight, BarHitMeterTick, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end

	lineThickness = math.Round(lineThickness / data.Precision) * data.Precision
	lineThickness = mx(UI:Scale(lineThickness), 1)

	local BaselineThickness = data.BaseBGThickness 
	local axisY = y - BaselineThickness * 0.5

	-- Background
	SetDrawColor(BarHitMeterOuter)
	DrawRect(x, axisY, segment + 1, BaselineThickness)
	DrawRect(x + segment * 5, axisY, segment, BaselineThickness)

	SetDrawColor(BarHitMeterMiddle)
	DrawRect(x + segment, axisY, segment + 1, BaselineThickness)
	DrawRect(x + segment * 4, axisY, segment + 1, BaselineThickness)

	SetDrawColor(BarHitMeterPerfect)
	DrawRect(x + segment * 2, axisY, segment * 2 + 1, BaselineThickness)

	local now = ct()
	local totalLifetime = BarHitMeterFadeIn + BarHitMeterFadeOut

	-- Judgements
	for i = 1, data.judgementCount do 
		local judgement = data.judgements[i]
		if not judgement then continue end

		local age = now - judgement.time
		if age >= totalLifetime then 
			data.judgements[i] = nil
			continue
		end

		local alpha
		if age < BarHitMeterFadeIn then 
			alpha = clamp(age / BarHitMeterFadeIn, 0, 1) * BarHitMeterAlpha
		else
			alpha = clamp((totalLifetime - age) / BarHitMeterFadeOut, 0, 1) * BarHitMeterAlpha
		end

		local offset = judgement.offset
		local ratio = abs(offset) / maxWindow
		local colour = ratio <= 1 / 3 and BarHitMeterPerfect or (ratio <= 2 / 3 and BarHitMeterMiddle or BarHitMeterOuter)
		local relative = clamp((offset / maxWindow + 1) * 0.5, 0, 1)
		local judgementX = x + relative * width

		draw_RoundedBox(50, judgementX - lineThickness * 0.5, y - markerHeight * 0.5, lineThickness, markerHeight, Color(colour.r, colour.g, colour.b, alpha))
	end

	SetDrawColor(BarHitMeterTick)

	-- Centre
	local centreX = x + width * 0.5
	draw_RoundedBox(centreSize * 0.5, centreX - centreSize * 0.5, y - centreSize * 0.5, centreSize, centreSize, BarHitMeterCentre)

	local innerSize = centreSize * 0.5
	draw_RoundedBox(innerSize * 0.5, centreX - innerSize * 0.5, y - innerSize * 0.5, innerSize, innerSize, BarHitMeterCentreInner)

	local average = clamp(GetBarHitMeterAverage(data, now) / maxWindow, -1, 1)
	local averageX = x + ((average + 1) * 0.5) * width

	-- Arrow
	DrawText("^", "HUDTimerKindaUltraBig", averageX, y + markerHeight * 0.5 + UI:Scale(2), BarHitMeterTick, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	-- Slow
	surface.SetMaterial(matTortoise)
	surface.SetDrawColor(BarHitMeterTick)
	surface.DrawTexturedRect(x - UI:Scale(12) - iconSize, y - iconSize * 0.5, iconSize, iconSize)

	-- Fast
	surface.SetMaterial(matHare)
	surface.SetDrawColor(BarHitMeterTick)
	surface.DrawTexturedRect(x + width + UI:Scale(12), y - iconSize * 0.5, iconSize, iconSize)
end

cvars.AddChangeCallback("bhop_hiterrormeter", function(_, _, new)
	if new == "0" then
		HUD:ResetBarHitMeter()
	end
end, "BarHitErrorMeter")

-------------------------------
-- Display MMod Strafe Trainer
-------------------------------
function HUD:MModTrainerDisplay()
    local mode = setting_syncmode:GetInt()
    local isDynamic = setting_dynamicsync:GetBool()
    local flipIt = setting_flipsync:GetBool()

    if mode == 0 then return end 

    local ply = Track:GetTrainerTarget()
    if not IsValid(ply) then return end 

    local sample = Track:GetTrainerSample(ply)
    local vel = sample and sample.velocity or ply:GetVelocity()
    if vel:Length2D() < Movement.WalkSpeed then return end 

    local yawRatio = yawTotal / BUFFER
    local gainRatio = gainTotal / BUFFER
    local ratio = ratioTotal / BUFFER
    local sw, sh = ScrW(), ScrH()

    -- Bar size
    local w, h = UI:Scale(300), UI:Scale(16)
    local x = sw * 0.5 - w * 0.5

    -- Check HUD Theme
    local theme, id = Theme:GetPreference("HUD")

    local y = sh - 350
    if id == "hud.simple" then y = sh - UI:Scale(175) end 

	if ply:IsBot() then
		DrawText("Replay estimate", "HUDTimer", sw * 0.5, y - UI:Scale(8), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end

	local col_bg, col_outline = Color(45, 45, 45), Color(38, 38, 38)
	local thickness = 5

	SetDrawColor(col_outline)
	DrawRect(x - thickness, y - thickness, w + thickness * 2, h + thickness * 2)

	SetDrawColor(col_bg)
	DrawRect(x, y, w, h)

    local fill
    if mode == 1 then 
        fill = fl(clamp(yawRatio * w, 0, w))
    elseif mode == 2 then 
        fill = fl(clamp(yawRatio * (w * 0.5), 0, w))
    end

    local col = color_white
    if setting_gaincolsync:GetBool() and moving then col = GetRawGainColor(gainRatio) end 

    local dir = strafeDir
    if flipIt then dir = -dir end 

    local blockW = UI:Scale(35)
    local half = blockW * 0.48

    if mode == 3 then 
        if isDynamic and dir == 1 then ratio = 1 - ratio end
        local pos = x + clamp(ratio * w, half, w - half)

        SetDrawColor(col)
        DrawRect(pos - half, y, blockW, h)
        SetDrawColor(col_outline)
        DrawRect(x + w * 0.5, y, 1, h)

        return
    end

    if mode == 4 then 
        local dir = strafeDir
        if flipIt then dir = -dir end 

        local segment = w * 0.25

        syncOffset = syncOffset + (syncGain * dir * yawRatio * (1 - gainRatio))
        syncOffset = syncOffset % segment

        local col = color_white
        if setting_gaincolsync:GetBool() and moving then 
            col = GetRawGainColor(gainRatio)
        end

		ScissorRect(x, y, x + w, y + h, true)

		SetDrawColor(col)

		local stripe = w * 0.18
		local step = stripe * 2
		local pos = x - syncOffset

		while pos < x + w do 
			DrawRect(pos, y, stripe, h)
			pos = pos + step
		end

		ScissorRect(0, 0, 0, 0, false)

        return
    end

    SetDrawColor(col)

    if isDynamic then 
        if dir == 1 then 
            if mode == 1 then 
                DrawRect((x + w) - fill, y, fill, h)
            else
                DrawRect(x, y, fill, h)
            end
        elseif dir == -1 then 
            if mode == 1 then 
                DrawRect(x, y, fill, h)
            else
                DrawRect((x + w) - fill, y, fill, h)
            end
        end
            if mode == 2 then 
            SetDrawColor(col_outline)
            DrawRect(x + (w * 0.5) - 1, y, 1, h)
        end
    else
        DrawRect(x, y, fill, h)
    end
end

-------------------------------
-- Roblox Gauge
-------------------------------
local matBackground = Material("bhop/gauge/background.png", "smooth")
local matNeedle = Material("bhop/gauge/needle.png", "smooth")
local needlePivot = 0.865

-------------------------------
-- Custom Pivot Needle
-------------------------------
local function DrawNeedle(pivotX, pivotY, w, h, angle)
    -- The needle is centred horizontally; rotate its texture centre around the hub.
    local offset = h * (0.5 - needlePivot)
    local rotation = rad(angle)

    surface.SetMaterial(matNeedle)
    SetDrawColor(255, 255, 255, 255)

    surface.DrawTexturedRectRotated(pivotX + sin(rotation) * offset, pivotY + cos(rotation) * offset, w, h, angle)
end

-------------------------------
-- Display Roblox Gauge
-------------------------------
function HUD:RobloxGaugeDisplay()
    if not setting_robloxgauge:GetBool() then return end
    local target = Track:GetTrainerTarget()
    if not IsValid(target) then return end

    local w = UI:Scale(250)
    local h = w * (837 / 1448)

    local x = ScrW() - UI:Scale(160) - w
    local y = ScrH() - UI:Scale(10) - h
    local pivotX = x + w * 0.5
    local pivotY = y + h * needlePivot

    surface.SetMaterial(matBackground)
    SetDrawColor(255, 255, 255, 255)
    surface.DrawTexturedRect(x, y, w, h)

    local gauge = RobloxGaugeData.active and RobloxGaugeData.gauge or 0
    local angle = (1 - gauge) * 90

    DrawNeedle(pivotX, pivotY, w, h, angle)

    if target:IsBot() then
        DrawText("Replay estimate", "HUDTimer", x + w * 0.5, y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end
end

-----------------------------
-- Draw Offset HUD
-----------------------------
function HUD:DrawOffsetHUD()
	local client = lp()
	if not IsValid(client) then return end
	if setting_offsets:GetInt() == 0 then return end

	if not client.offsetExpire or ct() > client.offsetExpire then return end
	local text = fo("%d (%d)", client.offset or 0, client.offsetRepeats or 0)

	if client.offsetOverlap then text = text .. L("hud_offset_overlap") end
	if client.offsetNoPress then text = text .. L("hud_offset_no_press") end

	local textColor = GetOffsetColor(client.offset or 0)
	DrawText(text, "HUDTimerKindaUltraBig", ScrW() * 0.5, ScrH() * 0.5, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-----------------------------
-- Draw Perfect Jump HUD
-----------------------------
function HUD:DrawPerfJumpHUD()
    if not settings_jumptrackerdisplay:GetBool() then return end

    local client = lp()
    if not IsValid(client) then return end

    local jumps = client.scrolljumps or 0
    local perfs = client.scrollperfs or 0
    local percentage = jumps > 0 and (perfs / jumps) * 100 or 0

	local x, y = ScrW() / 2, ScrH() / 2 + UI:Scale(240)

	DrawText(L("hud_perfs", nil, {percent = fo("%.0f", percentage), perfs = fo("%d", perfs), jumps = fo("%d", jumps)}), "HUDMessage", x, y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local colorInactive = Color(100, 100, 100, 150)
local function DrawKey(x, y, txt, active)
    draw.SimpleText(txt, "hud.mmod", x, y, active and color_white or colorInactive, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function DrawKeyText(x, y, txt, active)
    draw.SimpleText(txt, "hud.mmodtext", x, y, active and color_white or colorInactive, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function DrawKeyTextNumbers(x, y, txt, active)
    draw.SimpleText(txt, "hud.mmodtext", x, y, active and color_white or colorInactive, TEXT_ALIGN_RIGHT, TEXT_ALIGN_LEFT)
end

local function GetBindKey(bind, fallback)
    local key = input.LookupBinding(bind)

    if not key or key == "" then
        return fallback
    end

    return string.upper(key)
end

-----------------------------
-- ShowKeys Draw HUD
-----------------------------
function HUD:ShowKeys()
    if not showkeys:GetBool() then return end

    local sw, sh = ScrW(), ScrH()
	local w, h = surface.GetTextSize(text)
    local x, y
    local pos = showkeys_pos:GetInt()
	local client, displayButtons = GetShowKeysData()
	if not IsValid(client) then return end

    if pos == 2 then 
        x = sw / 2 + UI:Scale(735)
        y = sh - h - UI:Scale(190)
    else
        x = sw / 2
        y = sh / 2 - h + UI:Scale(20)
    end

	local spacing = UI:Scale(24)

	DrawKey(x, y - UI:Scale(10), GetBindKey("+forward", "W"), fb(displayButtons, IN_FORWARD) ~= 0)
	DrawKey(x - spacing, y + spacing, GetBindKey("+moveleft", "A"), fb(displayButtons, IN_MOVELEFT) ~= 0)
	DrawKey(x, y + spacing + UI:Scale(32), GetBindKey("+back", "S"), fb(displayButtons, IN_BACK) ~= 0)
	DrawKey(x + spacing, y + spacing, GetBindKey("+moveright", "D"), fb(displayButtons, IN_MOVERIGHT) ~= 0)
	DrawKeyText(x, y + UI:Scale(78), L("key_jump"), fb(displayButtons, IN_JUMP) ~= 0)
	DrawKeyText(x, y + UI:Scale(98), L("key_duck"), fb(displayButtons, IN_DUCK) ~= 0)

    DrawKeyTextNumbers(x + UI:Scale(154), y + spacing - UI:Scale(2), "(  " .. (client.keypresses or 0) .. "  )", true)
	DrawKeyTextNumbers(x + UI:Scale(154), y + UI:Scale(78), "(  " .. (client.jumps or 0) .. "  )", true)
end

local spechud = CreateClientConVar("bhop_hidespec", 0, true, false, "Draw spectator hud", 0, 1)
concommand.Add("bhop_hidespec_toggle", function(client, cmd, args)
	spechud:SetBool(not spechud:GetBool())
end)

local jumpTickValue = 0
local lastUpdateTime = 0
local displayDuration = 0.5
local fadeDuration = 1.5
local fjtalpha = 0

-----------------------------
-- Capture Data for FJT
-----------------------------
NETWORK:GetNetworkMessage("FJT", function(_, data)
    jumpTickValue = tonumber(data[1]) or 0

    lastUpdateTime = ct()
    fjtalpha = 255
end)

function HUD:DrawFJT()
    if not setting_fjthud:GetBool() then return end

	if lastUpdateTime + fadeDuration < ct() then 
		fjtalpha = fjtalpha - 0.5
	end 

	DrawText(L("fjt_value", nil, {value = jumpTickValue}), "HUDMessage", ScrW() / 2, ScrH() / 2 - UI:Scale(30), GetFJTColour(jumpTickValue, fjtalpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-----------------------------
-- Max Trys HUD
-----------------------------
function HUD:DrawTrys()
	local client = LocalPlayer()
    if not setting_trys:GetBool() then return end

	DrawText(L("try_count", nil, {count = client.maxtrys or 0}), "HUDTimerKindaUltraBig", ScrW() - UI:Scale(100), ScrH() - UI:Scale(35), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-----------------------------
-- LandFix HUD
-----------------------------
function HUD:DrawLandFix()
	local client = LocalPlayer()
    if not settings_landingfixhud:GetBool() then return end

	local width = 200
	local height = 50
	local xPos = (ScrW() / 2) - (width / 2)
	local yPos = ScrH() - 90 - height
	local modes = { [0] = "landfix_disabled", [1] = "landfix_off", [2] = "landfix_haze" }

	local landingMode = client.landing_mode or 1

	DrawText(L("landfix") .. ": " .. L(modes[landingMode] or "unknown"), "HUDTimer", ScrW() - UI:Scale(155), ScrH() * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT)
end

-----------------------------
-- Energy Boost HUD
-----------------------------
function HUD:EnergyBoost()
	local client = LocalPlayer()
	if not IsValid(client) then return end
	if TIMER:GetStyle(client) ~= 19 then return end

	local energy = client.energy or 100
	energy = clamp(fl(energy), 0, 100)

	-- sizes
	local w, h = UI:Scale(220), UI:Scale(40)
	local x = (ScrW() * 0.5) - (w * 0.5)
	local y = ScrH() - UI:Scale(340)
	local pad = UI:Scale(4)

	draw_RoundedBox(0, x, y, w, h, UI_PRIMARY)
	draw_RoundedBox(0, x + pad, y + pad, w - (pad * 2), h - (pad * 2), UI_SECONDARY)
	draw_RoundedBox(0, x + pad, y + pad, (w - (pad * 2)) * (energy / 100), h - (pad * 2), GetEnergyColor(energy))

	-- text
	DrawText(L("energy", nil, {energy = energy, max = 100}), "HUDTimerMedThick", x + (w * 0.5), y + (h * 0.5), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-----------------------------
-- Spectator HUD List
-----------------------------
function HUD:DrawSpecHUD()
	if spechud:GetBool() then return end

	local client = lp()
	if not IsValid(client) then return end

	local target
	if client:Alive() and client:Team() ~= TEAM_SPECTATOR then
		target = client
	elseif client:Team() == TEAM_SPECTATOR then
		local observerMode = client:GetObserverMode()
		if observerMode == OBS_MODE_IN_EYE or observerMode == OBS_MODE_CHASE then
			target = client:GetObserverTarget()
		end
	end

	if not IsValid(target) then return end

	local networked = target.SpectatorList
	local spectators = {}
	local hasLocalPlayer = false

	if istable(networked) then
		for i = 1, #networked do
			local spectator = networked[i]
			if not IsValid(spectator) or not spectator:IsPlayer() then continue end
			if spectator ~= client and spectator:GetNWBool("IncognitoSpectate", false) then continue end

			tbl(spectators, spectator)
			hasLocalPlayer = hasLocalPlayer or spectator == client
		end
	end

	if client:Team() == TEAM_SPECTATOR and client:GetObserverTarget() == target and client:GetNWBool("IncognitoSpectate", false) and not hasLocalPlayer then
		tbl(spectators, client)
	end

	if #spectators == 0 then return end

	local phrase = target == client and "spectating_you" or "spectating_player"
	local text = L(phrase, client, {player = target:GetName(), count = #spectators})
	local x = ScrW() - UI:Scale(20)
	local y = ScrH() / 2

	DrawText(text, "ui.mainmenu.button", x, y - (#spectators * UI:Scale(10)), color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	for i = 1, #spectators do
		DrawText(spectators[i]:GetName(), "ui.mainmenu.button", x, y + (i * UI:Scale(20)) - (#spectators * UI:Scale(10)), color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

-----------------------------
-- HUD:DrawTargetIDs
-----------------------------
function HUD:DrawTargetIDs()
	local lpc = lp()

	if not setting_targetid:GetBool() then return end

	if not IsValid(lpc) then return end
	if lpc:Team() == ts then return end
	
	if not clients or ct() - lastCheck > 2 then 
		lastCheck = ct()
		clients = player.GetAll()
	end

	local eyePos = lpc:EyePos()
	local aimVec = lpc:GetAimVector()

	for i = 1, #clients do 
		local client = clients[i]

	    if client:IsBot() then continue end
		if client == lpc or not client:Alive() then continue end

		local style = TIMER:GetStyle(client)
		local mode = TIMER:GetMode(client)

		Styles[client] = TIMER:GetFullStateByStyleMode(style, mode)

		local ppos = client:GetPos()
		local dir = client:EyePos() - eyePos

		dir:Normalize()

		if aimVec:Dot(dir) <= 0.95 then continue end

		local pos2d = (client:EyePos() - Vector(0, 0, 10)):ToScreen()

		DrawText(client:Name(), "HUDTimerUltraBig", pos2d.x, pos2d.y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

-----------------------------
-- HUD:Draw
-----------------------------
function HUD:Draw(style, client, data)
	-- Zone edit
	if ZEdit and ZEdit.state then 
		ZEdit:Draw()
		return
	end

	local theme, id = Theme:GetPreference("HUD")

	-- If theme ID is invalid or missing
	if not id or not self.Themes or not self.Themes[id] then id = "hud.simple" end

	-- SSJ
	if id ~= "hud.simple" and not setting_momssj:GetBool() then HUD:JHUD() end

	-- HUD
	self.Themes[id](client, data)
	self:DrawSpecHUD()
	self:DrawTargetIDs()
	self:DrawPerfJumpHUD()
	self:DisplayTrainerHUD()
	self:BarHitMeter(client, id)
	self:DrawOffsetHUD()
	self:DrawTrys()
	self:ShowKeys()
	self:MModTrainerDisplay()
	self:DrawFJT()
	self:DrawLandFix()
	self:EnergyBoost()
	self:RobloxGaugeDisplay()
end

-----------------------------
-- Disable Default HUDs
-----------------------------
local HUDItems = {CHudHealth = true, CHudBattery = true, CHudAmmo = true, CHudSecondaryAmmo = true, CHudSuitPower = true}
function GM:HUDShouldDraw(element)
	if element == "CHudCrosshair" then
		return setting_defaultcrosshair:GetBool()
	end

	if HUDItems[element] then 
		return false 
	end 

	return true 
end

function GM:HUDDrawTargetID() return false end 

-----------------------------
-- Get WR
-----------------------------
local function GetWR()
	local o = IsValid(lp():GetObserverTarget()) and lp():GetObserverTarget() or lp()
	local s = TIMER:GetStyle(o)
	local m = TIMER:GetMode(o)
	if (not TIMER.WorldRecord) then return 0 end

	return TIMER.WorldRecord[m] and (TIMER.WorldRecord[m][s] and TIMER.WorldRecord[m][s].time or 0) or 0
end

-----------------------------
-- Get Time Piece
-----------------------------
local function GetTimePiece(nCompare, nStyle)
    local wr = GetWR()

    -- no WR?
    if wr <= 0 then return "" end

    local nDifference = nCompare - wr
    local nAbs = abs(nDifference)

    if nDifference < 0 then 
        return fo(" [ -%.2d:%.2d]", fl(nAbs / 60), fl(nAbs % 60))
    elseif nDifference == 0 then 
        return L("hud_wr_marker")
    else
        return fo(" [+%.2d:%.2d]", fl(nAbs / 60), fl(nAbs % 60))
    end
end

-----------------------------
-- GM:HUDPaintBackground
-----------------------------
function GM:HUDPaint()
end

-----------------------------
-- GM:HUDPaintBackground
-----------------------------
function GM:HUDPaintBackground()
	local nWidth, nHeight, nHalfW = ScrW(), ScrH() - UI:Scale(30), ScrW() / 2
	local lpc = lp()
	
	if not IsValid(lpc) then return end
	if setting_hud:GetInt() == 0 then return end

	if lpc:Team() == TEAM_SPECTATOR then 
		local ob = lpc:GetObserverTarget()
		if IsValid(ob) and ob:IsPlayer() then 
			local style = TIMER:GetStyle(ob)
			local tstyle = TIMER:TranslateStyle(style)
	
			local nCurrent, rec, velocity = TIMER:GetTime(ob) or 0, select(2, TIMER:GetPersonalBest(ob, ob.mode, ob.style)) or 0, ob:GetVelocity():Length2D()
			HUD:Draw(2, ob, {pos = {Xo, Yo}, pb = rec, current = nCurrent, curTp = GetTimePiece(nCurrent, style), recTp = GetTimePiece(rec, style)})
		end
	else
		local style = TIMER:GetStyle(lpc)
		local tstyle = TIMER:TranslateStyle(style)
		local nCurrent, velocity, PB = TIMER:GetTime(lpc) or 0, lpc:GetVelocity():Length2D(), select(2, TIMER:GetPersonalBest(lpc, lpc.mode, lpc.style)) or 0
		HUD:Draw(2, lpc, {pos = {Xo, Yo}, pb = PB, current = nCurrent, curTp = GetTimePiece(nCurrent, style), recTp = GetTimePiece(PB, style)})
		
		local w = lpc:GetActiveWeapon()
		if IsValid(w) and w.Clip1 then 
			local ammo = lpc:GetAmmoCount(w:GetPrimaryAmmoType())
			local clip = w:Clip1() .. " / " .. ammo
			if nAmmo == 0 then return end
			DrawText(clip, "HUDHeader", nWidth - UI:Scale(18), ScrH() - UI:Scale(18), shadow, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			DrawText(clip, "HUDHeader", nWidth - UI:Scale(20), ScrH() - UI:Scale(20), color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end
end
