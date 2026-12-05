local PANEL = {}

function PANEL:Start()
    self:SetTitle(L("menu_serversettings_title"))
    self:InitScrollPanel({L("menu_setting"), L("menu_value")}, 2, {0, 1})
    self:RequestData("serversettings", 
    {}, function(index, data)
         return {data.name, data.value}
    end)
    self:SetNoSort(true)
end 

vgui.Register("vgui.serversettings", PANEL, "vgui.scrollbase")