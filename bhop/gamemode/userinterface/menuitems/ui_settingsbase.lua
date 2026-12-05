UISETTING_MODULE = 1
UISETTING_CVAR = 2
UISETTING_DROPDOWN = 3

local PANEL = {}

function PANEL:Init()
    self.settings = {}
    self.titles = {}
    self.nextY = 0
    self.todraw = {}
    self.gap = UI:Scale(12)
    self.collapsed = {}
end

function PANEL:SetSettings(setts)
    local width, height = self:GetSize()
    local flat = {}

    if isstring(setts[1]) or istable(setts[1]) and isstring(setts[1][1]) then 
        flat = setts
    else
        for section, entries in pairs(setts) do
            table.insert(flat, section)
            for _, v in ipairs(entries) do
                table.insert(flat, v)
            end
        end
    end

    self.settings = setts

    if (#flat * UI:Scale(50) > self:GetParent():GetParent():GetTall()) then 
        width = width - UI:Scale(25)
    end

    self.todraw = {}
    self.titles = {}
    self.nextY = 0

    local currentSection = nil

    for _, v in ipairs(flat) do 
        if isstring(v) then
            currentSection = v
            self.collapsed[v] = self.collapsed[v] or false

            table.insert(self.titles, {v, self.nextY, L(v)})
            self.nextY = self.nextY + UI:Scale(30)
            continue
        end

        if currentSection and self.collapsed[currentSection] then 
            continue
        end

        local s = {self.nextY, L(v[1]), L(v[2])}

        -- It uses the 'SETTING' module
        if (v[3] == UISETTING_MODULE) then 
            local name = v[4][1]
            local value = SETTING:Get(LocalPlayer(), name)
            local ty = SETTING.types[name].ty 

            if (ty == SETTINGTYPE_BOOL) then 
                local box = UI:CheckBox(self, width - UI:Scale(38), self.nextY, UI:Scale(38), value, function(newValue)
                    SETTING:SetClient(name, newValue)
                end)
            elseif (ty == SETTINGTYPE_INT) then 
                local input = UI:NumberInput(self, width - UI:Scale(38), self.nextY, UI:Scale(38), UI:Scale(38), value, 0, 999, "", false, function(newValue)
                    SETTING:SetClient(name, newValue)
                end, true) 
            end
        -- It uses a Dropdown
        elseif (v[3] == UISETTING_DROPDOWN) then 
            local options = {}

            local selected = 1
            -- Command-backed settings can supply their current value directly.
            local current = v[4][3] and v[4][3]() or GetConVar(v[4][1]):GetString()
            current = tonumber(current) or current

            for k, option in ipairs(v[4][2]) do
                options[k] = {L(option[1]), option[2]}
                if option[2] == current then 
                    selected = k
                end
            end

            local dropdown = UI:DropDown(self, width - UI:Scale(170), self.nextY, UI:Scale(170), UI:Scale(30), options, selected)

            function dropdown:OnSelect(id, text, data)
                RunConsoleCommand(v[4][1], tostring(data))
            end
        -- It uses a CreateClientConVar
        elseif (v[3] == UISETTING_CVAR) then 
            local name = v[4][1]
            local cvar = GetConVar(name)
            local ty = v[4][2]

            if (ty == 'bool') then 
                -- Optional inversion for settings enabled by a zero CVar value.
                local inverted = v[4][3] == true
                local value = cvar:GetBool() ~= inverted
                local box = UI:CheckBox(self, width - UI:Scale(38), self.nextY, UI:Scale(38), value, function(newValue)
                    local val = newValue ~= inverted and "1" or "0"
                    RunConsoleCommand(name, val)

                    local phrase = newValue and "settings_enabled" or "settings_disabled"
                    UTIL:AddMessage(L("settings"), unpack(LANG:Chat(phrase, nil, {setting = L(v[1])}, {highlight = UI_ACCENT})))
                end)
            elseif (ty == 'int') then 
                local value = cvar:GetInt()
                local input = UI:NumberInput(self, width - UI:Scale(38), self.nextY, UI:Scale(38), UI:Scale(38), value, cvar:GetMin(), cvar:GetMax(), "", false, function(newValue)
                    cvar:SetInt(newValue)
                end, true) 
            elseif (ty == 'float') then 
                local value = cvar:GetFloat()
                local input = UI:NumberInput(self, width - UI:Scale(38), self.nextY, UI:Scale(38), UI:Scale(38), value, cvar:GetMin(), cvar:GetMax(), "", true, function(newValue)
                    cvar:SetFloat(newValue)
                end, true) 
            elseif (ty == 'bar') then
                -- {name, "bar", min, max, decimals}; omitted bounds use the ConVar's range.
                local min = v[4][3] or cvar:GetMin()
                local max = v[4][4] or cvar:GetMax()
                local input = UI:Bar(self, width - UI:Scale(220), self.nextY, UI:Scale(220), UI:Scale(38), cvar:GetFloat(), min, max, v[4][5], function(newValue)
                    cvar:SetFloat(newValue)
                end)
                input:SetDefaultValue(tonumber(cvar:GetDefault()) or input:GetValue())
            end 
        end 

        table.insert(self.todraw, s)
        self.nextY = self.nextY + UI:Scale(38) + self.gap
    end

    self:SetTall(self.nextY)
end

function PANEL:Paint(w, h)
    for _, t in ipairs(self.titles or {}) do 
        local name = t[1]
        local y = t[2]
        local collapsed = self.collapsed[name]

        -- Section header as banner
        UI:DrawInlineBanner(0, y, w, UI:Scale(20), t[3])
    end

    -- Settings text
    for _, v in ipairs(self.todraw or {}) do 
        draw.SimpleText(v[2], "ui.mainmenu.button", UI:Scale(5), v[1], UI_TEXT1, TEXT_ALIGN_LEFT)
        draw.SimpleText(v[3], "ui.mainmenu.desc", UI:Scale(5), v[1] + UI:Scale(38), UI_TEXT2, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end
end

vgui.Register("vgui.settingbase", PANEL, "EditablePanel")
