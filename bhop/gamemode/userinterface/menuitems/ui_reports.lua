TIMER.ReportsList = TIMER.ReportsList or {}
TIMER.HasReportsList = TIMER.HasReportsList or false
TIMER.AwaitingReportsList = false

local REPORT_TYPES = {
    [1] = "menu_report_type_1",
    [2] = "menu_report_type_2",
    [3] = "menu_report_type_3",
    [4] = "menu_report_type_4",
    [5] = "menu_report_type_5",
    [6] = "menu_report_type_6",
    [7] = "menu_report_type_7",
    [8] = "menu_report_type_8",
    [9] = "menu_report_type_9",
    [10] = "menu_report_type_10"
}

local REPORT_FORMS = {
    [1] = {"message"},
    [2] = {"steamid", "message"},
    [3] = {"message"},
    [4] = {"message"},
    [5] = {"message"},
    [6] = {"steamid", "message"},
    [7] = {"message"},
    [8] = {"message"},
    [9] = {"message"},
    [10] = {"message"}
}

local function WrapText(text, font, maxWidth)
    surface.SetFont(font)

    local words = string.Explode(" ", text)
    local lines = {}
    local current = ""

    for i = 1, #words do 
        local word = words[i]
        local test = current == "" and word or (current .. " " .. word)

        local w = surface.GetTextSize(test)

        if w > maxWidth then 
            table.insert(lines, current)
            current = word
        else
            current = test
        end
    end

    if current ~= "" then 
        table.insert(lines, current)
    end

    return lines
end

