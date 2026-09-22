function BuildRankingOverview(pan)
    local width, height = pan:GetSize()

    pan.themec = UI.mainmenu.themec
    pan.themet = UI.mainmenu.themet

    -- Title handled in Paint
    pan.title = "Ranking Overview"

    if not UI.RankData then 
        UI:SendCallback("RequestRank", {})
    end

    -- Scroll
    pan.ScrollPan = UI:ScrollablePanel(pan, 0, UI:Scale(39), width, height - UI:Scale(44), {
        {"Rank", "Requirement"}, 2, {0, 1}
    })

    local rankList = {}

    -- Placement ranks
    for _, data in ipairs(TIMER.PlacementRanks) do 
        local minP, maxP, name, color = unpack(data)
        local req = (minP == maxP) and ("#" .. minP) or ("#" .. minP .. " - #" .. maxP)

        rankList[#rankList + 1] = {name, color, req}
    end

    -- Point ranks
    for _, data in ipairs(TIMER.PointRanks) do 
        local minPts, maxPts, name, color = unpack(data)
        local req = (maxPts == math.huge) and (minPts .. "+ points") or (minPts .. " - " .. (maxPts - 1) .. " points")

        rankList[#rankList + 1] = {name, color, req}
    end

    -- Populate
    for i = 1, #rankList do 
        local data = rankList[i]
        local name, color, req = data[1], data[2], data[3]

        UI:MapScrollable(pan.ScrollPan, {{name, color}, req}, {2, {0, 1}},
            function()
                UI:ToggleMainmenu()

                local message = {"Your name in chat will look like: ", color, name, color_white, " | "}
                UTIL:AddMessage("Timer", unpack(UTIL:FormatChatName(message, LocalPlayer())))
            end
        )
    end

    pan.Search = UI:SearchBox(pan, width - UI:Scale(200), 0, UI:Scale(200), UI:Scale(30), false, UI_PRIMARY, function(value)
        value = string.lower(value or "")

        for _, v in pairs(pan.ScrollPan.contents or {}) do
            v:Remove()
        end

        pan.ScrollPan.contents = {}

        for i = 1, #rankList do 
            local data = rankList[i]
            local name, req = data[1], data[3]

            local searchStr = string.lower(name .. " " .. req)
            if value == "" or string.find(searchStr, value, 1, true) then 
                UI:MapScrollable(pan.ScrollPan, {{name, data[2]}, req}, {2, {0, 1}},
                function()
                    UI:ToggleMainmenu()

                    local message = {"Your name in chat will look like: ", data[2], name, color_white, " | "}
                    UTIL:AddMessage("Timer", unpack(UTIL:FormatChatName(message, LocalPlayer())))
                end)
            end
        end

        local base = pan.ScrollPan
        base.scrollbar = (#base.contents * UI:Scale(40)) > base:GetTall()
    end)

     -- Paint
    function pan:Paint(w, h)
        local d = UI.RankData

        if not d then
            draw.SimpleText("Loading rank...", "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end

        local text = "You - " .. string.Comma(d.points)
        if d.placement == 1 then
            text = "You're already the top rank."
        else
            local needed = math.max(0, d.nextPoints - d.points)
            text = text .. " Need " .. string.Comma(needed) .. " till Next Rank (" .. string.Comma(d.nextPoints) .. " " .. d.nextName .. ")"
        end

        draw.SimpleText(text, "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

UI:AddListener("RankData", function(_, data)
    local d = data[1]
    if not d then return end

    UI.RankData = d
end)