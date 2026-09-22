local REPORT_FORMS = {
    [1] = {"message"}, -- bonus suggestion
    [2] = {"steamid", "message"}, -- cheated time
    [3] = {"message"}, -- map skip
    [4] = {"message"}, -- bug
    [5] = {"message"}, -- suggestion
    [6] = {"steamid", "message"}, -- hacking player
    [7] = {"message"}, -- zone issue
    [8] = {"message"}, -- zone change
    [9] = {"message"}, -- tier issue
    [10] = {"message"} -- new map
}

local REPORT_TYPES = {
    [1] = "Bonus zone suggestion",
    [2] = "Cheated or exploited time",
    [3] = "Exploited or large skip in the map",
    [4] = "Gamemode bug",
    [5] = "Gamemode suggestion",
    [6] = "Hacking player",
    [7] = "Incorrect zone placement",
    [8] = "Suggestion to change zone",
    [9] = "Unfair map tier assessment",
    [10] = "Suggestion for new map"
}

function UI:OpenReportDetails(reportID)
    local fields = REPORT_FORMS[reportID] or {"message"}

    local w = 500
    local h = 250
    if #fields == 2 then h = 350 end

    -- Close previous
    if IsValid(self.ReportPanel) then 
        self.ReportPanel:Remove()
    end

    local base = self:BasePanel(w, h)
    self.ReportPanel = base
    self:DrawBanner(base, "Report Details")
    self:AddCloseButton(base)

    local themec = base.themec
    local y = 70
    local inputs = {}

    function base:CPaint(width, height)
        draw.SimpleText("Reporting: " .. REPORT_TYPES[reportID] or "Unknown", "ui.mainmenu.title", 20, 40, themec["Text Colour"])
    end

    -- Build inputs dynamically
    for i = 1, #fields do 
        local field = fields[i]

        -- SteamID box
        if field == "steamid" then 
            local label = vgui.Create("DPanel", base)
            label:SetPos(20, y)
            label:SetSize(w - 40, 20)

            function label:Paint(width, height)
                draw.SimpleText("SteamID:", "ui.mainmenu.button", 0, 0, themec["Text Colour"])
            end

            inputs.steamid = UI:SteamID(base, 20, y + 20, w - 40, 30, "", 32, function(val)
                inputs.steamid_val = val
            end)

            y = y + 60
        end

        -- Report Box message
        if field == "message" then 
            local label = vgui.Create("DPanel", base)
            label:SetPos(20, y)
            label:SetSize(w - 40, 20)

            function label:Paint(width, height)
                draw.SimpleText("Report Message:", "ui.mainmenu.button", 0, 0, themec["Text Colour"])
            end

            inputs.message = UI:TextInputBox(base, 20, y + 30, w - 40, 80, false, Color(45, 45, 45), function(val) end)
            inputs.message:SetText("")
            inputs.message.changed = false

            y = y + 110
        end
    end

    -- Submit button
    UI:BuildSimpleButton(base, "Submit Report", function()
        local msg = inputs.message and inputs.message:GetValue() or ""
        local sid = inputs.steamid_val or ""

        NETWORK:StartNetworkMessage(false, "SubmitReport", reportID, msg, sid)

        if IsValid(UI.ReportPanel) then 
            UI.ReportPanel:Remove()
            UI.ReportPanel = nil
        end

        if IsValid(UI.ReportMenuPanel) then 
            UI.ReportMenuPanel:Remove()
            UI.ReportMenuPanel = nil
        end

    end, 20, h - 50, w - 40, 30)
end

function UI:OpenReportMenu()
    local w, h = 600, 500

    if IsValid(self.ReportMenuPanel) then 
        self.ReportMenuPanel:Remove()
    end

    local base = self:BasePanel(w, h)
    self.ReportMenuPanel = base

    self:DrawBanner(base, "Submit a Report")
    self:AddCloseButton(base)

    local themec = base.themec
    function base:CPaint(width, height)
        draw.SimpleText("Select Report Type", "ui.mainmenu.title", 20, 60, themec["Text Colour"])
        draw.SimpleText("What kind of issue would you like to report?", "ui.mainmenu.button", 20, 90, themec["Text Colour"])
    end

    local y = 130
    local spacing = 35
    for id, text in pairs(REPORT_TYPES) do 
        UI:BuildSimpleButton(base, text, function()
            base.selectedReportID = id
            UI:OpenReportDetails(id)
        end, 20, y, w - 40, 28)

        y = y + 35
    end
end

NETWORK:GetNetworkMessage("ReportMenu", function()
    UI:OpenReportMenu()
end)