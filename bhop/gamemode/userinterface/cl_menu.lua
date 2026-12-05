--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: userinterface/cl_menu.lua
		desc: F1/!options/!menu
---------------------------------------------------------------------------]]

-- Cache funcs
local include, lp, DrawText, IsValid, pairs, ct = include, LocalPlayer, draw.SimpleText, IsValid, pairs, CurTime

-----------------------------
-- Building a basic button 
-----------------------------
local function BuildSimpleButton(self, name, func, x, y, w, h, side, cfont)
	local butt = self:Add('DButton')

	butt:SetPos(x, y)
	butt:SetSize(w, h)
	butt:SetText("")

	butt.Paint = function(pan, width, height)
		if side and self.selected == pan then 
			surface.SetDrawColor(UI_ACCENT)
			surface.DrawRect(1, 1, width - 2, height - 2)
		end

		DrawText(name, cfont and cfont or "ui.mainmenu.button", side and UI:Scale(28) or width / 2, height / 2, (self.selected == pan and not side) and UI_ACCENT or UI_TEXT1, side and TEXT_ALIGN_LEFT or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	butt.OnMousePressed = function(pan)
		self.selected = pan
		func()
	end

	-- selected row 
	if not self.selected then 
		self.selected = butt
	end

	return butt
end

-----------------------------
-- Build Selections
-----------------------------
local function BuildSelections(self, height, ...)
	local spacing = UI:Scale(28)
	local len = 0

	self.selections = {}
	self.dividers = {}

	surface.SetFont('ui.mainmenu.button') 

	local data = {...}

	for key, o in ipairs(data) do 
		local func = function()
			o.func()
		end

		local textW = select(1, surface.GetTextSize(o.name))

		local x = len
		local y = 0
		local w = textW + spacing * 2
		local h = height + UI:Scale(5)

		self.selections[key] = BuildSimpleButton(self, o.name, func, x, y, w, h, false, "ui.mainmenu.button-bold")

		len = len + w

		if key < #data then 
			table.insert(self.dividers, len)
		end
	end

	self.PaintOver = function(pan, w, h)
		surface.SetDrawColor(0, 0, 0)

		for _, x in ipairs(self.dividers) do 
			local lineH = h * 0.7
			local y = (h - lineH) / 2

			surface.DrawRect(x - UI:Scale(1), y, UI:Scale(1), lineH)
		end
	end
end

-----------------------------
-- Circular Avatar
-----------------------------
local cos, sin, rad = math.cos, math.sin, math.rad
local function BuildCircularAvatar(base, x, y, radius, steamid64)
	local pan = base:Add('DPanel')
	pan:SetPos(x, y)
	pan:SetSize(radius * 2, radius * 2)
	pan.mask = radius

	pan.avatar = pan:Add('AvatarImage')
	pan.avatar:SetPaintedManually(true)
	pan.avatar:SetSize(pan:GetWide(), pan:GetTall())
	pan.avatar:SetSteamID(steamid64, 184)

	-- yikes 
	function pan:Paint(w, h)
		render.ClearStencil()
		render.SetStencilEnable(true)
		render.SetStencilWriteMask(1)
		render.SetStencilTestMask(1)
		render.SetStencilFailOperation(STENCILOPERATION_REPLACE)
		render.SetStencilPassOperation(STENCILOPERATION_ZERO)
   		render.SetStencilZFailOperation(STENCILOPERATION_ZERO)
    	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_NEVER)
    	render.SetStencilReferenceValue(1)

    	local circle, t = {}, 0
    	for i = 1, 360 do 
    		t = rad(i * 720) / 720 
    		circle[i] = {x = w/2 + cos(t) * self.mask, y = h / 2 + sin(t) * self.mask}
    	end

    	draw.NoTexture()
    	surface.SetDrawColor(color_white)
    	surface.DrawPoly(circle)

    	render.SetStencilFailOperation(STENCILOPERATION_ZERO)
   		render.SetStencilPassOperation(STENCILOPERATION_REPLACE)
    	render.SetStencilZFailOperation(STENCILOPERATION_ZERO)
    	render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)
    	render.SetStencilReferenceValue(1)

    	self.avatar:SetPaintedManually(false)
    	self.avatar:PaintManual()
    	self.avatar:SetPaintedManually(true)

    	render.SetStencilEnable(false)
    	render.ClearStencil()
	end

	return pan
end

-----------------------------
-- Shortens a name
-----------------------------
local function SnippedName(nick)
	if #nick > 21 then nick = nick:Left(18) .. "..." end 
	return nick
end

