local PANEL = {}

function PANEL:Start()
    self:SetTitle(L("menu_bans_title"))
    self:InitScrollPanel({L("menu_name"), L("menu_date"), L("menu_reason"), L("menu_length")}, 6, {0, 1.5, 2.5, 5})
    self:RequestData("banlist", 
    {}, function(index, data)
        return {{'name', data.name}, os.date("%d/%m/%Y", data.start), data.reason, data.time}
    end)
end 

vgui.Register("vgui.banlist", PANEL, "vgui.scrollbase")