function BuildReportMenu(pan)
    local width, height = pan:GetSize()
    pan.themec = UI.mainmenu.themec

    if not IsValid(pan.ScrollPan) then 
        pan.ScrollPan = UI:ScrollablePanel(pan, 0, 39, width, height - 44, {
            {L("menu_report"), L("menu_player"), L("menu_status")}, 4, {0, 2, 3}
        })
    end

    if IsValid(pan.ScrollPan.reportloading) then
        pan.ScrollPan.reportloading:Remove()
        pan.ScrollPan.reportloading = nil
    end

    if not TIMER.HasReportsList then 
        TIMER.AwaitingReportsList = true
        NETWORK:StartNetworkMessage(false, "GetReportList")

        if pan.ScrollPan.contents then 
            for i = #pan.ScrollPan.contents, 1, -1 do 
                if IsValid(pan.ScrollPan.contents[i]) then 
                    pan.ScrollPan.contents[i]:Remove()
                end
                pan.ScrollPan.contents[i] = nil
            end
        end

        local w, h = pan.ScrollPan:GetSize()
        local loading = pan.ScrollPan:Add("DPanel")
        pan.ScrollPan.reportloading = loading
        loading:SetSize(w, h)
        loading.Paint = function()
            draw.SimpleText(L("menu_loading_reports"), "ui.mainmenu.title", w / 2, h / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local function UpdateStatus(report, status)
        NETWORK:StartNetworkMessage(false, "UpdateReportStatus", report.id, status)
        report.status = status
        ChangeReportList()
    end

    local function UpdateReportList()
        for i, report in ipairs(TIMER.ReportsList) do 
            local statusText = L("menu_report_open")
            if report.status == 1 then
                statusText = L("menu_report_completed")
            elseif report.status == 2 then
                statusText = L("menu_report_uncompleted")
            end

           local typeName = L(REPORT_TYPES[report.type] or "unknown")
           UI:MapScrollable(pan.ScrollPan, { typeName, "", report.name, statusText }, {4, {0, 1, 2, 3}}, function()
                if pan.tmp then 
                    pan.tmp:Remove()
                    pan.tmp = nil
                end

                local function GetReportHeight(report, width)
                    surface.SetFont("ui.mainmenu.button")

                    local height = 0

                    height = height + 40
                    height = height + 20
                    height = height + 20
                    height = height + 20
                    height = height + 20
                    height = height + 20

                    local fields = REPORT_FORMS[report.type] or {"message"}
                    for i = 1, #fields do 
                        local field = fields[i]

                        if field == "steamid" then 
                            height = height + 30
                        end

                        if field == "message" then 
                            height = height + 20

                            local maxWidth = width - 40
                            local lines = WrapText(report.message or L("menu_no_message"), "ui.mainmenu.button", maxWidth)

                            height = height + (#lines * 18)
                            height = height + 10
                        end
                    end

                    height = height + 90

                    return height
                end

                local w, h = UI.mainmenu.BASE:GetSize()
                local panelWidth = w - 300
                local dynamicHeight = GetReportHeight(report, panelWidth)

                local finalHeight = math.Clamp(dynamicHeight, 200, h - 100)

                pan.tmp = UI.mainmenu.BASE:Add("EditablePanel")
                pan.tmp:SetSize(panelWidth, finalHeight)
                pan.tmp:SetPos(150, (h - finalHeight) / 2)

                    pan.tmp.themec = UI.mainmenu.themec
                    pan.tmp.themet = UI.mainmenu.themet

                    local tw, th = pan.tmp:GetSize()
                    pan.tmp.close = BuildSleekButton(pan.tmp, 10, th - 40, tw - 20, 30, L("menu_close"), function()
                        pan.tmp:Remove()
                        pan.tmp = nil
                    end)

                    local tw, th = pan.tmp:GetSize()

                    pan.tmp.copySteamID = UI:BuildSimpleButton(pan.tmp, L("menu_copy_steamid"), function()
                        if report.target_steamid then 
                            SetClipboardText(report.target_steamid)
                        end
                    end, tw - 160, 40, 140, 25)

                    pan.tmp.copyMessage = UI:BuildSimpleButton(pan.tmp, L("menu_copy_message"), function()
                        if report.message then 
                            SetClipboardText(report.message)
                        end
                    end, tw - 160, 70, 140, 25)

                   pan.tmp.copyMessage = UI:BuildSimpleButton(pan.tmp, L("menu_close_report"), function()
                    NETWORK:StartNetworkMessage(false, "DeleteReport", report.id)

                    for k, v in ipairs(TIMER.ReportsList) do 
                        if v.id == report.id then
                            table.remove(TIMER.ReportsList, k)
                            break
                        end
                    end

                    ChangeReportList()

                    if pan.tmp then 
                        pan.tmp:Remove()
                        pan.tmp = nil
                    end
                end, tw - 160, 100, 140, 25)

                    pan.tmp.complete = BuildSleekButton(pan.tmp, 10, th - 80, (tw / 2) - 15, 30, L("menu_mark_completed"), function()
                        NETWORK:StartNetworkMessage(false, "UpdateReportStatus", report.id, 1)

                        for k, v in ipairs(TIMER.ReportsList) do 
                            if v.id == report.id then
                                v.status = 1
                                break
                            end
                        end

                        if pan.tmp then 
                            pan.tmp:Remove()
                            pan.tmp = nil
                        end

                        ChangeReportList()
                    end)

                    pan.tmp.bugged = BuildSleekButton(pan.tmp, (tw / 2) + 5, th - 80, (tw / 2) - 15, 30, L("menu_mark_uncompleted"), function()
                        NETWORK:StartNetworkMessage(false, "UpdateReportStatus", report.id, 2)

                        for k, v in ipairs(TIMER.ReportsList) do 
                            if v.id == report.id then 
                                v.status = 2
                                break
                            end
                        end

                        if pan.tmp then 
                            pan.tmp:Remove()
                            pan.tmp = nil
                        end

                        ChangeReportList()
                    end)

                    function pan.tmp:Paint(width, height)
                        surface.SetDrawColor(UI_PRIMARY)
                        surface.DrawRect(0, 0, width, height)

                        local x = 15
                        local y = 40
                        y = y + 5
                        draw.SimpleText(L("menu_report_details"), "ui.mainmenu.title", x, y, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        y = y + 20

                        y = y + 10

                        local fields = REPORT_FORMS[report.type] or {"message"}

                        draw.SimpleText((L("menu_label_player") .. " ") .. (report.name or L("unknown")), "ui.mainmenu.button", x, y, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        y = y + 20

                        draw.SimpleText((L("menu_label_type") .. " ") .. (L(REPORT_TYPES[report.type] or "unknown")), "ui.mainmenu.button", x, y, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        y = y + 20

                        draw.SimpleText((L("menu_label_status") .. " ") .. (report.status == 1 and L("menu_report_completed") or report.status == 2 and L("menu_report_uncompleted") or L("menu_report_open")), "ui.mainmenu.button", x, y, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        y = y + 30

                        for i = 1, #fields do 
                            local field = fields[i]

                            if field == "steamid" then 
                                draw.SimpleText((L("menu_label_cheater_steamid") .. " ") .. (report.target_steamid or "N/A"), "ui.mainmenu.button2", x, y, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                                y = y + 30
                            end

                            if field == "message" then 
                                draw.SimpleText(L("menu_label_report"), "ui.mainmenu.button2", x, y, UI_ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                                y = y + 20

                                local maxWidth = width - 40
                                local lines = WrapText(report.message or L("menu_no_message"), "ui.mainmenu.button", maxWidth)

                                for i = 1, #lines do 
                                    draw.SimpleText(lines[i], "ui.mainmenu.button", x, y, UI_TEXT1, TEXT_ALIGN_LEFT)
                                    y = y + 18
                                end

                                y = y + 10
                            end
                        end

                        UI:DrawBanner(self, L("menu_update_report"))
                    end
                end
            )
        end
    end

    function ChangeReportList()
        local base = pan.ScrollPan

        if base.contents then 
            for i = #base.contents, 1, -1 do 
                if IsValid(base.contents[i]) then 
                    base.contents[i]:Remove()
                end
                base.contents[i] = nil
            end
        end

        UpdateReportList()
        base.scrollbar = (#(base.contents or {}) * 40) > base:GetTall()
    end

    ChangeReportList()

    local col = UI_PRIMARY
    col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

    function pan:Paint()
        draw.SimpleText(L("menu_reports_title"), "ui.mainmenu.button", 0, 15, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

NETWORK:GetNetworkMessage("ReportList", function(_, data)
    TIMER.ReportsList = data
    TIMER.HasReportsList = true

    if not TIMER.AwaitingReportsList then return end
    TIMER.AwaitingReportsList = false

    local menu = UI.mainmenu
    if not IsValid(menu) or not IsValid(menu.base) then return end
    if not IsValid(menu.base.ScrollPan) or not IsValid(menu.base.ScrollPan.reportloading) then return end

    BuildReportMenu(menu.base)
end)
