local PANEL = {}

function PANEL:Start()
    self:SetTitle("Click on a style to play it!")
    self:InitScrollPanel({"Name", "Description"}, 2, {0, 1})
    self:ForceData(TIMER.StyleInfo, function(index, data)
        return {data.displayName, data.description or "No description added."}
    end)
    self:SetOptionFunction(function(self, index, data)
        local command = TIMER.StyleInfo[index].commands[1]
        LocalPlayer():ConCommand("say !"..command)
        UI:ToggleMainmenu()
    end)
end 

vgui.Register("vgui.styles", PANEL, "vgui.scrollbase")
