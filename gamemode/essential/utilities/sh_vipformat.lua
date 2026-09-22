--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam)

		file: essential/utilities/sh_vipformant.lua
		desc: Vector to color VIP chat functions.
        DOTO: Rework mess
---------------------------------------------------------------------------]]

hexCache, nameCache, RainbowState = {}, {}, {}

local ma, mrn = math.abs, math.random
local Vector, ct = Vector, CurTime
local namecolour = Color(98, 176, 255)
local unsetcolour = Vector(-1, 0, 0)

-----------------------------
--  Chat Name
-----------------------------
function UTIL:FormatChatName(tab, client)
    local player_name = client:Name()
    local VIPName = client:GetNWString("VIPFormattedName", "")
    if VIPName == "" then VIPName = client:GetNWString("VIPName", "") end
    local colorVec = client:GetNWVector("VIPNameColor", unsetcolour)
    local usedCustomName = false

    if VIPName:find("^%x%x%x%x%x%x") or VIPName:find("^%^[%x]+") then
        local parts = self:NameSplit(VIPName)
        for _, v in ipairs(parts) do
            if type(v) == "string" then
                v = string.gsub(v, "{name}", function() return player_name end)
            end
            table.insert(tab, v)
        end
        usedCustomName = true
    elseif colorVec[1] == 256 or colorVec[1] == 257 then
        tab = self:GenerateGradient(tab, VIPName, client, "VIPGradientS", "VIPGradientE")
        usedCustomName = true
    elseif colorVec[1] == 300 then
        tab = self:GenerateAlternatingName(tab, VIPName, Color(255, 215, 0), Color(30, 120, 255))
        usedCustomName = true
    elseif colorVec[1] >= 0 then
        table.insert(tab, self:VectorToColor(colorVec))
        table.insert(tab, VIPName)
        usedCustomName = true
    else
        table.insert(tab, namecolour)
        table.insert(tab, player_name)
    end

    if self.VIPReveal and usedCustomName and VIPName ~= player_name then
        table.insert(tab, color_white)
        table.insert(tab, " (" .. player_name .. ")")
    end

    return tab
end

function UTIL:RandomColor()
	local r = mrn
	return Color(r(0, 255), r(0, 255), r(0, 255))
end

function UTIL:VectorToColor(v)
	return Color(v.x, v.y, v.z)
end

function UTIL:ColorToVector(c)
	return Color(c.r, c.g, c.b)
end

-----------------------------
-- Generate Name Dynamic
-----------------------------
function UTIL:GenerateNameLerped(client, nameStr)
    RainbowState[client] = RainbowState[client] or {hue = 0, targetHue = mrn(0, 360), lastUpdate = ct()}

    local state = RainbowState[client]
    local t = CurTime()

    -- Update only every few ms
    if t - state.lastUpdate > 0.05 then 
        state.hue = Lerp(0.1, state.hue, state.targetHue)

        if ma(state.hue - state.targetHue) < 2 then 
            state.targetHue = mrn(0, 360)
        end

        state.lastUpdate = t
    end

    -- Get HSL to RGB color
    local c = HSVToColor(state.hue % 360, 1, 1)

    return {c, nameStr}
end

-----------------------------
--  VIP Gradient
-----------------------------
function UTIL:GenerateGradient(tab, text, client, nwStart, nwEnd)
    text = text:gsub('[^%w%s%p]', '')
    local count = #text
    if count == 0 then return tab end

    -- Default colors --
    local start = self:RandomColor()
    local stop = self:RandomColor()

    local gs = client:GetNWVector(nwStart, Vector(-1, 0, 0))
    local ge = client:GetNWVector(nwEnd, Vector(-1, 0, 0))

    if gs.x >= 0 then start = self:VectorToColor(gs) end
    if ge.x >= 0 then stop  = self:VectorToColor(ge) end

    for i = 1, count do 
        local percent = i / count
        local col = Color(start.r + percent * (stop.r - start.r), start.g + percent * (stop.g - start.g), start.b + percent * (stop.b - start.b))
        table.insert(tab, col)
        table.insert(tab, text:sub(i, i))
    end

    return tab
end

-----------------------------
--  VIP Alternating Name
-----------------------------
function UTIL:GenerateAlternatingName(tab, name, col1, col2)
	name = name:gsub('[^%w ]', '')
	local count = #name

	for i = 1, count do 
		local ch = name:sub(i, i)
		local col = (i % 2 == 0) and col2 or col1
		table.insert(tab, col)
		table.insert(tab, ch)
	end

	return tab
end

-----------------------------
--  Get Hex Color
-----------------------------
function UTIL:GetHexColor(hex)
	if hexCache[hex] then return hexCache[hex] end 
	local r = tonumber(hex:sub(1, 2), 16) or 0
	local g = tonumber(hex:sub(3, 4), 16) or 0
	local b = tonumber(hex:sub(5, 6), 16) or 0

	local col = Color(r, g, b)
	hexCache[hex] = col
	return col
end

-----------------------------
--  Split Hex Name
-----------------------------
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

-------------------------------------------------
-- Gradient Name
-------------------------------------------------
function UTIL:BuildGradientName(client, name)
    local tab = {}
    local name = name or (IsValid(client) and client:Name()) or ""

    name = name:gsub('[^%w%s%p]', '')

    local gs = client:GetNWVector("VIPGradientS", Vector(-1, 0, 0))
    local ge = client:GetNWVector("VIPGradientE", Vector(-1, 0, 0))

    local start = gs[1] >= 0 and self:VectorToColor(gs) or Color(255, 255, 255)
    local stop = ge[1] >= 0 and self:VectorToColor(ge) or Color(200, 200, 200)

    -- Character gradient
    local count = #name
    for i = 1, count do 
        local percent = i / count
        local col = Color(start.r + percent * (stop.r - start.r), start.g + percent * (stop.g - start.g), start.b + percent * (stop.b - start.b))
        table.insert(tab, {char = name:sub(i, i), col = col})
    end

    return tab
end