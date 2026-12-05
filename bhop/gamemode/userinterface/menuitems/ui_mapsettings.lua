local PANEL = {}

function PANEL:Init()
    local width, height = self:GetParent():GetSize()

    UI:NumberInput(self, 10, 40, width - 20, 30, 0, 0, 2147483647, L("menu_max_speed"), false, function(var)
        print("Max speed:", var)
    end)
end

function PANEL:Paint(w, h)
    draw.SimpleText(L("settings"), "ui.mainmenu.button", 10, 10, color_white)
end

vgui.Register("vgui.mapsettings", PANEL, "EditablePanel")