--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: userinterface/numbered/ui_recentrecords.lua
        desc: displays all the recent records sorted by mode and style.
---------------------------------------------------------------------------]]

local RecentRecords = {}
local recentMenu = {}

recentMenu.style = 0
recentMenu.mainOnly = false
recentMenu.wrsOnly = false
recentMenu.request = 0

local function OpenRecentRecordsList()
    if not IsValid(UI.RecentRecords) then return end

    UI.RecentRecords:UpdateTitle("Recent Records")
    UI.RecentRecords.options = {}

    for k, v in ipairs(RecentRecords.Cache or {}) do 
        local mode = tonumber(v.mode) or 1
        local modeName = TIMER:TranslateMode(math.abs(mode))
        if modeName == "" then modeName = "Main" end
        if mode < 0 then modeName = L("menu_segmented_mode", nil, {mode = modeName}) end

        local style = TIMER.StyleInfo[tonumber(v.style)]
        table.insert(UI.RecentRecords.options, {
            name = "[" .. (style and style.shortName or tostring(v.style)) .. "/" .. modeName .. "] " .. v.map .. " - " .. v.player .. " @ " .. TIMER:GetFormatted(tonumber(v.time)),
            ["function"] = function()
            end
        })
    end

    if #UI.RecentRecords.options == 0 then
        UI.RecentRecords.options = {{name = "No recent records found."}}
    end

    UI.RecentRecords:ForceNextPrevious()

    function UI.RecentRecords:OnPrevious(isMax)
        if isMax then 
            OpenRecentRecordsMenu()
        end
    end

    UI.RecentRecords:UpdateLongestOption()
    UI.RecentRecords.page = 1
end

local function RecentRecords_Callback(id)
    return function()

        if id == 1 then 
            recentMenu.request = recentMenu.request + 1
            UI.RecentRecords.request = recentMenu.request
            UI.RecentRecords.retry = nil
            NETWORK:StartNetworkMessage(false, "RequestRecentRecords", recentMenu.style, recentMenu.mainOnly, recentMenu.wrsOnly, recentMenu.request)
        elseif id == 2 then 
            recentMenu.style = recentMenu.style + 1

            if recentMenu.style > #TIMER.StyleInfo then
                recentMenu.style = 0
            end

            OpenRecentRecordsMenu()
        elseif id == 3 then 
            recentMenu.mainOnly = not recentMenu.mainOnly

            OpenRecentRecordsMenu()
        elseif id == 4 then
            recentMenu.wrsOnly = not recentMenu.wrsOnly

            OpenRecentRecordsMenu()
        end
    end
end

function OpenRecentRecordsMenu()
    local styleName = "All"

    if recentMenu.style > 0 then
        styleName = TIMER.StyleInfo[recentMenu.style].displayName
    end

    local options = {
        {
            name = recentMenu.wrsOnly and "Recent World Records" or "All Recent Records",
            ["function"] = RecentRecords_Callback(1)
        },

        {
            name = "Style Filter: " .. styleName,
            ["function"] = RecentRecords_Callback(2)
        },

        {
            name = "Main Only: " .. (recentMenu.mainOnly and "Yes" or "No"),
            ["function"] = RecentRecords_Callback(3)
        },

        {
            name = "WRs Only: " .. (recentMenu.wrsOnly and "Yes" or "No"),
            ["function"] = RecentRecords_Callback(4)
        }
    }

    if IsValid(UI.RecentRecords) then
        UI.RecentRecords:UpdateTitle("Recent Records")
        UI.RecentRecords.options = options
        UI.RecentRecords.request = nil
        UI.RecentRecords.retry = nil
        UI.RecentRecords:RemoveNextPrevious()
        UI.RecentRecords:UpdateLongestOption()
        UI.RecentRecords.page = 1
        return
    end

    UI.RecentRecords = UI:NumberedUIPanel("Recent Records", unpack(options))

    function UI.RecentRecords:OnThink()
        if not self.request or not self.retry or CurTime() < self.retry then return end
        self.retry = nil
        NETWORK:StartNetworkMessage(false, "RequestRecentRecords", recentMenu.style, recentMenu.mainOnly, recentMenu.wrsOnly, self.request)
    end

    function UI.RecentRecords:OnExit()
        UI.RecentRecords = nil
    end
end

NETWORK:GetNetworkMessage("RecentRecords", function(client, data)
    if not IsValid(UI.RecentRecords) or UI.RecentRecords.request ~= data[2] then return end
    if data[1] == false then
        UI.RecentRecords.retry = CurTime() + 0.5
        return
    end

    UI.RecentRecords.request = nil
    UI.RecentRecords.retry = nil
    RecentRecords.Cache = data[1]

    OpenRecentRecordsList()
end)

NETWORK:GetNetworkMessage("recentrecords", function(client, data)
    OpenRecentRecordsMenu()
end)