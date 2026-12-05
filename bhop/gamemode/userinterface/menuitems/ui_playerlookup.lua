-- Player Lookup by fibzy

function BuildPlayerLookup(pan, option)
    local width, height = pan:GetSize()
    local list = pan:Add("vgui.scrollbase")
    list:SetSize(width, height)
    list:InitScrollPanel({L("menu_player"), "SteamID"}, 4, {0, 3.55})
    list:SetNoSort(true)
    list:SetOptionFunction(function(_, index, data)
        UI:SendCallback("RequestProfile", {data.steamid})
    end)
    list:RequestData("players", {}, function(index, data)
        return {data.name, data.steamid}
    end)

    function list:Paint(width, height)
        local entry = self.pageentry
        local title = entry and entry.total and L("menu_players_count", nil, {shown = self.loaded, total = entry.total}) or L("menu_loading_players")
        draw.SimpleText(title, "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end
