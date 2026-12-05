--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: essential/sh_lang.lua
		desc: The main file for the multilingual system.
---------------------------------------------------------------------------]]

LANG = LANG or {}
LANG.Stored = LANG.Stored or {}
LANG.Default = "en"

-----------------------------------------------------------
-- LANG:Register("en", { key = "Text" })
-----------------------------------------------------------
function LANG:Register(id, tbl)
    if not id or not tbl then return end
    self.Stored[id] = tbl
end

-----------------------------------------------------------
-- Default fallback = english
-----------------------------------------------------------
function LANG:GetPlayerLang(client)
    if CLIENT and not client then client = LocalPlayer() end
    if not IsValid(client) then return self.Default end

    return client.lang or self.Default
end

-----------------------------------------------------------
-- Whole phrases fall back to english, then the key itself
-----------------------------------------------------------
function LANG:GetPhrase(id, client)
    local langTable = self.Stored[self:GetPlayerLang(client)]
    local fallback = self.Stored[self.Default]

    return (langTable and langTable[id]) or (fallback and fallback[id]) or id
end

local function FormatValues(str, values)
    if not values then return str end

    return (string.gsub(str, "{([%a][%w_]*)}", function(name)
        local value = values[name]
        if value == nil then return "{" .. name .. "}" end
        return tostring(value)
    end))
end

-----------------------------------------------------------
-- Plain HUD/menu text: L("spectating_player", client, {player = name, count = count})
-----------------------------------------------------------
function LANG:Get(id, client, ...)
    local str = string.gsub(self:GetPhrase(id, client), "</?[%a][%w_]*>", "")
    local values = ...

    if istable(values) then return FormatValues(str, values) end
    if select("#", ...) > 0 then return string.format(str, ...) end

    return str
end

-----------------------------------------------------------
-- Coloured chat: TIMER:Print(client, LANG:Chat("timer_disabled", client, nil, {highlight = TC}))
-- Tags wrap whole spans; normal restores the message's base colour.
-----------------------------------------------------------
local function AppendChatValues(args, text, values, colour)
    local offset = 1

    -- Coloured placeholders are inserted literally, then restore the surrounding colour.
    for first, name, last in string.gmatch(text, "(){([%a][%w_]*)}()") do
        local value = values and values[name]
        if istable(value) then
            if first > offset then
                args[#args + 1] = FormatValues(string.sub(text, offset, first - 1), values)
            end

            for _, part in ipairs(value) do args[#args + 1] = part end
            args[#args + 1] = colour
            offset = last
        end
    end

    if offset <= #text then
        args[#args + 1] = FormatValues(string.sub(text, offset), values)
    end
end

function LANG:Chat(id, client, values, colours)
    local str = self:GetPhrase(id, client)
    colours = colours or {}
    local normal = colours.normal or color_white
    local args = {normal}
    local offset = 1

    -- Parse the template before inserting values, keeping names and other input literal.
    while true do
        local first, last, name, content = string.find(str, "<([%a][%w_]*)>(.-)</%1>", offset)
        if not first then break end

        if first > offset then
            AppendChatValues(args, string.sub(str, offset, first - 1), values, normal)
        end

        args[#args + 1] = colours[name] or normal
        AppendChatValues(args, content, values, colours[name] or normal)
        args[#args + 1] = normal
        offset = last + 1
    end

    if offset <= #str then
        AppendChatValues(args, string.sub(str, offset), values, normal)
    end

    return args
end

-----------------------------------------------------------
-- Global shortcut
-----------------------------------------------------------
function L(id, client, ...)
    return LANG:Get(id, client, ...)
end

-----------------------------------------------------------
-- Load each language on the server and client.
-----------------------------------------------------------
local languagePath = engine.ActiveGamemode() .. "/gamemode/essential/lang/"
local languageFiles = file.Find(languagePath .. "*.lua", "LUA", "nameasc")

for _, name in ipairs(languageFiles) do
    includeCS(languagePath .. name)
end

-- yes now
if SERVER then
    concommand.Add("jcs_setlang", function(client, cmd, args)
        if not IsValid(client) or not client:IsPlayer() then return end
        local lang = string.lower(args[1] or "")

        if not LANG.Stored[lang] then 
            UTIL:Print(client, "General", L("language_invalid", client))
            return
        end

        -- Save
        client.lang = lang
        client:SetPData("jcs_lang", lang)

        NETWORK:StartNetworkMessage(client, "UpdateLang", lang)

        UTIL:Print(client, "General", L("language_changed", client, {language = lang}))
    end)
end