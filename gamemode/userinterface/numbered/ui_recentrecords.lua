local RecentRecords = {}
local recentMenu = {}

recentMenu.style = 0
recentMenu.mainOnly = false

local function OpenRecentRecordsList()
    if not UI.RecentRecords then return end

    UI.RecentRecords:UpdateTitle("Recent Records")
    UI.RecentRecords.options = {}

    if mode == "" then mode = "Main" end

    for k, v in ipairs(RecentRecords.Cache or {}) do 
        table.insert(UI.RecentRecords.options, {
        name = "[" .. TIMER.StyleInfo[tonumber(v.style)].shortName .. "/" .. (TIMER:TranslateMode(tonumber(v.mode)) == "" and "Main" or TIMER:TranslateMode(tonumber(v.mode))) .. "] " .. v.map .. " - " .. v.player .. " @ " .. TIMER:GetFormatted(tonumber(v.time)),
            ["function"] = function()
            end
        })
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
            NETWORK:StartNetworkMessage(false, "RequestRecentRecords", recentMenu.style, recentMenu.mainOnly)
        elseif id == 2 then 
            recentMenu.style = recentMenu.style + 1

            if recentMenu.style > #TIMER.StyleInfo then
                recentMenu.style = 0
            end

            OpenRecentRecordsMenu()
        elseif id == 3 then 
            recentMenu.mainOnly = not recentMenu.mainOnly

            OpenRecentRecordsMenu()
        end
    end
end

function OpenRecentRecordsMenu()
    local styleName = "All"

    if recentMenu.style > 0 then
        styleName = TIMER.StyleInfo[recentMenu.style].displayName
    end

    if UI.RecentRecords and UI.RecentRecords.title then 
        UI.RecentRecords:UpdateOption(1, "All Recent Records")
        UI.RecentRecords:UpdateOption(2, "Style Filter: " .. styleName)
        UI.RecentRecords:UpdateOption(3, "Main Only: " .. (recentMenu.mainOnly and "Yes" or "No"))
        return
    end

    UI.RecentRecords = UI:NumberedUIPanel("Recent Records",
        {
            name = "All Recent Records",
            ["function"] = RecentRecords_Callback(1)
        },

        {
            name = "Style Filter: " .. styleName,
            ["function"] = RecentRecords_Callback(2)
        },

        {
            name = "Main Only: " .. (recentMenu.mainOnly and "Yes" or "No"),
            ["function"] = RecentRecords_Callback(3)
        }
    )

    function UI.RecentRecords:OnExit()
        UI.RecentRecords = nil
    end
end

NETWORK:GetNetworkMessage("RecentRecords", function(client, data)
    RecentRecords.Cache = data

    OpenRecentRecordsList()
end)

NETWORK:GetNetworkMessage("recentrecords", function(client, data)
    OpenRecentRecordsMenu()
end)