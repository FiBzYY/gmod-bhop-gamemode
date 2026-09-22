--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa

		file: userinterface/scoreboards/cl_default.lua
		desc: displays main default scoreboard
---------------------------------------------------------------------------]]

-- Color Int
PRIMARY = color_white
SECONDARY = color_white
TRI = color_white
ACCENT = color_white
TEXT = color_white 
OUTLINE = color_white

local scoreboard 

-----------------------------
-- Cache funcs
-----------------------------
local table_insert, tonumber, ct = table.insert, tonumber, CurTime
local HSVToColor, Color = HSVToColor, Color
local pairs, IsValid = pairs, IsValid
local type, lp = type, LocalPlayer
local tostring, EndsWith = tostring, string.EndsWith
local fl, fo, abs, mm, ceil, math_random = math.floor, string.format, math.abs, math.min, math.ceil, math.random
local DrawText, sorted, sub = draw.SimpleText, table.sort, string.sub
local servername = Core.ServerName

-----------------------------
--  Create Main Scoreboard
-----------------------------
local function CreateScoreboard(shouldHide)
    if shouldHide then
        if not scoreboard then return end 

        CloseDermaMenus()
        scoreboard:Remove()
		scoreboard = nil
		
		gui.EnableScreenClicker(false)
		return
    end

    if scoreboard then return end 
    
    -- With
    local WIDTH = UI:Scale(1100)
    local HEIGHT = UI:Scale(600)

    if ScrW() < WIDTH then 
        WIDTH = ScrW() * 0.9
        HEIGHT = ScrH() * 0.5
    end

	gui.EnableScreenClicker(false)

	scoreboard = vgui.Create("EditablePanel")
	scoreboard:SetSize(WIDTH, HEIGHT)
    scoreboard:Center()

    scoreboard.spectators = {}

    local height = UI:Scale(54) 
    local x = UI:Scale(6)
    local width = WIDTH - (x * 2)
    
    function scoreboard:Paint(w, h)
		self.theme = Theme:GetPreference("Scoreboard")
		self.themec = self.theme["Colours"]
        self.themet = self.theme["Toggles"]
        
        PRIMARY = self.themec["Primary Colour"]
        SECONDARY = self.themec["Secondary Colour"]
        TRI = self.themec["Tri Colour"]
        ACCENT = self.themec["Accent Colour"]
        TEXT = self.themec["Text Colour"]
        OUTLINE = self.themec["Outlines Colour"]

        surface.SetDrawColor(TRI)
        surface.DrawRect(0, 0, w, h)

        surface.SetDrawColor(PRIMARY)
        surface.DrawRect(x, x, w - (x * 2), (height * 2) + x)

        DrawText(servername, "ui.mainmenu.title2", w / 2, (height + x + x) / 2, TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        DrawText(game.GetMap(), "ui.mainmenu.button", x + x, (height + x + x) / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        DrawText("Timeleft: " .. TIMER:GetFormatted(GetGlobalFloat("timeleft", 0) - ct(), 6), "ui.mainmenu.button", w - x - x, (height + x + x) / 2, TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        -- Specs 
        local lst = ""
        for k, v in pairs(self.spectators) do 
	        if IsValid(v) then
		        lst = lst .. v:Nick() .. ", "
	        end
        end

        if EndsWith(lst, ", ") then 
            lst = sub(lst, 1, #lst - 2)
        else 
            lst = "None"
        end

        DrawText("Spectators: " .. lst, "ui.mainmenu.button", x + UI:Scale(2), h - (height / 3) - (x / 2) + UI:Scale(1), TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        DrawText("Players: " .. #player.GetHumans() .. "/" .. game.MaxPlayers() - 2, "ui.mainmenu.button", w - x - UI:Scale(2), h - (height / 3) - (x / 2) + UI:Scale(1), TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        if not self.IsClickable then 
            DrawText("Click to interact with the scoreboard", "ui.mainmenu.button", w / 2, h - (height / 3) - (x / 2) + UI:Scale(1), TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    scoreboard.bots = scoreboard:Add("DPanel")
    scoreboard.bots:SetPos(x * 2, height + x)
    scoreboard.bots:SetSize(width - (x * 2), height)
    scoreboard.bots.list = {}

    scoreboard.specs = scoreboard:Add("DPanel")
    scoreboard.specs:SetPos(x, HEIGHT - UI:ScaleFont(34))
    scoreboard.specs:SetSize(width, UI:ScaleFont(34))
    scoreboard.specs.Paint = function() end 

    function bDermaMenu(v, a)
        local b = PRIMARY
        local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
        local col2 = Color(b.r + 10, b.g + 10, b.b + 10, 255)

        if not a then 
            scoreboard.menu = DermaMenu()
        else 
            scoreboard.menu = a 
        end 

        scoreboard.menu:SetDrawBorder(false)
        scoreboard.menu:SetDrawColumn(false)
        scoreboard.menu:SetMinimumWidth(UI:ScaleFont(200))
        scoreboard.menu.Paint = function(s,w,h) 
            surface.SetDrawColor(s:IsHovered() and col or col2)
            surface.DrawRect(0, 0, w, h)
        end

        if not a then 
            scoreboard.menu:AddOption("Spectate", function()
                lp():ConCommand("say !spectate " .. v:Name())
            end)
        end 

        scoreboard.menu:AddOption("Copy SteamID", function() 
            SetClipboardText(v:IsBot() and v.steamid or v:SteamID())
            UTIL:AddMessage("Server", v:Nick(), "'s steamid copied to clipboard.")
        end)

        scoreboard.menu:AddOption("Goto Profile", function() 
            gui.OpenURL("http://www.steamcommunity.com/profiles/" .. (v:IsBot() and util.SteamIDTo64(v.steamid) or v:SteamID64()))
        end)

        if not v:IsBot() then 
            scoreboard.menu:AddSpacer()

            scoreboard.menu:AddOption("Mute Player", function() end)
            scoreboard.menu:AddOption("Gag Player", function() end)

            scoreboard.menu:AddSpacer()

            scoreboard.menu:AddOption("Kick Player", function() end)
            scoreboard.menu:AddOption("Ban Player", function() end)
        end

        for i = 1, scoreboard.menu:ChildCount() do 
            local v = scoreboard.menu:GetChild(i)

            if v.SetTextColor then 
                function v:Paint(w, h) 
                    surface.SetDrawColor(self:IsHovered() and col or col2)
                    surface.DrawRect(0, 0, w, h)
                end
                v:SetTextColor(TEXT)
                v:SetFont("ui.mainmenu.button")
                v:SetIsCheckable(false)
            else 
            end 
        end

        if not a then scoreboard.menu:Open() end
    end

    function scoreboard.specs:OnMousePressed()
        local b = PRIMARY
        local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
        local col2 = Color(b.r + 10, b.g + 10, b.b + 10, 255)

        scoreboard.smenu = DermaMenu()
        self.lst = {}

        scoreboard.smenu:SetDrawBorder(false)
        scoreboard.smenu:SetDrawColumn(false)
        scoreboard.smenu:SetMinimumWidth(UI:ScaleFont(200))
        scoreboard.smenu.Paint = function(s,w,h) 
            surface.SetDrawColor(s:IsHovered() and col or col2)
            surface.DrawRect(0, 0, w, h)
        end

        for k, v in pairs(scoreboard.spectators) do 
            local x = scoreboard.smenu:AddSubMenu(v:Nick(), function() 
                bDermaMenu(v, self.lst[k])
            end)

            bDermaMenu(v, x)
        end 

        for i = 1, scoreboard.smenu:ChildCount() do 
            local v = scoreboard.smenu:GetChild(i)

            if v.SetTextColor then 
                function v:Paint(w, h) 
                    surface.SetDrawColor(self:IsHovered() and col or col2)
                    surface.DrawRect(0, 0, w, h)
                end
                v:SetTextColor(TEXT)
                v:SetFont("ui.mainmenu.button")
                v:SetIsCheckable(false)
            end 
        end

        scoreboard.smenu:Open()
    end 

    local gap = x / 2
    function scoreboard.bots:Paint(w, h)
        surface.SetDrawColor(ACCENT)
        surface.DrawRect(0, 0, (w / 2) - (gap), h)
        surface.DrawRect((w / 2) + (gap), 0, (w / 2), h)

        for k, v in pairs(self.list) do 
            local x = (k - 1) * (w / 2) + (gap * (k - 1))
            local W = w / 2
            local style = TIMER:GetStyle(v)
            local mode = TIMER:GetMode(v)
            local s = TIMER:GetFullStateByStyleMode(style, mode)
            local pb = v.pb or 0 
            local elapsed = TIMER:GetTime(v)
            local hasTimer = v.time or type(v.finished) == "number" or type(v.replayelapsed) == "number"
            local per = hasTimer and pb > 0 and ceil((elapsed / pb) * 100) .. "%" or "-"

            local name

            if v.name then 
                name = s .. " by " .. v.name
            elseif IsValid(v) then 
                name = (v:Nick() == "Multi-Style Replay") and "Multi-Style Replay" or "Normal Replay"
            else 
                name = "Replay Offline"
            end

            draw.SimpleText(name, "ui.mainmenu.button", x + UI:Scale(10), h / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            if v.pb then 
                draw.SimpleText("" .. TIMER:GetFormatted(pb) .. "", "ui.mainmenu.button", x + W - UI:Scale(50), h / 2, TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                draw.SimpleText("" .. per .. "", "ui.mainmenu.button", x + W - UI:Scale(10), h / 2, TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end

    function scoreboard:Think()
        if not self:IsVisible() then return end
        if input.IsMouseDown(MOUSE_LEFT) or input.IsMouseDown(MOUSE_RIGHT) then 
            if not self.IsClickable then 
                self.IsClickable = true

                self:SetMouseInputEnabled(true)
                gui.EnableScreenClicker(true)
            end
        end
    end

    function scoreboard.bots:Think() 
        if self:IsHovered() then 
            self:SetCursor("hand")
        end
    end

    function scoreboard.bots:OnMousePressed()
        local cx, cy = self:CursorPos()
        local w, h = self:GetSize()
        for k, v in pairs(self.list) do 
            local x = (k) * (w / 2) + (gap * (k - 1))
            local x1 = (k - 1) * (w / 2) + (gap * (k - 1))
            local clicked = (x > cx and cx > x1)
            if clicked then 
                bDermaMenu(v)
            end
        end
    end

    for k, v in pairs(player.GetBots()) do
        table_insert(scoreboard.bots.list, v)
    end

    local py = (height * 2) + x + x + x
    local ph = HEIGHT - py - (height / 1.5)

    scoreboard.players = scoreboard:Add("DPanel")
    scoreboard.players:SetPos(x, py)
    scoreboard.players:SetSize(width, ph)

    local HEADER = UI:Scale(20)
    local line = x - UI:Scale(2)

    function scoreboard.players:Paint(w, h)
        surface.SetDrawColor(PRIMARY)
        surface.DrawRect(0, HEADER, w, h - HEADER)

        surface.SetDrawColor(UI_SECONDARY)
        surface.DrawRect(-UI:Scale(2), 0, w, HEADER - UI:Scale(5))
        draw.RoundedBox(100, (w / 2) - (line / 2), HEADER + x, line, h - HEADER - (x * 2), TRI)

        local y = UI:Scale(1)
        local half = w / 2
        local left =  UI:Scale(10)
        local right = half +  UI:Scale(10) + line

        draw.SimpleText("Rank", "hud.subinfo", left + 0, y, TEXT)
        draw.SimpleText("Name", "hud.subinfo", left + UI:Scale(133), y, TEXT)
        draw.SimpleText("Style","hud.subinfo", left + half * 0.585, y, TEXT)
        draw.SimpleText("Time", "hud.subinfo", left + half * 0.735, y, TEXT)
        draw.SimpleText("Ping", "hud.subinfo", left + half - UI:Scale(40), y, TEXT)

        draw.SimpleText("Rank", "hud.subinfo", right + 0, y, TEXT)
        draw.SimpleText("Name", "hud.subinfo", right + UI:Scale(133), y, TEXT)
        draw.SimpleText("Style", "hud.subinfo", right + half * 0.585, y, TEXT)
        draw.SimpleText("Time", "hud.subinfo", right + half * 0.735, y, TEXT)
        draw.SimpleText("Ping", "hud.subinfo", right + half - UI:Scale(40), y, TEXT)
    end

    local disabled = false
    function DisableMoving()
        disabled = false 
    end

    function CreatePlayerInfo(pan, ply)
        local w = pan:GetWide()
        
        local p = pan:Add("DPanel")
        local HEADER_HEIGHT = UI:Scale(20)

        p:SetPos(0, HEADER_HEIGHT + (#pan.list * UI:Scale(34)))
        p:SetSize(w, UI:Scale(34))

        local tw = w - (x * 2)

        -- Get VIP name string colorVec
        local nameStr = ply:GetNWString("VIPName", ply:Name())
        local vec = ply:GetNWVector("VIPNameColor", Vector(-1, 0, 0))

        surface.SetFont("ui.mainmenu.button")
        local nameWidth = 0
        if nameStr:find("^%x%x%x%x%x%x") or nameStr:find("^%^[%x]+") then
	        local parts = UTIL:NameSplit(nameStr)
	        for _, v in ipairs(parts) do
		        if type(v) == "string" then
			        v = v:gsub("{name}", ply:Name())
			        nameWidth = nameWidth + surface.GetTextSize(v)
		        end
	        end
        elseif vec.x == 256 or vec.x == 257 or vec.x == 300 then
	        nameWidth = surface.GetTextSize(nameStr)
        elseif vec.x >= 0 then
	        nameWidth = surface.GetTextSize(nameStr)
        else
	        nameWidth = surface.GetTextSize(ply:Name())
        end

        function p:Paint(pw, phh)
            if not IsValid(ply) then 
                return ScoreboardRefresh()
            end 
            if p:IsHovered() or p:IsChildHovered() then 
                surface.SetDrawColor(SECONDARY)
                surface.DrawRect(0, 0, pw, phh)
                self:SetCursor("hand")
            end

            ph = UI:Scale(34)

            local placement, rankName, rankColor = TIMER:GetRank(ply)
            local mode = math.abs(TIMER:GetMode(ply)) > 1 and 2 or 1
            local style = TIMER:GetStyle(ply)
            local vipTag = ply:GetNWString("VIPTag", "")
            local vipColor = UTIL:VectorToColor(ply:GetNWVector("VIPTagColor", Vector(-1, 0, 0)))
            local hasVIP = vipTag ~= "" and vipColor.r + vipColor.g + vipColor.b > 0
            local vipFormatted = ply:GetNWString("VIPFormattedName", "")
            local vipName = ply:GetNWString("VIPName", "")

            if ply:GetNWInt("segmented", false) then 
                -- Segmenting Tag
                DrawText("Segmenting", "ui.mainmenu.button", x, ph / 2, ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            elseif hasVIP then 
                -- Show placement if it exists
                if placement > 0 then 
                    local rankText = "#" .. placement .. " | "
                    DrawText(rankText, "ui.mainmenu.button", x, ph / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                    local lw = surface.GetTextSize(rankText)
                    DrawText(vipTag, "ui.mainmenu.button", x + lw, ph / 2, vipColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                else
                    DrawText(vipTag, "ui.mainmenu.button", x, ph / 2, vipColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end

            elseif placement == 1 then 
                -- Top Rainbow rank drawing
                local rankText = "#" .. placement .. " | "
                DrawText(rankText, "ui.mainmenu.button", x, ph / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local drawX = x + surface.GetTextSize(rankText)
                local rainbow = TIMER:RainbowLive(TIMER.UniqueRanks[mode][style])
                for _, part in ipairs(rainbow) do 
                    DrawText(part.text or "", "ui.mainmenu.button", drawX, ph / 2, part.color or color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    drawX = drawX + surface.GetTextSize(part.text or "")
                end

            elseif ply:SteamID() == "STEAM_0:0:713873548" then 
                -- Special Rainbow
                local rainbow = TIMER:RainbowLive("Franchise")
                local drawX = x
                for _, part in ipairs(rainbow) do 
                    DrawText(part.text or "", "ui.mainmenu.button", drawX, ph / 2, part.color or color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    drawX = drawX + surface.GetTextSize(part.text or "")
                end

            elseif placement > 0 then 
                -- Regular ranked display
                local rankText = "#" .. placement .. " | "
                DrawText(rankText, "ui.mainmenu.button", x, ph / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local lw = surface.GetTextSize(rankText)
                DrawText(rankName, "ui.mainmenu.button", x + lw, ph / 2, rankColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            else 
                -- Unranked
                DrawText("Unranked", "ui.mainmenu.button", x, ph / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local nameStr = vipFormatted ~= "" and vipFormatted or (vipName ~= "" and vipName or ply:Name())

            -- If formatted name split and render each part
            if nameStr:find("^%x%x%x%x%x%x") or nameStr:find("^%^[%x]+") then 
                local parts = UTIL:NameSplit(nameStr)
                local drawX = x + (w * 0.25)

                for i = 1, #parts do 
                    local v = parts[i]

                    if type(v) == "string" then 
                        v = v:gsub("{name}", nameStr)

                        surface.SetFont("ui.mainmenu.button")
                        local textW = surface.GetTextSize(v)

                        DrawText(v, "ui.mainmenu.button", drawX, ph / 2, lastColor or color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        drawX = drawX + textW
                    else
                        lastColor = v
                    end
                end

            -- Custom Rank Name
            elseif vec.x == 256 then 
                local t = UTIL:GenerateNameLerped(ply, nameStr)
                DrawText(tostring(nameStr), "ui.mainmenu.button", x + (w * 0.25), ph / 2, t[1] or TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            elseif vec.x == 257 then 
                local chars = UTIL:BuildGradientName(ply, nameStr)
                local drawX = x + (w * 0.25)
                surface.SetFont("ui.mainmenu.button")

                for _, v in ipairs(chars) do 
                    surface.SetTextColor(v.col.r, v.col.g, v.col.b, 255)
                    surface.SetTextPos(drawX, ph / 2 - select(2, surface.GetTextSize(v.char)) / 2)
                    surface.DrawText(v.char)
                    drawX = drawX + surface.GetTextSize(v.char)
                end
            elseif vec.x == 300 then 
	            local t = UTIL:GenerateAlternatingName({}, nameStr, Color(255, 215, 0), Color(30, 120, 255))
	            DrawText(tostring(nameStr), "ui.mainmenu.button", x + (w * 0.25), ph / 2, t[1] or TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            elseif vec.x >= 0 then 
	            local c = UTIL:VectorToColor(vec)
	            DrawText(nameStr, "ui.mainmenu.button", x + (w * 0.25), ph / 2, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            else 
	            DrawText(ply:Name(), "ui.mainmenu.button", x + (w * 0.25), ph / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local style = TIMER:GetStyle(ply)
            style = TIMER.StyleInfo[style].shortName

            if abs(TIMER:GetMode(ply)) > 1 then 
                style = "[" .. (abs(TIMER:GetMode(ply)) - 1) .. "] " .. style
            end

            DrawText(style, "ui.mainmenu.button", x + (w * 0.6), ph / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local place, pb = TIMER:GetPersonalBest(ply)
            pb = pb or 0
            place = place or 0 
            place = place > 0 and "#" .. place or ""

            if pb then 
                DrawText(place, "hud.subinfo", x + (w * 0.74), (ph / 2), TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                DrawText(TIMER:GetFormatted(pb), "ui.mainmenu.button", x + (w * 0.75), ph / 2, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            DrawText(ply:Ping(), "ui.mainmenu.button", w - x, ph / 2, TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            local wrCount = ply:GetNWInt("WRs", 0)
            if wrCount > 0 then
                -- Cache one icon per scoreboard row. Creating a DImage from
                -- Paint every frame was the source of the old scoreboard lag.
                if not IsValid(self.wrIcon) then
                    self.wrIcon = self:Add("DImage")
                    self.wrIcon:SetImage("bhop/wrstar.png")
                end

                local iconSize = UI:Scale(12)
                local rowHeight = UI:Scale(34)
                local nameX = x + (pw * 0.25)
                local iconX = nameX + nameWidth + x
                local iconY = (rowHeight - iconSize) / 2

                self.wrIcon:SetSize(iconSize, iconSize)
                self.wrIcon:SetPos(iconX, iconY)
                self.wrIcon:SetVisible(true)

                -- Anchor the amount to the icon instead of using another
                -- width percentage, keeping the spacing stable at all scales.
                DrawText(wrCount, "hud.subinfo", iconX + iconSize + UI:Scale(2), rowHeight / 2, Color(255, 202, 24), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            elseif IsValid(self.wrIcon) then
                self.wrIcon:SetVisible(false)
            end

            if self.hasextended then 
                local eX, eY = UI:Scale(150) - UI:Scale(34) + x, ph + x + x + UI:Scale(5)

                if not self.avatar then 
                    self.avatar = self:Add("AvatarImage")
                    self.avatar:SetPos(x, ph + x)
                    self.avatar:SetSize(UI:Scale(150) - x - x - UI:Scale(34), UI:Scale(150) - x - x - UI:Scale(34))
                    self.avatar:SetSteamID(util.SteamIDTo64(ply:SteamID()), UI:Scale(256))
                end

               local rank = Admin:GetUserRank(ply).name 
               local status = "In start zone"
               local curr = ply.time or 0
               local finished = ply.finished 

               -- We're finished --
               if (ply:GetObserverMode() ~= OBS_MODE_NONE) then
                    local tgt = ply:GetObserverTarget()

                    if tgt and IsValid(tgt) and (tgt:IsPlayer() or tgt:IsBot()) then
                        local nm = (tgt:IsBot() and (TIMER:GetFullStateByStyleMode(tgt.style, tgt.mode) .. " Replay") or tgt:Nick())

                        if (string.len(nm) > 26) then
                            nm = nm:Left(26) .. "..."
                        end

                        status = "Spectating: " .. nm
                    else
                        status = "Spectating"
                    end
                elseif finished then
                    status = "Finished: " .. TIMER:GetFormatted(finished)
                elseif ply:GetNWBool('inPractice', false) then
                    status = "Practicing"

                    if curr > 0 then
                        status = status .. ": " .. TIMER:GetFormatted(ct() - curr)
                    end
                elseif curr > 0 then
                    status = "Running: " .. TIMER:GetFormatted(ct() - curr)
                end

                DrawText(rank, "ui.mainmenu.button", eX, eY, ACCENT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                DrawText(status, "ui.mainmenu.button", tw + x, eY, TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
               
            end
        end
        
        local eX, eY = UI:Scale(150) - UI:Scale(34) + x, ph + x + x + UI:Scale(4)

        local function Sleek(parent, x, y, width, height, col, col22, title, fu)
            center = center == nil and true or false
            local f = parent:Add('DButton')
            f:SetPos(x, y)
            f:SetSize(width, height)
            f:SetText('')
            f.title = title
        
            function f:Paint(width, height)
                local b = col
                local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
                local col2 = Color(b.r + 10, b.g + 10, b.b + 10, 255)
                surface.SetDrawColor(self:IsHovered() and col or col2)
                surface.DrawRect(0, 0, width, height)
                DrawText(self.title, 'ui.mainmenu.button', width / 2, height / 2, col22, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            
            f.OnMousePressed = fu
            return f
        end

        -- Stats
        function p:Think()
            if self.extended and not self.buttons then 
                local sid64 = ply:SteamID()

                self.stat = Sleek(p, eX, UI:Scale(150) - UI:Scale(30) - x - x, UI:Scale(199), UI:Scale(30), PRIMARY, color_white, "View Statistics", function()
                    UI:SendCallback("RequestProfile", { sid64 })
                    UTIL:AddMessage("Server", "Fetching profile for ", ply:Nick())
                end)

                self.tele = Sleek(p, eX + UI:Scale(199) + UI:Scale(4), UI:Scale(150) - UI:Scale(30) - x - x, UI:Scale(199), UI:Scale(30), PRIMARY, color_white, "Teleport To", function()
                    lp():ConCommand("say !goto " .. ply:Name())
                end)

                self.spec = Sleek(p, eX, UI:Scale(150) - UI:Scale(30) - x - UI:Scale(34) - x, UI:Scale(199), UI:Scale(30), PRIMARY, color_white, "Spectate", function() 
                    lp():ConCommand("say !spectate " .. ply:Name())
                end)

                self.prof = Sleek(p, eX + UI:Scale(199) + UI:Scale(4), UI:Scale(150) - UI:Scale(30) - x - UI:Scale(34) - x, UI:Scale(199), UI:Scale(30), PRIMARY, color_white, "View Profile", function()
                    if IsValid(ply) then
                        ply:ShowProfile()
                    end
                end)

                self.buttons = true 
            end 
        end

        function p:OnMousePressed(keyCode)
            if keyCode == 108 then 
                bDermaMenu(ply)
                return
            end 

            self.hasextended = true 

            if disabled then return end 

            if not self.extended then 
                disabled = true 
                self:SizeTo(-1, UI:Scale(150), UI:Scale(0.5), 0, -1, DisableMoving)

                local foundself = false 
                for k, v in pairs(pan.list) do 
                    local x, y = v:GetPos()

                    if v ~= self then 
                        if foundself then  
                            v:MoveTo(-1, y + UI:Scale(150) - UI:Scale(34), UI:Scale(0.5), 0)
                        end
                    else 
                        foundself = true 
                    end
                end 

                self.extended = true 
            else 
                disabled = true
                self:SizeTo(-1, UI:Scale(34), UI:Scale(0.5), 0, -1, DisableMoving)

                local foundself = false 
                for k, v in pairs(pan.list) do 
                    local x, y = v:GetPos()

                    if v ~= self then 
                        if foundself then  
                            v:MoveTo(-1, y - UI:Scale(150) + UI:Scale(34), UI:Scale(0.5), 0)
                        end
                    else 
                        foundself = true 
                    end
                end 

                self.extended = false
            end
        end

        return p 
    end

    scoreboard.players.normal = scoreboard.players:Add("DScrollPanel")
    scoreboard.players.normal:SetPos(x, x)
    scoreboard.players.normal:SetSize((width / 2) - (line / 2) - (x * 2), ph - (x * 2))
    scoreboard.players.normal.list = {}

    function scoreboard.players.normal:Paint(w, h) end

    scoreboard.players.bonus = scoreboard.players:Add("DScrollPanel")
    scoreboard.players.bonus:SetPos(x + (width / 2) + (line / 2), x)
    scoreboard.players.bonus:SetSize((width / 2) - (line / 2) - (x * 2), ph - (x * 2))
    scoreboard.players.bonus.list = {}

    function scoreboard.players.bonus:Paint(w, h) end

    ScoreboardRefresh()

    scoreboard.players.normal.VBar:SetWide(0)
    scoreboard.players.bonus.VBar:SetWide(0)
end 

-----------------------------
--  Scoreboard Refresh
-----------------------------
function ScoreboardRefresh()
    if not scoreboard then return end 

    for k, v in pairs(scoreboard.players.bonus.list) do 
        v:Remove()
    end 

    for k, v in pairs(scoreboard.players.normal.list) do 
        v:Remove()
    end 

    scoreboard.players.bonus.list, scoreboard.players.normal.list = {}, {}

    local normal, bonus = {}, {}
    for k, v in pairs(player.GetHumans()) do 
        if v:Team() == TEAM_SPECTATOR then 
            table_insert(scoreboard.spectators, v)
        else 
            if abs(TIMER:GetMode(v)) > 1 then 
                table_insert(bonus, v)
            else 
                table_insert(normal, v)
            end
        end
    end

    local srt = function(a, b)
        if not a or not b then return false end

        local aPlacement, aName, aColor = TIMER:GetRank(a)
        local bPlacement, bName, bColor = TIMER:GetRank(b)

        local _a = (aPlacement == 1 and 10000) or aPlacement
        local _b = (bPlacement == 1 and 10000) or bPlacement

        if (not _a) or (not _b) or (type(_a) ~= type(_b)) then return false end

        if _a == _b then
            return a:GetNWInt("SpecialRank", 0) > b:GetNWInt("SpecialRank", 0)
        else
            return _a > _b
        end
    end

    sorted(normal, srt)
    sorted(bonus, srt)

    for k, v in pairs(normal) do 
        local p = CreatePlayerInfo(scoreboard.players.normal, v)
        table_insert(scoreboard.players.normal.list, p)
    end

    for k, v in pairs(bonus) do 
        local p = CreatePlayerInfo(scoreboard.players.bonus, v)
        table_insert(scoreboard.players.bonus.list, p)
    end
end

function GM:ScoreboardShow()
    CreateScoreboard()
end

function GM:ScoreboardHide()
    CreateScoreboard(true)

	if IsValid(scoreboard) then 
		scoreboard:Remove() 
		scoreboard.IsClickable = false
		gui.EnableScreenClicker(false)
	end 
end

function GM:HUDDrawScoreBoard() end