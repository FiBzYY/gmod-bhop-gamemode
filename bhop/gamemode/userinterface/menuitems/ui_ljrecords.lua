-- LJ Records

LJList = {}
local currentmap = game.GetMap()
local ctype, cstyle = 1, 1
local AMOUNT, HASMORE = {}, {}
local CURRENT = 0
local listrequest, detailrequest = 0, 0
local listfailed = false
local detailWindow, refreshLJList

local function RequestLJTop(jumpType, style, page)
	listrequest = listrequest + 1
	listfailed = false
	UI:SendCallback("RequestLJTop", {jumpType, style, page or 1, currentmap, listrequest})
end

UI:AddListener("LJTopList", function(_, data)
	local records, amount, page, map = data[1], data[2], data[3], data[4]
	local jumpType, style, request = data[5], data[6], data[7]
	if request ~= listrequest or map ~= currentmap or jumpType ~= ctype or style ~= cstyle then return end
	listfailed = data[8] == false
	if listfailed then return end

	LJList[map] = LJList[map] or {}
	LJList[map][jumpType] = LJList[map][jumpType] or {}
	local list = LJList[map][jumpType][style]
	if page == 1 then list = {} end
	if not list or #list ~= (page - 1) * 50 then return end
	for _, row in ipairs(records) do list[#list + 1] = row end
	LJList[map][jumpType][style] = list

	AMOUNT[map] = AMOUNT[map] or {}
	AMOUNT[map][jumpType] = AMOUNT[map][jumpType] or {}
	AMOUNT[map][jumpType][style] = amount
	HASMORE[map] = HASMORE[map] or {}
	HASMORE[map][jumpType] = HASMORE[map][jumpType] or {}
	HASMORE[map][jumpType][style] = page * 50 < amount
	CURRENT = #list

	if UpdateLJList then UpdateLJList(page, page * 50 < amount) end
end)

UI:AddListener("InvalidateLJList", function(_, data)
	local jumpType = table.KeyFromValue(TIMER.LJTypes, data[1])
	local style = data[2]
	if not jumpType then return end
	for _, types in pairs(LJList) do
		if types[jumpType] then types[jumpType][style] = nil end
	end
	if jumpType == ctype and style == cstyle and refreshLJList then refreshLJList() end
end)

UI:AddListener("RetrieveLJStats", function(_, data)
	local panel = detailWindow
	if not IsValid(panel) or panel.request ~= data[7] or panel.steamid ~= data[5]
		or panel.jumpType ~= data[1] or panel.style ~= data[2] or panel.mode ~= data[8] then return end

	panel:SetRecord(data[3] == 1 and data[6] or nil, data[4])
end)

local function translate(mode)
	return TIMER:TranslateMode(mode) == "" and L("menu_normal") or TIMER:TranslateMode(mode)
end

function UI:OpenLJRecord(data, place)
    if IsValid(detailWindow) then detailWindow:Remove() end
    detailrequest = detailrequest + 1

    local request = detailrequest
    local pad, step = self:Scale(12), self:Scale(24)
    local top, footer = 30 + self:Scale(8), self:Scale(48)
    local width = math.min(self:Scale(720), ScrW() - self:Scale(24))
    local height = math.min(top + self:Scale(390) + footer, ScrH() - self:Scale(40))
    local base = self:BasePanel(width, height)

    detailWindow = base
    base.request, base.steamid = request, data.steamid
    base.jumpType, base.style, base.mode = data.type, data.style, data.mode
    self:DrawBanner(base, L("menu_ssj_statistics", nil, {type = data.type, style = TIMER:TranslateStyle(data.style)}))

    local scroll = base:Add("DScrollPanel")
    scroll:SetPos(0, top)
    scroll:SetSize(width, height - top - footer)

    local bar = scroll:GetVBar()

    bar:SetWide(self:Scale(8))
    bar:SetHideButtons(true)
    bar.Paint = function() end
    bar.btnGrip.Paint = function(_, w, h)
        surface.SetDrawColor(UI_ACCENT)
        surface.DrawRect(0, 0, w, h)
    end

    local content = scroll:Add("DPanel")
    content:SetSize(width - bar:GetWide(), self:Scale(390))

    local status = L("menu_loading_record")
    local rows, cards, recordName, recordMap = {}, {}, "", ""
    local columns = {L("menu_strafe"), L("menu_speed"), L("menu_gain"), L("menu_sync")}
    local positive, negative = Color(50, 200, 50), Color(200, 50, 50)

    local function number(value, suffix, precision)
        return value ~= nil and tostring(math.Round(tonumber(value) or 0, precision or 2)) .. (suffix or "") or L("menu_not_recorded")
    end

    function base:SetRecord(record, jumps)
        if not record then status = L("menu_record_unavailable"); return end
        status = nil
        recordName = record.name or data.name or L("unknown")
        recordMap = (L("menu_label_map") .. " ") .. (record.map or L("unknown"))
        local date = tonumber(record.date)
        cards = {
            {
                {L("menu_label_long_jump_stats") .. " ", number(record.distance, " units", 3)},
                {L("menu_label_sync") .. " ", number(record.sync, "%")},
                {L("menu_label_strafes") .. " ", number(record.strafes)},
                {L("menu_gain") .. ": ", number(record.gain, " u/s")}
            },
            {
                {L("menu_label_placement") .. " ", "#" .. place},
                {L("menu_mode") .. ": ", translate(record.mode)},
                {L("menu_label_steamid") .. " ", record.steamid},
                {L("menu_label_date") .. " ", date and os.date("%d/%m/%Y %H:%M:%S", date) or tostring(record.date or L("menu_not_recorded"))}
            }
        }

        surface.SetFont("ui.mainmenu.button2")

        for _, card in ipairs(cards) do
            for _, field in ipairs(card) do field[3] = surface.GetTextSize(field[1]) end
        end

        rows = {}
        for i, jump in ipairs(jumps or {}) do
            local gain = tonumber(jump.gainPct)
            rows[i] = {
                tostring(i), number(jump.speed),
                gain and ((gain >= 0 and "+" or "") .. number(gain)) or L("menu_not_recorded"),
                number(jump.sync, "%"),
                color = gain and (gain > 0 and positive or gain < 0 and negative) or UI_TEXT1
            }
        end

        content:SetTall(UI:Scale(224) + math.max(#rows, 1) * step + pad)
    end

    function content:Paint(w, h)
        if status then
            draw.SimpleText(status, "ui.mainmenu.button", pad, step, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end

        draw.SimpleText(recordName, "ui.mainmenu.title", pad, step / 2, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(recordMap, "ui.mainmenu.button", pad, step * 1.5, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local cardWidth = (w - pad * 3) / 2
        for column, card in ipairs(cards) do
            local x, y = pad + (column - 1) * (cardWidth + pad), step * 2 + pad

            surface.SetDrawColor(UI_SECONDARY)
            surface.DrawRect(x, y, cardWidth, step * 4 + pad)

            for i, field in ipairs(card) do
                local rowY = y + pad / 2 + (i - 0.5) * step
                draw.SimpleText(field[1], "ui.mainmenu.button2", x + pad / 2, rowY, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(field[2], "ui.mainmenu.button", x + pad / 2 + field[3], rowY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        local y = UI:Scale(188)
        draw.SimpleText(L("menu_lj_breakdown"), "ui.mainmenu.title", pad, y, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        y = y + pad

        local columnWidth = (w - pad * 2) / #columns
        surface.SetDrawColor(UI_TRI)
        surface.DrawRect(pad, y, w - pad * 2, step)

        for i, label in ipairs(columns) do
            draw.SimpleText(label, "ui.mainmenu.button2", pad + (i - 1) * columnWidth + pad / 2, y + step / 2, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        for i, row in ipairs(rows) do
            local rowY = y + i * step
            if i % 2 == 0 then
                surface.SetDrawColor(UI_SECONDARY)
                surface.DrawRect(pad, rowY, w - pad * 2, step)
            end

            for column = 1, #columns do
                draw.SimpleText(row[column], "ui.mainmenu.button", pad + (column - 1) * columnWidth + pad / 2, rowY + step / 2, column == 3 and row.color or UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        if #rows == 0 then
            draw.SimpleText(L("menu_no_jump_breakdown"), "ui.mainmenu.button", pad, y + step * 1.5, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local buttonWidth = (width - pad * 4) / 3
    BuildSleekButton(base, pad, height - footer + pad / 2, buttonWidth, self:Scale(30), L("menu_steam_profile"), function()
        gui.OpenURL("https://steamcommunity.com/profiles/" .. util.SteamIDTo64(data.steamid))
    end)

    BuildSleekButton(base, pad * 2 + buttonWidth, height - footer + pad / 2, buttonWidth, self:Scale(30), L("menu_copy_steamid"), function()
        SetClipboardText(data.steamid)
    end)

    BuildSleekButton(base, pad * 3 + buttonWidth * 2, height - footer + pad / 2, buttonWidth, self:Scale(30), L("menu_close"), function() base:Remove() end)
    self:SendCallback("RequestLJStats", {data.steamid, data.type, data.style, data.mode, request})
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

	local FORMATTED_TYPES = {}
	for k, v in ipairs(TIMER.LJTypes) do
		table.insert(FORMATTED_TYPES, { v, k })
	end

	pan.mode = BuildDropdown(pan, width - UI:Scale(200), 0, UI:Scale(200), UI:Scale(30), FORMATTED_TYPES, 1)
	ctype = 1
	pan.style = BuildDropdown(pan, width - UI:Scale(380), 0, UI:Scale(170), UI:Scale(30), STYLES, pl.style)
	cstyle = pl.style

	pan.themec = UI.mainmenu.themec

	function ChangeType(tbl)
		ctype = 1
		pan.mode:Clear()

		for k, v in SortedPairs(tbl) do 
			pan.mode:AddChoice(translate(v), v)
		end

		pan.mode:SetValue(L("menu_normal"))
	end
	CHANGE_LJTYPE = ChangeType

	currentmap = game.GetMap()

	pan.LJScrollPan = UI:ScrollablePanel(pan, 0, UI:Scale(39), width, height - UI:Scale(44), {
		{L("menu_place"), L("menu_name"), "LJ"}, 4, {0, 0.5, 3.8}, nil, true
	})
	pan.LJScrollPan.nosort = true
	local scroll = pan.LJScrollPan

	function pan.LJScrollPan:Think()
		if self:GetVBar():GetScroll() + self:GetTall() + 40 >= #(self.contents or {}) * 40 then
			self:HitBottom()
		end
	end

	function pan.LJScrollPan.HitBottom() end

	function UpdateLJList(page, hasmore)
		if not IsValid(scroll) or pan.LJScrollPan ~= scroll then return end
		if page > 1 and #(scroll.contents or {}) ~= (page - 1) * 50 then return end
		local list = LJList[currentmap] and LJList[currentmap][ctype] and LJList[currentmap][ctype][cstyle]
		if not list then return end
		if page == 1 then
			for _, row in ipairs(scroll.contents or {}) do row:Remove() end
			scroll.contents = {}
			scroll.scrollbar = false
			scroll:GetVBar():SetScroll(0)
		end
		for i = ((page - 1) * 50) + 1, page * 50 do 

			if not LJList[currentmap][ctype][cstyle][i] then break end 
			local data = LJList[currentmap][ctype][cstyle][i]
			UI:MapScrollable(pan.LJScrollPan, {i, {'name', data.steamid}, math.Round(data.distance, 3)}, {4, {0, 0.5, 3.3}}, function()
				UI:OpenLJRecord(data, i)
			end)
		end

		CURRENT = #(scroll.contents or {})
		scroll.HitBottom = function() end
		if page * 50 < AMOUNT[currentmap][ctype][cstyle] then
			local jumpType, style = ctype, cstyle
			scroll.HitBottom = function()
				if ctype ~= jumpType or cstyle ~= style then return end
				scroll.HitBottom = function() end
				if list[page * 50 + 1] then
					UpdateLJList(page + 1, HASMORE[currentmap][ctype][cstyle])
				else
					RequestLJTop(jumpType, style, page + 1)
				end
			end
		end
	end

	function ChangeLJList(hault)
		if not IsValid(scroll) or pan.LJScrollPan ~= scroll then return end
		scroll.HitBottom = function() end
		scroll:GetVBar():SetScroll(0)
		CURRENT = 0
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

	refreshLJList = function()
		if not IsValid(scroll) or pan.LJScrollPan ~= scroll then return end
		ChangeLJList(true)
		RequestLJTop(ctype, cstyle)
	end

	if LJList[currentmap] and LJList[currentmap][ctype] and LJList[currentmap][ctype][cstyle] then
		ChangeLJList()
	else
		RequestLJTop(ctype, cstyle)
	end

	function pan:Paint()
		local list = LJList[currentmap] and LJList[currentmap][ctype] and LJList[currentmap][ctype][cstyle]
		if list then
			draw.SimpleText(L("menu_lj_count", nil, {shown = CURRENT, total = AMOUNT[currentmap][ctype][cstyle]}), "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if #list == 0 then
				draw.SimpleText(L("menu_no_lj_records"), "ui.mainmenu.title", width / 2, height / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		else
			local message = listfailed and "menu_record_unavailable" or "menu_loading_lj"
			draw.SimpleText(L(message), "ui.mainmenu.title", width / 2, height / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end
