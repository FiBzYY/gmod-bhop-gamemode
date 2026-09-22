--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: userinterface/numbered/ui_longjump.lua
		desc: displays the long jump UI
        DOTO: Rework panel display
---------------------------------------------------------------------------]]

local LJHudPanel

-----------------------------
-- Get Sync Color
-----------------------------
local function GetSyncColor(sync)
    if sync == 0 then
        return Color(255, 255, 255)
    elseif sync >= 93 then
        return Color(0, 255, 255)
    elseif sync <= 90 then
        return Color(200, 0, 0)
    else
        return Color(255, 255, 255)
    end
end

-----------------------------
-- Draw LJ Stats
-----------------------------
function DrawLJStatsPanel(jumptype, dist, syncs, speed, sync, gains)
    if IsValid(LJHudPanel) then LJHudPanel:Remove() end

    local fonttitle = "ui.mainmenu.close"
    local font = "ui.mainmenu.button"
    surface.SetFont(font)

    local col_padding = 10
    local col1 = surface.GetTextSize("Strafe") + col_padding
    local col2 = surface.GetTextSize("Speed") + col_padding
    local col3 = surface.GetTextSize("(+999)") + col_padding
    local col4 = surface.GetTextSize("Sync") + col_padding

    local w = col1 + col2 + col3 + col4 + 50
    local h = (20 * #syncs) + 100
    local x = 15
    local y = ScrH() / 2 - h / 2

    LJHudPanel = vgui.Create("DPanel")
    LJHudPanel:SetSize(w, h)
    LJHudPanel:SetPos(x, y)
    LJHudPanel:SetPaintedManually(false)

    LJHudPanel:SetAlpha(0)
    LJHudPanel:AlphaTo(255, 0.2, 0)

    function LJHudPanel:Paint(width, height)
        draw.RoundedBox(0, 0, 0, width, height, UI_PRIMARY)

        -- Header bar --
        draw.RoundedBoxEx(0, 0, 0, width, 30, UI_TRI, true, true, false, false)
        draw.SimpleText("[" .. jumptype .. "] " .. dist .. " units", fonttitle, 10, 5, UI_TEXT1, 0, 0)
        draw.SimpleText("With " .. sync .. "% sync", font, 10, 30, GetSyncColor(sync), 0, 0)

        -- Header background tile --
        surface.SetDrawColor(UI_TRI)
        surface.DrawRect(4, 55, width - 8, 25)

        local headerY = 60
        draw.SimpleText("Strafe", font, 15, headerY - 2, color_white, 0, 0)
        draw.SimpleText("Speed", font, 15 + col1, headerY - 2, color_white, 0, 0)
        draw.SimpleText("Gain", font, 15 + col1 + col2, headerY - 2, color_white, 0, 0)
        draw.SimpleText("Sync", font, 15 + col1 + col2 + col3, headerY - 2, color_white, 0, 0)

        -- Data rows with backgrounds
        for k, v in ipairs(syncs) do
            local rowY = headerY + k * 20

            -- Background tile per row
            surface.SetDrawColor(UI_SECONDARY)
            surface.DrawRect(4, rowY - 2, width - 8, 20)

            local spd = speed[k]
            local gain = gains[k] or 0
            local gainColor = gain > 0 and Color(50, 200, 50) or (gain < 0 and Color(200, 50, 50) or UI_TEXT1)

            draw.SimpleText(k, font, 15, rowY, UI_TEXT1, 0, 0)
            draw.SimpleText(spd, font, 15 + col1, rowY, UI_TEXT1, 0, 0)
            draw.SimpleText((gain >= 0 and "+" or "") .. gain, font, 15 + col1 + col2, rowY, gainColor, 0, 0)
            draw.SimpleText(v .. "%", font, 15 + col1 + col2 + col3, rowY, UI_TEXT1, 0, 0)

            surface.SetDrawColor(UI_PRIMARY)
            surface.DrawRect(4, 55 + 25, width - 8, 1)
        end

        surface.SetDrawColor(UI_SECONDARY)
        surface.DrawRect(4, headerY + (#syncs + 1) * 20 - 2, width - 8, 8)
    end

    timer.Simple(5, function()
        if IsValid(LJHudPanel) then
            LJHudPanel:AlphaTo(0, 0.3, 0, function()
                if IsValid(LJHudPanel) then LJHudPanel:Remove() end
            end)
        end
    end)
end

-----------------------------
-- Network LJ
-----------------------------
NETWORK:GetNetworkMessage("LJStats", function(_, data)
    local jumptype = data[1]
    local dist = data[2]
    local syncs = data[3]
    local speed = data[4]
    local sync = data[5] / 100
    local gains = data[6] or {}

    DrawLJStatsPanel(jumptype, dist, syncs, speed, sync, gains)
end)