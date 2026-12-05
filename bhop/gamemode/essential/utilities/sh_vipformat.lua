--[[------------------------------------------------------------------------
    Bunny Hop
        file by: fibzy 

        file: essential/utilities/sh_vipformat.lua
        desc: Shared chat and scoreboard name formatting.
---------------------------------------------------------------------------]]

local nameCache = setmetatable({}, {__mode = "k"})
local rainbowState = setmetatable({}, {__mode = "k"})

local mrn, ct = math.random, CurTime
local namecolour = Color(98, 176, 255)
local gold, blue = Color(255, 215, 0), Color(30, 120, 255)
local unsetcolour = Vector(-1, 0, 0)

function UTIL:VectorToColor(vector)
    return Color(vector:Unpack())
end

function UTIL:ColorToVector(colour)
    return Vector(colour.r, colour.g, colour.b)
end

function UTIL:RandomColor()
    return Color(mrn(0, 255), mrn(0, 255), mrn(0, 255))
end

function UTIL:GenerateNameLerped(client, name)
    local state = rainbowState[client]
    local time = ct()
    if not state then
        state = {hue = 0, target = mrn(0, 360), updated = time, parts = {HSVToColor(0, 1, 1), name}}
        rainbowState[client] = state
    end

    if time - state.updated > 0.05 then
        state.hue = Lerp(0.1, state.hue, state.target)
        if math.abs(state.hue - state.target) < 2 then state.target = mrn(0, 360) end
        state.parts[1] = HSVToColor(state.hue % 360, 1, 1)
        state.updated = time
    end

    state.parts[2] = name
    return state.parts
end

