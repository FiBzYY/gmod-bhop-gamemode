--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: userinterface/numbered/ui_profile.lua
		desc: displays the users profile UI
---------------------------------------------------------------------------]]

local function GetWide(size)
	surface.SetFont("ui.mainmenu.button2")
	return select(1, surface.GetTextSize(size))
end

-----------------------------
-- Get Profile Data
-----------------------------
UI:AddListener("ProfileRequest", function(_, data)
    local profile = data[1]
    UI:OpenPlayerProfile(profile)
end)

-- Capitalize Ranks
local function Capitalize(str)
    if not str or str == "" then return "" end
    return str:sub(1, 1):upper() .. str:sub(2):lower()
end

-----------------------------
-- Row Left
-----------------------------
local function RowKV(x, y, k, v)
    draw.SimpleText(k, "ui.mainmenu.button2", x, y, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(tostring(v), "ui.mainmenu.button", x + GetWide(k) + UI:Scale(6), y, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

-----------------------------
-- Card Outlined Box
-----------------------------
local function CardOutlined(x, y, w, h, borderColor, bgColor, borderThickness)
    borderColor = borderColor or UI_TRI
    bgColor = bgColor or UI_SECONDARY
    borderThickness = borderThickness or math.max(1, UI:Scale(2))

    surface.SetDrawColor(borderColor)
    surface.DrawRect(x, y, w, h)

    surface.SetDrawColor(bgColor)
    surface.DrawRect(x + borderThickness, y + borderThickness, w - borderThickness * 2, h - borderThickness * 2)

    return x + UI:Scale(12), y + UI:Scale(12), w - UI:Scale(24), h - UI:Scale(24)
end

local function SectionHeader(centerX, y, text)
    draw.SimpleText(text, "ui.mainmenu.title", centerX, y, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-----------------------------
-- Jump Numbered Colours
-----------------------------
local c = {Color(185, 242, 255), Color(218, 165, 32), Color(205, 127, 50), Color(227, 66, 245), Color(230, 139, 48), Color(222, 47, 70)}

-----------------------------
-- Open Player Profile
-----------------------------
function UI:OpenPlayerProfile(data)
    data = data or {}
    local steamid64 = data.steamid64 or util.SteamIDTo64(data.steamid or "")
    local ssjData = istable(data.ssjdata) and data.ssjdata or {}
    local ljData = istable(data.ljdata) and data.ljdata or {}
    local hasSSJ = (tonumber(data.highssj) or 0) > 0
    local hasLJ = (tonumber(data.longjump) or 0) > 0
    local ssjRows = hasSSJ and #ssjData or 0
    local ljRows = hasLJ and istable(ljData.sync) and #ljData.sync or 0
    local step, jumpStep = UI:Scale(22), UI:Scale(20)
    local ssjHeight = hasSSJ and (UI:Scale(54) + (ssjRows > 0 and UI:Scale(46) + ssjRows * jumpStep or 0)) or 0
    local ljHeight = hasLJ and (UI:Scale(76) + (ljRows > 0 and UI:Scale(24) + ljRows * jumpStep or 0)) or 0

    local topY = UI:Scale(16)
    local avatarSize = UI:Scale(150)
    local frameW, frameH = avatarSize + UI:Scale(8), avatarSize + UI:Scale(8)
    local rowH_general, rowH_medium, rowH_small = UI:Scale(110), UI:Scale(106), UI:Scale(90)
    local y_generalTitle = topY - UI:Scale(5)
    local y_generalRow = y_generalTitle + UI:Scale(18)
    local y_statsTitle = topY + frameH + UI:Scale(32)
    local y_statsRow = y_statsTitle + UI:Scale(18)
    local y_avgsTitle = y_statsRow + rowH_medium + UI:Scale(20)
    local y_avgsRow = y_avgsTitle + UI:Scale(18)
    local y_strafeTitle = y_avgsRow + rowH_small + UI:Scale(20)
    local y_strafeRow = y_strafeTitle + UI:Scale(18)
    local contentHeight = y_avgsRow + rowH_small + UI:Scale(12)

    if hasSSJ or hasLJ then contentHeight = y_strafeRow + math.max(ssjHeight, ljHeight) + UI:Scale(12) end

    local viewportY, footerHeight = 30 + UI:Scale(8), UI:Scale(50)
    local W = math.min(UI:Scale(755), ScrW() - UI:Scale(24))
    local H = math.min(viewportY + contentHeight + footerHeight, UI:Scale(780), ScrH() - UI:Scale(40))
    local base = self:BasePanel(W, H)
    local scroll = base:Add("DScrollPanel")

    scroll:SetPos(0, viewportY)
    scroll:SetSize(W, H - viewportY - footerHeight)

    local bar = scroll:GetVBar()
    bar:SetWide(UI:Scale(8))
    bar:SetHideButtons(true)
    bar.Paint = function() end
    bar.btnGrip.Paint = function(_, w, h)
        surface.SetDrawColor(UI_ACCENT)
        surface.DrawRect(0, 0, w, h)
    end

    local contentWidth = W - (contentHeight > scroll:GetTall() and bar:GetWide() or 0)
    local content = scroll:Add("DPanel")
    content:SetPos(0, 0)
    content:SetSize(contentWidth, contentHeight)

    local centerX = contentWidth / 2
    local gutter = UI:Scale(10)
    local colW = (contentWidth - UI:Scale(30) - gutter) / 2
    local leftX = UI:Scale(15)
    local rightX = leftX + colW + gutter
    local jumpWidth = hasSSJ and hasLJ and colW or contentWidth - leftX * 2
    local ljX = hasSSJ and rightX or leftX

    -- Format the immutable profile snapshot once, rather than rebuilding rows in Paint.
    local positive, negative = Color(50, 200, 50), Color(200, 50, 50)
    local function gainText(value)
        local gain = tonumber(value) or 0
        return (gain >= 0 and "+" or "") .. math.Round(gain, 2), gain > 0 and positive or gain < 0 and negative or nil
    end

    local ssj, lj = {}, {}
    for i = 1, ssjRows do
        local jump = ssjData[i] or {}
        local gain, color = gainText(jump.gainPct)
        ssj[i] = {i, jump.speed or 0, gain, (jump.gain or 0) .. "%", (jump.sync or 0) .. "%", color = color}
    end

    for i = 1, ljRows do
        local gain, color = gainText(ljData.gainPct and ljData.gainPct[i])
        lj[i] = {i, ljData.speed and ljData.speed[i] or 0, gain, (ljData.sync[i] or 0) .. "%", color = color}
    end

    local ssjColumns, ljColumns = {L("menu_jump"), L("menu_speed"), L("menu_gain"), L("menu_gain_percent"), L("menu_sync")}, {L("menu_strafe"), L("menu_speed"), L("menu_gain"), L("menu_sync")}
    local function DrawJumpTable(x, y, width, columns, rows, numbered)
        local columnWidth = width / #columns
        local headerHeight = UI:Scale(24)
        surface.SetDrawColor(UI_TRI)
        surface.DrawRect(x, y, width, headerHeight)
        for i, name in ipairs(columns) do
            draw.SimpleText(name, "ui.mainmenu.button2", x + (i - 1) * columnWidth + UI:Scale(4), y + headerHeight / 2, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        for i, row in ipairs(rows) do
            local rowY = y + headerHeight + (i - 1) * jumpStep
            if i % 2 == 0 then
                surface.SetDrawColor(UI_PRIMARY)
                surface.DrawRect(x, rowY, width, jumpStep)
            end
            for column = 1, #columns do
                local color = column == 3 and row.color or numbered and column == 1 and c[i] or UI_TEXT1
                draw.SimpleText(row[column], "ui.mainmenu.button", x + (column - 1) * columnWidth + UI:Scale(4), rowY + jumpStep / 2, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end

    -- Steam Avatar frame
    local avatarFrame = content:Add("Panel")
    avatarFrame:SetSize(frameW, frameH)
    avatarFrame:SetPos(leftX, topY - UI:Scale(6))

    avatarFrame.Paint = function(self, w, h)
        surface.SetDrawColor(Color(52, 52, 52))
        surface.DrawRect(0, 0, w, h)
    end

    -- avatar image
    local av = avatarFrame:Add("AvatarImage")
    av:SetSize(avatarSize, avatarSize)
    av:SetPos(UI:Scale(4), UI:Scale(4))
    av:SetSteamID(steamid64, UI:Scale(184))

    -- clickable overlay
    local avatarClick = avatarFrame:Add("DButton")
    avatarClick:SetSize(avatarSize, avatarSize)
    avatarClick:SetPos(UI:Scale(4), UI:Scale(4))
    avatarClick:SetText("")
    avatarClick:SetCursor("hand")

    function avatarClick:DoClick()
        gui.OpenURL("https://steamcommunity.com/profiles/" .. steamid64)
    end

    function avatarClick:Paint(w,h)
        if self:IsHovered() then
            surface.SetDrawColor(0, 255, 255, 50)
            surface.DrawRect(0, 0, w, h)
        end
    end

    local steamIDText = data.steamid or util.SteamIDFrom64(steamid64) or "N/A"
    local lbl = content:Add("DLabel")
    lbl:SetText(steamIDText)
    lbl:SetFont("ui.mainmenu.button")
    lbl:SetTextColor(color_white)
    lbl:SizeToContents()
    lbl:SetPos(leftX + (frameW - lbl:GetWide()) / 2, avatarFrame.y + avatarFrame:GetTall() + UI:Scale(2))

    lbl:SetMouseInputEnabled(true)
    lbl:SetCursor("hand")
    lbl.DoClick = function()
        SetClipboardText(steamIDText)
        UTIL:AddMessage("Server", L("menu_steamid_copied"))
    end

    -- Display Stats --
    function content:Paint(w, h)
        surface.SetDrawColor(UI_PRIMARY); surface.DrawRect(0, 0, w, h)

        SectionHeader(centerX, y_generalTitle, L("menu_general_statistics"))

        local gx = leftX + avatarSize + UI:Scale(15)
        local gw = colW - (avatarSize + UI:Scale(15))
        local ix, iy, iw, ih = CardOutlined(gx, y_generalRow, gw, rowH_general)
        local ry = iy + UI:Scale(8); local step = UI:Scale(22)
        RowKV(ix, ry, L("menu_label_points"), data.points or 0); ry = ry + step
        RowKV(ix, ry, L("menu_label_rank"),   data.rank or L("menu_unranked")); ry = ry + step
        RowKV(ix, ry, L("menu_label_maps_played"), data.mapsplayed or 0); ry = ry + step
        RowKV(ix, ry, L("menu_label_maps_left"), data.mapsleft or 0)

        local ix, iy, iw, ih = CardOutlined(rightX, y_generalRow, colW, rowH_general)
        local ry = iy + UI:Scale(8); local step = UI:Scale(22)
        RowKV(ix, ry, L("menu_label_last_played"), data.lastplayed or "N/A"); ry = ry + step
        RowKV(ix, ry, L("menu_label_time_played"), data.timeplayed or 0); ry = ry + step
        RowKV(ix, ry, L("menu_label_map_most_played"), data.mapplayed or "N/A"); ry = ry + step
        RowKV(ix, ry, L("menu_label_role"), Capitalize(data.role or "player"))

        SectionHeader(centerX, y_statsTitle, L("menu_map_statistics"))

        local ix, iy, iw, ih = CardOutlined(leftX, y_statsRow, colW, rowH_medium)
        local ry = iy + UI:Scale(8); local step = UI:Scale(22)

        local completed = tonumber(data.mapsplayed) or 0
        local left = tonumber(data.mapsleft)   or 0
        local total = completed + left

        local percentSuffix = ""
        if total > 0 then 
            local pct = math.floor((completed / total) * 100)
            percentSuffix = (" (%d%%)"):format(pct)
        end

        RowKV(ix, ry, L("menu_label_map_completed"), (total > 0) and (completed .. "/" .. total .. percentSuffix) or (tostring(completed) .. percentSuffix)); ry = ry + step
        RowKV(ix, ry, L("menu_label_map_completions"), data.completions or 0); ry = ry + step
        RowKV(ix, ry, L("menu_label_amount_wrs"),   data.wrs or 0)

        local ix, iy, iw, ih = CardOutlined(rightX, y_statsRow, colW, rowH_medium)
        local ry = iy + UI:Scale(8); local step = UI:Scale(22)
        RowKV(ix, ry, L("menu_label_group_one_times"), data.group1 or 0); ry = ry + step

        local recent = data.recentwr or {}
        local map, time = recent[2] or "-", recent[3]
        RowKV(ix, ry, L("menu_label_recent_wr"), map); ry = ry + step
        RowKV(ix, ry, "", "(" .. TIMER:GetFormatted(time or 0) .. ")"); ry = ry + step
        RowKV(ix, ry, L("menu_label_stage_wrs"), data.stagewrs or 0)

        SectionHeader(centerX, y_avgsTitle, L("menu_map_averages"))

        local ix, iy, iw, ih = CardOutlined(leftX, y_avgsRow, colW, rowH_small)
        local ry = iy + UI:Scale(8); local step = UI:Scale(22)
        RowKV(ix, ry, L("menu_label_completions"), data.avgcompletions or 0); ry = ry + step
        RowKV(ix, ry, L("menu_label_map_placement"), "#" .. (data.avgplace or 0)); ry = ry + step
        RowKV(ix, ry, L("menu_label_group_placement"), data.groupplace or 0)

        local ix, iy, iw, ih = CardOutlined(rightX, y_avgsRow, colW, rowH_small)
        local ry = iy + UI:Scale(8); local step = UI:Scale(22)
        RowKV(ix, ry, L("menu_label_tier_played"), data.avgtier or 0); ry = ry + step
        RowKV(ix, ry, L("menu_label_wr_tier"), data.wrtier or data.wr_tier or 0); ry = ry + step
        RowKV(ix, ry, L("menu_label_average_gain"), (data.gain or 0) .. "%")

        if hasSSJ or hasLJ then SectionHeader(centerX, y_strafeTitle, L("menu_jump_statistics")) end

        if hasSSJ then
            local ix, iy, iw = CardOutlined(leftX, y_strafeRow, jumpWidth, ssjHeight)
            local ry = iy + UI:Scale(8)
            RowKV(ix, ry, L("menu_label_highest_ssj"), data.highssj); ry = ry + step
            if ssjRows > 0 then
                RowKV(ix, ry, L("menu_label_recorded_jumps"), ssjRows); ry = ry + step
                DrawJumpTable(ix, ry, iw, ssjColumns, ssj, true)
            end
        end

        if hasLJ then
            local ix, iy, iw = CardOutlined(ljX, y_strafeRow, jumpWidth, ljHeight)
            local ry = iy + UI:Scale(8)
            RowKV(ix, ry, L("menu_label_long_jump_pb"), data.longjump); ry = ry + step
            RowKV(ix, ry, L("menu_label_sync"), (data.ljsync or 0) .. "%"); ry = ry + step
            if ljRows > 0 then DrawJumpTable(ix, ry, iw, ljColumns, lj) end
        end
    end

    local lp = LocalPlayer
    local isSelf = false

    if data.steamid and lp():SteamID() == data.steamid then
        isSelf = true
    end

    local title = isSelf and L("menu_own_profile") or L("menu_profile_of", nil, {player = data.name or L("menu_player")})

    self:DrawBanner(base, title)
    self:AddCloseButton(base)

    local btnY = H - UI:Scale(40)
    local btnX = UI:Scale(15)
    local btnW = W - UI:Scale(30)
    local btnH = UI:Scale(30)

    BuildSleekButton(base, btnX, btnY, btnW, btnH, L("menu_view_player_wrs"), function()
        if not data.steamid then
            UTIL:AddMessage("UI", L("menu_profile_no_steamid"))
            return
        end

        UI:OpenPlayerWRs({ steamid = data.steamid, name = data.name or L("unknown")})
    end)
end

local function translate(mode)
	return TIMER:TranslateMode(mode) == "" and L("menu_normal") or TIMER:TranslateMode(mode)
end

function UI:OpenPlayerWRs(data)
    local W, H = UI:Scale(600), UI:Scale(500)
    local base = self:BasePanel(W, H)

    local pl = LocalPlayer()

    local topY = UI:Scale(40)
    local dropdownH = UI:Scale(30)

    local MODES, STYLES, mz = {}, {}, {}

    for k, v in SortedPairs(TIMER.StyleInfo) do
        table.insert(STYLES, {v.displayName, k})
    end

    for k, v in SortedPairs(TIMER.modes) do
        table.insert(MODES, {translate(v), v})
        mz[v] = #MODES
    end

    for k, v in SortedPairs(TIMER.modes) do
        table.insert(MODES, {L("menu_segmented_mode", nil, {mode = translate(v)}), -v})
        mz[-v] = #MODES
    end

    local style = pl.style or 1
    local mode = pl.mode or 1

    local dropdownW = UI:Scale(160)
    local spacing = UI:Scale(10)

    base.mode = BuildDropdown(base, W - dropdownW - UI:Scale(10), topY, dropdownW, dropdownH, MODES, mz[mode])
    base.style = BuildDropdown(base, W - (dropdownW * 2) - spacing - UI:Scale(10), topY, dropdownW, dropdownH, STYLES, style)

    local scrollY = topY + dropdownH + UI:Scale(10)
    local scroll = self:ScrollablePanel(base, 10, scrollY, W - UI:Scale(20), H - scrollY - UI:Scale(10), {{L("menu_map"), L("menu_points"), L("menu_time")}, 4, {0, 2.4, 3.2}})
    scroll.sortdescending = {[2] = true}

    local info = base:Add("DPanel")
    info:SetPos(UI:Scale(2), topY - UI:Scale(2))
    info:SetSize(UI:Scale(200), dropdownH)

    info.Paint = function(self, w, h)
        draw.SimpleText(L("menu_viewing_player_wrs"), "ui.mainmenu.button", UI:Scale(10), UI:Scale(10), UI_TEXT1)
    end

    local function LoadWRs(mode, style)
        for k, v in pairs(scroll.contents or {}) do 
            if IsValid(v) then v:Remove() end
        end
        scroll.contents = {}

        UI:SendCallback("RequestPlayerWRs", {data.steamid, mode, style})
    end

    base.mode.OnSelect = function(_, _, txt, val)
        mode = val
        LoadWRs(mode, style)
    end

    base.style.OnSelect = function(_, _, txt, val)
        style = val
        LoadWRs(mode, style)
    end

    UI:AddListener("ReceivePlayerWRs", function(_, wrdata)
        if not IsValid(base) or not IsValid(scroll) then return end

        for k, v in pairs(scroll.contents or {}) do 
            if IsValid(v) then v:Remove() end
        end
        scroll.contents = {}

        if not wrdata or #wrdata == 0 then
            UI:MapScrollable(scroll, {L("menu_no_worldrecords"), "", ""}, {4, {0, 2.4, 3.2}})
            return
        end

        for _, wr in ipairs(wrdata) do 
            local time = tonumber(wr.time) or 0
            UI:MapScrollable(scroll, {wr.map or L("unknown"), tonumber(wr.points) or 0,
                {TIMER:GetFormatted(time), UI_TEXT1, sort = time}}, {4, {0, 2.4, 3.2}})
        end
    end)

    LoadWRs(mode, style)

    self:DrawBanner(base, L("menu_wrs_of", nil, {player = data.name or L("menu_player")}))
    self:AddCloseButton(base)
end