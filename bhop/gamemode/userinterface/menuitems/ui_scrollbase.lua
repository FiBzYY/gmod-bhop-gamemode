local PANEL = {}

local pagedMenus = {mapsleft = true, personalrecords = true, worldrecords = true, players = true}
local pageCache = {}
local requestID = 0

NETWORK:GetNetworkMessage("menucache_invalidate", function(_, data)
    local mode, style, steamid, playersChanged = unpack(data)
    for id, entry in pairs(pageCache) do
        if not mode or id == "players" and playersChanged or id ~= "players" and
            entry.mode == mode and entry.style == style and (id == "worldrecords" or LocalPlayer():SteamID() == steamid) then
            pageCache[id] = nil

            local panel = entry.panel
            if IsValid(panel) and panel.pageentry == entry then
                panel.pageentry = nil
                panel.searchnext = CurTime() + 0.1
            end
        end
    end
end)

function PANEL:Init()
    self.title = L("menu_no_title")
    self.cache = {}
    self.cache_objs = {}
    self.lines = {}
    self.filtered = {}
    self.loaded = 0
    self.perPage = 50
    self.lastsorted = {1, 0}
    self.option_func = function() end 
    self.themec = UI.mainmenu and UI.mainmenu.themec
end 

function PANEL:SetTitle(title)
    self.title = title 
end 

function PANEL:AddSearchBox()
    local width, height = self:GetSize()

    self.search = UI:SearchBox(self, width - UI:Scale(200), 0, UI:Scale(200), UI:Scale(30), false, Color(UI_PRIMARY.r + 5, UI_PRIMARY.g + 5, UI_PRIMARY.b + 5, 255), function(value)
        if not IsValid(self) then return end
        self:ApplySearch(value)
    end)
end

function PANEL:ClearRows()
    for _, v in pairs(self.ScrollPan.contents or {}) do
        if IsValid(v) then v:Remove() end
    end

    self.cache_objs = {}
    self.ScrollPan.contents = {}
    self.ScrollPan.scrollbar = false
    self.ScrollPan:GetVBar():SetScroll(0)
    self.loaded = 0
end