-----------------------------
-- Select Menu
-----------------------------
function UI:SelectMenu(enum)
	if not self.mainmenu then return end 
	local side = self.mainmenu.sidepanel
	side:SetOptions(enum)
end

-----------------------------
-- Text Credits
-----------------------------
TEXT_CREDITS = {
	{"col", color_white},
	"menu_credits_developers",
	{"col", Color(0, 50, 200)},
	"\bjusta",
	{"col", color_white},
	" (www.steamcommunity.com/id/just_adam) \n",
	{"col", Color(0, 50, 200)},
	"\bFiBzY",
	{"col", color_white},
	" (www.steamcommunity.com/id/fibzy_) \n",
	{"font", "mid"},
	"menu_credits_testers",
	{"col", Color(200, 50, 0)},
	"\nSad Rainbow",
	{"col", color_white},
	" (https://steamcommunity.com/id/sadrainbow)\n",
	{"col", Color(200, 50, 0)},
	"Cat",
	{"col", color_white},
	" (https://steamcommunity.com/id/onlywitness)\n",
	"menu_credits_thanks",
	{"col", Color(0, 200, 50)},
	"\nh3xcat ", {"col", color_white}, "- luabsp", {"col", Color(0, 200, 50)},
	"\nclazstudio ", {"col", color_white}, "- showclips and showtriggers", {"col", Color(0, 200, 50)},
	"\nGravious ", {"col", color_white}, "menu_credits_inspiration",
}

-----------------------------
-- Text Rules
-----------------------------
TEXT_RULES = {
	"menu_rule_cheating",
	"menu_rule_exploits",
	"menu_rule_attacks",
	"menu_rule_harassment",
	"menu_rule_behaviour"
}

-----------------------------
-- Not added yet text
-----------------------------
TEXT_NOTADDEDYET = {
	"menu_not_implemented"
}

-----------------------------
-- Help Text
-----------------------------
TEXT_H2P = {
    "menu_tutorial_title",
    "menu_tutorial_jump",
    "menu_tutorial_strafe",
    "menu_tutorial_mouse",
    "menu_tutorial_mouse_left",
    "menu_tutorial_mouse_right",
    "menu_tutorial_curves",
    "menu_tutorial_sync",
    "menu_tutorial_tips",
    "menu_tutorial_prespeed",
    "menu_tutorial_velocity",
    "menu_tutorial_efficiency",
    "menu_tutorial_consistency"
}

-----------------------------
-- Simple text based gui
-----------------------------
local fonts = { ["big"] = "HUDTimer", ["mid"] = "ui.mainmenu.button" }

local function CreateTextbasedMenu(text) 
	return function(pan)
		local rich = pan:Add('RichText')
		rich:SetPos(0, 0)
		rich:SetSize(pan:GetWide(), pan:GetTall())
		rich:SetVerticalScrollbarEnabled(false)

		local clickable = {}

		function rich:PerformLayout()
			self:SetFGColor(Color(255, 255, 255))
			self:SetFontInternal("ui.mainmenu.button")
		end
		
		for k, v in pairs(text) do 
			if type(v) == 'string' then 
				rich:AppendText(L(v))
			else
				local method = v[1]

				if method == 'font' then 
					rich:SetFontInternal(fonts[v[2]])
				end 

				if method == 'link' then 
					rich:InsertClickableTextStart('test')
					rich:AppendText(v[2])
					rich:InsertClickableTextEnd()
				end

				if method == 'col' then 
					rich:InsertColorChange(v[2].r, v[2].g, v[2].b, 255)
				end
			end
		end

		function rich:ActionSignal(name, val)
			if name == 'TextClicked' then 
				if clickable[val] then 
					gui.OpenURL(clickable[val])
				end
			end
		end
	end
end

