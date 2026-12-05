--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: userinterface/cl_longjump.lua
		desc: displays the long jump UI.
---------------------------------------------------------------------------]]

local LJHudPanel
local positive, negative = Color(50, 200, 50), Color(200, 50, 50)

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
    local padding, inset = UI:Scale(10), UI:Scale(4)
    local gap = UI:Scale(2)
    local title = "[" .. jumptype .. "] " .. dist .. " units"
    local subtitle = "With " .. sync .. "% sync"

    surface.SetFont(font)
    local syncwidth, fontheight = surface.GetTextSize(subtitle)
    local rowheight = math.max(UI:Scale(22), fontheight + UI:Scale(6))

    local col1 = surface.GetTextSize("Strafe") + padding
    local col2 = surface.GetTextSize("9999.99") + padding
    local col3 = surface.GetTextSize("+9999.99") + padding
    local col4 = surface.GetTextSize("100.00%")

    surface.SetFont(fonttitle)
    local titlewidth, titleheight = surface.GetTextSize(title)
    local headerheight = padding * 2 + titleheight + gap + fontheight
    local headerY = headerheight + inset
    local w = math.max(col1 + col2 + col3 + col4, titlewidth, syncwidth) + padding * 2
    local maxrows = math.max(0, math.floor((ScrH() - padding * 2 - headerY - rowheight - inset) / rowheight))
    local rows = math.min(#syncs, maxrows)
    if rows < #syncs then rows = math.max(0, rows - 1) end

    local footer = rows < #syncs and rowheight or 0
    local h = headerY + (rows + 1) * rowheight + footer + inset
    local x = UI:Scale(15)
    local y = ScrH() / 2 - h / 2
    local synccolor = GetSyncColor(sync)

    LJHudPanel = vgui.Create("DPanel")
    LJHudPanel:SetSize(w, h)
    LJHudPanel:SetPos(x, y)
    LJHudPanel:SetPaintedManually(false)

    LJHudPanel:SetAlpha(0)
    LJHudPanel:AlphaTo(255, 0.2, 0)
    LJHudPanel.expires = CurTime() + 5

    function LJHudPanel:Think()
        local client = LocalPlayer()
        if not IsValid(client) or not SETTING:Get(client, "lj_enabled") or not SETTING:Get(client, "lj_hud") then
            self:Remove()
            return
        end

        local remaining = self.expires - CurTime()
        if remaining <= 0 then
            self:Remove()
        elseif remaining < 0.3 then
            self:SetAlpha(255 * remaining / 0.3)
        end
    end

    function LJHudPanel:Paint(width, height)
        draw.RoundedBox(0, 0, 0, width, height, UI_PRIMARY)

        -- Keep both summary lines inside the header at the current font scale.
        surface.SetDrawColor(UI_TRI)
        surface.DrawRect(0, 0, width, headerheight)
        draw.SimpleText(title, fonttitle, padding, padding, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(subtitle, font, padding, padding + titleheight + gap, synccolor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        surface.SetDrawColor(UI_TRI)
        surface.DrawRect(inset, headerY, width - inset * 2, rowheight)

        local labelY = headerY + rowheight / 2
        draw.SimpleText("Strafe", font, padding, labelY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Speed", font, padding + col1, labelY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Net gain", font, padding + col1 + col2, labelY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Sync", font, padding + col1 + col2 + col3, labelY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        for k = 1, rows do
            local v = syncs[k]
            local rowY = headerY + k * rowheight

            -- Match the alternating rows in the SSJ record breakdown.
            if k % 2 == 0 then
                surface.SetDrawColor(UI_SECONDARY)
                surface.DrawRect(inset, rowY, width - inset * 2, rowheight)
            end

            local spd = speed[k]
            local gain = gains[k] or 0
            local gainColor = gain > 0 and positive or (gain < 0 and negative or UI_TEXT1)
            local textY = rowY + rowheight / 2

            draw.SimpleText(k, font, padding, textY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(spd, font, padding + col1, textY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText((gain >= 0 and "+" or "") .. gain, font, padding + col1 + col2, textY, gainColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(v .. "%", font, padding + col1 + col2 + col3, textY, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        if footer > 0 then
            draw.SimpleText(rows .. " / " .. #syncs .. " strafes", font, padding, height - inset - footer / 2, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

-----------------------------
-- Network LJ
-----------------------------
NETWORK:GetNetworkMessage("LJStats", function(_, data)
    local jumptype = data[1]
    local dist = data[2]
    local syncs = data[3]
    local speed = data[4]
    local sync = data[5]
    local gains = data[6] or {}

    DrawLJStatsPanel(jumptype, dist, syncs, speed, sync, gains)
end)
