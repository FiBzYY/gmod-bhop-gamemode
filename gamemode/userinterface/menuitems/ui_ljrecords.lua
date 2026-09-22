-- LJ Records

local function GetWide(size)
	surface.SetFont("ui.mainmenu.button2")
	return select(1, surface.GetTextSize(size))
end
local function GetWide2(size)
	surface.SetFont("ui.mainmenu.button")
	return select(1, surface.GetTextSize(size))
end

LJList = {
	[game.GetMap()] = {}
}
local currentmap = game.GetMap()

local ctype = 1
local cstyle = 1

local AMOUNT = {
	[game.GetMap()] = {}
}
local CURRENT = 0
local HASMORE = {
	[game.GetMap()] = {}
}

local function RequestLJTop(ssjtype, style, page)
	local map = currentmap == game.GetMap() and false or currentmap
	UI:SendCallback("RequestLJTop", {ctype, cstyle, page or 1, map})
end

function TIMER:GetLJTypeName(ctype)
	return ({
		[1] = "LongJump",
		[2] = "DropJump",
		[3] = "UpJump",
		[4] = "LadderJump"
	})[ctype] or "LongJump"
end

LJLISTADDFUNC = nil
UI:AddListener("LJTopList", function(_, data)
	local records = data[1]
	local amount = data[2]
	local page = data[3]
	local map = data[4]

	LJList[currentmap] = LJList[currentmap] or {}
	LJList[currentmap][ctype] = LJList[currentmap][ctype] or {}
	LJList[currentmap][ctype][cstyle] = LJList[currentmap][ctype][cstyle] or {}

	for _, row in ipairs(records) do
		table.insert(LJList[currentmap][ctype][cstyle], row)
	end

	AMOUNT[currentmap] = AMOUNT[currentmap] or {}
	AMOUNT[currentmap][ctype] = AMOUNT[currentmap][ctype] or {}
	AMOUNT[currentmap][ctype][cstyle] = amount

	CURRENT = #LJList[currentmap][ctype][cstyle]

	HASMORE[currentmap] = HASMORE[currentmap] or {}
	HASMORE[currentmap][ctype] = HASMORE[currentmap][ctype] or {}
	HASMORE[currentmap][ctype][cstyle] = math.ceil(amount / 50) > page

	UpdateLJList(page, math.ceil(amount / 50) > page)
end)

CurrentLJDisplay = {0, 0, 0}
UI:AddListener("RetrieveLJStats", function(_, data)
	local inner = data[1] -- unwrap the bloody nested table

	local ljTypeName = inner[1]
	local style = inner[2]
	local hasData = inner[3]
	local jumpList = inner[4]
	local targetSteamID = inner[5]
	local stats = inner[6]

	local list = LJList[currentmap] and LJList[currentmap][ctype] and LJList[currentmap][ctype][cstyle]
	if not list then
		return
	end

	for i, row in ipairs(list) do
		if row.steamid == targetSteamID then
			row.jumpList = jumpList
			row.ljStats = stats
			CurrentLJDisplayData = row
			return
		end
	end
end)

local function translate(mode)
	return TIMER:TranslateMode(mode) == "" and "Normal" or TIMER:TranslateMode(mode)
end