-----------------------------
-- Character colours
-----------------------------
function UTIL:GenerateGradient(parts, text, client, startKey, endKey)
    text = utf8.force(text)
    local count = utf8.len(text)
    if count == 0 then return parts end

    local first = client:GetNWVector(startKey, unsetcolour)
    local last = client:GetNWVector(endKey, unsetcolour)
    local startColour = first[1] >= 0 and self:VectorToColor(first) or self:RandomColor()
    local endColour = last[1] >= 0 and self:VectorToColor(last) or self:RandomColor()
    local index = 0

    for _, code in utf8.codes(text) do
        local fraction = count > 1 and index / (count - 1) or 0
        parts[#parts + 1] = Color(startColour.r + fraction * (endColour.r - startColour.r), startColour.g + fraction * (endColour.g - startColour.g), startColour.b + fraction * (endColour.b - startColour.b))
        parts[#parts + 1] = utf8.char(code)
        index = index + 1
    end

    return parts
end

function UTIL:GenerateAlternatingName(parts, text, first, last)
    local index = 1
    for _, code in utf8.codes(utf8.force(text)) do
        parts[#parts + 1] = index % 2 == 0 and last or first
        parts[#parts + 1] = utf8.char(code)
        index = index + 1
    end

    return parts
end

function UTIL:GetHexColor(hex)
    return Color(tonumber(hex:sub(1, 2), 16) or 0, tonumber(hex:sub(3, 4), 16) or 0, tonumber(hex:sub(5, 6), 16) or 0)
end

function UTIL:NameSplit(name)
    local parts = {}
    local offset = 1

    -- Older saved names can start with a hex colour without the caret.
    local hex = name:match("^(%x%x%x%x%x%x)")
    if hex then
        parts[#parts + 1] = self:GetHexColor(hex)
        offset = 7
    end

    while true do
        local first, last, colour = name:find("%^(%x%x%x%x%x%x)", offset)
        if not first then break end

        if first > offset then
            parts[#parts + 1] = name:sub(offset, first - 1)
        end
        parts[#parts + 1] = self:GetHexColor(colour)
        offset = last + 1
    end

    if offset <= #name then
        parts[#parts + 1] = name:sub(offset)
    end

    return parts
end

-----------------------------
-- Parse only when the player's appearance changes
-----------------------------
function UTIL:GetVIPName(client)
    local steamName = client:Name()
    local formatted = client:GetNWString("VIPFormattedName", "")
    local name = client:GetNWString("VIPName", "")
    local colour = client:GetNWVector("VIPNameColor", unsetcolour)
    local first = client:GetNWVector("VIPGradientS", unsetcolour)
    local last = client:GetNWVector("VIPGradientE", unsetcolour)
    local access = VIP:IsTier(client, 1, 2)
    local cached = nameCache[client]

    if not cached or cached.steamName ~= steamName or cached.name ~= name or cached.formatted ~= formatted or
        cached.colour ~= colour or cached.first ~= first or cached.last ~= last or cached.access ~= access then
        local text = formatted ~= "" and formatted or name
        local parts, custom, dynamic = {}, false, false

        if access and text ~= "" then
            if formatted ~= "" then
                parts = self:NameSplit(text)
                for index, part in ipairs(parts) do
                    if isstring(part) then
                        parts[index] = part:gsub("{name}", function() return steamName end)
                    end
                end
                custom = true
            elseif colour[1] == 256 then
                parts = self:GenerateNameLerped(client, text)
                custom, dynamic = true, true
            elseif colour[1] == 257 then
                parts = self:GenerateGradient(parts, text, client, "VIPGradientS", "VIPGradientE")
                custom = true
            elseif colour[1] == 300 then
                parts = self:GenerateAlternatingName(parts, text, gold, blue)
                custom = true
            elseif colour[1] >= 0 then
                parts = {self:VectorToColor(colour), text}
                custom = true
            end
        end

        if not custom then parts = {steamName} end
        cached = {steamName = steamName, name = name, formatted = formatted, colour = Vector(colour:Unpack()), first = Vector(first:Unpack()), last = Vector(last:Unpack()), access = access, parts = parts, text = text, custom = custom, dynamic = dynamic}
        nameCache[client] = cached
    end

    if cached.dynamic then self:GenerateNameLerped(client, cached.text) end
    return cached.parts, cached.custom, cached.text
end

function UTIL:GetVIPNameText(client)
    -- Admin expiry messages can use the console object instead of a player.
    if not IsValid(client) then return client:Name() end

    local parts = {}
    for _, part in ipairs(self:GetVIPName(client)) do
        if isstring(part) then parts[#parts + 1] = part end
    end

    return table.concat(parts)
end

function UTIL:FormatChatName(parts, client)
    local name, custom, text = self:GetVIPName(client)
    parts[#parts + 1] = namecolour
    for _, part in ipairs(name) do parts[#parts + 1] = part end

    if self.VIPReveal and custom and text ~= client:Name() then
        parts[#parts + 1] = color_white
        parts[#parts + 1] = " (" .. client:Name() .. ")"
    end

    return parts
end

function UTIL:DrawVIPName(client, font, x, y, defaultColour)
    local parts = self:GetVIPName(client)
    local colour, width = defaultColour, 0
    surface.SetFont(font)

    for _, part in ipairs(parts) do
        if isstring(part) then
            surface.SetTextColor(colour.r, colour.g, colour.b, colour.a or 255)
            local w, h = surface.GetTextSize(part)
            surface.SetTextPos(x + width, y - h / 2)
            surface.DrawText(part)
            width = width + w
        else
            colour = part
        end
    end

    return width
end

function UTIL:FormatChatText(parts, client, text)
    local colour = color_white
    if VIP:IsTier(client, 1, 2) then
        local first = client:GetNWVector("VIPChatS", unsetcolour)
        local last = client:GetNWVector("VIPChatE", unsetcolour)

        if first[1] >= 0 and last[1] >= 0 then
            return self:GenerateGradient(parts, text, client, "VIPChatS", "VIPChatE")
        end

        local flat = client:GetNWVector("VIPChat", unsetcolour)
        if flat[1] >= 0 then colour = self:VectorToColor(flat) end
    end

    parts[#parts + 1] = colour
    parts[#parts + 1] = text

    return parts
end