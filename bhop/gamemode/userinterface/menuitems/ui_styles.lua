local PANEL = {}

function PANEL:Start()
    self:SetTitle(L("menu_styles_title"))
    self:InitScrollPanel({L("menu_name"), L("menu_description")}, 2, {0, 1})
    self:ForceData(TIMER.StyleInfo, function(index, data)
        local key = "menu_style_desc_" .. index
        local description = L(key)
        if description == key then description = data.description or L("menu_no_description") end

        return {data.displayName, description}
    end)

    self:SetOptionFunction(function(self, index, data)
        local command = TIMER.StyleInfo[index].commands[1]
        LocalPlayer():ConCommand("say !"..command)

        UI:ToggleMainmenu()
    end)
end 

vgui.Register("vgui.styles", PANEL, "vgui.scrollbase")