CHANGE_LJTYPE = nil
function BuildLJRecords(pan, option)
	local width, height = pan:GetSize()
	local col = UI_PRIMARY
	local pl = LocalPlayer()
	col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

	local STYLES = {}
	for k, v in SortedPairs(TIMER.StyleInfo) do
		table.insert(STYLES, {v.displayName, k})
	end

	local JUMP_LJ = 1
	local JUMP_DROP = 2
	local JUMP_UP = 3
	local JUMP_LADDER = 4

	local TYPES = {
		[JUMP_LJ] = "LongJump",
		[JUMP_DROP] = "DropJump",
		[JUMP_UP] = "UpJump",
		[JUMP_LADDER] = "LadderJump"
	}

	local FORMATTED_TYPES = {}
	for k, v in SortedPairs(TYPES) do
		table.insert(FORMATTED_TYPES, { v, k })
	end

	pan.mode = BuildDropdown(pan, width - 200, 0, 200, 30, FORMATTED_TYPES, 1)
	ctype = 1
	pan.style = BuildDropdown(pan, width - 380, 0 ,170, 30, STYLES, pl.style)
	cstyle = pl.style

	pan.themec = UI.mainmenu.themec

	function ChangeType(tbl)
		ctype = 1
		pan.mode:Clear()

		for k, v in SortedPairs(tbl) do 
			pan.mode:AddChoice(translate(v), v)
		end

		pan.mode:SetValue("Normal")
	end
	CHANGE_LJTYPE = ChangeType

	currentmap = game.GetMap()

	pan.LJScrollPan = UI:ScrollablePanel(pan, 0, 39, width, height - 44, {
		{"Place", "Name", "LJ"}, 4, {0, 0.5, 3.8}, nil, true
	})
	pan.LJScrollPan.nosort = true
	LJList = {}

	function pan.LJScrollPan:Think()
		local gripY = select(2, self.VBar.btnGrip:GetPos() )
		local gripH = self.VBar.btnGrip:GetTall()
		local btnY = select(2, self.VBar.btnDown:GetPos() )

		if gripY != 0 and (gripY + gripH + 20) >= btnY then 
			self:HitBottom()
		end
	end

	function pan.LJScrollPan.HitBottom() end

	if not LJList[currentmap] or not LJList[currentmap][ctype] or not LJList[currentmap][ctype][cstyle] then 
		RequestLJTop(ctype, cstyle)
	end

	function UpdateLJList(page, hasmore)
		for i = ((page - 1) * 50) + 1, page * 50 do 

			if not LJList[currentmap][ctype][cstyle][i] then break end 
			local data = LJList[currentmap][ctype][cstyle][i]
			local scrollable = UI:MapScrollable(pan.LJScrollPan, {i, {'name', data.steamid}, math.Round(data.distance , 3)}, { 4, {0, 0.5, 3.3}}, function(self)
				CurrentLJDisplay = false
				UI:SendCallback("RequestLJStats", {
					data.steamid,
					TIMER:GetLJTypeName(ctype),
					cstyle,
					currentmap
				})

				if pan.tmp then pan.tmp:Remove() end

				local w, h = UI.mainmenu.BASE:GetSize()
				pan.tmp = UI.mainmenu.BASE:Add('EditablePanel')
				pan.tmp:SetSize(w - 100, h - 200)
				pan.tmp:SetPos(50, 125)
				pan.tmp.themec = UI.mainmenu.themec
				pan.tmp.themet = UI.mainmenu.themet

				local w, h = pan.tmp:GetSize()
				pan.tmp.close = BuildSleekButton(pan.tmp, 10, h - 40, w - 20, 30, "Close", function() 
					pan.tmp:Remove()
					pan.tmp = nil
				end)

				function pan.tmp:Paint(width, height)
					surface.SetDrawColor(UI_PRIMARY)
					surface.DrawRect(0, 0, width, height)

					-- First Row 
					local yOffset = 50
					local xOffset = 15

					draw.SimpleText("General Statistics", "ui.mainmenu.title", xOffset, yOffset, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

					yOffset = yOffset + 24
					local distStr = math.Round(data.distance, 3) .. " u/s"
					draw.SimpleText("Long Jump Stats: ", 'ui.mainmenu.button2', xOffset, yOffset, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					draw.SimpleText(distStr, 'ui.mainmenu.button', xOffset + GetWide("Long Jump Stats:") + 6, yOffset, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

					local syncStr = data.sync
					draw.SimpleText("Sync: ", 'ui.mainmenu.button2', xOffset + 1, yOffset + 20, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					draw.SimpleText(syncStr .. "%", 'ui.mainmenu.button', xOffset + GetWide("Sync:") + 7, yOffset + 20, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

					local strafeStr = data.strafes
					draw.SimpleText("Strafes: ", 'ui.mainmenu.button2', xOffset, yOffset + 40, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					draw.SimpleText(strafeStr, 'ui.mainmenu.button', xOffset + GetWide("Strafes:") + 6, yOffset + 40, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

					-- DO TO: Points
					xOffset = width - 15 
					draw.SimpleText("Points: ", 'ui.mainmenu.button2', xOffset - GetWide2(200) - 2, yOffset, UI_ACCENT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					draw.SimpleText(10, 'ui.mainmenu.button', xOffset, yOffset, UI_TEXT1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

					local sid = data.steamid
					draw.SimpleText("SteamID: ", 'ui.mainmenu.button2', xOffset - GetWide2(sid) - 2, yOffset + 20, UI_ACCENT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					draw.SimpleText(sid, 'ui.mainmenu.button', xOffset, yOffset + 20, UI_TEXT1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

					local prof = "www.steamcommunity.com/profiles/" .. util.SteamIDTo64(data.steamid)
					draw.SimpleText("Profile: ", 'ui.mainmenu.button2', xOffset - GetWide2(prof) - 2, yOffset + 40, UI_ACCENT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					draw.SimpleText(prof, 'ui.mainmenu.button', xOffset, yOffset + 40, UI_TEXT1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

					local date = os.date('%d %B %Y at %I:%M:%S %p', data.date)
					draw.SimpleText("Date: ", 'ui.mainmenu.button2', xOffset - GetWide2(date) - 2, yOffset + 60, UI_ACCENT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					draw.SimpleText(date, 'ui.mainmenu.button', xOffset, yOffset + 60, UI_TEXT1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

					yOffset = yOffset + 100
					xOffset = 15

					draw.SimpleText("Detailed LJ Breakdown", "ui.mainmenu.title", xOffset, yOffset, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					yOffset = yOffset + 24

					local function GetSyncColor(sync)
						if sync == 0 then
							return Color(255, 255, 255)
						elseif sync >= 94 then
							return Color(0, 255, 255)
						elseif sync <= 90 then
							return Color(200, 0, 0)
						else
							return Color(255, 255, 255)
						end
					end

					local syncs = {}
					local gains = {}
					local speed = {}

					local jumps = CurrentLJDisplayData and CurrentLJDisplayData.jumpList or {}
					for i, jump in ipairs(jumps) do
						syncs[i] = jump.sync
						gains[i] = jump.gainPct
						speed[i] = jump.speed
					end


					-- Font setup
					local font = "ui.mainmenu.button"
					surface.SetFont(font)

					local col_padding = 10
					local col1 = surface.GetTextSize("Strafe") + col_padding
					local col2 = surface.GetTextSize("Speed") + col_padding
					local col3 = surface.GetTextSize("(+999)") + col_padding
					local col4 = surface.GetTextSize("Sync") + col_padding

					local boxWidth = col1 + col2 + col3 + col4 + 50
					local boxHeight = (20 * #syncs) + 100
					local boxX = 15
					local boxY = yOffset - 50

					-- Draw table header
					surface.SetDrawColor(UI_TRI)
					surface.DrawRect(boxX + 4, boxY + 55, boxWidth - 8, 25)

					draw.SimpleText("Strafe", font, boxX + 15, boxY + 58, color_white, 0, 0)
					draw.SimpleText("Speed", font, boxX + 15 + col1, boxY + 58, color_white, 0, 0)
					draw.SimpleText("Gain", font, boxX + 15 + col1 + col2, boxY + 58, color_white, 0, 0)
					draw.SimpleText("Sync", font, boxX + 15 + col1 + col2 + col3, boxY + 58, color_white, 0, 0)

					-- Draw each row
					for k, v in ipairs(syncs) do
						local rowY = boxY + 60 + k * 20

						surface.SetDrawColor(UI_SECONDARY)
						surface.DrawRect(boxX + 4, rowY - 2, boxWidth - 8, 20)

						local spd = speed[k]
						local gain = gains[k] or 0
						local gainColor = gain > 0 and Color(50, 200, 50) or (gain < 0 and Color(200, 50, 50) or UI_TEXT1)

						draw.SimpleText(k, font, boxX + 15, rowY, UI_TEXT1, 0, 0)
						draw.SimpleText(spd, font, boxX + 15 + col1, rowY, UI_TEXT1, 0, 0)
						draw.SimpleText((gain >= 0 and "+" or "") .. gain, font, boxX + 15 + col1 + col2, rowY, gainColor, 0, 0)
						draw.SimpleText(v .. "%", font, boxX + 15 + col1 + col2 + col3, rowY, UI_TEXT1, 0, 0)
					end

					-- Bottom bar
					surface.SetDrawColor(UI_SECONDARY)
					surface.DrawRect(boxX + 4, boxY + 60 + (#syncs + 1) * 20 - 2, boxWidth - 8, 8)


					UI:DrawBanner(pan.tmp, "Statistics for " .. data.name .. "'s #" .. i .. " " .. data.type .. " on " .. data.map .. " (" .. TIMER:TranslateStyle(cstyle) .. ")" )
				end
			end)
		end

		if hasmore then 
			timer.Simple(0.5, function()
			pan.LJScrollPan.HitBottom = function()
				RequestSSJ(ctype, cstyle, page + 1) 
				pan.LJScrollPan.HitBottom = function() end
			end end)
		end
	end

	function ChangeLJList(hault)
		-- wipey wipe 
		for k, v in pairs(pan.LJScrollPan.contents or {}) do 
			v:Remove()
			pan.LJScrollPan.contents[k] = nil
		end

		if pan.LJScrollPan.contents then 
			local base = pan.LJScrollPan
			if (#base.contents * 40) > base:GetTall() then 
				base.scrollbar = true
			else
				base.scrollbar = false 
			end
		end

		-- Addy add 
		if not hault then 
			UpdateLJList(1, HASMORE[currentmap][ctype][cstyle])
		end
	end

	function pan.mode:OnSelect(index, value, data)
		ctype = data
		if not LJList[currentmap] or not LJList[currentmap][ctype] or not LJList[currentmap][ctype][cstyle] then 
			ChangeLJList(true)
			RequestLJTop(ctype, cstyle, 1)
		else 
			CURRENT = #LJList[currentmap][ctype][cstyle]
			ChangeLJList()
		end
	end

	function pan.style:OnSelect(index, value, data)
		cstyle = data
		if not LJList[currentmap] or not LJList[currentmap][ctype] or not LJList[currentmap][ctype][cstyle] then 
			ChangeLJList(true)
			RequestLJTop(ctype, cstyle, 1)
		else 
			CURRENT = #LJList[currentmap][ctype][cstyle]
			ChangeLJList()
		end
	end

	function pan:Paint()
		if LJList and LJList[currentmap] and LJList[currentmap][ctype] and LJList[currentmap][ctype][cstyle] and #LJList[currentmap][ctype][cstyle] > 0 then 
			draw.SimpleText("Displaying "..CURRENT.."/"..AMOUNT[currentmap][ctype][cstyle].." LJ Records", "ui.mainmenu.button", 0, 15, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else 
			local w, h = UI.mainmenu.BASE:GetSize()
			draw.SimpleText("No LJ records avaliable", "ui.mainmenu.button", 0, 15, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText('Gathering LJ records please wait...', 'ui.mainmenu.title', w / 2, h / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end