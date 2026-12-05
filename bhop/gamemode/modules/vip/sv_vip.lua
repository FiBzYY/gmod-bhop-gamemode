--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy and Gravious

		file: modules/vip/sv_vip.lua
		desc: server VIP Module 
---------------------------------------------------------------------------]]

local fo, clamp, floor = string.format, math.Clamp, math.floor
local unsetcolour = Vector(-1, 0, 0)

local function ReadColour(r, g, b, effects)
    r, g, b = tonumber(r), tonumber(g), tonumber(b)
    if not r or not g or not b then return end
    if r ~= r or g ~= g or b ~= b then return end
    if math.abs(r) == math.huge or math.abs(g) == math.huge or math.abs(b) == math.huge then return end

    if effects and (r == -1 or r == 256 or r == 257 or r == 300) then
        return Vector(r, 0, 0)
    end

    return Vector(floor(clamp(r, 0, 255)), floor(clamp(g, 0, 255)), floor(clamp(b, 0, 255)))
end

local function NetworkColour(colour, effects)
    if not istable(colour) and not isvector(colour) then return end
    return ReadColour(colour.r or colour[1], colour.g or colour[2], colour.b or colour[3], effects)
end

local function ParseColour(value, effects)
    if not isstring(value) then return end
    local r, g, b, text = value:match("^%s*(%S+)%s+(%S+)%s+(%S+)%s*(.*)$")
    local colour = ReadColour(r, g, b, effects)
    if colour then return colour, text end
end

local function SetTag(client, text, colour)
    text, colour = text or "", colour or unsetcolour
    client.VIPTag = {colour, text}

    client:SetNWString("VIPTag", text)
    client:SetNWVector("VIPTagColor", colour)
end

local function SetName(client, text, colour, formatted, first, last)
    if not text or text == "" then text = client:Name() end
    colour = colour or unsetcolour

    client.VIPName = {colour, text}
    client.VIPGradient = first and last and {first, last, text} or nil
    client:SetNWString("VIPName", text)
    client:SetNWString("VIPFormattedName", formatted and text or "")
    client:SetNWVector("VIPNameColor", colour)
    client:SetNWVector("VIPGradientS", first or unsetcolour)
    client:SetNWVector("VIPGradientE", last or unsetcolour)
end

local function SetChat(client, first, last)
    client:SetNWVector("VIPChat", not last and first or unsetcolour)
    client:SetNWVector("VIPChatS", last and first or unsetcolour)
    client:SetNWVector("VIPChatE", last or unsetcolour)
end

local function SaveField(client, field, value)
    local escaped = value and SQL:Escape(value) or "NULL"
    SQL:Start("UPDATE bhop_vips SET " .. field .. " = " .. escaped .. " WHERE steamid = " .. SQL:Escape(client:SteamID()))
end

-----------------------------
-- Set a player's VIP access level
-----------------------------
function VIP:SetAccess(client, level, shouldSave)
    level = tonumber(level) or 0
    if level ~= 0 and not self.Ranks[level] then return end

    client.IsVIP = level > 0
    client:SetNWInt("vipLevel", level)
    client:SetNWInt("AccessIcon", level > 0 and 2 or 0)

    if shouldSave then
        SQL:Start(fo("INSERT INTO bhop_vips (steamid, level) VALUES (%s, %d)", SQL:Escape(client:SteamID()), level) .. SQL:Upsert("steamid", "level = VALUES(level)"))
    end
end

-----------------------------
-- Restore saved VIP appearance
-----------------------------
function VIP:SetVIP(client, level, tag, name, chat, remaining, id)
    self:SetAccess(client, level)

    client.VIPID = id
    client.VIPRemaining = remaining or 0
    client.VIPExpire = client.VIPRemaining == 0 and "Never" or os.date("%Y-%m-%d %H:%M:%S", os.time() + client.VIPRemaining * 60)

    local tagColour, tagText = ParseColour(tag)

    SetTag(client, tagText, tagColour)
    SetName(client)
    SetChat(client, unsetcolour)

    if isstring(name) and name:sub(1, 4) == "FMT:" then
        SetName(client, name:sub(5), nil, true)
    else
        -- New names identify their format; unprefixed rows retain legacy support.
        local solid = isstring(name) and name:sub(1, 4) == "RGB:"
        local gradient = isstring(name) and name:sub(1, 5) == "GRAD:"
        local value = solid and name:sub(5) or gradient and name:sub(6) or name
        local first, text = ParseColour(value, true)
        local last, gradientText
        if not solid then last, gradientText = ParseColour(text, true) end

        if first and last then
            SetName(client, gradientText, Vector(257, 0, 0), false, first, last)
        elseif first and not gradient then
            local formatted = not solid and (text:find("^%x%x%x%x%x%x") or text:find("^%^%x%x%x%x%x%x"))
            SetName(client, text, first, formatted)
        end
    end

    local first, text = ParseColour(chat)
    local last = ParseColour(text)

    if first then SetChat(client, first, last) end
end

