--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: essential/userinterface/cl_crosshair.lua
        desc: Client crosshair rendering, preview data and preferences.
---------------------------------------------------------------------------]]

local convars = {}
CROSSHAIR.convars = convars
CROSSHAIR.revision = 0

for name, option in pairs(CROSSHAIR.options) do
    convars[name] = CreateClientConVar(option[1], option[2], true, false, "", option[3], option[4])
end

convars.default = GetConVar("bhop_default_crosshair")
convars.observer = CreateClientConVar("bhop_observercrosshair", "0", true, false, "Show your own crosshair while spectating.", 0, 1)
convars.showobserver = CreateClientConVar("bhop_show_observer_crosshair", "0", true, false, "Show the observed player's crosshair: 0 off, 1 Steam friends, 2 everyone.", 0, 2)

local materials = {}

local function GetCrosshairMaterial(path)
    if path == "" then return end
    if materials[path] ~= nil then return materials[path] or nil end

    local material
    if string.EndsWith(string.lower(path), ".vtf") then
        if file.Exists("materials/" .. path, "GAME") then
            material = CreateMaterial("bhop.crosshair." .. util.CRC(path), "UnlitGeneric", {
                ["$basetexture"] = string.sub(path, 1, -5),
                ["$translucent"] = "1",
                ["$vertexalpha"] = "1",
                ["$vertexcolor"] = "1"
            })
        end
    else
        material = Material((string.gsub(path, "%.vmt$", "")))
    end

    materials[path] = material and not material:IsError() and material or false
    return materials[path] or nil
end

function CROSSHAIR:Build(data)
    local values = self:Normalize(data)
    values.colour = self:ParseColor(values.color)
    values.texture = GetCrosshairMaterial(values.material)
    return values
end

local pending = true
local nextSend = 0

local function UpdateCrosshair()
    local values = {}
    for name in pairs(CROSSHAIR.options) do
        values[name] = convars[name]:GetString()
    end

    CROSSHAIR.values = CROSSHAIR:Build(values)
    CROSSHAIR.revision = CROSSHAIR.revision + 1
    pending = true
end

UpdateCrosshair()

for name, option in pairs(CROSSHAIR.options) do
    cvars.AddChangeCallback(option[1], UpdateCrosshair, "Crosshair")
end

local function UpdatePreferences()
    CROSSHAIR.revision = CROSSHAIR.revision + 1
end

cvars.AddChangeCallback("bhop_default_crosshair", UpdatePreferences, "Crosshair")
cvars.AddChangeCallback("bhop_observercrosshair", UpdatePreferences, "Crosshair")
cvars.AddChangeCallback("bhop_show_observer_crosshair", UpdatePreferences, "Crosshair")

hook.Add("InitPostEntity", "Crosshair", function()
    pending = true
end)

hook.Add("Think", "CrosshairSync", function()
    if not pending or RealTime() < nextSend or not IsValid(LocalPlayer()) then return end

    pending = false
    nextSend = RealTime() + 0.25
    NETWORK:StartNetworkMessage(false, "Crosshair", CROSSHAIR:Normalize(CROSSHAIR.values))
end)

NETWORK:GetNetworkMessage("Crosshair", function(_, args)
    local client, data = args[1], args[2]
    if not IsValid(client) or not client:IsPlayer() then return end

    client.crosshair = istable(data) and CROSSHAIR:Build(data) or nil
end)

local function DrawBar(x, y, width, height, outline)
    -- Keep the fill and border on the same pixels after scaling.
    x, y = math.Round(x), math.Round(y)
    width, height = math.Round(width), math.Round(height)
    if width <= 0 or height <= 0 then return end

    if outline > 0 then
        surface.DrawOutlinedRect(x - outline, y - outline, width + outline * 2, height + outline * 2, outline)
    else
        surface.DrawRect(x, y, width, height)
    end
end

local function DrawLines(x, y, size, gap, thickness, outline, values)
    local left, top = x - thickness / 2, y - thickness / 2
    DrawBar(x - gap - size, top, size, thickness, outline)
    DrawBar(x + gap, top, size, thickness, outline)

    if values.t == 0 then
        DrawBar(left, y - gap - size, thickness, size, outline)
    end

    DrawBar(left, y + gap, thickness, size, outline)

    if values.dot == 1 then
        DrawBar(left, top, thickness, thickness, outline)
    end
end

function CROSSHAIR:Draw(x, y, scale, values)
    values = values or self.values
    if values.enabled == 0 then return end

    local colour = values.colour
    local alpha = values.usealpha == 1 and colour.a or 255
    local size = values.size * scale
    local outline = values.drawoutline == 1 and values.outlinethickness * scale or 0

    if values.style == 1 then
        if not values.texture or size <= 0 then return end

        surface.SetMaterial(values.texture)
        if outline > 0 then
            surface.SetDrawColor(0, 0, 0, alpha)
            for offsetX = -1, 1 do
                for offsetY = -1, 1 do
                    if offsetX ~= 0 or offsetY ~= 0 then
                        surface.DrawTexturedRect(x - size + offsetX * outline, y - size + offsetY * outline, size * 2, size * 2)
                    end
                end
            end
        end

        surface.SetDrawColor(colour.r, colour.g, colour.b, alpha)
        surface.DrawTexturedRect(x - size, y - size, size * 2, size * 2)
        return
    end

    local thickness = math.max(1, values.thickness * scale)
    local gap = values.gap * scale + thickness / 2

    draw.NoTexture()

    if outline > 0 then
        outline = math.max(1, math.Round(outline))
        surface.SetDrawColor(0, 0, 0, alpha)
        DrawLines(x, y, size, gap, thickness, outline, values)
    end

    surface.SetDrawColor(colour.r, colour.g, colour.b, alpha)
    DrawLines(x, y, size, gap, thickness, 0, values)
