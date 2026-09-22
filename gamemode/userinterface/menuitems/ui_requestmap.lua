TIMER.RequestList = TIMER.RequestList or {}
TIMER.HasRequestList = TIMER.HasRequestList or false
TIMER.AwaitingList = false

function BuildLoading(pan)
	local a = pan:Add("DPanel")
	a:SetPos(0, 0)
	local w, h = pan:GetSize()
	a:SetSize(w, h)
	a.Paint = function()
		draw.SimpleText("No requested maps to show", "ui.mainmenu.title", w / 2, h / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

local function Request(mp)
	return function()
		LocalPlayer():ConCommand("say !request "..mp)
		UI:ToggleMainmenu()
	end
end

function BuildRequestMenu(pan)
	local width, height = pan:GetSize()

	-- wat??
	if not TIMER.HasRequestList then 
		TIMER.AwaitingList = true 
		NETWORK:StartNetworkMessage(false, "GetRequestList")
		pan.loading = BuildLoading(pan)
		return
	end

	pan.themec = UI.mainmenu.themec
	pan.ScrollPan = UI:ScrollablePanel(pan, 0, UI:Scale(39), width, height - UI:Scale(44), {
		{"Name", "Player", "Date"}, 4, {0, 2, 3}
	})

	-- add the maps to the scroll pan 
	for id, map in pairs(TIMER.RequestList) do 
		UI:MapScrollable(pan.ScrollPan, {map.name, map.player, os.date("%d/%m/%Y", tonumber(map.date))}, {4, {0, 2, 3}})
	end

	-- texty boxy 
	local col = UI_PRIMARY
	col = Color(col.r + 10, col.g + 10, col.b + 10, 255)
	pan.Search = UI:TextInputBox(pan, width - UI:Scale(200), 0, UI:Scale(200), UI:Scale(30), false, col, function(value)
		value = string.Trim(value or "")
		if value == "" then return end

		LocalPlayer():ConCommand("say !request " .. value)

		local base = pan.ScrollPan
		base.contents = base.contents or {}

		if (#base.contents * UI:Scale(40)) > base:GetTall() then 
			base.scrollbar = true
		else
			base.scrollbar = false 
		end

	end)

	-- helper text 
	function pan:Paint()
		draw.SimpleText("You can request a map by typing in the input box.", "ui.mainmenu.button", 0, UI:Scale(15), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

NETWORK:GetNetworkMessage("RequestList", function(_, data)
	TIMER.RequestList = data 
	TIMER.HasRequestList = true

	if TIMER.WRRequestList then 
		WRLISTADDFUNC()
	elseif TIMER.AwaitingList then 
		TIMER.AwaitingList = false 
		UI.mainmenu.sidepanel:SetOptions(SELECTION_GAMEPLAY)
		UI.mainmenu.selection.selected = UI.mainmenu.selection.selections[2]
		UI.mainmenu.sidepanel.options[2].o(UI.mainmenu.base)
		UI.mainmenu.sidepanel.selected = UI.mainmenu.sidepanel.options[2]
	end
end)