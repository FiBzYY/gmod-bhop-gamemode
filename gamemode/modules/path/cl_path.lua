--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/path/cl_path.lua
		desc: user interface module for replays
---------------------------------------------------------------------------]]

local function translate(mode)
    local name = TIMER:TranslateMode(mode)
    return name ~= "" and name or "Main"
end

-----------------------------
-- Path Callback
-----------------------------
local function Path_Callback(id)
    return function()
        if id == 1 then 
            PATH.enabled = not PATH.enabled
            NETWORK:StartNetworkMessage(false, "pathCallback", 1, PATH.enabled)
        elseif id == 2 then 
            PATH.record = not PATH.record
        elseif id == 3 then 
            local MODES, STYLES, mz = {}, {}, {}

            for k, v in SortedPairs(TIMER.StyleInfo) do
                STYLES[#STYLES + 1] = {v.displayName, k}
            end

            for _, mode in SortedPairs(TIMER.modes) do 
                MODES[#MODES + 1] = {translate(mode), mode}
                mz[mode] = #MODES
            end

            for _, mode in SortedPairs(TIMER.modes) do 
                MODES[#MODES + 1] = {"Segmented " .. translate(mode), -mode}
                mz[-mode] = #MODES
            end

            local current = mz[PATH.mode] or 1

            current = current + 1
            if current > #MODES then 
                current = 1
            end

            PATH.mode = MODES[current][2]

            NETWORK:StartNetworkMessage(false, "pathCallback", 3, PATH.mode)
        elseif id == 4 then 
            PATH.style = PATH.style + 1

            if PATH.style > #TIMER.StyleInfo then
                PATH.style = 1
            end

            NETWORK:StartNetworkMessage(false, "pathCallback", 4, PATH.style)
        end

        OpenPathMenu()
    end
end

-----------------------------
-- Path Settings Callback
-----------------------------
local function PathSettings_Callback(id)
    return function()
        if id == 1 then 
            PATH.showPATH = not PATH.showPATH

            NETWORK:StartNetworkMessage(false, "pathSettingsCallback", 1)
        elseif id == 2 then 
            PATH.type = PATH.type + 1

            if PATH.type > #PATH.Types then 
                PATH.type = 1
            end

            NETWORK:StartNetworkMessage(false, "pathSettingsCallback", 2, PATH.type)
        elseif id == 3 then 
            PATH.colour = PATH.colour + 1

            if PATH.colour > #PATH.Colours then 
                PATH.colour = 1
            end
        elseif id == 4 then 
            PATH.size = PATH.size + 1

            if PATH.size > 10 then 
                PATH.size = 1
            end
        end

        OpenPathSettings()
    end
end

-----------------------------
-- Marker Settings Callback
-----------------------------
local function MarkerSettings_Callback(id)
    return function()
        if id == 1 then 
            PATH.showJumps = not PATH.showJumps

            NETWORK:StartNetworkMessage(false, "markerSettingsCallback", 1)
        elseif id == 2 then 
            PATH.markersize = PATH.markersize + 1

            if PATH.markersize > 16 then 
                PATH.markersize = 1
            end

            NETWORK:StartNetworkMessage(false, "markerSettingsCallback", 2, PATH.markersize)
        elseif id == 3 then 
            PATH.markercolour = PATH.markercolour + 1

            if PATH.markercolour > #PATH.markerColours then 
                PATH.markercolour = 1
            end
        elseif id == 4 then 
            PATH.jumpsAhead = PATH.jumpsAhead + 1

            if PATH.jumpsAhead > 50 then 
                PATH.jumpsAhead = 1
            end
        elseif id == 5 then 
            PATH.showCrouching = not PATH.showCrouching
        elseif id == 6 then 
            PATH.showCrouchBoost = not PATH.showCrouchBoost
        elseif id == 7 then 
            PATH.showJumpCancel = not PATH.showJumpCancel
        elseif id == 8 then 
            PATH.drawtype = PATH.drawtype + 1

            if PATH.drawtype > #PATH.DrawTypes then 
                PATH.drawtype = 1
            end
        end

        OpenJumpSettings()
    end
end

-----------------------------
-- Open Path Settings
-----------------------------
function OpenPathSettings()
    UI.PATH:UpdateTitle("Path Settings")

    UI.PATH.options = {
        {
            name = "Enabled: " .. (PATH.showPATH and "On" or "Off"),
            ["function"] = PathSettings_Callback(1)
        },
        {
            name = "Path Type: " .. PATH.Types[PATH.type],
            ["function"] = PathSettings_Callback(2)
        },
        {
            name = "Path Colour: " .. ((PATH.Colours[PATH.colour] or PATH.Colours[1])[1]),
            ["function"] = OpenPathColours
        },
        {
            name = "Size: " .. PATH.size,
            ["function"] = PathSettings_Callback(4)
        }
    }

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
            OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Jump Settings
-----------------------------
function OpenJumpSettings()
    UI.PATH:UpdateTitle("Jump Marker Settings")

    UI.PATH.options = {
        {
            name = "Enabled: " .. (PATH.showJumps and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(1)
        },
        {
            name = "Size: " .. PATH.markersize,
            ["function"] = MarkerSettings_Callback(2)
        },
        {
            name = "Marker Colours: " .. ((PATH.markerColours[PATH.markercolour] or PATH.markerColours[1])[1]),
            ["function"] = OpenMarkerColours
        },
        {
            name = "Jumps Ahead: " .. PATH.jumpsAhead,
            ["function"] = MarkerSettings_Callback(4)
        },
        {
            name = "Show Crouching: " .. (PATH.showCrouching and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(5)
        },
        {
            name = "Show Crouch Boost: " .. (PATH.showCrouchBoost and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(6)
        },
        {
            name = "Show Jump Cancel: " .. (PATH.showJumpCancel and "On" or "Off"),
            ["function"] = MarkerSettings_Callback(7)
        },
        {
            name = "Type: " .. (PATH.drawtype and "Box" or "Circle"),
            ["function"] = MarkerSettings_Callback(8)
        },
    }

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
            OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Path Colours
-----------------------------
function OpenPathColours()
    UI.PATH:UpdateTitle("Path - Choose Colour")

    UI.PATH.options = {}

    for k, v in ipairs(PATH.Colours) do
        table.insert(UI.PATH.options, {
            name = v[1],
            ["function"] = function()
                PATH.colour = k
                OpenPathSettings()
            end
        })
    end

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
            OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Marker Colours
-----------------------------
function OpenMarkerColours()
    UI.PATH:UpdateTitle("Marker - Choose Colour")

    UI.PATH.options = {}

    for k, v in ipairs(PATH.markerColours) do
        table.insert(UI.PATH.options, {
            name = v[1],
            ["function"] = function()
                PATH.markercolour = k
                OpenJumpSettings()
            end
        })
    end

    UI.PATH:ForceNextPrevious()

    function UI.PATH:OnPrevious(isMax)
        if isMax then
           OpenPathMenu()
        end
    end
end

-----------------------------
-- Open Path Menu
-----------------------------
function OpenPathMenu()
    local source = PATH.record and "Server Record" or "Replay"
    local style = TIMER.StyleInfo[PATH.style].displayName
    local mode = TIMER:GetFullStateByStyleMode(PATH.style, PATH.mode)

    -- Existing panel
    if IsValid(UI.PATH) and UI.PATH.UpdateTitle then 
        UI.PATH:UpdateTitle("Routing Tool")

        UI.PATH.options = {
            {
                name = "Enabled: " .. (PATH.enabled and "On" or "Off"),
                ["function"] = Path_Callback(1)
            },
            {
                name = "Route: " .. source,
                ["function"] = Path_Callback(2)
            },
            {
                name = "Mode: " .. mode,
                ["function"] = Path_Callback(3)
            },
            {
                name = "Style: " .. style,
                ["function"] = Path_Callback(4)
            },
            {
                name = "Path Marker",
                ["function"] = OpenPathSettings
            },
            {
                name = "Jump Marker",
                ["function"] = OpenJumpSettings
            }
        }

        UI.PATH:RemoveNextPrevious()
        UI.PATH:UpdateLongestOption()
        UI.PATH.page = 1
        return
    end

    -- Create it the first time
    UI.PATH = UI:NumberedUIPanel("Routing Tool",
        {
            name = "Enabled: " .. (PATH.enabled and "On" or "Off"),
            ["function"] = Path_Callback(1)
        },
        {
            name = "Route: " .. source,
            ["function"] = Path_Callback(2)
        },
        {
            name = "Mode: " .. mode,
            ["function"] = Path_Callback(3)
        },
        {
            name = "Style: " .. style,
            ["function"] = Path_Callback(4)
        },
        {
            name = "Path Marker",
            ["function"] = OpenPathSettings
        },
        {
            name = "Jump Marker",
            ["function"] = OpenJumpSettings
        }
    )

    function UI.PATH:OnExit()
        UI.PATH = nil
    end
end

-----------------------------
-- Listeners
-----------------------------
NETWORK:GetNetworkMessage("pathmenu", function(_, data)
    local key = data[1]
    local value = data[2]

    if key == 1 then 
        PATH.enabled = value
    end

    OpenPathMenu()
end)

NETWORK:GetNetworkMessage("pathSettingsMenu", function(_, data)
    local key = data[1]
    local value = data[2]

    if key == 1 then 
        OpenPathSettings()
    elseif key == 2 then 
        PATH.type = value
        OpenPathSettings()
    end
end)

NETWORK:GetNetworkMessage("markerSettingsMenu", function(_, data)
    local key = data[1]
    local value = data[2]

    if key == 1 then 
        OpenJumpSettings()
    elseif key == 2 then 
        PATH.markersize = value
        OpenJumpSettings()
    elseif key == 4 then 
        PATH.jumpsAhead = value
        OpenJumpSettings()
    end
end)