local PANEL = {}

local options = {
    {"crosshair_enable", "enabled", "bool"},
    {"crosshair_default", "default", "bool"},
    {"crosshair_size", "size", "bar"},
    {"crosshair_gap", "gap", "bar"},
    {"crosshair_thickness", "thickness", "bar"},
    {"crosshair_dot", "dot", "bool"},
    {"crosshair_outline", "drawoutline", "bool"},
    {"crosshair_outline_thickness", "outlinethickness", "bar"},
    {"crosshair_t", "t", "bool"},
    {"crosshair_usealpha", "usealpha", "bool"},
    {"crosshair_style", "style", "dropdown", {{"crosshair_lines", 0}, {"crosshair_texture", 1}}},
    {"crosshair_observer", "observer", "bool"},
    {"crosshair_showobserver", "showobserver", "dropdown", {{"disabled", 0}, {"crosshair_friends", 1}, {"crosshair_everyone", 2}}}
}

function PANEL:Start()
    local width = self:GetWide()
    local previewWidth = UI:Scale(190)
    local left = previewWidth + UI:Scale(20)
    local rowHeight = UI:Scale(42)
    local top = UI:Scale(32)
    self.controls = {}

    self.preview = self:Add("DPanel")
    self.preview:SetPos(0, top)
    self.preview:SetSize(previewWidth, UI:Scale(220))

    function self.preview:Paint(w, h)
        surface.SetDrawColor(UI_SECONDARY)
        surface.DrawRect(0, 0, w, h)
        draw.SimpleText(L("crosshair_preview"), "ui.mainmenu.button", w / 2, UI:Scale(12), UI_TEXT2, TEXT_ALIGN_CENTER)

        local values = CROSSHAIR.values
        local extent = values.size + math.abs(values.gap) + values.thickness + values.outlinethickness
        local scale = math.min(ScrH() / 480, (w - UI:Scale(24)) / math.max(extent * 2, 1))
        CROSSHAIR:Draw(w / 2, h / 2, scale)

        local status
        if values.enabled == 0 then
            status = "crosshair_disabled"
        elseif values.style == 1 and not values.texture then
            status = "crosshair_material_missing"
        end

        if status then
            draw.SimpleText(L(status), "ui.mainmenu.desc", w / 2, h - UI:Scale(20), UI_TEXT2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.colour = UI:ColorPicker(self, 0, top + UI:Scale(232), previewWidth, UI:Scale(64), L("crosshair_color"), CROSSHAIR.values.colour, function(colour)
        CROSSHAIR.convars.color:SetString(CROSSHAIR:ColorString(colour))
    end, false, true)

    UI:BuildSimpleButton(self, L("crosshair_reset"), function()
        CROSSHAIR:Reset()
    end, 0, top + UI:Scale(310), previewWidth, UI:Scale(30))

    for index, option in ipairs(options) do
        local label, name, kind = option[1], option[2], option[3]
        local cvar = CROSSHAIR.convars[name]
        local y = top + (index - 1) * rowHeight
        local control

        if kind == "bool" then
            control = UI:CheckBox(self, width - UI:Scale(30), y, UI:Scale(30), cvar:GetBool(), function(value)
                cvar:SetBool(value)
            end)
        elseif kind == "bar" then
            local spec = CROSSHAIR.options[name]
            control = UI:Bar(self, width - UI:Scale(220), y, UI:Scale(220), UI:Scale(30), cvar:GetFloat(), spec[3], spec[4], spec[5], function(value)
                if cvar:GetFloat() ~= value then cvar:SetFloat(value) end
            end)
            control:SetDefaultValue(tonumber(spec[2]))
        else
            local choices = {}
            for id, choice in ipairs(option[4]) do choices[id] = {L(choice[1]), choice[2]} end
            control = UI:DropDown(self, width - UI:Scale(170), y, UI:Scale(170), UI:Scale(30), choices, cvar:GetInt() + 1)

            function control:OnSelect(id, text, value)
                self.DisplayText = text
                if cvar:GetInt() ~= value then cvar:SetInt(value) end
            end
        end

        self.controls[name] = {panel = control, kind = kind}
    end

    local materialY = top + #options * rowHeight
    local b = UI_PRIMARY
    local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
    self.material = UI:TextBox(self, left, materialY + UI:Scale(24), width - left, UI:Scale(30), false, col)
    self.material:SetFont("ui.mainmenu.button")
    self.material:SetText(CROSSHAIR.convars.material:GetString())
    self.material:SetPlaceholder("crosshairs/example.vtf")
    self.material:KillFocus()

    local function UpdateMaterial(entry)
        CROSSHAIR.convars.material:SetString(CROSSHAIR:MaterialPath(entry:GetText()))
        entry:SetText(CROSSHAIR.convars.material:GetString())
    end

    self.material.OnEnter = UpdateMaterial
    local onLoseFocus = self.material.OnLoseFocus
    function self.material:OnLoseFocus()
        UpdateMaterial(self)
        onLoseFocus(self)
    end

    self:SetTall(materialY + UI:Scale(80))

    function self:Paint(w, h)
        UI:DrawInlineBanner(0, 0, width, UI:Scale(20), L("crosshair_title"))
        for index, option in ipairs(options) do
            draw.SimpleText(L(option[1]), "ui.mainmenu.button", left, top + (index - 1) * rowHeight + UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        draw.SimpleText(L("crosshair_material"), "ui.mainmenu.button", left, materialY, UI_TEXT1)
        draw.SimpleText(L("crosshair_material_hint"), "ui.mainmenu.desc", left, materialY + UI:Scale(58), UI_TEXT2)
    end
end

function PANEL:Think()
    if not self.controls or self.revision == CROSSHAIR.revision then return end

    local editing = false
    for name, control in pairs(self.controls) do
        local panel, cvar = control.panel, CROSSHAIR.convars[name]
        if control.kind == "bool" then
            panel.checked = cvar:GetBool()
        elseif control.kind == "bar" then
            if panel:IsEditing() then
                editing = true
            else
                panel:SetValue(cvar:GetFloat())
            end
        else
            if panel:GetSelectedID() ~= cvar:GetInt() + 1 then
                panel:ChooseOptionID(cvar:GetInt() + 1)
            end
        end
    end

    if self.material:IsEditing() then
        editing = true
    else
        self.material:SetText(CROSSHAIR.convars.material:GetString())
    end
    self.colour.col = CROSSHAIR.values.colour

    if not editing then self.revision = CROSSHAIR.revision end
end

vgui.Register("vgui.crosshairsettings", PANEL, "EditablePanel")