function PANEL:BuildPage()
    local last = math.min(self.loaded + self.perPage, #self.filtered)

    for i = self.loaded + 1, last do
        local k = self.filtered[i]
        local v = self.cache[k]
        local built = self.lines[k] or self.BuildLine(k, v)
        self.lines[k] = built

        self.cache_objs[k] = UI:MapScrollable(self.ScrollPan, built, {self.len, self.lensplit}, function(this)
            if not IsValid(self) then return end
            self.option_func(this, k, v)
        end)
    end

    self.loaded = last
end

local function GetSortValue(value)
    if istable(value) then
        value = value[1] == "name" and UTIL:GetPlayerName(value[2]) or value[1]
    end

    local numeric = tonumber(value)
    if numeric then return numeric, true end
    return string.lower(tostring(value or "")), false
end

function PANEL:ApplySearch(value)
    if not self.BuildLine then return end

    value = string.lower(value or "")
    self.searchvalue = value
    if self.paged then
        self.searchnext = CurTime() + 0.2
        return
    end
    self.filtered = {}
    self:ClearRows()

    for k, v in pairs(self.cache) do
        local found = value == ""
        for _, dataValue in pairs(istable(v) and v or {v}) do
            if istable(dataValue) then
                for _, cmd in pairs(dataValue) do 
                    local str = string.lower(tostring(cmd or ""))
                    if string.find(str, value, 1, true) then
                        found = true
                        break
                    end
                end
            else
                local str = string.lower(tostring(dataValue or ""))
                if string.find(str, value, 1, true) then
                    found = true
                end
            end

            if found then break end
        end

        -- Search the translated row as well as its source data and aliases.
        if not found then
            local built = self.lines[k] or self.BuildLine(k, v)
            self.lines[k] = built

            for _, field in ipairs(built) do
                local text = GetSortValue(field)
                if string.find(tostring(text), value, 1, true) then
                    found = true
                    break
                end
            end
        end

        if found then
            self.filtered[#self.filtered + 1] = k
        end
    end

    -- Sort the whole result before creating panels, including unloaded rows.
    if self.sortcolumn then
        local values = {}
        for _, k in ipairs(self.filtered) do
            self.lines[k] = self.lines[k] or self.BuildLine(k, self.cache[k])
            local value, numeric = GetSortValue(self.lines[k][self.sortcolumn])
            values[k] = {value, numeric}
        end

        table.sort(self.filtered, function(a, b)
            local av, bv = values[a], values[b]
            if av[2] ~= bv[2] then return av[2] end
            if self.descending then return av[1] > bv[1] end
            return av[1] < bv[1]
        end)
    end

    self:BuildPage()
end

function PANEL:AddStyleMode(style, mode, seg)
    local width, height = self:GetSize()

    style, mode = style and style or 1, mode and mode or 1 
    local styles, modes = {}, {}

    -- I should do this somewhere else* 
    for k, v in pairs(TIMER.StyleInfo) do
        table.insert(styles, {v.displayName, k})
    end 

    -- Default modes.
    table.insert(modes, {L("menu_normal"), 1})
    table.insert(modes, {L("menu_bonus"), 2})

    if seg then 
        table.insert(modes, {L("menu_segmented_normal"), -1})
        table.insert(modes, {L("menu_segmented_bonus"), -2})
    end

    self.style_dropdown = BuildDropdown(self, width - UI:Scale(380), 0, UI:Scale(170), UI:Scale(30), styles, style) 
    self.mode_dropdown = BuildDropdown(self, width - UI:Scale(560), 0, UI:Scale(170), UI:Scale(30), modes, mode)
    self.style = style 
    self.mode = mode  

    function self:SetStyle(style)
        self.style = style 
    end 

    function self:SetMode(mode)
        self.mode = mode 
    end 

    function self:GetStyle()
        return self.style  
    end 

    function self:GetMode()
        return self.mode 
    end 

    function self:Update()
        self.requestnext = nil
        self.requestagain = nil
        self.pageentry = nil
        self.searchnext = nil
        self.cache = {}
        self.lines = {}
        self.filtered = {}
        self:ClearRows()

        self:OnUpdate()
    end 

    function self:OnUpdate() end

    function self.style_dropdown:OnSelect(index, value, data)
        self:GetParent():SetStyle(data)
        self:GetParent():Update()
    end 

    function self.mode_dropdown:OnSelect(index, value, data)
        self:GetParent():SetMode(data)
        self:GetParent():Update()
    end 
end 

function PANEL:InitScrollPanel(options, len, lensplit)
    local width, height = self:GetSize()

    self.len = len 
    self.lensplit = lensplit 

    local top
    self.ScrollPan, top = UI:ScrollablePanel(self, 0, UI:Scale(39), width, height - UI:Scale(44), {
		options, len, lensplit
	})

    local pan = self
    function self.ScrollPan:Think()
        if pan.searchnext then
            if CurTime() >= pan.searchnext then
                pan.searchnext = nil
                pan:RequestPage()
            end
            return
        end

        if pan.requestnext and CurTime() >= pan.requestnext then
            pan.requestnext = nil
            pan.requestagain()
        end

        if pan.paged then
            local entry = pan.pageentry
            if entry and entry.retry and CurTime() >= entry.retry then
                pan:RequestPage()
            elseif self:GetVBar():GetScroll() + self:GetTall() + 40 >= #(self.contents or {}) * 40 then
                pan:RequestPage()
            end
            return
        end

        if pan.loaded >= #pan.filtered then return end
        if self:GetVBar():GetScroll() + self:GetTall() + 40 >= #(self.contents or {}) * 40 then
            pan:BuildPage()
        end
    end

    for column, button in ipairs(top:GetChildren()) do
        button.OnMousePressed = function()
            if self.ScrollPan.nosort then return end
            self.descending = self.lastsorted[1] == column and self.lastsorted[2] == 0
            self.lastsorted = {column, self.descending and 1 or 0}
            self.sortcolumn = column
    
            self:ApplySearch(self.searchvalue)
        end
    end

    self:AddSearchBox()
end 

function PANEL:SetNoSort(nosort)
    self.ScrollPan.nosort = nosort 
end 

function PANEL:ShowPage()
    self.cache = self.pageentry.rows
    for index = #self.filtered + 1, #self.cache do
        self.filtered[index] = index
    end
    self:BuildPage()
end

function PANEL:RequestPage()
    local dataId = self.paged
    local mode, style = self.arguments[1] or 1, self.arguments[2] or 1
    local search = string.sub(self.searchvalue or "", 1, 128)
    local column, descending = self.sortcolumn or 0, self.descending == true
    local entry = pageCache[dataId]

    if not entry or entry.mode ~= mode or entry.style ~= style or entry.search ~= search or
        entry.column ~= column or entry.descending ~= descending then
        entry = {mode = mode, style = style, search = search, column = column, descending = descending, rows = {}, page = 0}
        pageCache[dataId] = entry

        NETWORK:GetNetworkMessage(dataId .. "_loading", function(_, data)
            if pageCache[dataId] ~= entry or not entry.pending or data[1] ~= entry.request then return end
            entry.pending = nil
            entry.retry = CurTime() + 1
        end)

        NETWORK:GetNetworkMessage(dataId .. "_get", function(_, data)
            if pageCache[dataId] ~= entry or not entry.pending or data[4] ~= entry.request then return end
            entry.pending = nil
            local panel = entry.panel

            -- Never append a page from a newer record snapshot to older rows.
            if entry.version and entry.version ~= data[5] then
                pageCache[dataId] = nil
                if IsValid(panel) and panel.pageentry == entry then panel:RequestPage() end
                return
            end

            entry.version = data[5]
            entry.total = data[2]
            entry.page = data[3]
            for _, row in ipairs(data[1]) do entry.rows[#entry.rows + 1] = row end

            -- Keep the result if its tab closed while the request was in flight.
            if IsValid(panel) and panel.pageentry == entry then panel:ShowPage() end
        end)
    end

    entry.panel = self
    if self.pageentry ~= entry then
        self.pageentry = entry
        self.cache = entry.rows
        self.lines = {}
        self.filtered = {}
        self:ClearRows()
    end

    if self.loaded < #entry.rows then
        self:ShowPage()
        return
    end

    if entry.total and #entry.rows >= entry.total then return end
    if entry.pending or entry.retry and CurTime() < entry.retry then return end

    requestID = requestID + 1
    entry.request = requestID
    entry.pending = true
    entry.retry = nil

    NETWORK:StartNetworkMessage(false, dataId, mode, style, entry.page + 1, search, column, descending, requestID)
end

function PANEL:RequestData(dataId, arguments, callback)
    arguments = arguments or {}

    self.BuildLine = callback
    self.requestnext = nil
    self.searchnext = nil
    self.paged = pagedMenus[dataId] and dataId or nil

    if self.paged then
        self.arguments = arguments
        self.requestagain = nil
        self:RequestPage()
        return
    end

    local function request()
        NETWORK:StartNetworkMessage(false, dataId, unpack(arguments))
    end

    self.requestagain = request

    -- Only retry when the server is still building its shared record caches.
    NETWORK:GetNetworkMessage(dataId.."_loading", function()
        if not IsValid(self) or self.requestagain ~= request then return end
        self.requestnext = CurTime() + 1
    end)

    NETWORK:GetNetworkMessage(dataId.."_get", function(client, data)
        if not IsValid(self) or self.requestagain ~= request then return end

        self.requestnext = nil
        self.cache = data or {}
        self.lines = {}
        self:ApplySearch(self.searchvalue)
    end)

    request()
end

function PANEL:ForceData(data, callback)
    self.requestnext = nil
    self.requestagain = nil
    self.paged = nil
    self.pageentry = nil
    self.searchnext = nil
    self.BuildLine = callback
    self.cache = data
    self.lines = {}

    for k, v in pairs(data) do 
        local built = callback(k, v)
        self.lines[k] = built
        if istable(v) then v._built = built end
    end

    self:ApplySearch(self.searchvalue)
end

function PANEL:SetOptionFunction(func)
    self.option_func = func 
end 

function PANEL:Paint(width, height)
    if self.title then 
        draw.SimpleText(self.title, "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end 
end 

vgui.Register("vgui.scrollbase", PANEL, "EditablePanel")