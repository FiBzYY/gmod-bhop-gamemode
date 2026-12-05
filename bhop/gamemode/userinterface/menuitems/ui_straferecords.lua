-- SSJ Records
SSJList = {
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

local pending = {}
local requestID = 0
local UpdateSSJList = function() end
local RefreshSSJList

local function RequestSSJTop(ssjtype, style, page)
	page = page or 1
	local key = ssjtype .. ":" .. style .. ":" .. page

	if pending[key] then return end

	requestID = requestID + 1
	pending[key] = requestID

	local map = currentmap == game.GetMap() and false or currentmap

	UI:SendCallback("RequestSSJTop", {ssjtype, style, page, map, requestID})
end

SSJLISTADDFUNC = nil

UI:AddListener("SSJTopList", function(_, data)
	local records = data[1]
	local amount = data[2]
	local page = data[3]
	local map = data[4]

	local ssjtype, style = data[5], data[6]
	if not ssjtype or not style then return end
	local key = ssjtype .. ":" .. style .. ":" .. page
	if pending[key] ~= data[7] then return end
	pending[key] = nil

	SSJList[map] = SSJList[map] or {}
	SSJList[map][ssjtype] = SSJList[map][ssjtype] or {}

	if page == 1 then SSJList[map][ssjtype][style] = {} end
	local list = SSJList[map][ssjtype][style]
	if not list then return end

	for index, row in ipairs(records) do
		list[(page - 1) * 50 + index] = row
	end

	AMOUNT[map] = AMOUNT[map] or {}
	AMOUNT[map][ssjtype] = AMOUNT[map][ssjtype] or {}
	AMOUNT[map][ssjtype][style] = amount

	HASMORE[map] = HASMORE[map] or {}
	HASMORE[map][ssjtype] = HASMORE[map][ssjtype] or {}
	HASMORE[map][ssjtype][style] = math.ceil(amount / 50) > page

	if map == currentmap and ssjtype == ctype and style == cstyle then
		UpdateSSJList(page, math.ceil(amount / 50) > page)
	end
end)

UI:AddListener("InvalidateSSJList", function(_, data)
	local ssjtype, style = data[1], data[2]
	for map, types in pairs(SSJList) do
		if types[ssjtype] then types[ssjtype][style] = nil end
	end

	local prefix = ssjtype .. ":" .. style .. ":"
	for key in pairs(pending) do
		if string.sub(key, 1, #prefix) == prefix then pending[key] = nil end
	end

	if RefreshSSJList then RefreshSSJList(ssjtype, style) end
end)

local detailWindow
local detailRequest = 0

function UI:OpenSSJRecord(data, ssjtype, style)
    if IsValid(detailWindow) then detailWindow:Remove() end
    detailRequest = detailRequest + 1

    local request = detailRequest
    local pad, step = self:Scale(12), self:Scale(24)
    local top, footer = 30 + self:Scale(8), self:Scale(48)
    local width = math.min(self:Scale(720), ScrW() - self:Scale(24))
    local height = math.min(top + self:Scale(390) + footer, ScrH() - self:Scale(40))
    local base = self:BasePanel(width, height)

    detailWindow = base
    base.request, base.ssjtype, base.style, base.steamid = request, ssjtype, style, data.steamid
    self:DrawBanner(base, L("menu_ssj_statistics", nil, {type = ssjtype == 2 and L("menu_duck_ssj") or "SSJ", style = TIMER:TranslateStyle(style)}))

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
    local columns = {L("menu_jump"), L("menu_speed"), L("menu_gain"), L("menu_gain_percent"), L("menu_sync"), L("menu_strafes")}
    local positive, negative = Color(50, 200, 50), Color(200, 50, 50)

    local function number(value, suffix)
        return value ~= nil and tostring(math.Round(tonumber(value) or 0, 2)) .. (suffix or "") or L("menu_not_recorded")
    end

    function base:SetRecord(record)
        if not record then status = L("menu_record_unavailable"); return end
        status = nil
        recordName = record.name or data.name or L("unknown")
        recordMap = (L("menu_label_map") .. " ") .. (record.map or L("unknown"))
        cards = { {{(L("menu_label_speed") .. " "), number(record.speed, " u/s")}, {(L("menu_label_jumps") .. " "), "6"}, {(L("menu_label_strafes") .. " "), number(record.strafes)}, {(L("menu_label_avg_gain") .. " "), number(record.gain, "%")}},
			{{(L("menu_label_placement") .. " "), "#" .. (record.placement or 0)}, {(L("menu_label_rank_points") .. " "), number(record.points)},
			{(L("menu_label_steamid") .. " "), record.steamid}, {(L("menu_label_date") .. " "), tostring(record.date or L("menu_not_recorded"))}}
        }

        surface.SetFont("ui.mainmenu.button2")

        for _, card in ipairs(cards) do
            for _, field in ipairs(card) do field[3] = surface.GetTextSize(field[1]) end
        end

        for i, jump in ipairs(record.jumpList or {}) do
            local gain = tonumber(jump.gainPct)
            rows[i] = {tostring(i), number(jump.speed), i > 1 and gain and ((gain >= 0 and "+" or "") .. number(gain)) or "-", i > 1 and number(jump.gain, "%") or "-", i > 1 and number(jump.sync, "%") or "-",
            i > 1 and (jump.strafes ~= nil and number(jump.strafes) or "-") or "-",
            color = gain and (gain > 0 and positive or gain < 0 and negative) or UI_TEXT1}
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
        draw.SimpleText(L("menu_jump_breakdown"), "ui.mainmenu.title", pad, y, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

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
    self:SendCallback("RequestSSJStats", {ssjtype, style, data.steamid, request})
end

UI:AddListener("RetrieveSSJStats", function(_, data)
    local base = detailWindow
    if not IsValid(base) or base.request ~= data[6] or base.ssjtype ~= data[1]
        or base.style ~= data[2] or base.steamid ~= data[5] then return end
    base:SetRecord(data[3] == 1 and data[4] or nil)
end)

local function translate(mode)
	return TIMER:TranslateMode(mode) == "" and L("menu_normal") or TIMER:TranslateMode(mode)
end

CHANGE_SSJTYPE = nil

function BuildSSJRecords(pan, option)
	local width, height = pan:GetSize()
	local col = UI_PRIMARY
	local pl = LocalPlayer()
	col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

	local STYLES = {}
	for k, v in SortedPairs(TIMER.StyleInfo) do
		table.insert(STYLES, {v.displayName, k})
	end

	local TYPES = {
		{L("menu_normal"), 1},
		{L("menu_duck"), 2}
	}

	pan.mode = BuildDropdown(pan, width - UI:Scale(200), 0, UI:Scale(200), UI:Scale(30), TYPES, 1)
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
	CHANGE_SSJTYPE = ChangeType

	currentmap = game.GetMap()

	pan.SSJScrollPan = UI:ScrollablePanel(pan, 0, UI:Scale(39), width, height - UI:Scale(44), {
		{L("menu_place"), L("menu_name"), "SSJ"}, 4, {0, 0.5, 3.8}, nil, true
	})
	pan.SSJScrollPan.nosort = true
	local scroll = pan.SSJScrollPan

	function pan.SSJScrollPan:Think()
		if self:GetVBar():GetScroll() + self:GetTall() + 40 >= #(self.contents or {}) * 40 then
			self:HitBottom()
		end
	end

	function pan.SSJScrollPan.HitBottom() end

	function UpdateSSJList(page, hasmore)
		if not IsValid(scroll) or pan.SSJScrollPan ~= scroll then return end
		if page > 1 and #(scroll.contents or {}) ~= (page - 1) * 50 then return end
		local list = SSJList[currentmap] and SSJList[currentmap][ctype] and SSJList[currentmap][ctype][cstyle]
		if not list then return end

		if page == 1 then
			for _, row in ipairs(scroll.contents or {}) do row:Remove() end
			scroll.contents = {}
			scroll.scrollbar = false
			scroll:GetVBar():SetScroll(0)
		end

		for i = ((page - 1) * 50) + 1, page * 50 do 
			if not SSJList[currentmap][ctype][cstyle][i] then break end 
			local data = SSJList[currentmap][ctype][cstyle][i]
			local scrollable = UI:MapScrollable(pan.SSJScrollPan, {i, {'name', data.steamid}, math.Round(data.speed, 3)}, { 4, {0, 0.5, 3.3}}, function(self)
				UI:OpenSSJRecord(data, ctype, cstyle)
			end)
		end

		CURRENT = #(scroll.contents or {})
		scroll.HitBottom = function() end
		if page * 50 < AMOUNT[currentmap][ctype][cstyle] then
			local ssjtype, style = ctype, cstyle
			scroll.HitBottom = function()
				if ctype ~= ssjtype or cstyle ~= style then return end
				scroll.HitBottom = function() end
				if list[page * 50 + 1] then
					UpdateSSJList(page + 1)
				else
					RequestSSJTop(ssjtype, style, page + 1)
				end
			end
		end
	end

	function ChangeSSJList(hault)
		if not IsValid(scroll) or pan.SSJScrollPan ~= scroll then return end
		scroll.HitBottom = function() end
		scroll:GetVBar():SetScroll(0)
		-- wipey wipe 
		for k, v in pairs(pan.SSJScrollPan.contents or {}) do 
			v:Remove()
			pan.SSJScrollPan.contents[k] = nil
		end

		if pan.SSJScrollPan.contents then 
			local base = pan.SSJScrollPan
			if (#base.contents * 40) > base:GetTall() then 
				base.scrollbar = true
			else
				base.scrollbar = false 
			end
		end

		-- Addy add 
		if not hault then 
			UpdateSSJList(1, HASMORE[currentmap][ctype][cstyle])
		end
	end

	function pan.mode:OnSelect(index, value, data)
		ctype = data
		if not SSJList[currentmap] or not SSJList[currentmap][ctype] or not SSJList[currentmap][ctype][cstyle] then 
			ChangeSSJList(true)
			RequestSSJTop(ctype, cstyle, 1)
		else 
			CURRENT = #SSJList[currentmap][ctype][cstyle]
			ChangeSSJList()
		end
	end

	function pan.style:OnSelect(index, value, data)
		cstyle = data
		if not SSJList[currentmap] or not SSJList[currentmap][ctype] or not SSJList[currentmap][ctype][cstyle] then 
			ChangeSSJList(true)
			RequestSSJTop(ctype, cstyle, 1)
		else 
			CURRENT = #SSJList[currentmap][ctype][cstyle]
			ChangeSSJList()
		end
	end

	RefreshSSJList = function(ssjtype, style)
		if not IsValid(scroll) or pan.SSJScrollPan ~= scroll or ssjtype ~= ctype or style ~= cstyle then return end
		ChangeSSJList(true)
		RequestSSJTop(ssjtype, style)
	end

	if SSJList[currentmap] and SSJList[currentmap][ctype] and SSJList[currentmap][ctype][cstyle] then
		ChangeSSJList()
	else
		RequestSSJTop(ctype, cstyle)
	end

	function pan:Paint()
		if SSJList and SSJList[currentmap] and SSJList[currentmap][ctype] and SSJList[currentmap][ctype][cstyle] then
			draw.SimpleText(L("menu_ssj_count", nil, {shown = CURRENT, total = AMOUNT[currentmap][ctype][cstyle]}), "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else 
			local w, h = UI.mainmenu.BASE:GetSize()
			draw.SimpleText(L("menu_no_ssj_records"), "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(L("menu_loading_ssj"), 'ui.mainmenu.title', w / 2, h / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end