-----------------------------
-- Load VIP access and appearance
-----------------------------
function VIP:LoadVIPLevel(client, callback)
    self:SetVIP(client, 0)

    local function complete()
        if IsValid(client) and callback then callback(client) end
    end

    SQL:Start("SELECT * FROM bhop_vips WHERE steamid = " .. SQL:Escape(client:SteamID()), function(data)
        if not IsValid(client) then return end

        local row = data and data[1]
        if row then
            self:SetVIP(client, tonumber(row.level) or 0, row.tag, row.name, row.chat, tonumber(row.expires) or 0, -1)
        end

        complete()
    end, complete)
end

local function CanCustomizeVIP(client)
    return IsValid(client) and VIP:IsTier(client, 1, 2)
end

local function SaveFormattedName(client, text)
    if not isstring(text) or #text < 3 or #text > 251 then return false end

    SetName(client, text, nil, true)
    SaveField(client, "name", "FMT:" .. text)
    return true
end

local function SaveChatColour(client, first, last)
    SetChat(client, first, last)
    local value = fo("%d %d %d", first:Unpack())
    if last then value = value .. " " .. fo("%d %d %d", last:Unpack()) end

    SaveField(client, "chat", value)
end

-----------------------------
-- VIP appearance messages
-----------------------------
NETWORK:GetNetworkMessage("SaveVipName", function(client, data)
    if not CanCustomizeVIP(client) then return end
    local text = data[1]
    if not isstring(text) then return end

    if text:match("^%s*$") then
        SetName(client)
        SaveField(client, "name")
        return
    end

    local colour = NetworkColour(data[2], true)

    if not colour then return end
    local value = fo("RGB:%d %d %d %s", colour[1], colour[2], colour[3], text)

    if #value > 255 then return end

    SetName(client, text, colour)
    SaveField(client, "name", value)
end)

NETWORK:GetNetworkMessage("SaveVipTag", function(client, data)
    if not CanCustomizeVIP(client) then return end
    local text = data[1]
    if not isstring(text) then return end

    if text:match("^%s*$") then
        SetTag(client)
        SaveField(client, "tag")
        return
    end

    local colour = NetworkColour(data[2])
    if not colour then return end

    local value = fo("%d %d %d %s", colour[1], colour[2], colour[3], text)
    if #value > 255 then return end

    SetTag(client, text, colour)
    SaveField(client, "tag", value)
end)

NETWORK:GetNetworkMessage("SaveVipNameFormatted", function(client, data)
    if not CanCustomizeVIP(client) then return end
    SaveFormattedName(client, data[1])
end)

NETWORK:GetNetworkMessage("SaveVipGradient", function(client, data)
    if not CanCustomizeVIP(client) then return end
    local text = data[3]

    if not isstring(text) then return end
    if text:match("^%s*$") then text = client:Name() end

    local first, last = NetworkColour(data[1]), NetworkColour(data[2])
    if not first or not last then return end
    local value = fo("GRAD:%d %d %d %d %d %d %s", first[1], first[2], first[3], last[1], last[2], last[3], text)
    if #value > 255 then return end

    SetName(client, text, Vector(257, 0, 0), false, first, last)
    SaveField(client, "name", value)
end)

NETWORK:GetNetworkMessage("SaveVipChat", function(client, data)
    if not CanCustomizeVIP(client) then return end
    local colour = NetworkColour(data[1])
    if colour then SaveChatColour(client, colour) end
end)

NETWORK:GetNetworkMessage("SaveVipChatGradient", function(client, data)
    if not CanCustomizeVIP(client) then return end
    local first, last = NetworkColour(data[1]), NetworkColour(data[2])
    if first and last then SaveChatColour(client, first, last) end
end)

-----------------------------
-- VIP console commands
-----------------------------
concommand.Add("vipname_help", function(client)
    if not CanCustomizeVIP(client) then return end

    client:PrintMessage(HUD_PRINTCONSOLE, "Use vipname_set to set your custom name/tag.")
    client:PrintMessage(HUD_PRINTCONSOLE, "Use hexcode colors in this format: ^FFFFFFtext")
    client:PrintMessage(HUD_PRINTCONSOLE, "^FFFFFFhi^000000hi - prints (white)hi(black)hi")
    client:PrintMessage(HUD_PRINTCONSOLE, "Use {name} to auto-fill your actual Steam name.")
    client:PrintMessage(HUD_PRINTCONSOLE, "Use viptext_set [hexcode] to set your chat text color.")
end)

concommand.Add("vipname_set", function(client, cmd, args)
    if not CanCustomizeVIP(client) then return end
    local text = table.concat(args, " ")
    if not SaveFormattedName(client, text) then
        client:PrintMessage(HUD_PRINTCONSOLE, "Name must be between 3 and 251 bytes.")
        return
    end

    client:PrintMessage(HUD_PRINTCONSOLE, "VIP name set to: " .. text)
end)

concommand.Add("viptext_set", function(client, cmd, args)
    if not CanCustomizeVIP(client) then return end
    local hex = (args[1] or ""):gsub("[^%x]", ""):sub(1, 6)
    if not hex:match("^%x%x%x%x%x%x$") then
        client:PrintMessage(HUD_PRINTCONSOLE, "Invalid HEX code! Example: FFFFFF")
        return
    end

    local colour = ReadColour(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
    SaveChatColour(client, colour)
    client:PrintMessage(HUD_PRINTCONSOLE, "Chat color set to #" .. hex:upper())
end)