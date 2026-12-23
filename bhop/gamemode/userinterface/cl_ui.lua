--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: userinterface/cl_ui.lua
		desc: main file for ui functions full api
---------------------------------------------------------------------------]]

-- Theme
local theme, pairs, hook_Add, DrawText, type = theme.getTheme(THEME_UI).settings.scheme, pairs, hook.Add, draw.SimpleText, type

-----------------------------
-- Init Colours
-----------------------------
UI_PRIMARY = theme["Primary"]
UI_SECONDARY = theme["Secondary"]
UI_TRI = theme["Tri"]
UI_ACCENT = theme["Accent"]
UI_TEXT1 = theme["Main Text"]
UI_TEXT2 = theme["Secondary Text"]
UI_HIGHLIGHT = theme["Highlight"]
UI_OUTLINE = theme["Outline"] or color_black

-----------------------------
-- Allow changing of these variables
-----------------------------
hook_Add("theme.update", "UpdateUIVariables", function(type, t)
    if type ~= THEME_UI or not t or not t.settings or not t.settings.scheme then return end 

    local s = t.settings.scheme
    UI_PRIMARY = s["Primary"] or UI_PRIMARY
    UI_SECONDARY = s["Secondary"] or UI_SECONDARY
    UI_TRI = s["Tri"] or UI_TRI
    UI_ACCENT = s["Accent"] or UI_ACCENT
    UI_TEXT1 = s["Main Text"] or UI_TEXT1
    UI_TEXT2 = s["Secondary Text"] or UI_TEXT2
    UI_HIGHLIGHT = s["Highlight"] or UI_HIGHLIGHT
    UI_OUTLINE = s["Outline"] or UI_OUTLINE or color_black
end)

-----------------------------
-- Initialize the UI API
-----------------------------
UI = UI or {}
UI.ActiveNumberedUIPanel = false

-- LocalPlayer
local lp = LocalPlayer
local CreateFont = surface.CreateFont
local scale = CreateClientConVar("bhop_hudscale", "1", true, false, "", 0.6, 1.2)
local scaleMode = CreateClientConVar("bhop_hudscale_mode", "0", true, false, "", 0, 1)

-----------------------------
-- Steam avatars
-----------------------------
function UI:SteamAvatar(parent, steamid64, size)
    local avatar = parent:Add(vgui.GetControlTable("BhopAnimatedAvatar") and "BhopAnimatedAvatar" or "AvatarImage")
    avatar:SetSize(size, size)
    avatar:SetMouseInputEnabled(false)
    avatar:SetSteamID(steamid64, 184)
    return avatar
end

-----------------------------
-- HUD Scale
-----------------------------
function UI:Scale(size)
    if scaleMode:GetBool() then 
        return size * (ScrH() / 1440)
    end

    return size * scale:GetFloat()
end

function UI:ScaleFont(size)
    if scaleMode:GetBool() then 
        return size * (ScrH() / 1440)
    end

    return size * scale:GetFloat()
end

function UI:ScaleFontWeight(size)
    if scaleMode:GetBool() then 
        return size * (ScrH() / 50)
    end

    return size * scale:GetFloat()
end

-----------------------------
-- HUD Fonts
-----------------------------
local function CreateFonts()
	CreateFont("HUDTimerMed", {size = UI:ScaleFont(20), weight = UI:ScaleFontWeight(4000), font = "Trebuchet24"})
	CreateFont("HUDTimerMedThick", {size = UI:ScaleFont(22), weight = UI:ScaleFontWeight(4000), font = "Trebuchet24"})
	CreateFont("HUDTimerBig", {size = UI:ScaleFont(28), weight = UI:ScaleFontWeight(400), font = "Trebuchet24"})
	CreateFont("HUDTimerUltraBig", {size = UI:ScaleFont(48), weight = UI:ScaleFontWeight(4000), font = "Trebuchet24"})
	CreateFont("HUDTimerKindaUltraBig", {size = UI:ScaleFont(28), weight = UI:ScaleFontWeight(4000), font = "Trebuchet24"})
	CreateFont("HUDTimerDiff", {size = UI:ScaleFont(18), weight = UI:ScaleFontWeight(4000), font = "Trebuchet24"})

	CreateFont("HUDHeaderBig", {size = UI:ScaleFont(44), font = "Coolvetica"})
	CreateFont("HUDHeader", {size = UI:ScaleFont(30), font = "Coolvetica"})
	CreateFont("HUDTitle", {size = UI:ScaleFont(24), font = "Coolvetica"})
	CreateFont("HUDTitleSmall", {size = UI:ScaleFont(20), font = "Coolvetica"}) 

	CreateFont("HUDFont", {size = UI:ScaleFont(22), weight = UI:ScaleFontWeight(800), font = "Tahoma"})
	CreateFont("HUDFont2", {size = UI:ScaleFont(20), weight = UI:ScaleFontWeight(800), font = "Tahoma"})

	CreateFont("HUDFontSmall", {size = UI:ScaleFont(14), weight = UI:ScaleFontWeight(800), font = "Tahoma"})
	CreateFont("HUDLabelSmall", {size = UI:ScaleFont(12), weight = UI:ScaleFontWeight(800), font = "Tahoma"})
	CreateFont("HUDLabelMed", {size = UI:ScaleFont(15), weight = UI:ScaleFontWeight(550), font = "Verdana"})
	CreateFont("HUDLabel", {size = UI:ScaleFont(17), weight = UI:ScaleFontWeight(550), font = "Verdana"})

	CreateFont("HUDSpecial", {size = UI:ScaleFont(17), weight = UI:ScaleFontWeight(550), font = "Verdana", italic = true})
	CreateFont("HUDSpeed", {size = UI:ScaleFont(16), weight = UI:ScaleFontWeight(800), font = "Tahoma"})
	CreateFont("HUDTimer", {size = UI:ScaleFont(17), weight = UI:ScaleFontWeight(800), font = "Trebuchet24"})
	CreateFont("HUDMessage", {size = UI:ScaleFont(30), weight = UI:ScaleFontWeight(800), font = "Verdana"})
	CreateFont("HUDCounter", {size = UI:ScaleFont(144), weight = UI:ScaleFontWeight(800), font = "Coolvetica"})

	CreateFont("HUDcsstop", {size = UI:ScaleFont(32), weight = UI:ScaleFontWeight(800), antialias = true, bold = true, font = "DermaDefaultBold"})
	CreateFont("HUDcss", {size = UI:ScaleFont(21), weight = UI:ScaleFontWeight(800), bold = false, font = "DermaDefaultBold"})

	-----------------------------
	-- Numbered UI
	-----------------------------
	CreateFont("hud.numberedui.css1", {font = "Roboto", size = UI:ScaleFont(19), weight = UI:ScaleFontWeight(500), antialias = true})
	CreateFont("hud.numberedui.css2", {font = "Roboto", size = UI:ScaleFont(18), weight = UI:ScaleFontWeight(500), antialias = true})
	CreateFont("hud.numberedui.kawaii1", {font = "Verdana", size = UI:ScaleFont(15), weight = UI:ScaleFontWeight(500), antialias = true})

	-----------------------------
	-- Scoreboard
	-----------------------------
	CreateFont("hud.subinfo", {font = "Tahoma", size = UI:ScaleFont(12), weight = UI:ScaleFontWeight(300), antialias = true})

	-----------------------------
	-- Zone Editor
	-----------------------------
	CreateFont("hud.zedit.title", {font = "Roboto", size = UI:ScaleFont(28), weight = 0, antialias = true, italic = false})
	CreateFont("hud.zedit", {font = "Roboto", size = UI:ScaleFont(19), weight = 0, antialias = true, italic = false})

	-----------------------------
	-- Generic
	-----------------------------
	CreateFont("hud.smalltext", {font = "Roboto", size = UI:ScaleFont(14), weight = 0, antialias = true})
	CreateFont("hud.subtitle", {font = "Roboto", size = UI:ScaleFont(18), weight = 0, antialias = true, italic = false})
	CreateFont("hud.subtitleverdana", {font = "Verdana", size = UI:ScaleFont(14), weight = 0, antialias = true, italic = false})
	CreateFont("hud.subinfo2", {font = "Roboto", size = UI:ScaleFont(10), weight = 0, antialias = true})
	CreateFont("hud.subinfo", {font = "Roboto", size = UI:ScaleFont(12), weight = UI:ScaleFontWeight(300), antialias = true})
	CreateFont("hud.simplefont", {font = "Roboto", size = UI:ScaleFont(21), weight = UI:ScaleFontWeight(900), antialias = true})
	CreateFont("hud.simplefontsmall", {font = "Roboto", size = UI:ScaleFont(20), weight = UI:ScaleFontWeight(900), antialias = true})

	-----------------------------
	-- Fonts
	-----------------------------
	CreateFont("hud.title", {font = "coolvetica", size = UI:ScaleFont(20), weight = UI:ScaleFontWeight(100), antialias = true})
	CreateFont("hud.title2.1", {font = "Verdana", size = UI:ScaleFont(14), weight = 0, antialias = true})
	CreateFont("hud.smalltext", {font = "Roboto", size = UI:ScaleFont(14), weight = 0, antialias = true})
	CreateFont("ascii.font", {font = "", size = UI:ScaleFont(9), weight = 0, antialias = true})
	CreateFont("hud.title2", {font = "Roboto", size = UI:ScaleFont(16), weight = 0, antialias = true})
	CreateFont("hud.credits", {font = "Tahoma", size = UI:ScaleFont(12), weight = UI:ScaleFontWeight(100), antialias = true})
	CreateFont("zedit.cam", {font = "Roboto", size = UI:ScaleFont(100), weight = UI:ScaleFontWeight(300), antialias = true})

	CreateFont("ui.mainmenu.close", {size = UI:ScaleFont(20), weight = UI:ScaleFontWeight(1000), font = "Verdana"})
	CreateFont("ui.mainmenu.button", {size = UI:ScaleFont(18), weight = UI:ScaleFontWeight(500), font = "Roboto"})
	CreateFont("ui.mainmenu.button-bold", {size = UI:ScaleFont(18), weight = UI:ScaleFontWeight(600), font = "Roboto"})
	CreateFont("ui.mainmenu.button2", {size = UI:ScaleFont(19), weight = UI:ScaleFontWeight(500), font = "Roboto"})
	CreateFont("ui.mainmenu.desc", {size = UI:ScaleFont(17), weight = UI:ScaleFontWeight(500), font = "Roboto", additive = true})
	CreateFont("ui.mainmenu.title", {size = UI:ScaleFont(20), weight = UI:ScaleFontWeight(500), font = "Roboto"})
	CreateFont("ui.mainmenu.title2", {size = UI:ScaleFont(20), weight = UI:ScaleFontWeight(500), font = "Roboto"})

	-----------------------------
	-- MMod
	-----------------------------
	CreateFont("hud.mmod", {font = "MomIcons", size = UI:ScaleFont(27), weight = UI:ScaleFontWeight(4000), antialias = true, shadow = true})
	CreateFont("hud.mmodtext", {size = UI:ScaleFont(23), weight = UI:ScaleFontWeight(4000), font = "Trebuchet24", shadow = true})