end

hook.Add("HUDPaint", "Crosshair", function()
    local client = LocalPlayer()
    if not IsValid(client) or not convars.enabled:GetBool() then return end

    local values = CROSSHAIR.values
    local mode = client:GetObserverMode()
    local target = client

    if mode ~= OBS_MODE_NONE then
        target = client:GetObserverTarget()
        if (mode == OBS_MODE_IN_EYE or mode == OBS_MODE_CHASE) and IsValid(target) and target:IsPlayer() then
            local show = convars.showobserver:GetInt()
            if target.crosshair and (show == 2 or show == 1 and target:GetFriendStatus() == "friend") then
                values = target.crosshair
            elseif not convars.observer:GetBool() then
                return
            end
        else
            if not convars.observer:GetBool() then return end
            target = client
        end
    elseif not client:Alive() then
        return
    end

    local x, y = ScrW() / 2, ScrH() / 2
    if mode == OBS_MODE_CHASE and target ~= client or mode == OBS_MODE_NONE and client:ShouldDrawLocalPlayer() then
        local position = target:GetEyeTrace().HitPos:ToScreen()
        if not position.visible then return end
        x, y = position.x, position.y
    end

    CROSSHAIR:Draw(x, y, ScrH() / 480, values)
end)

function CROSSHAIR:OpenMenu()
    if IsValid(UI.mainmenu) then UI:ToggleMainmenu() end
    UI:ToggleMainmenu(SELECTION_UI, 5, "menu_miscellaneous")

    local panel = UI.mainmenu.base.CustomPanel
    if IsValid(panel) and IsValid(panel.crosshair) then
        UI.mainmenu.base:InvalidateLayout(true)
        UI.mainmenu.base:GetVBar():SetScroll(panel.crosshair:GetY())
    end
end

function CROSSHAIR:Reset()
    for name, option in pairs(self.options) do
        convars[name]:SetString(option[2])
    end

    convars.default:SetString(convars.default:GetDefault())
end

local aliases = {length = "size", thick = "thickness", outline = "drawoutline", colour = "color"}

function CROSSHAIR:Command(args)
    local command = string.lower(args[1] or "toggle")
    command = aliases[command] or command

    if command == "menu" then
        self:OpenMenu()
        return
    elseif command == "toggle" or command == "on" or command == "off" then
        local enabled = command == "on" or command == "toggle" and not convars.enabled:GetBool()
        convars.enabled:SetBool(enabled)
        UTIL:AddMessage(L("settings"), L(enabled and "crosshair_enabled" or "crosshair_disabled"))
        return
    elseif command == "default" or command == "reset" then
        self:Reset()
    elseif command == "random" then
        convars.color:SetString(self:ColorString(Color(math.random(0, 255), math.random(0, 255), math.random(0, 255))))
        convars.size:SetFloat(math.random(1, 10))
        convars.gap:SetFloat(math.random(0, 10))
        convars.thickness:SetFloat(math.random(1, 4))
    elseif command == "color" then
        local colour = self:ParseColor(table.concat(args, " ", 2))
        if not colour then
            UTIL:AddMessage(L("settings"), L("command_crosshair_colour_usage"))
            return
        end
        convars.color:SetString(self:ColorString(colour))
    elseif command == "opacity" or command == "alpha" then
        local value = tonumber(args[2])
        if not value or value ~= value or math.abs(value) == math.huge then
            UTIL:AddMessage(L("settings"), L("command_crosshair_opacity_usage"))
            return
        end
        local colour = self:ParseColor(convars.color:GetString()) or Color(255, 255, 255)
        colour.a = math.Clamp(math.Round(value), 0, 255)
        convars.color:SetString(self:ColorString(colour))
    elseif command == "material" then
        convars.material:SetString(self:MaterialPath(table.concat(args.Upper or args, " ", 2)))
    elseif self.options[command] and self.options[command][3] and tonumber(args[2]) then
        local values = self:Normalize({[command] = args[2]})
        convars[command]:SetFloat(values[command])
    else
        UTIL:AddMessage(L("settings"), L("command_crosshair_options"))
        return
    end

    UTIL:AddMessage(L("settings"), L("crosshair_options_changed"))
end

NETWORK:GetNetworkMessage("CrosshairCommand", function(_, args)
    if istable(args[1]) then CROSSHAIR:Command(args[1]) end
end)

concommand.Add("bhop_crosshair_menu", function() CROSSHAIR:OpenMenu() end)
concommand.Add("bhop_crosshair_reset", function() CROSSHAIR:Reset() end)