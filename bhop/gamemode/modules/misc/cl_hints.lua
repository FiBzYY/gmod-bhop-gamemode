--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa edited by fibzy

		file: modules/misc/cl_hints.lua
		desc: Chat hint messages
---------------------------------------------------------------------------]]

local mrng, table_insert = math.random, table.insert
local blue, white = Color(0, 200, 200), color_white
local setting_hints = CreateClientConVar("bhop_hints", "180", true, false, "Chat timer hints time 0 stops all messages", 0, 500)

-----------------------------
-- Hint Messages
-----------------------------
Hints = {
    "hint_anticheats",
    "hint_theme",
    "hint_delay",
    "hint_report",
    "hint_telefix",
    "hint_discord",
    "hint_steamgroup",
    "hint_commands",
    "hint_menu",
    "hint_fov",
    -- "hint_x64",
    "hint_rawinput2",
    "hint_newmaps",
    "hint_hide",
    "hint_crosshair",
    "hint_restart",
    "hint_recent",
    "hint_style",
    "hint_path",
    "hint_gap",
    "hint_landfix"
}

local lastHint = 0
local totalHints = #Hints

-----------------------------
-- Build Hint Text
-----------------------------
function Hints:BuildHintText(str)
    local out = {}

    for word in string.gmatch(str, "%S+") do 
        if word[1] == "!" then
            table_insert(out, blue)
            table_insert(out, word .. " ")
        else
            table_insert(out, white)
            table_insert(out, word .. " ")
        end
    end

    return out
end

-----------------------------
-- Get Random Hint
-----------------------------
function Hints:GetRandomHint()
    if totalHints <= 1 then 
        return 1
    end

    local id = mrng(totalHints)

    -- stop same hint twice in a row
    while id == lastHint do 
        id = mrng(totalHints)
    end

    lastHint = id

    return id
end

-----------------------------
-- Show Next Hint
-----------------------------
function Hints:ShowNextHint()
    if setting_hints:GetInt() == 0 then 
        return
    end

    local id = self:GetRandomHint()
    local key = self[id]

    local msg = LANG:Chat(key, nil, nil, { normal = white, command = blue })

    UTIL:AddMessage("Hint", unpack(msg))
end

-----------------------------
-- Update Hint Timer
-----------------------------
function Hints:UpdateHintTimer()
    local hintDelay = setting_hints:GetInt()

    if hintDelay > 0 then 
        if not timer.Exists("HintTimer") then 
            timer.Create("HintTimer", hintDelay, 0, function()
                if not Hints then 
                    return 
                end

                Hints:ShowNextHint()
            end)
        else 
            timer.Adjust("HintTimer", hintDelay)
        end
    else 
        timer.Remove("HintTimer")
    end
end

cvars.AddChangeCallback("bhop_hints", function()
    Hints:UpdateHintTimer()
end)