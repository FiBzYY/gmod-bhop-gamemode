--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam)

		file: essential/utilities/sh_messages.lua
		desc: Utilities for messages.
---------------------------------------------------------------------------]]

local setting_chatsound = CreateClientConVar("bhop_chatsound", "0", true, false)
local LineColour, Color = Color(200, 200, 200), Color

-----------------------------
--  Chat messages network
-----------------------------
if CLIENT then 
	NETWORK:GetNetworkMessage("ChatMessage", function(c, data)
		local pref = data[1]
		local msg = data[2]
		UTIL:AddMessage(pref, unpack(msg))
	end)

	NETWORK:GetNetworkMessage("ConsoleMessage", function(c, data)
		local pref = data[1]
		local msg = data[2]
		UTIL:AddConsoleMessage(pref, unpack(msg))
	end)
end

-----------------------------
--  Prefix Colours
-----------------------------
UTIL.Colour = {
	["Timer"] = Color(0, 132, 255),
	["SSJ"] = Color(0, 132, 255),
	["General"] = Color(52, 152, 219),
	["Admin"] = Color(244, 66, 66),
	["Notification"] = Color(231, 76, 60),
	["Radio"] = Color(230, 126, 34),
	["VIP"] = Color(174, 0, 255),
	["Server"] = Color(255, 101, 0),
	["jAntiCheat"] = Color(186, 85, 211),
	["Hint"] = Color(0, 200, 200)
}

-----------------------------
--  Messages
-----------------------------
function UTIL:AddMessage(prefix, ...)
	if not prefix then 
		chat.AddText(color_white, ...)
		return
	end

	local c = self.Colour[prefix]
	chat.AddText(c, prefix, LineColour, " | ", color_white, ...)

    if setting_chatsound:GetBool() then 
        surface.PlaySound(Core.ChatSound)
    end
end

-----------------------------
--  Console Messages
-----------------------------
function UTIL:AddConsoleMessage(prefix, ...)
    local args = {...}
    local c = prefix and (self.Colour[prefix] or color_white) or color_white
    local finalArgs = {c, prefix or "", LineColour, " | ", color_white}

    for _, v in ipairs(args) do 
        if IsColor(v) then
            table.insert(finalArgs, v)
        else
            table.insert(finalArgs, tostring(v))
        end
    end

    table.insert(finalArgs, "\n")

    MsgC(unpack(finalArgs))
end

-----------------------------
--  Server Messages
-----------------------------
if SERVER then 
	function UTIL:Print(target, prefix, ...)
		local msg = {...} 
		NETWORK:StartNetworkMessage(target, "ChatMessage", prefix, msg)
	end

	function UTIL:AddConsole(target, prefix, ...)
		local msg = {...} 
		NETWORK:StartNetworkMessage(target, "ConsoleMessage", prefix, msg)
	end
end

-----------------------------
--  Notify Console
-----------------------------
function UTIL:Notify(c, p, m)
	MsgC(c, "[", p, "] ", color_white, m, "\n")
end

-----------------------------
-- Print To Console
-----------------------------
function UTIL:PrintToConsole(client, ...)
    if not IsValid(client) or not client:IsPlayer() then return end 

    local args = {...}
    local str = ""

    for _, v in ipairs(args) do 
        str = str .. tostring(v)
    end

    client:PrintMessage(HUD_PRINTCONSOLE, str)
end

-----------------------------
-- Timer Messages
-----------------------------
if SERVER then
    TIMER = TIMER or {}
    TIMER.Debug = TIMER.Debug or false

    local white = color_white
    local grey, red = Color(180, 180, 180), Color(255, 80, 80)
    local green, blue = Color(100, 255, 100), Color(100, 180, 255)
    local yellow = Color(255, 200, 100)

    -----------------------------
    -- Timer Chat Print
    -----------------------------
    function TIMER:Print(target, ...)
        SVPrint("Timer", target, ...)
    end

    -------------------------------------------------
    -- Debug Messages
    -------------------------------------------------
    function TIMER:DebugMsg(func, type, ...)
        if not self.Debug then return end

        local prefix = "TIMER | "
        local col = grey
        if type == "error" then col = red end
        if type == "success" then col = green end
        if type == "query" then col = yellow end
        if type == "info" then col = blue end

        MsgC(blue, prefix, Color(180, 120, 255), "[" .. func .. "] ", col, "[" .. string.upper(type) .. "] ", white)
        local args = {...}
        for i = 1, #args do
            MsgC(white, tostring(args[i]) .. " ")
        end

        MsgC("\n")
    end
end
