--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: essential/sh_crosshair.lua
        desc: Crosshair settings
---------------------------------------------------------------------------]]

-- Crosshair values shared by the client editor and spectator relay.
CROSSHAIR = CROSSHAIR or {}

-- ConVar, default, minimum, maximum, decimal places.
CROSSHAIR.options = {
    enabled = {"bhop_crosshair", "1", 0, 1, 0},
    color = {"bhop_crosshair_color", "255 255 255 255"},
    dot = {"bhop_crosshair_dot", "0", 0, 1, 0},
    drawoutline = {"bhop_crosshair_drawoutline", "0", 0, 1, 0},
    gap = {"bhop_crosshair_gap", "3", -20, 50, 2},
    outlinethickness = {"bhop_crosshair_outlinethickness", "1", 0, 3, 2},
    size = {"bhop_crosshair_size", "3", 0, 50, 2},
    style = {"bhop_crosshair_style", "0", 0, 1, 0},
    t = {"bhop_crosshair_t", "0", 0, 1, 0},
    thickness = {"bhop_crosshair_thickness", "0.5", 0.5, 10, 2},
    usealpha = {"bhop_crosshair_usealpha", "1", 0, 1, 0},
    material = {"bhop_crosshair_material", ""}
}

function CROSSHAIR:ParseColor(value)
    if not isstring(value) or #value > 64 then return end

    local channels = {}
    for part in string.gmatch(value, "%S+") do
        local number = tonumber(part)
        if not number or number ~= number or math.abs(number) == math.huge or #channels == 4 then return end
        channels[#channels + 1] = math.Clamp(math.Round(number), 0, 255)
    end

    if #channels ~= 3 and #channels ~= 4 then return end
    return Color(channels[1], channels[2], channels[3], channels[4] or 255)
end

function CROSSHAIR:ColorString(colour)
    return string.format("%d %d %d %d", colour.r, colour.g, colour.b, colour.a)
end

function CROSSHAIR:MaterialPath(value)
    if not isstring(value) or #value > 128 then return "" end

    value = string.Trim(string.Replace(value, "\\", "/"))
    value = string.gsub(value, "^materials/", "")
    if string.find(value, "..", 1, true) or not string.match(value, "^[%w_/%-%. ]*$") then return "" end

    return value
end

function CROSSHAIR:Normalize(data)
    local values = {}
    for name, option in pairs(self.options) do
        if name == "color" then
            values[name] = self:ColorString(self:ParseColor(data[name]) or color_white)
        elseif name == "material" then
            values[name] = self:MaterialPath(data[name])
        else
            local value = tonumber(data[name]) or tonumber(option[2])
            if value ~= value or math.abs(value) == math.huge then value = tonumber(option[2]) end
            values[name] = math.Clamp(math.Round(value, option[5]), option[3], option[4])
        end
    end

    return values
end