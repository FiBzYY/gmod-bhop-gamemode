TIMER.MapList = TIMER.MapList or {}
TIMER.HasMapList = TIMER.HasMapList or false
local requested = false
local incoming

function TIMER:RequestMapList()
	if self.HasMapList or requested then return end
	requested = true
	NETWORK:StartNetworkMessage(false, "GetMapList")
end

hook.Add("InitPostEntity", "MapList.Preload", function()
	TIMER:RequestMapList()
end)

local function BuildLoading(pan)
	local a = pan:Add("DPanel")
	a:SetPos(0, 0)
	local w, h = pan:GetSize()
	a:SetSize(w, h)
	a.Paint = function()
		draw.SimpleText("Loading...", "ui.mainmenu.title", w / 2, h / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	return a
end

local function Nominate(mp)
	return function()
		LocalPlayer():ConCommand("say !nominate "..mp)
		UI:ToggleMainmenu()
	end
end

function BuildNominationMenu(pan)
	local width, height = pan:GetSize()
	TIMER.MapListPanel = pan

	-- wat??
	if not TIMER.HasMapList then 
		TIMER:RequestMapList()
		pan.loading = BuildLoading(pan)
		pan.nominationloading = pan.loading
		return
	end


	pan.themec = UI.mainmenu.themec
	pan.ScrollPan = UI:ScrollablePanel(pan, 0, UI:Scale(39), width, height - UI:Scale(44), {
		{"Name", "Tier", "Total completions", "Plays"}, 5, {0, 2.4, 3.2, 4.2}
	})
	local scroll = pan.ScrollPan
	pan.nomination = scroll
	pan.filtered = nil

	function pan:BuildPage(page)
		if not IsValid(scroll) or self.ScrollPan ~= scroll then return end
		local list = self.filtered or TIMER.MapList

		local startIndex = (page - 1) * self.perPage + 1
		local endIndex = math.min(startIndex + self.perPage - 1, #list)

		for i = startIndex, endIndex do 
			local map = list[i]

			UI:MapScrollable(
				self.ScrollPan,
				{map.name, TIMER:FormatTier(map.tier), tonumber(map.completions) or 0, tonumber(map.plays)},
				{5, {0, 2.4, 3.2, 4.2}},
				Nominate(map.name)
			)
		end
	end

	function pan.ScrollPan:Think()
		if self:GetVBar():GetScroll() + self:GetTall() + 40 >= #(self.contents or {}) * 40 then
			self:HitBottom()
		end
	end

	function pan.ScrollPan:HitBottom()
		if self.loading then return end
		if pan.page >= pan.maxPages then return end

		self.loading = true

		pan.page = pan.page + 1
		pan:BuildPage(pan.page)
		self.loading = false
	end

	pan.page = 1
	pan.perPage = 50
	pan.maxPages = math.ceil(#TIMER.MapList / pan.perPage)
	pan:BuildPage(1)

	-- searchy boxy 
	local col = UI_PRIMARY
	col = Color(col.r + 10, col.g + 10, col.b + 10, 255)
	function pan:FilterMaps(value)
		if not IsValid(scroll) or self.ScrollPan ~= scroll then return end
		value = string.lower(value or "")
		pan.filtered = {}

		for i = 1, #TIMER.MapList do
			local v = TIMER.MapList[i]

			if value == "" or string.find(string.lower(v.name), value, 1, true) then
				pan.filtered[#pan.filtered + 1] = v
			end
		end

		pan.page = 1
		pan.maxPages = math.ceil(#pan.filtered / pan.perPage)

		for k, v in pairs(scroll.contents or {}) do
			v:Remove()
		end
		scroll.contents = {}
		scroll.scrollbar = false
		scroll:GetVBar():SetScroll(0)

		pan:BuildPage(1)
	end

	pan.Search = UI:SearchBox(pan, width - UI:Scale(200), 0, UI:Scale(200), UI:Scale(30), false, col, function(value)
		pan:FilterMaps(value)
	end)

	-- helper text 
	function pan:Paint()
		draw.SimpleText("You can sort by selecting an option on the top row.", "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

NETWORK:GetNetworkMessage("MapCompletion", function(_, data)
	local name, completions = data[1], data[2]
	for _, map in ipairs(TIMER.MapList) do
		if map.name == name then map.completions = completions break end
	end
	if incoming then
		for _, map in ipairs(incoming.maps) do
			if map.name == name then map.completions = completions break end
		end
	end

	local pan = TIMER.MapListPanel
	if not IsValid(pan) or not IsValid(pan.nomination) or pan.ScrollPan ~= pan.nomination then return end
	for _, row in ipairs(pan.nomination.contents or {}) do
		if row.data[1] == name then row.data[3] = completions break end
	end
end)

NETWORK:GetNetworkMessage("MapList", function(_, data)
	if not data or not data.maps or data.revision <= (TIMER.MapListRevision or 0) then return end
	if incoming and data.revision < incoming.revision then return end
	if not incoming or incoming.revision ~= data.revision then
		if data.page ~= 1 then return end
		incoming = {revision = data.revision, page = 0, maps = {}}
	end
	if data.page ~= incoming.page + 1 then return end
	for _, map in ipairs(data.maps) do incoming.maps[#incoming.maps + 1] = map end
	incoming.page = data.page
	if data.page < data.pages then
		NETWORK:StartNetworkMessage(false, "GetMapList", data.revision, data.page)
		return
	end
	if data.page ~= data.pages or #incoming.maps ~= data.total then return end

	-- Publish the complete snapshot so searching never sees a partial list.
	TIMER.MapList = incoming.maps
	TIMER.MapListRevision = incoming.revision
	TIMER.HasMapList = true
	incoming = nil
	requested = false

	if TIMER.WRMapList then 
		TIMER.WRMapList = false
		if WRLISTADDFUNC then WRLISTADDFUNC() end
	end

	local pan = TIMER.MapListPanel
	if not IsValid(pan) then return end
	if IsValid(pan.nominationloading) and pan.loading == pan.nominationloading then
		pan.loading:Remove()
		pan.loading = nil
		pan.nominationloading = nil
		BuildNominationMenu(pan)
	elseif IsValid(pan.nomination) and pan.ScrollPan == pan.nomination then
		pan:FilterMaps(pan.Search:GetValue())
	end
end)