end

CreateFonts()

local function UpdateScale()
	CreateFonts()

	if IsValid(UI.ActiveNumberedUIPanel) then
		UI.ActiveNumberedUIPanel:UpdateScale()
	end

	if IsValid(UI.mainmenu) then
		UI.mainmenu.refreshscale = true
	end
end

hook.Add("OnScreenSizeChanged", "CreateFonts", UpdateScale)
cvars.AddChangeCallback("bhop_hudscale", UpdateScale, "CreateFonts1")
cvars.AddChangeCallback("bhop_hudscale_mode", UpdateScale, "CreateFonts2")

--[[-------------------------------------------------------------------------

	Numbered UI Panel
	This is the panel with numbers (1-7) to chose through.

	Usage:
		Defining:
 			panel_obj = UI:NumberedUIPanel(String title, Table options)

	 		options (example):
	 			Argument 1 (table):
	 				"name": "Name that will be displayed"
	 				"function": function()
	 								print("Foo bar")
	 							end
	 				"bool": true (default value)
	 				"customBool": {"Yay", "Nah"} (true/false of bool set above ^)
					"hold": true (repeat once per tick after the initial hold delay)

	Sub Functions
		NumberedUIPanel:UpdateTitle(String title) -> Updates the title of any given panel.
		NumberedUIPanel:UpdateOption(Int id, String name=nil, Color color=nil, Function func=nil) -> Updates an option, set value to nil to keep a part of an option the same.
		NumberedUIPanel:OnThink() -> Called when ever 'Think' is called, overwrite to use.
		NumberedUIPanel:SelectOption(Int optionId) -> Selects the option just as if a player was to.
		NumberedUIPanel:UpdateOptionBool(Int optionId) -> Reverses the state of the bool set to the optionId (true to false, false to true)
		NumberedUIPanel:SetCustomDelay(Float delay) -> Sets the checkpoint hold threshold. (default = 0.2 seconds)
		NumberedUIPanel:Exit() -> Exits the numbered ui panel.
		NumberedUIPanel:ForceNextPrevious() -> Forces UI Panel to have a next and previous button without the need of 7 options.
		NumberedUIPanel:UpdateLongestOption() -> Updates panel width to the longest options width, always call this when updating options.
		NumberedUIPanel:OnNext() -> Called when the 'next' button is called, overwrite to use.

---------------------------------------------------------------------------]]
function UI:NumberedUIPanel(title, ...)
    local options = {...}
    local maxRows = 7

    -- if first vararg is a number, treat it as maxRows
    if type(options[1]) == "number" then
        maxRows = options[1]
        table.remove(options, 1)
    end

    local pan = vgui.Create("DPanel")

    -- Page options
    pan.rowsPerPage = maxRows
    pan.hasPages = #options > maxRows
    pan.page = 1

    local width = UI:Scale(200)
    local height = UI:Scale(75) + ((pan.hasPages and maxRows+2 or #options) * UI:Scale(20))
    pan.trueHeight = height
    pan:SetSize(width, height)
    pan:SetPos(UI:Scale(20), (ScrH() / 2) - (height / 2))

	pan.title = title
	pan.options = options

	-- Our theme
	local theme, id = Theme:GetPreference("NumberedUI")
	pan.themec = theme["Colours"]
	pan.themet = theme["Toggles"]
	pan.themeid = id

	-- Remove other numbered panel if open
	if IsValid(self.ActiveNumberedUIPanel) then
		self.ActiveNumberedUIPanel:Exit()
	end

	-- Check if there's a toggleable boolean in the options, and if there is set a prefix.
	for index, option in pairs(pan.options) do
		if (option.bool ~= nil) then
			local o1 = option.customBool and option.customBool[1] or "ON"
			local o2 = option.customBool and option.customBool[2] or "OFF"
			option.defname = option.name
			option.name = option.name .. ": " .. (option.bool and o1 or o2) .. " "
		end
	end

	-- Paint the panel
	-- Todo: Themes, the style should be changeable
	pan.Paint = function(self, width, height)
		-- Our theme
		local theme, id = Theme:GetPreference("NumberedUI")
		self.themec = theme["Colours"]
		self.themet = theme["Toggles"]
		if self.themeid ~= id then
			self.themeid = id
			self:UpdateLongestOption()
			width = self:GetWide()
		end

		-- Options we gotta print
		local start = 1 + ((self.page - 1) * self.rowsPerPage)
		local finish = ((self.page - 1) * self.rowsPerPage) + self.rowsPerPage

		-- Counter Strike: Source 
		if self.themeid == "nui.css" then 
			-- Colours
			local base = self.themec["Primary Colour"]
			local title = self.themec["Title Colour"]
			local text = self.themec["Text Colour"]

			-- Print the box
			draw.RoundedBox(UI:Scale(16), 0, 0, width, height, base)

			-- Title
			DrawText(self.title, "hud.numberedui.css1", UI:Scale(10), UI:Scale(15), title, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Options
			local i = 1
			for index = start, finish do 
				-- No option
				if not self.options[index] then break end 

				local option = self.options[index]
				DrawText(i .. ". " .. option.name, "hud.numberedui.css2", UI:Scale(10), UI:Scale(25) + (i * UI:Scale(20)), option.col and option.col or color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				i = i + 1
			end

			-- Index
			local index = self.hasPages and self.rowsPerPage or #self.options

			-- Exit
			DrawText("0. Exit", "hud.numberedui.css2", UI:Scale(10), UI:Scale(35) + ((index + (self.hasPages and 3 or 1)) * UI:Scale(20)), title, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Pages?
			if self.hasPages then 
				DrawText("8. Previous", "hud.numberedui.css2", UI:Scale(10), UI:Scale(35) + ((index + 1) * UI:Scale(20)), title, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				DrawText("9. Next", "hud.numberedui.css2", UI:Scale(10), UI:Scale(35) + ((index + 2) * UI:Scale(20)), title, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		elseif self.themeid == "nui.kawaii" then
			-- Colours
			local base = self.themec["Primary Colour"]
			local base2 = self.themec["Secondary Colour"]
			local text = self.themec["Text Colour"]
			local title = self.themec["Title Colour"]

			-- Box
			surface.SetDrawColor(base)
			surface.DrawRect(0, 0, width, height)

			-- Boom boom boom boom
			surface.SetDrawColor(base2)
			surface.DrawRect(0, 0, width, UI:Scale(30))

			-- Title
			DrawText(self.title, "hud.title", UI:Scale(10), UI:Scale(15), title, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Print options
			local i = 1
			for index = start, finish do 
				-- No option
				if (not self.options[index]) then break end 

				local option = self.options[index]
				DrawText(i .. ". " .. option.name, "hud.numberedui.kawaii1", UI:Scale(10), UI:Scale(25) + (i * UI:Scale(20)), option.col and option.col or text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				i = i + 1
			end

			-- Index
			local index = self.hasPages and self.rowsPerPage or #self.options

			-- Exit
			DrawText("0. Exit", "hud.numberedui.kawaii1", UI:Scale(10), UI:Scale(35) + ((index + (self.hasPages and 3 or 1)) * UI:Scale(20)), text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Pages?
			if self.hasPages then 
				DrawText("8. Previous", "hud.numberedui.kawaii1", UI:Scale(10), UI:Scale(35) + ((index + 1) * UI:Scale(20)), text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				DrawText("9. Next", "hud.numberedui.kawaii1", UI:Scale(10), UI:Scale(35) + ((index + 2) * UI:Scale(20)), text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end
	end

	-- Think
	pan.keylimit = false
	pan.keyStates = {}
	pan.Think = function(self)
		local key = -1
		local pageAddition = (self.page - 1) * self.rowsPerPage
		local lp = LocalPlayer

		-- Build a quick key map for 0-9
		for id = 1, 10 do 
			local pressed = input.IsKeyDown(id)
			local wasPressed = self.keyStates[id]

			-- Detect fresh press (not hold)
			if pressed and not wasPressed then
				key = id - 1
			end

			self.keyStates[id] = pressed
		end

		-- Ignore input while typing or console open
		if (lp and IsValid(lp()) and lp():IsTyping()) or gui.IsConsoleVisible() or gui.IsGameUIVisible() then
			key = -1
		end

		-- Other options and page controls still require a fresh press.
		if key > 0 and key <= 9 then 
			if key == 8 and self.hasPages then 
				if self.page == 1 then 
					self:OnPrevious(self.page == 1)
				else
					self.page = self.page - 1
					self:OnPrevious()
				end

			elseif key == 9 and self.hasPages then 
				local max = math.ceil(#self.options / self.rowsPerPage)
				self.page = self.page == max and self.page or self.page + 1
				self:OnNext(self.page == max)
				self:UpdateLongestOption()

			else
				local opt = self.options[key + pageAddition]
				if opt and opt["function"] then
					if isfunction(opt.hold) then
						opt.hold(key + 1, self)
					else
						opt["function"]()
					end
				end
			end
		elseif key == 0 then 
			self:OnExit()
			self:Exit()
		end

		-- Optional additional think function
		self:OnThink()
	end

	-- Update Title
	function pan:UpdateTitle(title)
		if self.title == title then return end

		self.title = title
		self:UpdateLongestOption()
	end

	-- Update option
	function pan:UpdateOption(optionId, title, colour, f)
		if not self.options[optionId] then return end

		if title then 
			self.options[optionId]["name"] = title
			self:UpdateLongestOption()
		end

		if colour then 
			self.options[optionId]["col"] = colour
		end

		if f then 
			self.options[optionId]["function"] = f
		end
	end

	-- Update option bool
	function pan:UpdateOptionBool(optionId)
		if (not self.options[optionId]) or (self.options[optionId].bool == nil) then return end

		self.options[optionId].bool = (not self.options[optionId].bool)

		-- Name
		local o1 = self.options[optionId].customBool and self.options[optionId].customBool[1] or "ON"
		local o2 = self.options[optionId].customBool and self.options[optionId].customBool[2] or "OFF"
		self.options[optionId].name = self.options[optionId].defname .. ": [" .. (self.options[optionId].bool and o1 or o2) .. "] "
		self:UpdateLongestOption()
	end

	-- On Think
	-- This should just be overwritten if you need to use it.
	function pan:OnThink() end

	-- Exit
	function pan:Exit()
		UI.ActiveNumberedUIPanel = false
		self:Remove()
		pan = nil
	end

	-- On Exit
	function pan:OnExit() end

	-- Select option
	function pan:SelectOption(id)
		self.options[id]["function"]()
	end

	-- Set custom delay
	function pan:SetCustomDelay(delay)
		self.keydelay = delay
	end

	-- Force next/previous
	function pan:ForceNextPrevious(bool)
		self.hasPages = true
		self:UpdateScale()
	end

	-- Revert 
	function pan:RemoveNextPrevious()
		self.hasPages = false 
		self:UpdateScale()
	end

	function pan:UpdateScale()
		local rows = self.hasPages and (self.rowsPerPage + 2) or #self.options
		local height = UI:Scale(75 + rows * 20)
		self.trueHeight = height
		self:SetTall(height)
		self:SetPos(UI:Scale(20), (ScrH() - height) / 2)
		self:UpdateLongestOption()
	end

	-- Update longest option
	function pan:UpdateLongestOption()
		local css = self.themeid == "nui.css"
		local padding = UI:Scale(10)
		local width = UI:Scale(200)

		surface.SetFont(css and "hud.numberedui.css1" or "hud.title")
		local titleWidth = surface.GetTextSize(self.title)
		width = math.max(width, titleWidth + padding * 2)

		surface.SetFont(css and "hud.numberedui.css2" or "hud.numberedui.kawaii1")

		local start = 1 + ((self.page - 1) * self.rowsPerPage)
		local finish = ((self.page - 1) * self.rowsPerPage) + self.rowsPerPage
		for index = start, finish do
			if (not self.options[index]) then 
				break 
			end

			local option = self.options[index]
			local optionWidth = surface.GetTextSize((index - start + 1) .. ". " .. option.name)
			width = math.max(width, optionWidth + padding * 2)
		end

		local footerWidth = surface.GetTextSize("0. Exit")
		if self.hasPages then
			footerWidth = math.max(footerWidth, surface.GetTextSize("8. Previous"), (surface.GetTextSize("9. Next")))
		end
		width = math.max(width, footerWidth + padding * 2)

		if self:GetWide() ~= width then
			self:SetWide(width)
		end
	end

	-- On Next
	-- This should be overwritten if you need to use it
	function pan:OnNext() end 

	function pan:OnPrevious()
		self:UpdateLongestOption()
	end

	pan:UpdateLongestOption()

	-- Set Active Numbered UI Panel
	-- This is important, as if another numbered UI panel was opened, there would be overlap.
	self.ActiveNumberedUIPanel = pan

	-- Return
	return pan
end

-----------------------------
-- Base Panel
-----------------------------
function UI:BasePanel(width, height, x, y, p, shouldntPopup, base)
	local ui = p and vgui.Create(base or "EditablePanel", p) or vgui.Create(base or "EditablePanel")
	ui:SetSize(width, height)

	if not shouldntPopup then 
		ui:MakePopup()
	end 

	-- Center or setpos
	if not x or not y then 
		ui:Center()
	else 
		ui:SetPos(x, y)
	end

	-- Paint
	ui.theme = Theme:GetPreference("UI") 
	ui.themec, ui.themet = ui.theme["Colours"], ui.theme["Toggles"]
	function ui:Paint(width, height)
		-- Update values
		self.theme = Theme:GetPreference("UI") 
		self.themec, self.themet = self.theme["Colours"], self.theme["Toggles"]

		-- Colours
		local primary = self.themec["Primary Colour"]
		local outlines = self.themet["Outlines"]
		local outline_col = self.themec["Outlines Colour"]

		surface.SetDrawColor(UI_PRIMARY)
		surface.DrawRect(0, 0, width, height)

		-- Outlines?
		if outlines then
			surface.SetDrawColor(outline_col)
			surface.DrawOutlinedRect(0, 0, width, height)
		end

		-- Painting custom
		self:CPaint(width, height)
	end

	-- To be overridden 
	function ui:CPaint(width, height) end

	-- Return the UI module
	return ui
end

-----------------------------
-- Draw Banner Bar
-----------------------------
function UI:DrawBanner(panel, title)
	-- Old func
	local _Paint = panel.Paint 

	-- New func
	function panel:Paint(width, height)
		_Paint(self, width, height)

		-- Banner
		surface.SetDrawColor(UI_TRI)
		surface.DrawRect(0, 0, width, UI:Scale(30))

		-- Outlines
		if UI_OUTLINES then 
			surface.SetDrawColor(UI_OUTLINE)
			surface.DrawOutlinedRect(0, 0, width, UI:Scale(30))
		end

		-- Title
		DrawText(title, "hud.title", UI:Scale(10), UI:Scale(6), UI_TEXT2, TEXT_ALIGN_LEFT)
	end
end

-----------------------------
-- Add Inline Banner
-----------------------------
function UI:DrawInlineBanner(x, y, w, h, title)
    -- Background
    surface.SetDrawColor(UI_SECONDARY)
    surface.DrawRect(x, y, w, h)

    -- Outline
    if UI_OUTLINES then
        surface.SetDrawColor(UI_OUTLINE)
        surface.DrawOutlinedRect(x, y, w, h)
    end

    -- Text
    DrawText(title, "ui.mainmenu.title", x + UI:Scale(6), y + h * 0.5, UI_TEXT2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

-----------------------------
-- Add Banner Close Button
-----------------------------
function UI:AddCloseButton(panel)
	-- Old func
	local _Paint = panel.Paint 

	-- New func
	function panel:Paint(width, height)
		_Paint(self, width, height)

		-- Our close button
		DrawText("x", "hud.title", width - UI:Scale(20), UI:Scale(5), UI_TEXT2, TEXT_ALIGN_LEFT)
	end

	-- On exit
	function panel:OnExit()
		gui.EnableScreenClicker(false)
	end

	-- Invis button
	panel._close = panel:Add("DButton")
	panel._close:SetSize(UI:Scale(15), UI:Scale(15))
	panel._close:SetPos(panel:GetWide() - UI:Scale(20), UI:Scale(8))
	panel._close:SetText("")
	panel._close.Paint = function() end
	panel._close.OnMousePressed = function(self)
		panel:OnExit()
		panel:Remove()
		panel = nil 
	end
end

-----------------------------
-- Text Box
-----------------------------
function UI:TextBox(parent, x, y, width, height, outlines, bg)
	-- Text box
	local textbox = parent:Add("DTextEntry")
	textbox.col = UI_TEXT1
	textbox:RequestFocus()
	textbox:SetSize(width, height)

	local xP, yP = parent:GetPos()
	textbox:SetPos(x,y)
	textbox:SetFont("ui.mainmenu.button")

	textbox.placeholder = ""
	textbox.placeholderColor = Color(160, 160, 160)

	-- Paint
	function textbox:Paint(width, height)
		if bg then 
			surface.SetDrawColor(bg)
			surface.DrawRect(0, 0, width, height)
		end

		if outlines then 
			surface.SetDrawColor(UI_TEXT1)
			surface.DrawOutlinedRect(0, 0, width, height)
		end 

		if self:GetText() == "" then 
			DrawText(self.placeholder, "ui.mainmenu.button", UI:Scale(4), height / 2, self.placeholderColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			self:DrawTextEntryText(self.col, Color(30, 130, 255), Color(255, 255, 255))
		end

		self:CPaint(width, height)
	end

	function textbox:SetPlaceholder(txt)
		self.placeholder = txt or ""
	end

	function textbox:SetPlaceholderColor(col)
		self.placeholderColor = col or Color(160, 160, 160)
	end

	function textbox:CPaint() end

	return textbox
end

-----------------------------
--	Label
--	Simple styled text inside UI panels 
-----------------------------
function UI:Label(parent, text, x, y, w, h, font, col, alignX, alignY)
	local lbl = parent:Add("DLabel")
	lbl:SetText("")
	lbl:SetPos(x, y)
	lbl:SetSize(w or UI:Scale(200), h or UI:Scale(20))

	lbl.text = text or "label"
	lbl.font = font or "ui.mainmenu.button"
	lbl.col = col or UI_ACCENT
	lbl.alignX = alignX or TEXT_ALIGN_LEFT
	lbl.alignY = alignY or TEXT_ALIGN_CENTER

	function lbl:Paint(width, height)
		DrawText(self.text, self.font, (self.alignX == TEXT_ALIGN_CENTER and width / 2) or 0, (self.alignY == TEXT_ALIGN_CENTER and height / 2) or 0, self.col, self.alignX, self.alignY)
	end

	return lbl
end

-----------------------------
-- Scrollable Panel
-----------------------------
function UI:ScrollablePanel(parent, x, y, width, height, data, colour)
	-- Scroll
	local ui = parent:Add("DScrollPanel")

	-- Top
	local top = parent:Add("DPanel")
	top:SetPos(x, y)
	top:SetSize(width, UI:Scale(20))

	-- Paint
	function top:Paint(width, height)
		local col = UI_TRI
		local text = UI_TEXT2

		surface.SetDrawColor(col)
		surface.DrawRect(0, height - UI:Scale(2), width, 1)
		surface.DrawRect(0, 0, width, height)

		-- Draw titles
		for k, v in pairs(data[1]) do 
			local align = TEXT_ALIGN_LEFT
			local customPos = data[3] and data[3][k]
			local useCustom = data[5] == true

			if useCustom and customPos then 
				x = (width / data[2]) * customPos
			elseif not useCustom and k == #data[1] and (#data[1] ~= 1) then 
				align = TEXT_ALIGN_RIGHT
				x = width - (ui.scrollbar and UI:Scale(16) or 0) - UI:Scale(20)
			else
				x = (width / data[2]) * (customPos or (k - 1))
			end

			local txt, colr = v, text
			if istable(v) and v[1] and v[2] then 
				txt, colr = v[1], v[2]
			end

			DrawText(txt, "hud.smalltext", UI:Scale(10) + x, UI:Scale(3), colr, align, TEXT_ALIGN_TOP)
		end
	end

	local sortbutts = {}
	local lastsorted = {1, 0}
	local function GetSortValue(value)
		if istable(value) then
			if value.sort ~= nil then return value.sort, true end
			value = value[1] == "name" and UTIL:GetPlayerName(value[2]) or value[1]
		end

		local numeric = tonumber(value)
		if numeric then
			return numeric, true
		end

		return string.lower(tostring(value or "")), false
	end

	for k, v in ipairs(data[1]) do
		sortbutts[k] = top:Add("DButton")
		local spacing = width / data[2]
		local x = spacing * (data[3] and data[3][k] or k - 1)
		if k == #data[1] and k ~= 1 and data[5] ~= true then
			x = width - spacing * 0.8
		end

		sortbutts[k]:SetPos(x - spacing * 0.01, 0)
		sortbutts[k]:SetSize(spacing * 0.8, UI:Scale(20))

		sortbutts[k].Paint = function() end
		sortbutts[k]:SetText("")
		sortbutts[k].OnMousePressed = function()
			if ui.nosort then return end
			-- remove current
			local copied = table.Copy(ui.contents)
			for k, v in pairs(ui.contents) do 
				ui.contents[k]:Remove()
				ui.contents[k] = nil 
			end

			-- sort
			local descending = ui.sortdescending and ui.sortdescending[k] or false
			if lastsorted[1] == k then descending = lastsorted[2] == 0 end
			lastsorted = {k, descending and 1 or 0}

			table.sort(copied, function(a, b)
				local av, an = GetSortValue(a.data[k])
				local bv, bn = GetSortValue(b.data[k])

				if an ~= bn then
					return an
				end

				if descending then
					return av > bv
				end

				return av < bv
			end)

			-- readd
			for k, v in ipairs(copied) do
				UI:MapScrollable(ui, v.data, v.custom, v.onClick)
			end
		end
	end

	-- Set up 
	ui:SetSize(width, height - UI:Scale(21))
	ui:SetPos(x, y + UI:Scale(21))

	function ui:Paint(w, h)
		surface.SetDrawColor(UI_SECONDARY)
		surface.DrawRect(0, 0, w, h)
	end

	-- VBar
	local vbar = ui:GetVBar()
	vbar:SetWide(UI:Scale(16))
	vbar:SetHideButtons(true)

	-- The main bar
	function vbar:Paint(width, height) end
	function vbar.btnUp:Paint(width, height) end
	function vbar.btnDown:Paint(width, height) end

	function vbar.btnGrip:Paint(width, height)
		local col = Color(100, 100, 100)
		surface.SetDrawColor(col)
		surface.DrawRect(1, 0, width - 1, height)
	end

	local old = ui.SetVisible 
	function ui:SetVisible(arg)
		old(self, arg)
		top:SetVisible(arg)
	end 

	-- Return
	return ui, top
end

-----------------------------
-- Scrollable
-----------------------------
function UI:Scrollable(base, height, hoverCol, data, custom)
	-- If base is not valid, don't continue
	if not IsValid(base) then return end 

	-- Also protect parent chain before accessing theme
	local parent = base:GetParent()
	if not IsValid(parent) or not IsValid(parent:GetParent()) then return end 

	-- Safely create contents
	if not base.contents then 
		base.contents = {}
	end

	-- Panel
	local ui = base:Add("DButton")

	if not IsValid(ui) then return end 

	ui:SetPos(0, height * #base.contents)
	ui:SetSize(base:GetWide(), height)
	ui:SetText("")
	ui.data = data
	ui.custom = custom 
	ui.hoverCol = hoverCol
	ui.height = height
	ui.hoverFade = 0 
	ui.fcol = false 

	local initialy = height / 2
	
	-- its so bad 
	if not base:GetParent().themec then 
		base:GetParent().themec = base:GetParent():GetParent().themec
	end

	-- Draw
	function ui:Paint(width, height)
		local accent = UI_ACCENT
		accent = Color(accent.r, accent.g, accent.b, self.hoverFade)

		if ((hoverCol) and (self.isHovered)) or self.fcol then 
			surface.SetDrawColor(self.fcol and self.fcol or accent)
			surface.DrawRect(0, 0, width - (base.scrollbar and UI:Scale(16) or 0), height)
		end 

		-- Draw dat sheet
		local text = UI_TEXT1
		for k, v in pairs(data) do
			local x = (width / #data) * (k - 1)
			if custom then 
				x = (width / custom[1]) * custom[2][k]
			end

			local align = TEXT_ALIGN_LEFT
			if k == #data and (#data ~= 1) then 
				x = width - (base.scrollbar and UI:Scale(16) or 0) - UI:Scale(20)
				align = TEXT_ALIGN_RIGHT
			end 

			-- Map name
			if type(v) == 'table' then 
				if v[1] == 'name' then 
					DrawText(UTIL:GetPlayerName(v[2]), "ui.mainmenu.button", UI:Scale(10) + x, initialy, text, align, TEXT_ALIGN_CENTER)
				else 
					DrawText(v[1], "ui.mainmenu.button", UI:Scale(10) + x, initialy, v[2], align, TEXT_ALIGN_CENTER)
				end 
			else
				DrawText(v, "ui.mainmenu.button", UI:Scale(10) + x, initialy, text, align, TEXT_ALIGN_CENTER)
			end
		end

		self:CPaint(width, height)
	end

	-- Custom paint
	function ui:CPaint()
	end

	-- Force col
	function ui:SetColor(cust)
		if cust then 
			self.fcol = cust 
		else 
			self.fcol = Color(UI_ACCENT.r, UI_ACCENT.g, UI_ACCENT.b, 75)
		end 
	end 

	-- Rem col 
	function ui:RemoveColor()
		self.fcol = false 
	end 

	-- Think
	function ui:Think()
		if self.isHovered and not self:IsHovered() then 
			self.hoverFade = 0 
		elseif self.isHovered and self.hoverFade < 75 then 
			self.hoverFade = self.hoverFade + 0.75
		end 

		self.isHovered = self:IsHovered()
	end

	-- Insert
	table.insert(base.contents, ui)

	-- Will there be a scrollbar?
	if (#base.contents * height) > base:GetTall() then 
		base.scrollbar = true
	end

	-- Return
	return ui
end

-- Map panel
function UI:MapScrollable(base, data, custom, onClick)
	-- Try make scrollable entry
	local ui = self:Scrollable(base, UI:Scale(40), true, data, custom)

	-- prevent nil panel blow-up
	if not IsValid(ui) then return nil end

	-- On click
	ui.onClick = onClick
	function ui:OnMousePressed()
		if self.onClick then
			self.onClick(self, self.data)
		end
	end

	function ui:SizeToAndAdjustOthers(w, h, t, d, revert)
		local inith = self:GetTall()

		self:SizeTo(w, h, t, 0)
		self.inith = inith 
		
		if not revert then 
			self.adjusted = true 
		end

		local foundSelf = false 
		local movedReverted = false
		for k, v in pairs(base.contents) do 
			if v == self then 
				foundSelf = true 
				continue
			elseif v.adjusted then 
				if not foundSelf then 
					v:SizeTo(w, v.inith, t, d)
				else end
				v.adjusted = false
			end

			if foundSelf then
				local x, y = v:GetPos() 
				v:MoveTo(w, y + h - inith, t, 0)
			end
		end
	end

	return ui
end

-----------------------------
-- Search Box
-----------------------------
function UI:SearchBox(parent, x, y, width, height, outlines, bg, search)
	local box = self:TextBox(parent, x, y, width, height, outlines, bg)
	box:SetFont("hud.title2.1")

	-- Paint 
	function box:CPaint(width, height)
		if not self.changed then 
			local text = parent.themec["Text Colour"]
			DrawText(L("menu_search"), "hud.title2.1", UI:Scale(3), height / 2, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	-- On input
	box:SetUpdateOnType(true)
	function box:OnValueChange(value)
		box.changed = true
		search(value)
	end

	return box
end

-----------------------------
-- Text Input Box
-----------------------------
function UI:TextInputBox(parent, x, y, width, height, outlines, bg, search)
	local box = self:TextBox(parent, x, y, width, height, outlines, bg)
	box:SetFont("hud.title2.1")

	-- Paint
	function box:CPaint(width, height)
		if not self.changed then 
			local text = parent.themec["Text Colour"]
			DrawText("Type...", "hud.title2.1", UI:Scale(3), height / 2, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	box:SetUpdateOnType(true)
	function box:OnValueChange(value)
		box.changed = true
	end

	-- Only fire search when Enter is pressed
	function box:OnEnter()
		local value = self:GetValue()
		if search then 
			search(value)
		end
	end

	return box
end

function UI:DropDown(parent, x, y, w, h, options, selected)
    local combo = BuildDropdown(parent, x, y, w, h, options, selected)

    function combo:OnSelect(id, text, data)
        self.DisplayText = text
    end

    return combo
end

-----------------------------
-- Scrollable UI Panel
-----------------------------
function UI:ScrollableUIPanel(title, desc, search, data, should_search)
	-- Get our base
	local width = UI:Scale(600)
	local height = UI:Scale(510)
	local base = self:BasePanel(width, height)

	-- Draw a banner 
	self:DrawBanner(base, title)

	-- Close button
	self:AddCloseButton(base)

	-- Paint
	function base:CPaint(width, height)
		-- Text colour
		local text = UI_TEXT1

		-- Desc
		DrawText(desc, "hud.title2.1", UI:Scale(10), UI:Scale(50), text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		DrawText(L("menu_sort_titles_hint"), "hud.smalltext", UI:Scale(10), height - UI:Scale(10), text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	-- Add scroll panel
	base.ScrollPanel = self:ScrollablePanel(base, UI:Scale(10), UI:Scale(70), width - UI:Scale(20), height - UI:Scale(90), data)

	-- Search box
	if not should_search then 
		base.SearchBox = UI:SearchBox(base, width - UI:Scale(160), UI:Scale(37), UI:Scale(150), UI:Scale(26), true, false, search)
	end

	-- Exit
	function base:Exit()
		-- yeh
		if base.OnExit then 
			base:OnExit()
		end
		
		base:Remove()
		base = nil
		gui.EnableScreenClicker(false)
	end

	-- Return panel
	return base
end

-----------------------------
-- Simple Input Box
-----------------------------
function UI:SimpleInputBox(title, callback, close)
	local width = UI:Scale(300)
	local height = UI:Scale(115)
	local base = self:BasePanel(width, height)

	self:DrawBanner(base, title)

	if close then 
		self:AddCloseButton(base)
	end

	local b = UI_PRIMARY
	local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
	local box = self:TextBox(base, UI:Scale(10), UI:Scale(40), width - UI:Scale(20), UI:Scale(30), false, col)
	box:SetFont("hud.title2.1")

	-- Button
	local b = base:Add("DButton")
	b:SetPos(UI:Scale(10), UI:Scale(75))
	b:SetSize(width - UI:Scale(20), UI:Scale(30))
	b:SetText("")

	function b:Paint(w,h)
		surface.SetDrawColor(base.themec["Tri Colour"])
		surface.DrawRect(0, 0, w, h)
		DrawText("Confirm", "hud.title2.1", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	function b:OnMousePressed()
		callback(box:GetText())
		base:Remove()
	end

	function base:GetOutput()
		return self.output or false 
	end
	
	return base
end

-----------------------------
-- Build Simple Button
-----------------------------
function UI:BuildSimpleButton(self, name, func, x, y, w, h)
	local butt = self:Add('DButton')
	butt:SetPos(x, y)
	butt:SetSize(w, h)
	butt:SetText("")
	butt.Paint = function(pan, width, height)
		surface.SetDrawColor(pan:IsHovered() and UI_ACCENT or UI_SECONDARY)
		surface.DrawRect(0, 0, width, height)
		DrawText(name, "ui.mainmenu.button", width / 2, height / 2, UI_TEXT1, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	butt.OnMousePressed = function(pan) func() end

	return butt
end

-----------------------------
-- Dialog Box
-----------------------------
function UI:DialogBox(title, answers, yes, no, delay)
	answers = answers or {"Yes", "No"}
	delay = delay or 0.5

	local width = UI:Scale(320)
	local height = UI:Scale(64)
	local base = self:BasePanel(width, height)

	self:DrawBanner(base, title)

	local yesbutt = self:BuildSimpleButton(base, answers[1], function() end, 0, UI:Scale(30), width / 2, UI:Scale(30))
	local nobutt = self:BuildSimpleButton(base, answers[2], function() end, width / 2, UI:Scale(30), width / 2, UI:Scale(30))

	local bar = vgui.Create("DPanel", base)
	bar:SetPos(0, UI:Scale(60))
	bar:SetSize(width, UI:Scale(4))

	local held
	local start
	local progress = 0
	local finished = false

	local function BeginHold(button)
		if finished then return end

		held = button
		start = CurTime()
		progress = 0

		button:MouseCapture(true)
	end

	local function EndHold(button)
		button:MouseCapture(false)

		if held ~= button or finished then return end

		held = nil
		start = nil
		progress = 0
	end

	local function Finish(action)
		if finished then return end

		finished = true
		action()

		base:Remove()
		gui.EnableScreenClicker(false)
	end

	yesbutt.OnMousePressed = function(self, code)
		if code ~= MOUSE_LEFT then return end
		BeginHold(self)
	end

	yesbutt.OnMouseReleased = function(self, code)
		if code ~= MOUSE_LEFT then return end
		EndHold(self)
	end

	nobutt.OnMousePressed = function(self, code)
		if code ~= MOUSE_LEFT then return end
		BeginHold(self)
	end

	nobutt.OnMouseReleased = function(self, code)
		if code ~= MOUSE_LEFT then return end

		EndHold(self)
	end

	bar.Think = function()
		if not held or not start or finished then return end

		local frac = math.Clamp((CurTime() - start) / delay, 0, 1)
		progress = frac ^ 3

		if frac >= 1 then
			if held == yesbutt then
				Finish(yes)
			elseif held == nobutt then
				Finish(no)
			end
		end
	end

	bar.Paint = function(self, w, h)
		surface.SetDrawColor(UI_PRIMARY)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(UI_TEXT1)
		surface.DrawRect(0, 0, w * progress, h)
	end

	return base
end

-----------------------------
-- Number Input
-----------------------------
function UI:NumberInput(parent, x, y, width, height, default, min, max, title, allowDecimals, callback, disable) 
	local entry = parent:Add('DNumberWang')
    entry:SetPos(x, y)
    entry:SetSize(width, height)
    entry:SetFont("ui.mainmenu.button")
	entry:SetTextColor(UI_TEXT1)
	entry:HideWang()

    function entry:Paint(width, height)
        local b = UI_PRIMARY
		local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
        surface.SetDrawColor(col)
        surface.DrawRect(0, 0, width, height, 2)

        surface.SetFont("ui.mainmenu.button")
        local w, h = surface.GetTextSize(self:GetText())

        DrawText(title, "ui.mainmenu.button", w + UI:Scale(6), height / 2, Color(200, 200, 200), UI_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_LEFT)
		self:DrawTextEntryText(UI_TEXT1, Color(30, 130, 255), Color(255, 255, 255))
    end

	entry.min = min 
	entry.max = max 
    entry:SetMin(min)
    entry:SetMax(max)

    if allowDecimals then 
        entry:SetDecimals(3)
	else 
		entry:SetDecimals(0)
	end 

	entry:SetValue(default)

	if not disable then 
		entry:SetUpdateOnType(true)
	else 
		entry:SetUpdateOnType(false)
	end 

	function entry:OnChange()
		local newVal = tonumber(self:GetText())

		if not newVal then return end 

		if self.max and newVal > self.max then
			newVal = self.max 
			self:SetValue(self.max)

		elseif self.min and newVal < self.min then
			newVal = self.min
			self:SetValue(self.min)
		end 

		if callback then
			callback(newVal)
		end
	end
	
	return entry 
end 

-----------------------------
-- Bar Input
-----------------------------
function UI:Bar(parent, x, y, width, height, default, min, max, decimals, callback)
	local bar = parent:Add("DNumSlider")
	bar:SetPos(x, y)
	bar:SetSize(width, height)
	bar.Label:SetVisible(false)
	bar:SetMinMax(min or 0, max or 100)
	bar:SetDecimals(decimals or 2)

	-- DNumSlider formats decimals but does not round its stored value.
	local setValue = bar.SetValue
	function bar:SetValue(value)
		value = tonumber(value)
		if not value or value ~= value then return end

		setValue(self, math.Clamp(math.Round(value, self:GetDecimals()), self:GetMin(), self:GetMax()))
	end

	bar:SetValue(default)
	bar:SetDefaultValue(bar:GetValue())

	local entry = bar:GetTextArea()
	entry:SetWide(UI:Scale(64))
	entry:DockMargin(UI:Scale(8), UI:Scale(4), 0, UI:Scale(4))
	entry:SetFont("ui.mainmenu.button")

	function entry:Paint(w, h)
		local b = UI_PRIMARY
		local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
		draw.RoundedBox(UI:Scale(3), 0, 0, w, h, col)
		self:DrawTextEntryText(UI_TEXT1, UI_ACCENT, UI_TEXT1)
	end

	local function UpdateEntry(self)
		bar:SetValue(self:GetText())
		self:SetText(bar.Scratch:GetTextValue())
	end

	entry.OnEnter = UpdateEntry
	local onLoseFocus = entry.OnLoseFocus
	function entry:OnLoseFocus()
		UpdateEntry(self)
		onLoseFocus(self)
	end

	local slider = bar.Slider
	slider.Knob:SetSize(UI:Scale(14), UI:Scale(14))

	function slider:Paint(w, h)
		local inset = self.Knob:GetWide() / 2
		local length = w - inset * 2
		local height = UI:Scale(6)
		local top = (h - height) / 2

		surface.SetDrawColor(UI_TEXT2)
		surface.DrawRect(inset, top, length, height)
		surface.SetDrawColor(UI_ACCENT)
		surface.DrawRect(inset, top, length * self:GetSlideX(), height)

		local default = bar:GetDefaultValue()
		if default and bar:GetRange() > 0 then
			local fraction = math.Clamp((default - bar:GetMin()) / bar:GetRange(), 0, 1)
			local marker = inset + length * fraction
			surface.SetDrawColor(220, 60, 60)
			surface.DrawRect(marker - UI:Scale(1), h / 2 - UI:Scale(10), math.max(1, UI:Scale(2)), UI:Scale(20))
		end
	end

	function slider.Knob:Paint(w, h)
		draw.RoundedBox(UI:Scale(4), 0, 0, w, h, UI_OUTLINE)
		draw.RoundedBox(UI:Scale(3), 1, 1, w - 2, h - 2, UI_TEXT1)
	end

	local lastValue = bar:GetValue()
	function bar:OnValueChanged(value)
		if value == lastValue then return end
		lastValue = value

		if callback then
			callback(value)
		end
	end

	return bar
end

-----------------------------
-- Text Entry
-----------------------------
function UI:TextEntry(parent, x, y, width, height, default, len, callback)
	local b = UI_PRIMARY
	local col = Color(b.r + 5, b.g + 5, b.b + 5, 255)
	local entry = self:TextBox(parent, x, y, width, height, false, col)

	entry:SetText(default)
	entry:SetUpdateOnType(true)
	function entry:OnValueChange(var)
		if #var > len then 
			var = var:Left(len)
			entry:SetText(var)
		end 

		callback(var)
	end 

	return entry
end 

-----------------------------
-- SteamID Display
-----------------------------
function UI:SteamID(parent, x, y, width, height, default, len, callback)
	local entry = self:TextEntry(parent, x, y, width, height, default, len, callback)

	function entry:OnValueChange(var)
		if #var > len then 
			var = var:Left(len)
			entry:SetText(var)
		end 

		if Admin:ValidSteamID(var:upper()) then 
			self.col = Color(0, 200, 0)
		else 
			self.col = Color(200, 0, 0)
		end

		callback(var)
	end 
	
	return entry 
end 

-----------------------------
-- Check Setting Box
-----------------------------
function UI:CheckBox(parent, x, y, size, default, callback)
	local pan = vgui.Create('DButton', parent)
	pan:SetPos(x, y)
	pan:SetSize(size, size)
	pan:SetText("")
	pan.checked = default 

	function pan:OnMousePressed()
		self.checked = not self.checked
		callback(self.checked)
	end 

	local b = UI_PRIMARY
	local col = Color(b.r + 25, b.g + 25, b.b + 25, 255)
	function pan:Paint(width, height)
		local border = math.max(1, math.Round(UI:Scale(4)))
		surface.SetDrawColor(col)
		surface.DrawOutlinedRect(0, 0, width, height, border)

		surface.SetDrawColor(UI_ACCENT)
		if self.checked then 
			local inset = math.max(1, math.Round(UI:Scale(6)))
			surface.DrawRect(inset, inset, width - inset * 2, height - inset * 2)
		end 
	end 

	return pan
end 

-----------------------------
-- Changelog
-----------------------------
hook.Add("InitPostEntity", "Bhop_Changelog", function()
    if IsValid(lp()) then
        local lastchange = lp():GetPData("Bhop_Changelog2", false)

        if (not lastchange) or (tonumber(lastchange) ~= 7.44) then
            UI:NumberedUIPanel("Change Log",
                {["name"] = "[+] Added !revote command."},
                {["name"] = "[+] Checkpoint reset now asks for confirmation."},
                {["name"] = "[+] Option for showkeys"},
                {["name"] = "[+] Paint menu has been added."},
                {["name"] = "[+] Constant boosterfix added."},
                {["name"] = "[+] JHUD New options added."},
                {["name"] = "[+] Fullbright option has been added."},
                {["name"] = "[+] Crouch stops have been fixed."},
                {["name"] = "[+] SSJ and LJ Leaderboard has been added."},
                {["name"] = "[+] Updated ranking system."},
                {["name"] = "[*] Fixed replay controls."}
            )

            lp():SetPData("Bhop_Changelog2", 7.44)
        end
    end
end)

-----------------------------
-- Checkpoints
-----------------------------
local checkpointKey

local function ReleaseCheckpointKey(teleport)
	local held = checkpointKey
	checkpointKey = nil
	if not held then return end

	if held.holding then
		Movement:ReleaseCheckpointHold(held.request)
	elseif teleport then
		Movement:QueueCheckpointTeleport(held.command)
	end
end

function UI:WatchCheckpointKey(button, panel)
	if checkpointKey and checkpointKey.button == button and checkpointKey.panel == panel then return end

	ReleaseCheckpointKey()

	UI.checkpointRequest = (UI.checkpointRequest or 0) + 1
	checkpointKey = {
		button = button,
		panel = panel,
		command = panel and "tp" or "teleport",
		request = UI.checkpointRequest,
		ready = RealTime() + (panel and panel.keydelay or 0.2)
	}
end

local function IsCheckpointBind(bind)
	if not bind then return false end
	bind = string.lower(input.TranslateAlias(bind) or bind)
	for command in string.gmatch(bind, "[^;]+") do
		command = string.Trim(string.gsub(command, '"', ""))
		if command == "bhop_checkpoint_tele" then return true end
	end
	return false
end

concommand.Add("bhop_checkpoint_tele", function()
	-- Decide tap/hold locally, including function keys and mouse binds.
	if not gui.IsConsoleVisible() and not gui.IsGameUIVisible() then
		for button = 1, BUTTON_CODE_LAST do
			if input.IsButtonDown(button) and IsCheckpointBind(input.LookupKeyBinding(button)) then
				UI:WatchCheckpointKey(button)
				return
			end
		end
	end

	-- Console/script invocations have no held key and teleport immediately.
	ReleaseCheckpointKey()
	Movement:QueueCheckpointTeleport("teleport")
end)

hook.Add("Think", "CheckpointHold", function()
	local held = checkpointKey
	if not held then return end

	local client = LocalPlayer()
	if not IsValid(client) or not client:Alive() or client:GetObserverMode() ~= OBS_MODE_NONE or client:IsTyping() or gui.IsConsoleVisible() or gui.IsGameUIVisible() or not system.HasFocus() or (held.panel and not IsValid(held.panel)) then
		ReleaseCheckpointKey()
		return
	end

	if not input.IsButtonDown(held.button) then
		ReleaseCheckpointKey(true)
	elseif not held.holding and RealTime() >= held.ready then
		held.holding = true
		Movement:QueueCheckpointTeleport(held.command, true, held.request)
	end
end)

local function CP_Callback(id)
	return function()
		ReleaseCheckpointKey()
		if id == "tp" then
			Movement:QueueCheckpointTeleport(id)
		else
			UI:SendCallback("checkpoints", {id})
		end
	end
end

-----------------------------
-- Listener
-----------------------------
UI:AddListener("checkpoints", function(_, data)
	local update = data[1] or false

	-- Late checkpoint updates must not reopen a closed panel.
	if update and update ~= "newpan" and not IsValid(UI.checkpoints) then return end

	-- Update?
	if update and IsValid(UI.checkpoints) then
		if update == "angles" then 
			UI.checkpoints:UpdateOptionBool(7)
			return
		end

		if update == "close" then 
			UI.checkpoints:Exit()
			UI.checkpoints = nil 
			UTIL:AddMessage("Server", "You are in segment closed the menu. Type !segment to open the menu.")
			return
		end

		local current = data[2]
		local all = data[3] or nil

		-- no current?
		if (not current) or (not all) or (current == 0) or (all == 0) then 
			UI.checkpoints:UpdateTitle((lp():GetNWBool("segmented", false) and "Segments" or "Checkpoints"))
			return
		end

		UI.checkpoints:UpdateTitle((lp():GetNWBool("segmented", false) and "Segment: " or "Checkpoint: ") .. current .. " / " .. all)
	elseif not IsValid(UI.checkpoints) then
		local options = {{["name"] = "Save checkpoint", ["function"] = CP_Callback("save")},
			{["name"] = "Teleport to checkpoint", ["function"] = CP_Callback("tp"), hold = function(button, panel) UI:WatchCheckpointKey(button, panel) end},
			{["name"] = "Next checkpoint", ["function"] = CP_Callback("next")},
			{["name"] = "Previous checkpoint", ["function"] = CP_Callback("prev")},
			{["name"] = "Delete checkpoint", ["function"] = CP_Callback("del")},
			{["name"] = "Reset checkpoints", ["function"] = CP_Callback("reset")},
			{["name"] = "Use Angles", ["function"] = CP_Callback("angles"), ["bool"] = true}}

		if lp().mode < 0 then options[7] = nil end

		local title = (lp().mode < 0 and "Segments" or "Checkpoints")
		if update == "newpan" then 
			local current = data[2]
			local all = data[3] or nil

			if all then 
				title = (lp().mode < 0 and "Segment: " or "Checkpoint: ") .. current .. " / " .. all
			end
		end

		UI.checkpoints = UI:NumberedUIPanel(title, unpack(options))
	end
end)

-----------------------------
-- New Maps
-----------------------------
UI:AddListener("newmaps", function(_, data)
	local mapList = data[1]
    local count = #mapList

    if not istable(mapList) or count == 0 then 
        UI.ListNewMaps = UI:NumberedUIPanel("New Maps (" .. total .. " total)", {
            ["name"] = "No new maps found",
            ["function"] = function() end
        })
        UI.NewMaps:ForceNextPrevious(false)
        return
    end

    local options = {}
	for i, entry in ipairs(mapList) do 
		options[i] = {
			["name"] = string.format("%s - %s", entry.map, os.date("%d %B %Y", entry.time or 0), entry.tier or 0),
			["function"] = function()
				UTIL:AddMessage("Server", UTIL.Colour["Server"], entry.map, color_white, " was added on ", os.date("%d %B %Y", entry.time or 0))
				lp():ConCommand("say !nominate " .. entry.map)
			end
		}
	end

    UI.NewMaps = UI:NumberedUIPanel("New Maps", unpack(options))
    UI.NewMaps:ForceNextPrevious(false)
end)

local ResetConfirmPanel
local confirmButtons = {}
local confirmCommands = {
    r = "restart", restart = "restart", respawn = "restart",
    main = "restart", normal = "restart", n = "restart",
    b = "restart", bonus = "restart", b1 = "restart", bonus1 = "restart",
    b2 = "restart", bonus2 = "restart", b3 = "restart", bonus3 = "restart",
    noclip = "noclip", freeroam = "noclip", clip = "noclip", wallhack = "noclip",
    spectate = "spectate", spec = "spectate", watch = "spectate", view = "spectate"
}
local confirmTitles = {
    restart = "reset_confirm_title", noclip = "noclip_confirm_title", spectate = "spectate_confirm_title"
}

local function GetConfirmBind(bind)
    if not bind then return end

    bind = string.lower(input.TranslateAlias(bind) or bind)
    for command in string.gmatch(bind, "[^;]+") do
        command = string.Trim(string.gsub(command, '"', ""))
        local console = string.match(command, "^(%S+)")
        if console == "bhop_restart" then return "restart" end
        if console == "noclip" or console == "spectate" then return console end

        local name = string.match(command, "^say%s+[!/.](%S+)") or string.match(command, "^say_team%s+[!/.](%S+)")
        if confirmCommands[name] then return confirmCommands[name] end
    end
end

hook.Add("PlayerBindPress", "RestartConfirm", function(client, bind, pressed, button)
    if not pressed then return end

    local action = GetConfirmBind(bind)
    if action then confirmButtons[action] = button end
end)

-----------------------------
-- Reset Confirm
-----------------------------
function UI:DrawResetConfirm(ready, action)
    action = action or "restart"
    if not confirmTitles[action] then return end

    if IsValid(ResetConfirmPanel) then
        ResetConfirmPanel:Remove()
    end

    local button = confirmButtons[action]
    if not button or not input.IsButtonDown(button) or GetConfirmBind(input.LookupKeyBinding(button)) ~= action then
        button = nil
        -- Function keys do not trigger PlayerBindPress; inspect held binds too.
        for code = 1, BUTTON_CODE_LAST do
            if input.IsButtonDown(code) and GetConfirmBind(input.LookupKeyBinding(code)) == action then
                button = code
                break
            end
        end
    end

    if not button then
        NETWORK:StartNetworkMessage(false, "resetConfirm", false, ready, action)
        UTIL:AddMessage("Timer", L("command_" .. action .. "_hold"))
        return
    end

    local panel = vgui.Create("DPanel")
    ResetConfirmPanel = panel
    local size = math.Round(self:Scale(76))
    panel:SetSize(size, size)
    panel:Center()
    panel:SetMouseInputEnabled(false)
    panel:SetKeyboardInputEnabled(false)

    local start = CurTime()
    local progress = 0
    local radius = size / 2
    local inner = radius - self:Scale(2)
    local circle, outline, triangles = {}, {}, {}
    local centre = {x = radius, y = radius}
    for i = 0, 64 do
        local angle = i / 64 * math.pi * 2 - math.pi / 2
        local x, y = math.cos(angle), math.sin(angle)
        circle[i + 1] = {x = radius + x * inner, y = radius + y * inner}
        outline[i + 1] = {x = radius + x * radius, y = radius + y * radius}
        if i > 0 then triangles[i] = {centre, circle[i], circle[i + 1]} end
    end

    local tip = {x = 0, y = 0}
    local partial = {centre, circle[1], tip}

    function panel:Think()
        if not input.IsButtonDown(button) or gui.IsGameUIVisible() or gui.IsConsoleVisible() then
            NETWORK:StartNetworkMessage(false, "resetConfirm", false, ready, action)
            self:Remove()
            return
        end

        local frac = math.Clamp((CurTime() - start) / 2, 0, 1)
        progress = frac ^ 3

        if frac >= 1 then
            NETWORK:StartNetworkMessage(false, "resetConfirm", true, ready, action)
            self:Remove()
        end
    end

    function panel:Paint(w, h)
        draw.NoTexture()
        surface.SetDrawColor(235, 235, 235)
        surface.DrawPoly(outline)
        surface.SetDrawColor(42, 42, 42, 240)
        surface.DrawPoly(circle)

        surface.SetDrawColor(155, 20, 20, 245)
        local count = math.floor(progress * 64)
        for i = 1, count do surface.DrawPoly(triangles[i]) end

        if count < 64 then
            local angle = progress * math.pi * 2 - math.pi / 2
            tip.x, tip.y = radius + math.cos(angle) * inner, radius + math.sin(angle) * inner
            partial[2] = circle[count + 1]
            surface.DrawPoly(partial)
        end

        DrawText(L(confirmTitles[action]), "HUDTimerBig", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

NETWORK:GetNetworkMessage("resetConfirm", function(_, data)
    local active = data[1]
    if active then
        UI:DrawResetConfirm(data[2], data[3])
    elseif IsValid(ResetConfirmPanel) then
        ResetConfirmPanel:Remove()
    end
end)