-----------------------------
-- Build Dropdown
-----------------------------
function BuildDropdown(parent, x, y, w, h, ops, id)
	local combo = parent:Add("DComboBox")
	combo:SetPos(x, y)
	combo:SetSize(w, h)
	combo:SetFont("ui.mainmenu.button")

	combo:SetText("")
	combo:SetTextColor(Color(0, 0, 0))
	combo.SetText = function() end
	combo.UpdateTextInternal = function() end

	if IsValid(combo.TextEntry) then 
		combo.TextEntry:SetVisible(false)
		combo.TextEntry:SetText("")
	end

	combo.SelectedID = id or 1
	combo.DisplayText = ops[combo.SelectedID] and ops[combo.SelectedID][1] or L("menu_select")

	for k, v in ipairs(ops) do 
		combo:AddChoice(v[1], v[2] or v[1])
	end
	combo:ChooseOptionID(combo.SelectedID)

	function combo:Paint(w, h)
		local col = UI_PRIMARY
		surface.SetDrawColor(col.r + 5, col.g + 5, col.b + 5, 255)
		surface.DrawRect(0, 0, w, h)

		DrawText(self.DisplayText or "", self:GetFont(), UI:Scale(10), h / 2, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	function combo:PaintOver() end

	function combo:OpenMenu(pControlOpener)
		if pControlOpener and pControlOpener == self.TextEntry then return end
		if IsValid(self.Menu) then self.Menu:Remove() end

		self.Menu = DermaMenu(false, self)
			for k, v in ipairs(self.Choices) do 
				local name = v

				local opt = self.Menu:AddOption(name, function()
					self:ChooseOption(name, k)
					self.DisplayText = name
					self.SelectedID = k
				end)

				opt:SetFont("ui.mainmenu.button")
				opt:SetText("")
				opt.hoverFade = 0
				opt.isHovered = false

				opt.Think = function(pnl)
					if pnl.isHovered and not pnl:IsHovered() then 
						pnl.hoverFade = 0
					elseif pnl:IsHovered() and pnl.hoverFade < 75 then
						pnl.hoverFade = pnl.hoverFade + 2
					end
					pnl.isHovered = pnl:IsHovered()
				end

				opt.Paint = function(pnl, w, h)
					local col = UI_PRIMARY
					surface.SetDrawColor(col.r + 5, col.g + 5, col.b + 5, 255)
					surface.DrawRect(0, 0, w, h)

					local fadeCol = Color(UI_ACCENT.r, UI_ACCENT.g, UI_ACCENT.b, pnl.hoverFade)
					surface.SetDrawColor(fadeCol)
					surface.DrawRect(0, 0, w, h)

					DrawText(name, "ui.mainmenu.button", UI:Scale(10), h / 2, UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end
			end

		local x, y = self:LocalToScreen(0, self:GetTall())
		self.Menu:SetPos(x, y)
		self.Menu:SetMinimumWidth(self:GetWide())
		self.Menu:MakePopup()
	end

	return combo
end

-----------------------------
-- Build Sleek Button
-----------------------------
function BuildSleekButton(parent, x, y, width, height, title, fu, cust, center)
	center = center == nil and true or false
	local f = parent:Add('DButton')
	f:SetPos(x, y)
	f:SetSize(width, height)
	f:SetText('')
	f.title = title

	function f:Paint(width, height)
		local b = UI_PRIMARY
		local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
		local col2 = Color(b.r + 5, b.g + 5, b.b + 5, 255)
		surface.SetDrawColor(self:IsHovered() and col or col2)
		surface.DrawRect(0, 0, width, height)

		if cust then 
			cust(width, height)
		else 
			DrawText(self.title, 'ui.mainmenu.button', center and width / 2 or UI:Scale(10), height / 2, UI_TEXT1, center and TEXT_ALIGN_CENTER or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	f.OnMousePressed = fu
	return f
end

-----------------------------
-- Build Toggle Button
-----------------------------
function BuildToggleButton(parent, x, y, width, height, togglestate)
	local f = parent:Add('DButton')
	f:SetPos(x, y)
	f:SetSize(width, height)
	f:SetText('')
	f.togglestate = togglestate

	function f:Paint(width, height)
		local col = f.togglestate and Color(100, 255, 0) or Color(160, 40, 40, 255)
		draw.RoundedBox(8, 0, 3, width, height - UI:Scale(6), col)
		draw.RoundedBox(8, f.togglestate and width - UI:Scale(20) or 0, 0, UI:Scale(20), height, color_white)
	end

	function f:OnMousePressed()
		f.togglestate = not f.togglestate
	end

	return f
end

-----------------------------
-- Build Setting
-----------------------------
function BuildSetting(parent, x, y, title, desc, ty, ops, ...)
	local setting = parent:Add('DPanel')
	setting:SetPos(x, y)
	setting:SetSize(parent:GetWide() - x, UI:Scale(36))
	setting.Paint = function(self, width, height) 
		DrawText(title, 'ui.mainmenu.button', 0, 0, UI_TEXT1)
		DrawText(desc, 'ui.mainmenu.desc', 0, UI:Scale(16), UI_TEXT2)
	end

	if (ty == 'dd') then
		local id = {...}
		id = id[1]
		setting.dd = BuildDropdown(setting, setting:GetWide() - UI:Scale(200), UI:Scale(1), UI:Scale(200), UI:Scale(30), ops, id)
	elseif (ty == 'cp') then 
		local ya = {...}
		setting.viewcol = ops[1]
		setting.sb = BuildSleekButton(setting, setting:GetWide() - UI:Scale(200), UI:Scale(1), UI:Scale(200), UI:Scale(30), '', function()
			if IsValid(parent.tmp) then parent.tmp:Remove() end

			-- Keep callbacks bound to this dialog when another setting is opened.
			local popup = UI.mainmenu.BASE:Add('EditablePanel')
			parent.tmp = popup
			popup:SetSize(UI:Scale(500), UI:Scale(450))
			popup:Center()
			popup.themec = UI.mainmenu.themec
			popup.themet = UI.mainmenu.themet

			function setting:OnRemove()
				if IsValid(popup) then popup:Remove() end
			end

			function popup:Paint(width, height)
				surface.SetDrawColor(UI_SECONDARY)
				surface.DrawRect(0, 0, width, height)
				DrawText(L("menu_colour_picker"), 'ui.mainmenu.button', UI:Scale(10), UI:Scale(38), UI_TEXT1)
				DrawText(L("menu_colour_preview"), 'ui.mainmenu.button', UI:Scale(10), UI:Scale(300), UI_TEXT1)
				surface.SetDrawColor(IsValid(self.picker) and self.picker:GetColor() or color_white)
				surface.DrawRect(UI:Scale(10), UI:Scale(324), width - UI:Scale(200), UI:Scale(30))
			end

			UI:DrawBanner(popup, L("menu_edit_colour"))

			popup.picker = popup:Add('DColorMixer')
			popup.picker:SetPos(UI:Scale(10), UI:Scale(60))
			popup.picker:SetWide(UI:Scale(480))
			popup.picker:SetColor(setting.viewcol)

			local confirm = BuildSleekButton(popup, 10, UI:Scale(376), UI:Scale(480), UI:Scale(30), L("menu_confirm"), function()
				if not IsValid(popup) or not IsValid(popup.picker) or not IsValid(setting) then return end

				local col = popup.picker:GetColor()
				setting.viewcol = col
				popup:Remove()
				ya[1](col)
			end)
			local cancel = BuildSleekButton(popup, 10, UI:Scale(410), UI:Scale(480), UI:Scale(30), L("menu_cancel"), function()
				if IsValid(popup) then popup:Remove() end
			end)
		end, function(width, height)
			DrawText(L("menu_colour"), 'ui.mainmenu.button', UI:Scale(10), (height / 2) - UI:Scale(1), UI_TEXT1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			surface.SetDrawColor(setting.viewcol)
			surface.DrawRect(width - UI:Scale(10) - UI:Scale(20) - UI:Scale(105), UI:Scale(5), UI:Scale(125), height - UI:Scale(10))
		end)
	elseif (ty == 'tg') then 
		setting.tg = BuildToggleButton(setting, setting:GetWide() - UI:Scale(60), UI:Scale(6), UI:Scale(50), UI:Scale(20), ops)
	end

	return setting
end

-----------------------------
-- Include Menu Items
-----------------------------
include("menuitems/ui_scrollbase.lua")
include("menuitems/ui_settingsbase.lua")
include("menuitems/ui_nominate.lua")
include("menuitems/ui_commands.lua")
include("menuitems/ui_requestmap.lua")
include("menuitems/ui_uisettings.lua")
include("menuitems/ui_leaderboard.lua")
include("menuitems/ui_playermanagement.lua")
include("menuitems/ui_banlist.lua")
include("menuitems/ui_personalrecords.lua")
include("menuitems/ui_playerlookup.lua")
include("menuitems/ui_mapsleft.lua")
include("menuitems/ui_whitelist.lua")
include("menuitems/ui_worldrecords.lua")
include("menuitems/ui_ljrecords.lua")
include("menuitems/ui_straferecords.lua")
include("menuitems/ui_styles.lua")
include("menuitems/ui_ranking.lua")
include("menuitems/ui_mapsettings.lua")
include("menuitems/ui_serversettings.lua")
include("menuitems/ui_strafesettings.lua")
include("menuitems/ui_jhudsettings.lua")
include("menuitems/ui_trainsettings.lua")
include("menuitems/ui_timersettings.lua")
include("menuitems/ui_perfsettings.lua")
include("menuitems/ui_crosshair.lua")
include("menuitems/ui_miscsettings.lua")
include("menuitems/ui_weaponsettings.lua")
include("menuitems/ui_vip.lua")
include("menuitems/ui_reports.lua")

-----------------------------
-- General Selection
-----------------------------
SELECTION_GENERAL = {
	{"menu_rules", CreateTextbasedMenu(TEXT_RULES)},
	{"menu_tutorial", CreateTextbasedMenu(TEXT_H2P)},
	{"menu_ranking", BuildRankingOverview},
	{"menu_credits", CreateTextbasedMenu(TEXT_CREDITS)},
	{"menu_commands", "vgui.listcommands"},
}

-----------------------------
-- Gameplay Selection
-----------------------------
SELECTION_GAMEPLAY = {
	{"menu_select_style", "vgui.styles"},
	{"menu_nominate", BuildNominationMenu},
	-- {"Races", CreateTextbasedMenu(TEXT_NOTADDEDYET)},
	{"menu_request_map", BuildRequestMenu},
	{"menu_maps_left", "vgui.mapsleft"},
}

-----------------------------
-- Leaderboard Selection
-----------------------------
SELECTION_LEADERBOARD = {
	{"menu_top_players", CreateTopList},
	{"menu_world_records", BuildWorldRecords},
	{"Long Jump Records", BuildLJRecords},
    {"menu_ssj_records", BuildSSJRecords},
	{"menu_player_lookup", BuildPlayerLookup},
	{"menu_personal_records", "vgui.personalrecords"},
	{"menu_my_world_records", "vgui.worldrecords"}
}

-----------------------------
-- Settings Selection
-----------------------------
SELECTION_SETTINGS = {
	{"settings", "vgui.timersettings"},
	{"menu_performance", "vgui.perfsettings"},
	{"menu_ssj", "vgui.strafesettings"},
	{"menu_jhud", "vgui.jhudsettings"},
	{"menu_strafe_trainer", "vgui.trainsettings"},
	{"menu_weapons", "vgui.weaponsettings"},
	{"menu_zones", CreateZoneUIMenu}
}

-----------------------------
-- Interface Selection
-----------------------------
SELECTION_UI = {
	{"menu_hud", CreateHUDMenu},
	{"menu_scoreboard", CreateScoreboardMenu},
	{"menu_numbered_ui", CreateNUMUIMenu},
	{"menu_main_ui", CreateMainUIMenu},
	{"menu_miscellaneous", "vgui.miscsettings"},
}

-----------------------------
-- Admin Selection
-----------------------------
SELECTION_ADMIN = {
	{"menu_commands", "vgui.commands"},
	{"menu_ban_list", "vgui.banlist"},
	{"menu_whitelist", "vgui.whitelist"},
	-- {"Map Settings", "vgui.mapsettings"},
	{"menu_server_settings", "vgui.serversettings"},
	{"menu_reports", BuildReportMenu},
}

-----------------------------
-- VIP Selection
-----------------------------
SELECTION_VIP = {
	{"menu_vip", BuildVipMenu}
}

-----------------------------
-- Refresh Menu Scale
-----------------------------
function UI:RefreshMainmenu()
	local menu = self.mainmenu
	if not IsValid(menu) then return end

	local main, sub = 1, 1
	for index, button in ipairs(menu.selection.selections) do
		if button == menu.selection.selected then main = index break end
	end
	for index, button in ipairs(menu.sidepanel.options) do
		if button == menu.sidepanel.selected then sub = index break end
	end

	local entries = menu.sidepanel.entries or SELECTION_GENERAL
	local options = menu.menuoptions
	local scroll = menu.base:GetVBar():GetScroll() / (menu.scale or self:Scale(1))

	self:ToggleMainmenu()
	self:ToggleMainmenu(entries, main, sub, options)

	self.mainmenu.base:InvalidateLayout(true)
	self.mainmenu.base:GetVBar():SetScroll(scroll * self:Scale(1))
end

-----------------------------
-- Function to Toggle Menu --
-----------------------------
function UI:ToggleMainmenu(SELECTION_MAIN, SELECTION_MAINID, SELECTION_SUB, options)
	-- Already exists
	if IsValid(self.mainmenu) then
		self.mainmenu:SetVisible(false)
		self.mainmenu:Remove() 
		self.mainmenu = nil
		gui.EnableScreenClicker(false)
		return
	end

	gui.EnableScreenClicker(true)

	-- Size
	local width = UI:Scale(1000)
	local height = UI:Scale(700)
	local x, y = 0, 0

	-- Create main panel
	self.mainmenu = UI:BasePanel(width, height)
	self.mainmenu.scale = UI:Scale(1)
	self.mainmenu:SetVisible(true)

	local ct = CurTime
	local lastKey = ct()

	UI.CannotClose = false
	function self.mainmenu:Think()
		-- Wait until the setting control has finished its change callback.
		if self.refreshscale then
			UI:RefreshMainmenu()
			return
		end

		if ct() > lastKey + 1 and input.IsKeyDown(KEY_F1) and not UI.CannotClose then 
			UI:ToggleMainmenu()
			UI.CannotClose = true
		end
	end

	local topbarHeight = UI:Scale(24)

	self.mainmenu.topbar = self.mainmenu:Add("DPanel")
	self.mainmenu.topbar:SetPos(0, 0)
	self.mainmenu.topbar:SetSize(width, topbarHeight)
	self.mainmenu.topbar.Paint = function(pan, w, h)
		surface.SetDrawColor(UI_TRI)
		surface.DrawRect(0, 0, w, h)
	end

	local close = self.mainmenu.topbar:Add("DButton")
	close:SetPos(width - UI:Scale(28), UI:Scale(2))
	close:SetSize(UI:Scale(24), UI:Scale(20))
	close:SetText("")

	close.Paint = function(pan, w, h)
		DrawText("X", "ui.mainmenu.button", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	close.DoClick = function()
		UI:ToggleMainmenu()
	end

	y = topbarHeight

	local selectionHeight = UI:Scale(57)
	local avatarSize = UI:Scale(40)
	local paddingRight = UI:Scale(8)
	local spacing = UI:Scale(8)

	self.mainmenu.selection = self.mainmenu:Add("DPanel")
	self.mainmenu.selection:SetPos(0, y)
	self.mainmenu.selection:SetSize(width, selectionHeight)
	self.mainmenu.selection.Paint = function(pan, w, h)
		surface.SetDrawColor(UI_SECONDARY)
		surface.DrawRect(0, 0, w, h)
	end

	local name = SnippedName(UTIL:GetVIPNameText(lp()))

	surface.SetFont("ui.mainmenu.desc")
	local textW = select(1, surface.GetTextSize(name))

	local profileWidth = avatarSize + spacing + textW + paddingRight

	self.mainmenu.profile = self.mainmenu.selection:Add("DPanel")
	self.mainmenu.profile:SetPos(width - profileWidth - UI:Scale(8), 0)
	self.mainmenu.profile:SetSize(profileWidth, selectionHeight)
	self.mainmenu.profile.Paint = nil
	self.mainmenu.profile:SetMouseInputEnabled(true)

	local avatarY = (selectionHeight - avatarSize) / 2

	self.mainmenu.profile.avatar = BuildCircularAvatar(self.mainmenu.profile, 0, avatarY, avatarSize / 2, lp():SteamID64())
	self.mainmenu.profile.Paint = function(pan, w, h)
		draw.SimpleText(name, "ui.mainmenu.desc", w - paddingRight, h / 2, UI_TEXT1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	self.mainmenu.profile.OnMousePressed = function(pan, key)
		UI:SendCallback("RequestProfile", {lp():SteamID()})
	end

	close.OnMousePressed = function(pan)
		UI:ToggleMainmenu()
	end

	local selects = {
		{
			["name"] = L("menu_general"),
			["func"] = function() 
				UI:SelectMenu(SELECTION_GENERAL)
			end
		},
		{
			["name"] = L("menu_gameplay"),
			["func"] = function() 
				UI:SelectMenu(SELECTION_GAMEPLAY)
			end
		},
		{
			["name"] = L("menu_leaderboards"),
			["func"] = function() 
				UI:SelectMenu(SELECTION_LEADERBOARD)
			end
		},
		{
			["name"] = L("settings"),
			["func"] = function() 
				UI:SelectMenu(SELECTION_SETTINGS)
			end
		},
		{
			["name"] = L("menu_interface"),
			["func"] = function() 
				UI:SelectMenu(SELECTION_UI)
			end
		}
	}

	if lp():GetNWInt("vipLevel", 0) > 0 then
		table.insert(selects, {
			["name"] = L("menu_vip"),
			["func"] = function() 
				UI:SelectMenu(SELECTION_VIP)
			end
		})
	end 

	if Admin:HasAccessLevel(lp(), "zoner") then 
		table.insert(selects, {
			["name"] = L("menu_admin"),
			["func"] = function() 
				UI:SelectMenu(SELECTION_ADMIN)
			end
		})
	end 

	local topbarHeight = UI:Scale(28)
	local selectionHeight = UI:Scale(52)
	local spacing = 0

	BuildSelections(self.mainmenu.selection, selectionHeight - UI:Scale(1), unpack(selects))

	width = UI:Scale(220)
	height = UI:Scale(621) + UI:Scale(23)

	y = topbarHeight + selectionHeight + spacing

	-- Side Menu 
	self.mainmenu.sidepanel = self.mainmenu:Add("DPanel")
	self.mainmenu.sidepanel:SetPos(x, y)
	self.mainmenu.sidepanel:SetSize(width, height)
	self.mainmenu.sidepanel.Paint = function(pan, width, height)
		surface.SetDrawColor(UI_SECONDARY)
		surface.DrawRect(0, 0, width, height)
	end

	-- Set options
	self.mainmenu.sidepanel.options = {}
	self.mainmenu.sidepanel.SetOptions = function(pan, options, skipDefault)
		pan.entries = options

		-- clear
		for k, v in pairs(pan.options) do 
			v:Remove()
		end
		pan.options = {}

		pan.selected = nil

		local len = 0
		for key, o in ipairs(options) do 
			local title = L(o[1])
			local x = -1
			local y = len
			local w = width + UI:Scale(1)
			local h = UI:Scale(54)

			local func = function(x)
				self.mainmenu.menuoptions = x
				self.mainmenu.base:RemoveChildren()
				self.mainmenu.base:SetTitle(title)
				self.mainmenu.base.Paint = function() end

				if self.mainmenu.base.Reset then 
					self.mainmenu.base:Reset()
					self.mainmenu.base.Reset = nil
				end

				if type(o[2]) == 'string' then 
					local w, h = self.mainmenu.base:GetSize()
					self.mainmenu.base.CustomPanel = self.mainmenu.base:Add(o[2])
					self.mainmenu.base.CustomPanel:SetSize(w - UI:Scale(2), h)
					self.mainmenu.base.CustomPanel:SetPos(UI:Scale(2), 0)

					if self.mainmenu.base.CustomPanel.Start then 
						self.mainmenu.base.CustomPanel:Start()
					end 
				else 
					o[2](self.mainmenu.base, x)
				end 
			end

			if (key == 1) and (self.mainmenu.base) and not skipDefault then 
				func()
			end

			pan.options[key] = BuildSimpleButton(pan, title, func, x, y, w, h, true, "ui.mainmenu.button2")
			pan.options[key].o = func
			len = len + h
		end
	end

	-- default 
	self.mainmenu.sidepanel:SetOptions(SELECTION_GENERAL)

	-- size, pos 
	x = UI:Scale(220)
	width = UI:Scale(1000) - UI:Scale(220)
	height = height - UI:Scale(40)

	-- base panel 
	self.mainmenu.BASE = self.mainmenu:Add('DPanel')
	self.mainmenu.BASE:SetPos(x, y)
	self.mainmenu.BASE:SetSize(width, height)

	self.mainmenu.BASE.Paint = function(_,width,height) 
		DrawText(_.title or "????", "ui.mainmenu.button-bold", UI:Scale(15), UI:Scale(18), UI_TEXT1, TEXT_ALIGN_LEFT)
		surface.SetDrawColor(Color(100, 100, 100))
		surface.DrawLine(UI:Scale(15), UI:Scale(44), width - UI:Scale(15), UI:Scale(44))
	end

	self.mainmenu.base = self.mainmenu.BASE:Add("DScrollPanel")
	self.mainmenu.base:SetPos(UI:Scale(14), UI:Scale(54))
	self.mainmenu.base:SetSize(width - UI:Scale(28), height - UI:Scale(50))

	self.mainmenu.base.RemoveChildren = function(pan)
		for k, v in pairs(pan:GetCanvas():GetChildren()) do 
			v:Remove()
		end
	end

	self.mainmenu.base.SetTitle = function(s, d) UI.mainmenu.BASE.title = d end

	local vbar = self.mainmenu.base:GetVBar()
	vbar:SetWide(UI:Scale(16))
	vbar:SetHideButtons(true)
	
	local parent = self.mainmenu
	function vbar:Paint(width, height)
		local col = UI_PRIMARY
		surface.SetDrawColor(col)
		surface.DrawRect(0, 0, width, height)
	end

	function vbar.btnUp:Paint(width, height) end
	function vbar.btnDown:Paint(width, height) end

	function vbar.btnGrip:Paint(width, height)
		local col = Color(200, 200, 200)
		surface.SetDrawColor(col)
		surface.DrawRect(UI:Scale(2), UI:Scale(1), width - UI:Scale(4), height - UI:Scale(2))
	end

	if SELECTION_MAIN then 
		self.mainmenu.sidepanel:SetOptions(SELECTION_MAIN, true)
		self.mainmenu.selection.selected = self.mainmenu.selection.selections[SELECTION_MAINID]

		-- Command shortcuts use entry names so optional rows cannot shift them.
		local index = SELECTION_SUB
		if isstring(index) then
			index = nil
			for key, entry in ipairs(SELECTION_MAIN) do
				if entry[1] == SELECTION_SUB then index = key break end
			end
		end

		local button = self.mainmenu.sidepanel.options[index or 1] or self.mainmenu.sidepanel.options[1]
		if IsValid(button) then
			button.o(options)
			self.mainmenu.sidepanel.selected = button
		end
	else 
		self.mainmenu.sidepanel:SetOptions(SELECTION_GENERAL, false)
		self.mainmenu.sidepanel.options[1].o()
	end
end

-----------------------------
-- Debug concommand
-----------------------------
concommand.Add("bhop_menu", function()
	UI:ToggleMainmenu()
end)

-----------------------------------------
-- Main menu -> Gameplay -> Style
-----------------------------------------
UI:AddListener("style", function()
	UI:ToggleMainmenu(SELECTION_GAMEPLAY, 2, "menu_select_style")
end)

-----------------------------------------
-- Main menu -> Gameplay -> Nominate
-----------------------------------------
UI:AddListener("nominate", function()
	UI:ToggleMainmenu(SELECTION_GAMEPLAY, 2, "menu_nominate")
end)

-----------------------------------------
-- Main menu -> Learderboard -> WR
-----------------------------------------
UI:AddListener("wr", function(_, data)
	if (data and data[1] ~= nil) then 
		UI:ToggleMainmenu(SELECTION_LEADERBOARD, 3, "menu_world_records", data[1])
	else 
		UI:ToggleMainmenu(SELECTION_LEADERBOARD, 3, "menu_world_records")
	end 
end)

-----------------------------------------
-- Main menu -> Learderboard -> TOP
-----------------------------------------
UI:AddListener("top", function(_, data)
	UI:ToggleMainmenu(SELECTION_LEADERBOARD, 3, "menu_top_players")
end)

-----------------------------------------
-- Main menu -> Learderboard -> TOP
-----------------------------------------
UI:AddListener("mywrs", function(_, data)
	UI:ToggleMainmenu(SELECTION_LEADERBOARD, 3, "menu_my_world_records")
end)

-----------------------------------------
-- Main menu -> Learderboard -> LJTop
-----------------------------------------
UI:AddListener("ljtop", function(_, data)
	UI:ToggleMainmenu(SELECTION_LEADERBOARD, 3, "Long Jump Records")
end)

-----------------------------------------
-- Main menu -> Learderboard -> SSJTop
-----------------------------------------
UI:AddListener("ssjtop", function(_, data)
	UI:ToggleMainmenu(SELECTION_LEADERBOARD, 3, "menu_ssj_records")
end)

-----------------------------------------
-- Main menu -> Admin
-----------------------------------------
UI:AddListener("adminmenu", function(_, data)
	UI:ToggleMainmenu(SELECTION_ADMIN, lp():GetNWInt("vipLevel", 0) > 0 and 7 or 6, "menu_commands")
end)

-----------------------------------------
-- Main menu -> Settings -> SSJ
-----------------------------------------
UI:AddListener("ssj", function(_, data)
	UI:ToggleMainmenu(SELECTION_SETTINGS, 4, "menu_ssj")
end)

-----------------------------------------
-- Main menu -> Settings -> Strafe Trainer
-----------------------------------------
UI:AddListener("trainer", function(_, data)
	UI:ToggleMainmenu(SELECTION_SETTINGS, 4, "menu_strafe_trainer")
end)

-----------------------------------------
-- Main menu -> Settings -> UI
-----------------------------------------
UI:AddListener("hud", function(_, data)
	UI:ToggleMainmenu(SELECTION_UI, 5, "menu_hud")
end)

-----------------------------------------
-- Main menu -> General -> Ranks
-----------------------------------------
UI:AddListener("ranks", function(_, data)
	UI:ToggleMainmenu(SELECTION_GENERAL, 1, "menu_ranking")
end)

-----------------------------------------
-- Main menu -> General -> Tutorial
-----------------------------------------
UI:AddListener("tutorial", function(_, data)
	UI:ToggleMainmenu(SELECTION_GENERAL, 1, "menu_tutorial")
end)

-----------------------------------------
-- Main menu -> General -> Rules
-----------------------------------------
UI:AddListener("rules", function(_, data)
	UI:ToggleMainmenu(SELECTION_GENERAL, 1, "menu_rules")
end)

-----------------------------------------
-- Main menu -> General -> Credits
-----------------------------------------
UI:AddListener("credits", function(_, data)
	UI:ToggleMainmenu(SELECTION_GENERAL, 1, "menu_credits")
end)

-----------------------------------------
-- Main menu -> General -> Commands
-----------------------------------------
UI:AddListener("listallcommands", function(_, data)
	UI:ToggleMainmenu(SELECTION_GENERAL, 1, "menu_commands")
end)
