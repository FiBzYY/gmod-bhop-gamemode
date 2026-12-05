-- VIP customisation, using the main menu's existing scroll canvas.

function UI:ColorPicker(parent, x, y, w, h, label, default, onConfirm, rngcolor, alpha)
    local pnl = parent:Add("DPanel")
    pnl:SetPos(x, y)
    pnl:SetSize(w, h)
    pnl.col = default or color_white
    pnl.label = label or L("menu_colour_button")

    function pnl:OpenPicker()
        if IsValid(self.picker) then self.picker:Remove() end

        local width = math.min(UI:Scale(500), ScrW() - UI:Scale(24))
        local height = math.min(UI:Scale(450), ScrH() - UI:Scale(40))
        local picker = UI:BasePanel(width, height)

        self.picker = picker

        local gap, buttonH = UI:Scale(10), UI:Scale(30)
        local top = 30 + gap
        local mixer = picker:Add("DColorMixer")

        mixer:SetPos(gap, top)
        mixer:SetSize(width - gap * 2, height - top - UI:Scale(150))
        mixer:SetPalette(true)
        mixer:SetAlphaBar(alpha == true)
        mixer:SetWangs(true)
        mixer:SetColor(self.col)

        local previewY = top + mixer:GetTall() + gap

        function picker:CPaint(w, h)
            draw.SimpleText(L("menu_colour_preview"), "ui.mainmenu.button", gap, previewY, UI_TEXT1)
            surface.SetDrawColor(mixer:GetColor())
            surface.DrawRect(gap, previewY + UI:Scale(24), w - gap * 2, UI:Scale(24))
        end

        if rngcolor then
            UI:BuildSimpleButton(picker, L("menu_random_colour"), function()
                mixer:SetColor(Color(math.random(0, 255), math.random(0, 255), math.random(0, 255)))
            end, gap, height - buttonH * 2 - gap * 3, width - gap * 2, buttonH)
        end

        local buttonW = (width - gap * 3) / 2
        UI:BuildSimpleButton(picker, L("menu_confirm"), function()
            if IsValid(pnl) then
                pnl.col = mixer:GetColor()
                if onConfirm then onConfirm(pnl.col) end
            end
            picker:Remove()
        end, gap, height - buttonH - gap, buttonW, buttonH)

        UI:BuildSimpleButton(picker, L("menu_cancel"), function() picker:Remove() end, gap * 2 + buttonW, height - buttonH - gap, buttonW, buttonH)
        UI:DrawBanner(picker, self.label)
        UI:AddCloseButton(picker)
    end

    function pnl:OnRemove()
        if IsValid(self.picker) then self.picker:Remove() end
    end

    function pnl:Paint(w, h)
        local top, border = UI:Scale(24), math.max(1, UI:Scale(2))
        draw.SimpleText(self.label, "ui.mainmenu.button", w / 2, UI:Scale(10), UI_ACCENT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(UI_TRI)
        surface.DrawRect(0, top, w, h - top)
        surface.SetDrawColor(self.col)
        surface.DrawRect(border, top + border, w - border * 2, h - top - border * 2)
    end

    pnl.btn = pnl:Add("DButton")
    pnl.btn:SetText("")
    pnl.btn.Paint = function() end
    pnl.btn.DoClick = function() pnl:OpenPicker() end

    function pnl:PerformLayout(w, h)
        self.btn:SetPos(0, UI:Scale(24))
        self.btn:SetSize(w, h - UI:Scale(24))
    end

    return pnl
end

local function VipColumns(width)
    local gap = UI:Scale(12)
    local usable = width - gap * 4
    local textW, colourW = usable * 0.4, usable * 0.24
    local actionW = usable - textW - colourW
    return gap, textW, colourW, actionW, gap * 2 + textW, width - gap - actionW
end

function UI:VipDivider(parent)
    local line = parent:Add("DPanel")
    line:Dock(BOTTOM)
    line:DockMargin(UI:Scale(12), 0, UI:Scale(12), 0)
    line:SetTall(math.max(1, UI:Scale(1)))

    function line:Paint(w, h)
        surface.SetDrawColor(UI_TRI)
        surface.DrawRect(0, 0, w, h)
    end
end

function UI:VipRow(parent, label, value, colour, buttonText, onColour, onSave, extraText, onExtra)
    local row = parent:Add("DPanel")
    row:Dock(TOP)
    row:SetTall(UI:Scale(extraText and 112 or 94))
    row:SetPaintBackground(false)

    local title = UI:Label(row, label, 0, 0, 0, 0, "ui.mainmenu.button")
    local input = UI:TextBox(row, 0, 0, 0, 0, false, UI_SECONDARY)

    input:SetText(value)
    local picker = UI:ColorPicker(row, 0, 0, 0, 0, L("menu_colour_button"), colour, onColour)
    local save = UI:BuildSimpleButton(row, buttonText, onSave, 0, 0, 0, 0)
    local extra = extraText and UI:BuildSimpleButton(row, extraText, onExtra, 0, 0, 0, 0)

    UI:VipDivider(row)

    function row:PerformLayout(w, h)
        local gap, textW, colourW, actionW, colourX, actionX = VipColumns(w)
        title:SetPos(gap, gap); title:SetSize(textW, UI:Scale(22))
        input:SetPos(gap, gap + UI:Scale(24)); input:SetSize(textW, UI:Scale(30))
        picker:SetPos(colourX, gap); picker:SetSize(colourW, UI:Scale(54))
        save:SetPos(actionX, gap + (extra and 0 or UI:Scale(24))); save:SetSize(actionW, UI:Scale(30))

        if extra then
            extra:SetPos(actionX, gap + UI:Scale(40)); extra:SetSize(actionW, UI:Scale(30))
        end
    end

    return input, row
end

function BuildVipMenu(pan)
    local client = LocalPlayer()
    local function colour(key, fallback)
        local vec = client:GetNWVector(key, fallback or Vector(0, 0, 255))
        if vec[1] < 0 or vec[1] > 255 then vec = fallback or Vector(0, 0, 255) end
        return Color(vec:Unpack())
    end

    local tagColour, nameColour = colour("VIPTagColor"), colour("VIPNameColor")
    local gradColour1, gradColour2 = colour("VIPGradientS"), colour("VIPGradientE", Vector(180, 20, 40))
    local chatVec = client:GetNWVector("VIPChat", Vector(-1, 0, 0))
    local chatColour1 = colour("VIPChatS", chatVec[1] >= 0 and chatVec or Vector(0, 0, 255))
    local chatColour2 = colour("VIPChatE", chatVec[1] >= 0 and chatVec or Vector(255, 255, 0))
    local chatGradient = client:GetNWVector("VIPChatS", Vector(-1, 0, 0))[1] >= 0
    local savedHex = client:GetNWString("VIPFormattedName", "")
    local nameVec = client:GetNWVector("VIPNameColor", Vector(-1, 0, 0))
    local nameMode = savedHex ~= "" and "Hex" or nameVec[1] == 257 and "Gradient" or nameVec[1] == 256 and "Rainbow" or "Solid"
    local tagInput, nameInput, hexInput
    local content = pan:Add("DPanel")

    content:Dock(TOP)
    content:SetPaintBackground(false)

    local function SaveTag()
        NETWORK:StartNetworkMessage(false, "SaveVipTag", tagInput:GetText(), tagColour)
    end

    local function SaveName(mode)
        mode = mode or nameMode
        if mode == "Hex" and #hexInput:GetText() < 3 then
            UTIL:AddMessage("VIP", L("menu_hex_name_short"))
            return false
        end

        nameMode = mode
        if mode == "Hex" then
            NETWORK:StartNetworkMessage(false, "SaveVipNameFormatted", hexInput:GetText())
        elseif mode == "Gradient" then
            NETWORK:StartNetworkMessage(false, "SaveVipGradient", gradColour1, gradColour2, nameInput:GetText())
        else
            NETWORK:StartNetworkMessage(false, "SaveVipName", nameInput:GetText(), mode == "Rainbow" and Vector(256, 0, 0) or nameColour)
        end

        return true
    end

    local function SaveChat(gradient)
        chatGradient = gradient
        if gradient then NETWORK:StartNetworkMessage(false, "SaveVipChatGradient", chatColour1, chatColour2)
        else NETWORK:StartNetworkMessage(false, "SaveVipChat", chatColour1) end
    end

    tagInput = UI:VipRow(content, L("menu_tag_text"), client:GetNWString("VIPTag", ""), tagColour, L("menu_save_tag"), function(c) tagColour = c end, SaveTag)
    tagInput:SetPlaceholder(L("menu_no_tag"))

    nameInput = UI:VipRow(content, L("menu_name_text"), client:GetNWString("VIPName", client:Nick()), nameColour, L("menu_save_name_colour"),
        function(c) nameColour = c; nameMode = "Solid" end, function() SaveName("Solid") end,
        L("menu_rainbow_fade"), function() SaveName("Rainbow") end)

    nameInput.OnValueChange = function() if nameMode == "Hex" then nameMode = "Solid" end end

    local function GradientRow(titleText, first, second, onFirst, onSecond, saveText, onSave, extraText, onExtra)
        local row = content:Add("DPanel")
        row:Dock(TOP); row:SetTall(UI:Scale(extraText and 118 or 94)); row:SetPaintBackground(false)

        local title = UI:Label(row, titleText, 0, 0, 0, 0, "ui.mainmenu.button")
        local firstPicker = UI:ColorPicker(row, 0, 0, 0, 0, L("menu_colour_one"), first, onFirst)
        local secondPicker = UI:ColorPicker(row, 0, 0, 0, 0, L("menu_colour_two"), second, onSecond, true)
        local save = UI:BuildSimpleButton(row, saveText, onSave, 0, 0, 0, 0)
        local extra = extraText and UI:BuildSimpleButton(row, extraText, onExtra, 0, 0, 0, 0)

        UI:VipDivider(row)

        function row:PerformLayout(w, h)
            local gap, textW, colourW, actionW, colourX, actionX = VipColumns(w)
            local labelW = textW * 0.56
            title:SetPos(gap, gap + UI:Scale(24)); title:SetSize(labelW, UI:Scale(30))
            firstPicker:SetPos(gap + labelW + gap, gap); firstPicker:SetSize(textW - labelW - gap, UI:Scale(54))
            secondPicker:SetPos(colourX, gap); secondPicker:SetSize(colourW, UI:Scale(54))
            save:SetPos(actionX, gap + (extra and 0 or UI:Scale(24))); save:SetSize(actionW, UI:Scale(30))
            if extra then extra:SetPos(actionX, gap + UI:Scale(40)); extra:SetSize(actionW, UI:Scale(30)) end
        end

        return row, secondPicker
    end

    GradientRow(L("menu_name_gradient"), gradColour1, gradColour2,
        function(c) gradColour1 = c; nameMode = "Gradient" end,
        function(c) gradColour2 = c; nameMode = "Gradient" end,
        L("menu_save_gradient"), function() SaveName("Gradient") end)

    local hexRow = content:Add("DPanel")
    hexRow:Dock(TOP); hexRow:SetTall(UI:Scale(94)); hexRow:SetPaintBackground(false)
    local hexTitle = UI:Label(hexRow, L("menu_hex_name"), 0, 0, 0, 0, "ui.mainmenu.button")

    hexInput = UI:TextBox(hexRow, 0, 0, 0, 0, false, UI_SECONDARY)
    hexInput:SetText(savedHex); hexInput:SetPlaceholder("^FFFFFF" .. client:Nick())
    hexInput.OnValueChange = function() nameMode = "Hex" end

    local hexSave = UI:BuildSimpleButton(hexRow, L("menu_save_hex_name"), function() SaveName("Hex") end, 0, 0, 0, 0)
    UI:VipDivider(hexRow)

    function hexRow:PerformLayout(w, h)
        local gap, textW, colourW, actionW, colourX, actionX = VipColumns(w)
        hexTitle:SetPos(gap, gap); hexTitle:SetSize(actionX - gap * 2, UI:Scale(22))
        hexInput:SetPos(gap, gap + UI:Scale(24)); hexInput:SetSize(actionX - gap * 2, UI:Scale(30))
        hexSave:SetPos(actionX, gap + UI:Scale(24)); hexSave:SetSize(actionW, UI:Scale(30))
    end

    local chatRow, randomPicker = GradientRow(L("menu_chat_text"), chatColour1, chatColour2,
        function(c) chatColour1 = c end, function(c) chatColour2 = c; chatGradient = true end,
        L("menu_save_chat_gradient"), function() SaveChat(true) end,
        L("menu_save_single_colour"), function() SaveChat(false) end)

    local random = UI:BuildSimpleButton(chatRow, L("menu_random_colour"), function()
        chatColour2 = Color(math.random(0, 255), math.random(0, 255), math.random(0, 255))
        randomPicker.col = chatColour2; chatGradient = true
    end, 0, 0, 0, 0)

    local layoutChat = chatRow.PerformLayout
    function chatRow:PerformLayout(w, h)
        layoutChat(self, w, h)
        local gap, textW, colourW, actionW, colourX = VipColumns(w)
        random:SetPos(colourX, UI:Scale(76)); random:SetSize(colourW, UI:Scale(28))
    end

    local footer = content:Add("DPanel")
    footer:Dock(TOP); footer:SetTall(UI:Scale(88)); footer:SetPaintBackground(false)

    function footer:Paint(w, h)
        draw.SimpleText(L("menu_name_style", nil, {style = L("menu_name_style_" .. string.lower(nameMode))}), "ui.mainmenu.button", UI:Scale(12), UI:Scale(16), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local function Close()
        if IsValid(UI.mainmenu) then UI.mainmenu:Remove(); UI.mainmenu = nil end
        gui.EnableScreenClicker(false)
    end

    local saveAll = UI:BuildSimpleButton(footer, L("menu_save_all_close"), function()
        -- Only one name format is active do not overwrite it with every row.
        if not SaveName() then return end
        SaveTag(); SaveChat(chatGradient); Close()
    end, 0, 0, 0, 0)

    local close = UI:BuildSimpleButton(footer, L("menu_close"), Close, 0, 0, 0, 0)

    function footer:PerformLayout(w, h)
        local gap = UI:Scale(12)
        local buttonW = (w - gap * 3) / 2
        saveAll:SetPos(gap, UI:Scale(40)); saveAll:SetSize(buttonW, UI:Scale(30))
        close:SetPos(gap * 2 + buttonW, UI:Scale(40)); close:SetSize(buttonW, UI:Scale(30))
    end

    local height = 0
    for _, row in ipairs(content:GetChildren()) do height = height + row:GetTall() end
    content:SetTall(height)
end