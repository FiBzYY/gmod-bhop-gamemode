local PANEL = {}

function PANEL:Start()
    self:SetTitle(L("menu_whitelist_title"))
    self:InitScrollPanel({L("menu_name"), "SteamID"}, 2, {0, 1})
    self:RequestData("whitelist", 
    {}, function(index, data)
        return {{'name', data}, data}
    end)
    self:SetNoSort(true)
end 

vgui.Register("vgui.whitelist", PANEL, "vgui.scrollbase")