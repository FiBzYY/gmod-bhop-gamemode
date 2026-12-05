-- 05/10/2026

local PANEL = {}

function PANEL:Start()
    local width, height = self:GetSize()

    self.commandList = UI:ScrollablePanel(self, 0, 0, 220, height, {{L("menu_command")}, 1, {0}})
    self.commands = Admin:GetCommandsForUser(LocalPlayer())
    self.currentCommand = false 
    self.currentPlayer = false 

    local first
    for k, v in pairs(self.commands) do 
        local key = "menu_admin_" .. v.prefixes[1]
        local title = L(key)
        if title == key then title = v.title end

        local pnl = UI:MapScrollable(self.commandList, {title}, nil, function(this)
            if self.selected then 
                if self.selected == this then return end
                self.selected:RemoveColor()
            end 

            self:SetCommand(v)
            this:SetColor()
        
            self.selected = this 
            self.currentCommand = v 
        end)

        if not first then 
            first = pnl
            first._cmd = v
        end
    end

    self.playerList = UI:ScrollablePanel(self, 225, 0, 220, height, {{L("menu_player"), L("menu_access_level")}, 2, {0, 1}})

    for k, v in pairs(player.GetHumans()) do 
        UI:MapScrollable(self.playerList, {v:Nick(), Admin:GetUserRank(v).name}, nil, function(this)  
            if self.psel then 
                if self.psel == this then return end

                self.psel:RemoveColor()
            end 

            this:SetColor()

            self.currentPlayer = v 
            self.arguList:SetVisible(true)
            self.arguList:SetArguments(self.currentCommand.arguments)

            self.psel = this 
        end)
    end 

    self.arguList = self:Add("DPanel")
    self.arguList:SetPos(225 + 220 + 5, 0)
    self.arguList:SetSize(width - (225 + 220 + 6), height)
    self.arguList.args = {}

    self.arguList.Paint = function(this, w, h)
        surface.SetDrawColor(100, 100, 100)
        surface.DrawRect(0, 18, w, 1)

        draw.SimpleText(L("menu_arguments"), "hud.smalltext", 0, 0, UI_TEXT2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        for k, v in pairs(this.args) do 
            if not v or not IsValid(v) then continue end 

            local x, y = v:GetPos()

            if not v.arg then continue end 

            draw.SimpleText(L("menu_argument", nil, {name = v.arg.id}), "ui.mainmenu.button", x, y - 20, UI_TEXT2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            if v.arg.len then 
                draw.SimpleText(L("menu_max_length", nil, {length = v.arg.len}), "ui.mainmenu.button", w, y - 20, UI_TEXT2, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            elseif v.arg.max then 
                draw.SimpleText(L("menu_value_range", nil, {min = v.arg.min, max = v.arg.max}), "ui.mainmenu.button", w, y - 20, UI_TEXT2, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            elseif v.arg.typ == "time" then 
                draw.SimpleText(L("menu_forever_hint"), "ui.mainmenu.button", w, y - 20, UI_TEXT2, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end 
        end 
    end 

    self.arguList.SetArguments = function(this, args)
        -- Clear old UI
        for k, v in pairs(this.args) do
            if IsValid(v) then v:Remove() end
        end

        if IsValid(this.execute) then
            this.execute:Remove()
        end

        this.args, this._args = {}, {}

        local y = 45
        local w = this:GetWide()

        for k, v in ipairs(args) do
            if v.typ == "player" and k == 1 then
                this._args[k] = self.currentPlayer
                this.args[k] = nil
                continue
            end

            if v.typ == "string" then
                this.args[k] = UI:TextEntry(this, 0, y, w, 30, v.default or "", v.len or 32, function(var)
                    this._args[k] = var
                end)
                this._args[k] = nil
                this.args[k].arg = v
            elseif v.typ == "integer" then
                this.args[k] = UI:NumberInput(this, 0, y, w, 30, v.default or 0, v.min or 0, v.max or 1000, v.id, false, function(var)
                    this._args[k] = var
                end)
                this._args[k] = v.default or 0
                this.args[k].arg = v
            elseif v.typ == "time" then
                this.args[k] = UI:NumberInput(this, 0, y, w, 30, 0, 0, 2147483647, L("menu_minutes"), false, function(var)
                    this._args[k] = var
                end)
                this._args[k] = 0
                this.args[k].arg = v
            elseif v.typ == "steamid" then
                this.args[k] = UI:SteamID(this, 0, y, w, 30, "", 20, function(var)
                    this._args[k] = var:upper()
                end)
                this._args[k] = ""
                this.args[k].arg = v
            end

            y = y + 55
        end

        y = y - 20

        this.execute = BuildSleekButton(this, 0, y, w, 30, L("menu_execute_command"), function()
            Admin:ExecuteCommand(self.currentCommand.id, this._args)
        end)
    end

    self.playerList:SetVisible(false)
    self.arguList:SetVisible(false)

    if first then
        first:SetColor()
        self.selected = first
        self.currentCommand = first._cmd

        self:SetCommand(first._cmd)
    end
end 

function PANEL:SetCommand(cmd)
    local width, height = self:GetSize()

    self.currentCommand = cmd
    if IsValid(self.recordPanel) then self.recordPanel:Remove() end
    self.arguList:SetVisible(false)
    
    if self.psel then 
        self.psel:RemoveColor()
        self.psel = nil 
    end 

    if cmd.recordtype then
        self.playerList:SetVisible(false)
        self:ShowRecords()
        return
    end

    -- If there is a player we need to show the list of players.
    if cmd.arguments and #cmd.arguments > 0 and cmd.arguments[1].typ == "player" then 
        self.arguList:SetPos(225 + 220 + 5, 0)
        self.arguList:SetWide(width - (225 + 220 + 6))
        self.playerList:SetVisible(true)
    else 
        self.arguList:SetPos(225, 0)
        self.arguList:SetWide(width - (225 + 1))
        self.playerList:SetVisible(false)
        self.arguList:SetVisible(true)
        self.arguList:SetArguments(cmd.arguments)
    end 
end

function PANEL:ShowRecords()
    local width, height = self:GetSize()
    local command = self.currentCommand
    if IsValid(self.recordPanel) then self.recordPanel:Remove() end

    local panel = self:Add("DPanel")
    self.recordPanel = panel
    panel:SetPos(225, 0)
    panel:SetSize(width - 225, height)
    panel.Paint = nil

    local listWidth = math.floor(panel:GetWide() * 0.64)
    local detailX = listWidth + 10
    local detailWidth = panel:GetWide() - detailX
    self.recordList = UI:ScrollablePanel(panel, 0, 35, listWidth, height - 35, {{command.recordtype == "replay" and L("menu_replay") or L("menu_time"), L("menu_mode")}, 2, {0, 1}})
    self.recordList.contents = {}

    self.recordStatus = panel:Add("DLabel")
    self.recordStatus:SetPos(0, 0)
    self.recordStatus:SetSize(listWidth, 30)
    self.recordStatus:SetFont("ui.mainmenu.button")
    self.recordStatus:SetTextColor(UI_TEXT2)
    self.recordStatus:SetText(L("menu_loading"))

    BuildSleekButton(panel, detailX, 0, detailWidth, 30, L("menu_refresh"), function()
        self:ShowRecords()
    end)

    local details = panel:Add("DLabel")
    details:SetPos(detailX, 45)
    details:SetSize(detailWidth, 260)
    details:SetFont("ui.mainmenu.button")
    details:SetTextColor(UI_TEXT2)
    details:SetWrap(true)
    details:SetContentAlignment(7)
    details:SetText(L(command.recordtype == "replay" and "menu_select_replay" or "menu_select_record"))

    self.recordDetails = details
    self.currentRecord = nil
    self.recordSelection = nil

    self.recordDelete = BuildSleekButton(panel, detailX, 315, detailWidth, 30, L("menu_delete"), function()
        local record = self.currentRecord
        if not record then return end
        Admin:ExecuteCommand(command.id, {record[1], tostring(record[3]), record[4], record[5]})
    end)

    self.recordDelete:SetEnabled(false)

    Admin.recordrequest = (Admin.recordrequest or 0) + 1
    self.recordrequest = Admin.recordrequest
    Admin.recordpanel = self

    NETWORK:StartNetworkMessage(false, "AdminRecordList", command.id, self.recordrequest, 1)
end

function PANEL:AddRecords(entries)
    for _, record in ipairs(entries) do
        local name = (record[6] and "#" .. record[6] .. " " or "") .. record[2]
        local state = TIMER:GetFullStateByStyleMode(record[3], record[4])
        local row = UI:MapScrollable(self.recordList, {name, state}, nil, function(this)
            if IsValid(self.recordSelection) then self.recordSelection:RemoveColor() end
            self.recordSelection = this

            this:SetColor()

            self.currentRecord = record
            self.recordDelete:SetEnabled(true)
            self.recordDetails:SetText(record[2] .. "\n\n" .. state .. "\n" .. TIMER:GetFormatted(tonumber(record[5])) .. "\n" .. record[1] .. "\n\n" .. (self.currentCommand.recordtype == "replay" and L("menu_delete_replay_hint") or record[6] == 1 and L("menu_delete_time_replay_hint") or L("menu_delete_time_hint")))
        end)

        row:SetTooltip(name .. "\n" .. state .. "\n" .. TIMER:GetFormatted(tonumber(record[5])))
    end
end

NETWORK:GetNetworkMessage("AdminRecordList", function(_, args)
    local panel = Admin.recordpanel
    if not IsValid(panel) or not IsValid(panel.recordPanel) then return end
    if not panel.currentCommand or panel.currentCommand.id ~= args[1] or panel.recordrequest ~= args[2] then return end

    panel:AddRecords(args[5])

    local nextRow = args[3] + #args[5]
    panel.recordStatus:SetText(args[6] or (args[4] == 0 and L("menu_no_map_records") or L("menu_map_records_count", nil, {count = args[4]})))

    if nextRow <= args[4] then
        NETWORK:StartNetworkMessage(false, "AdminRecordList", args[1], args[2], nextRow)
    end
end)

NETWORK:GetNetworkMessage("AdminRecordsChanged", function()
    local panel = Admin.recordpanel
    if IsValid(panel) and panel.currentCommand and panel.currentCommand.recordtype then panel:ShowRecords() end
end)

function PANEL:Paint(width, height)
end 

vgui.Register("vgui.commands", PANEL, "EditablePanel")