local themeLabels = {
    ["Primary Colour"] = "menu_theme_primary",
    ["Secondary Colour"] = "menu_theme_secondary",
    ["Tri Colour"] = "menu_theme_tri",
    ["Accent Colour"] = "menu_theme_accent",
    ["Text Colour"] = "menu_theme_text",
    ["Text Colour 2"] = "menu_theme_text_two",
    ["Text Colour #2"] = "menu_theme_text_two_hash",
    ["Outlines"] = "menu_theme_outlines",
    ["Outlines Colour"] = "menu_theme_outlines_colour",
    ["Outlines Colour 2"] = "menu_theme_outlines_colour_two",
    ["Draw Background"] = "menu_theme_background",
    ["Box Colour"] = "menu_theme_box",
    ["Speed Negative"] = "menu_theme_speed_negative",
    ["Speed Positive"] = "menu_theme_speed_positive",
    ["Strafe HUD"] = "menu_theme_strafe_hud",
    ["Timer"] = "menu_theme_timer",
    ["Zone Status"] = "menu_theme_zone_status",
    ["Style"] = "menu_theme_style",
    ["Stage"] = "menu_theme_stage",
    ["Spectator HUD"] = "menu_theme_spectator_hud",
    ["Top Left"] = "menu_theme_top_left",
    ["Bottom Left"] = "menu_theme_bottom_left",
    ["Bottom Right"] = "menu_theme_bottom_right",
    ["Start Zone"] = "menu_theme_zone_start",
    ["End Zone"] = "menu_theme_zone_end",
    ["Bonus Start"] = "menu_theme_bonus_start",
    ["Bonus End"] = "menu_theme_bonus_end",
}

local simpleToggles = {
	"Timer", "Zone Status", "Style", "Stage", "Spectator HUD",
	"Top Left", "Bottom Left", "Bottom Right"
}

function CreateHUDMenu(pan)
	-- Needed
	function pan:Reset()
		pan.preset.dd:Remove()
		pan.preset:Remove()

		if IsValid(pan.tmp) then
			pan.tmp:Remove()
		end
	end

	-- which hud to be selected
	local ops = Settings:GetOptions('selected.hud')
	local current = Settings:GetValue('selected.hud')
	local yeboi = {}
	for k, v in pairs(ops) do 
		if (v == current) then 
			current = k 
		end
		yeboi[k] = {Theme:Translate(v), v}
	end

	-- Make the setting
	local selectedhud = BuildSetting(pan, UI:Scale(2), UI:Scale(46), L("menu_selected_hud"), L("menu_selected_hud_desc"), 'dd', yeboi, current)

	-- Toggles
	local showhud = BuildSetting(pan, UI:Scale(2), 0, L("menu_show_hud"), L("menu_show_hud_desc"))
	showhud:SetTall(UI:Scale(38))
	UI:CheckBox(showhud, showhud:GetWide() - UI:Scale(38), 0, UI:Scale(38), GetConVar("bhop_hud"):GetBool(), function(value)
		RunConsoleCommand("bhop_hud", value and "1" or "0")
		local phrase = value and "settings_enabled" or "settings_disabled"
		UTIL:AddMessage(L("settings"), unpack(LANG:Chat(phrase, nil, {setting = L("menu_show_hud")}, {highlight = UI_ACCENT})))
	end)

	-- Changing HUD 
	function selectedhud.dd:OnSelect(index, value, data)
		Settings:SetValue('selected.hud', data)
		pan:Reset()
		pan:BuildOptionsOffHUD()
	end

	-- Presets 
	function pan:BuildOptionsOffHUD()
		local current = Settings:GetValue('selected.hud')
		local theme = Theme:Get(current)
		local selected = Theme:GetOptions(current)
		local presets, selectedIndex = {}, 1
		for name, preset in pairs(theme) do
			if preset.Colours then
				table.insert(presets, {name, name})
				if name == selected then selectedIndex = #presets end
			end
		end
		local bases = table.Copy(presets)
		table.insert(presets, {L("menu_add_new"), 'new'})

		-- Preset
		pan.preset = BuildSetting(pan, UI:Scale(2), UI:Scale(100), L("menu_theme_preset"), L("menu_hud_preset_desc"), 'dd', presets, selectedIndex)

		-- Changing HUD 
		function pan.preset.dd:OnSelect(index, value, data)
			if IsValid(pan.tmp) then
				pan.tmp:Remove()
			end

			if (data == 'new') then 
				pan.tmp = UI.mainmenu.BASE:Add('EditablePanel')
				pan.tmp:SetSize(UI:Scale(400), UI:Scale(260))
				pan.tmp:Center()
				pan.tmp.themec = UI.mainmenu.themec
				pan.tmp.themet = UI.mainmenu.themet

				function pan.tmp:Paint(width, height)
					surface.SetDrawColor(UI.mainmenu.themec['Secondary Colour'])
					surface.DrawRect(0, 0, width, height)
					draw.SimpleText(L("menu_preset_name"), 'ui.mainmenu.button', 10, UI:Scale(40), UI.mainmenu.themec['Text Colour'])
					draw.SimpleText(L("menu_preset_base"), 'ui.mainmenu.button', 10, UI:Scale(100), UI.mainmenu.themec['Text Colour'])
				end

				UI:DrawBanner(pan.tmp, L("menu_add_preset"))
				local col = UI.mainmenu.themec['Primary Colour']
				col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

				-- preset name 
				local name = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, col)
				name:SetFont('ui.mainmenu.button')
				name:SetTextColor(UI.mainmenu.themec['Text Colour 2'])

				-- base 
				local base = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), bases, selectedIndex)

				-- Continue 
				BuildSleekButton(pan.tmp, 10, UI:Scale(180), UI:Scale(380), UI:Scale(30), L("menu_create_preset"), function()
					local preset = string.Trim(name:GetValue())
					if preset == "" or preset == "new" or theme[preset] then
						name:SetText("")
						name:SetPlaceholder(L("menu_preset_unique_name"))
						name:RequestFocus()
						return
					end

					local _, basePreset = base:GetSelected()
					local build = Theme:GetPreference('HUD', basePreset)
					Theme:BuildNew('HUD', preset, current, basePreset, build)
					pan:Reset()
					pan:BuildOptionsOffHUD()
				end)

				BuildSleekButton(pan.tmp, 10, UI:Scale(220), UI:Scale(380), UI:Scale(30), L("menu_cancel"), function()
					pan:Reset()
					pan:BuildOptionsOffHUD()
				end)
				return
			end

			selectedIndex = index
			Settings:SetValue('preference.' .. current, data)
			pan:UpdateSettingsPanel()
		end

		-- Update 
		function pan:UpdateSettingsPanel()
			if IsValid(pan.settings) then
				pan.settings:Remove()
			end

			local theme = Theme:GetPreference('HUD')
			if not theme.isCustom then return end

			local hudid = Settings:GetValue("selected.hud")
			local preset = Settings:GetValue("preference." .. hudid)

			pan.settings = pan:Add('DPanel')
			pan.settings:SetPos(UI:Scale(2), UI:Scale(150))
			pan.settings:SetWide(pan:GetWide() - UI:Scale(4))

			BuildSleekButton(pan.settings, 0, 0, pan.settings:GetWide(), UI:Scale(30), L("menu_delete_preset"), function()
				local themeData = Settings:GetValue(hudid)
				if not themeData or not themeData.options[preset] then return end

				if not themeData.options[preset].isCustom then 
					return 
				end

				Theme:DeletePreset(hudid, preset)
				pan:Reset()
				pan:BuildOptionsOffHUD()
			end)

			local simple = hudid == "hud.simple"
			local colourY = UI:Scale(46)
			local y = simple and colourY or colourY + UI:Scale(28)
			for k, v in pairs(theme.Colours) do
				local label = L(themeLabels[k] or k)
				local row = BuildSetting(pan.settings, 0, y, label, L("menu_theme_colour_desc", nil, {setting = label}), 'cp', {v}, function(col)
					Theme:UpdateValue(hudid, preset, 'Colours', k, col)
				end)
				y = y + row:GetTall()
			end

			local toggleY
			if next(theme.Toggles) then
				toggleY = y + UI:Scale(4)
				y = toggleY + UI:Scale(28)
				local keys = simple and simpleToggles or table.GetKeys(theme.Toggles)
				for _, k in ipairs(keys) do
					local label = L(themeLabels[k] or k)
					local row = BuildSetting(pan.settings, 0, y, label, L("menu_theme_toggle_desc", nil, {setting = label}), 'tg', theme.Toggles[k])
					row.tg.OnMousePressed = function(self)
						self.togglestate = not self.togglestate
						Theme:UpdateValue(hudid, preset, "Toggles", k, self.togglestate)
					end
					y = y + row:GetTall()
				end
			end

			pan.settings:SetTall(y)
			pan.settings.Paint = function()
				if not simple then
					draw.SimpleText(L("menu_colour_selection"), "ui.mainmenu.title2", 0, colourY, UI_TEXT1, TEXT_ALIGN_LEFT)
				end
				if toggleY then
					draw.SimpleText(L("menu_toggle_selection"), "ui.mainmenu.title2", 0, toggleY, UI_TEXT1, TEXT_ALIGN_LEFT)
				end
			end
		end
		pan:UpdateSettingsPanel()
	end

	pan:BuildOptionsOffHUD()
	function pan:Paint(width, height)
	end
end

-- NEW
function CreateNUMUIMenu(pan)
	-- Needed
	function pan:Reset()
		pan.preset.dd:Remove()
		pan.preset:Remove()

		if pan.tmp then 
			pan.tmp:Remove()
		end
	end

	-- which hud to be selected
	local ops = Settings:GetOptions("selected.nui")
	local current = Settings:GetValue("selected.nui")
	local yeboi = {}
	for k, v in pairs(ops) do 
		if (v == current) then 
			current = k 
		end
		yeboi[k] = {Theme:Translate(v), v}
	end

	-- Make the setting
	local selectedhud = BuildSetting(pan, UI:Scale(2), 0, L("menu_selected_numbered"), L("menu_selected_numbered_desc"), 'dd', yeboi, current)

	-- Changing HUD 
	function selectedhud.dd:OnSelect(index, value, data)
		Settings:SetValue('selected.nui', data)
		pan:Reset()
		pan:BuildOptionsOffHUD()
	end

	-- Presets 
	function pan:BuildOptionsOffHUD()
		local current = Settings:GetValue('selected.nui')
		local theme = Theme:Get(current)
		local prests, a, i = {}, false, 1
		for k, v in pairs(theme) do 
			if v["Colours"] then 
				table.insert(prests, {k, k})
				if (k == Theme:GetOptions(current)) and not a then 
					a = i 
				end
				i = i + 1
			end
		end
		local bases = table.Copy(prests)
		table.insert(prests, {L("menu_add_new"), 'new'})

		-- Preset
		pan.preset = BuildSetting(pan, UI:Scale(2), UI:Scale(46), L("menu_theme_preset"), L("menu_numbered_preset_desc"), 'dd', prests, a)

		-- Changing HUD 
		function pan.preset.dd:OnSelect(index, value, data)
			-- SAFTEY
			if (pan.tmp) then 
				pan.tmp:Remove()
			end

			if (data == 'new') then 
				pan.tmp = UI.mainmenu.BASE:Add('EditablePanel')
				pan.tmp:SetSize(UI:Scale(400), UI:Scale(260))
				pan.tmp:Center()
				pan.tmp.themec = UI.mainmenu.themec
				pan.tmp.themet = UI.mainmenu.themet

				function pan.tmp:Paint(width, height)
					surface.SetDrawColor(UI.mainmenu.themec['Secondary Colour'])
					surface.DrawRect(0, 0, width, height)
					draw.SimpleText(L("menu_preset_name"), 'ui.mainmenu.button', 10, UI:Scale(40), UI.mainmenu.themec['Text Colour'])
					draw.SimpleText(L("menu_preset_base"), 'ui.mainmenu.button', 10, UI:Scale(100), UI.mainmenu.themec['Text Colour'])
				end

				UI:DrawBanner(pan.tmp, L("menu_add_preset"))
				local col = UI.mainmenu.themec['Primary Colour']
				col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

				-- preset name 
				local name = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, col)
				name:SetFont('ui.mainmenu.button')
				name:SetTextColor(UI.mainmenu.themec['Text Colour 2'])

				-- base 
				local base = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), bases)

				local exit = BuildSleekButton(pan.tmp, 10, UI:Scale(220), UI:Scale(380), UI:Scale(30), L("menu_cancel"), function() pan.tmp:Remove() end)
			else 
				Settings:SetValue('preference.'..select(2, selectedhud.dd:GetSelected()), value)
			end

			pan:UpdateSettingsPanel()
		end

		-- Update 
		function pan:UpdateSettingsPanel()
			if pan.settings then 
				pan.settings:Remove()
			end

			local theme = Theme:GetPreference('NumberedUI')
			if not theme.isCustom then return end

			pan.settings = pan:Add('DPanel')
			pan.settings:SetPos(UI:Scale(2), UI:Scale(100))
			pan.settings:SetSize(pan:GetWide() - UI:Scale(4), pan:GetTall() - UI:Scale(100))
			pan.settings.Paint = function()
				draw.SimpleText(L("menu_colour_selection"), "ui.mainmenu.title2", 0, 0, color_white, TEXT_ALIGN_LEFT)
				draw.SimpleText(L("menu_toggle_selection"), "ui.mainmenu.title2", 0, (pan.settinamount or 0) * UI:Scale(30) + (UI:Scale(10) * ((pan.settinamount or 0) - 1)) + UI:Scale(16), color_white, TEXT_ALIGN_LEFT)
			end 

			-- get dem colours boiiiiii
			local i = 1
			local SETTINZ = {}
			for k, v in pairs(theme.Colours) do 
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)), L(themeLabels[k] or k), L("menu_theme_colour_desc", nil, {setting = L(themeLabels[k] or k)}), 'cp', {v}, function(col, self)
					Theme:UpdateValue(select(2, selectedhud.dd:GetSelected()), select(2, pan.preset.dd:GetSelected()), 'Colours', k, col)
				end)
				i = i + 1
			end
			pan.settinamount = i
			for k, v in pairs(theme.Toggles) do 
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)) + UI:Scale(46), L(themeLabels[k] or k), L("menu_theme_toggle_desc", nil, {setting = L(themeLabels[k] or k)}), 'tg', v)
				i = i + 1
			end
		end
		pan:UpdateSettingsPanel()
	end

	pan:BuildOptionsOffHUD()
	function pan:Paint(width, height)
	end
end

-- DOTO: Change able scoreboard preset with each scoreboard/ file
function CreateScoreboardMenu(pan)
	-- Reset previous controls
	function pan:Reset()
		if pan.preset and pan.preset.dd then pan.preset.dd:Remove() end
		if pan.preset then pan.preset:Remove() end
		if pan.tmp then pan.tmp:Remove() end
	end

	-- Fetch all scoreboard types
	local ops = Settings:GetOptions("selected.scoreboard")
	local current = Settings:GetValue("selected.scoreboard")
	local yeboi = {}

	-- Build options list for drop down
	for k, v in pairs(ops) do
		if (v == current) then current = k end
		yeboi[k] = {Theme:Translate(v), v}
	end

	-- Scoreboard style selector
	local selectedhud = BuildSetting(pan, UI:Scale(2), 0, L("menu_selected_scoreboard"), L("menu_selected_scoreboard_desc"), 'dd', yeboi, current)

	function selectedhud.dd:OnSelect(index, value, data)
		Settings:SetValue('selected.scoreboard', data)
		pan:Reset()
		pan:BuildOptionsOffScoreboard()
	end

	-- Build Theme Preset Options
	function pan:BuildOptionsOffScoreboard()
		local current = Settings:GetValue("selected.scoreboard") or "scoreboard.kawaii"
		local themeData = Theme.themes and Theme.themes[current]
		if not themeData or not themeData.options then return end

		local selectedPreset = Settings:GetValue("preference." .. current) or "Default"

		local prests, selectedIndex, i = {}, nil, 1
		for k, v in pairs(themeData.options) do
			if istable(v) and v.Colours then
				table.insert(prests, {k, k})
				if k == selectedPreset then
					selectedIndex = i
				end
				i = i + 1
			end
		end

		local bases = table.Copy(prests)
		table.insert(prests, {L("menu_add_new"), "new"})

		-- Dropdown with presets
		pan.preset = BuildSetting(pan, UI:Scale(2), UI:Scale(46), L("menu_theme_preset"), L("menu_scoreboard_preset_desc"), 'dd', prests, selectedIndex)

		-- Changing HUD 
		function pan.preset.dd:OnSelect(index, value, data)
			-- SAFTEY
			if (pan.tmp) then 
				pan.tmp:Remove()
			end

			if (data == 'new') then 
				pan.tmp = UI.mainmenu.BASE:Add('EditablePanel')
				pan.tmp:SetSize(UI:Scale(400), UI:Scale(260))
				pan.tmp:Center()
				pan.tmp.themec = UI.mainmenu.themec
				pan.tmp.themet = UI.mainmenu.themet

				function pan.tmp:Paint(width, height)
					surface.SetDrawColor(UI.mainmenu.themec['Secondary Colour'])
					surface.DrawRect(0, 0, width, height)
					draw.SimpleText(L("menu_preset_name"), 'ui.mainmenu.button', 10, UI:Scale(40), UI.mainmenu.themec['Text Colour'])
					draw.SimpleText(L("menu_preset_base"), 'ui.mainmenu.button', 10, UI:Scale(100), UI.mainmenu.themec['Text Colour'])
				end

				UI:DrawBanner(pan.tmp, L("menu_add_preset"))
				local col = UI.mainmenu.themec['Primary Colour']
				col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

				local name = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, col)
				-- preset name 
				name:SetFont('ui.mainmenu.button')
				name:SetTextColor(UI.mainmenu.themec['Text Colour 2'])

				-- base 
				local base = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), bases)

				-- Continue 
				local go = BuildSleekButton(pan.tmp, 10, UI:Scale(180), UI:Scale(380), UI:Scale(30), L("menu_create_preset"), function()
					local name = name:GetValue()
					local basePreset = base:GetValue()
					local build = Theme:GetPreference('Scoreboard', basePreset)
					Theme:BuildNew('Scoreboard', name, select(2, selectedhud.dd:GetSelected()), basePreset, build)
					Settings:SetValue('preference.'..select(2, selectedhud.dd:GetSelected()), name)
					pan.preset.dd:AddChoice(name, name)
					pan.preset.dd:ChooseOption(name, #prests + 1)
					pan.tmp:Remove()
				end)
				local exit = BuildSleekButton(pan.tmp, 10, UI:Scale(220), UI:Scale(380), UI:Scale(30), L("menu_cancel"), function() pan.tmp:Remove() end)
			else 
				Settings:SetValue('preference.'..select(2, selectedhud.dd:GetSelected()), value)
			end

			pan:UpdateSettingsPanel()
		end

		-- Live color and toggle panel
		function pan:UpdateSettingsPanel()
			if pan.settings then pan.settings:Remove() end 

			local theme, _ = Theme:GetPreference("Scoreboard")
			if not theme or not theme.Colours then return end
			if not theme.isCustom then return end

			pan.settings = pan:Add("DPanel")
			pan.settings:SetPos(2, UI:Scale(100))
			pan.settings:SetSize(pan:GetWide() - UI:Scale(4), pan:GetTall() - UI:Scale(100))

			pan.settings.Paint = function()
				draw.SimpleText(L("menu_colour_selection"), "ui.mainmenu.title2", 0, 0, color_white)
				draw.SimpleText(L("menu_toggle_selection"), "ui.mainmenu.title2", 0, (pan.settinamount or 0) * UI:Scale(30) + (UI:Scale(10) * ((pan.settinamount or 0) - 1)) + UI:Scale(16), color_white)
			end

			local i = 1
			for k, v in pairs(theme.Colours) do
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)), L(themeLabels[k] or k), L("menu_theme_colour_desc", nil, {setting = L(themeLabels[k] or k)}), "cp", {v}, function(col)
					Theme:UpdateValue(select(2, selectedhud.dd:GetSelected()), select(2, pan.preset.dd:GetSelected()), "Colours", k, col)
				end)
				i = i + 1
			end
			pan.settinamount = i

			for k, v in pairs(theme.Toggles) do
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)) + UI:Scale(46), L(themeLabels[k] or k), L("menu_theme_toggle_desc", nil, {setting = L(themeLabels[k] or k)}), "tg", v)
				i = i + 1
			end
		end

		pan:UpdateSettingsPanel()
	end

	pan:BuildOptionsOffScoreboard()

	-- Leave blank paint for now
	function pan:Paint(w, h) end
end

-- justa...
function CreateMainUIMenu(pan)
	local current = Settings:GetValue("selected.uitheme") or "ui.dark"
	local options = {{ L("menu_dark_theme"), "ui.dark" }, { L("menu_light_theme"), "ui.light" }, { L("menu_clear_theme"), "ui.clear" }}
    local ops = BuildSetting(pan, 0, 0, L("menu_main_theme"), L("menu_main_theme_desc"), "dd", options, currentTheme)

    function ops.dd:OnSelect(index, name, data)
        Settings:SetValue("selected.uitheme", data)
        theme.setTheme(THEME_UI, data)
    end

	function pan:Paint(w, h) end
end

local settings = {
    {"menu_settings_zones_title", "menu_settings_zones_desc", UISETTING_CVAR, {"bhop_zones", "bool"}},
    {"menu_settings_anticheats_title", "menu_settings_anticheats_desc", UISETTING_CVAR, {"bhop_anticheats", "bool"}}
}

function CreateZoneUIMenu(pan)
    -- Reset panels
    function pan:Reset()
        if self.zonePreset and IsValid(self.zonePreset) then self.zonePreset:Remove() end
        if self.zoneSettings and IsValid(self.zoneSettings) then self.zoneSettings:Remove() end
        if self.tmp and IsValid(self.tmp) then self.tmp:Remove() end
    end

    -- Build available zone themes Add new…
    local ops, currentId = {}, theme.selected[THEME_ZONES]
    for id, data in pairs(theme.themes[THEME_ZONES] or {}) do
        table.insert(ops, {data.name, id})
    end
    table.insert(ops, {L("menu_add_new"), "new"})

    -- Get current selection index
    local currentIndex = 1
    for i, v in ipairs(ops) do 
        if v[2] == currentId then
            currentIndex = i
            break
        end
    end

    -- Dropdown for selecting zone theme
    local zoneSelect = BuildSetting(pan, 2, UI:Scale(100), L("menu_zone_theme"), L("menu_zone_theme_desc"), "dd", ops, currentIndex)

	-- Toggles
    pan.zoneSettingsToggles = pan:Add("vgui.settingbase")
    pan.zoneSettingsToggles:SetSize(UI:Scale(750), UI:Scale(2))
    pan.zoneSettingsToggles:SetPos(0, 0)
    pan.zoneSettingsToggles:SetSettings(settings)

	-- Handle dropdown select
	function zoneSelect.dd:OnSelect(index, value, data)
		pan:Reset()

		if data == "new" then 
			-- Panel to create a custom zone preset
			pan.tmp = UI.mainmenu.BASE:Add("EditablePanel")
			pan.tmp:SetSize(UI:Scale(400), UI:Scale(400))
			pan.tmp:Center()
			pan.tmp.themec = UI.mainmenu.themec
			pan.tmp.themet = UI.mainmenu.themet

			function pan.tmp:Paint(w, h)
				surface.SetDrawColor(UI_SECONDARY)
				surface.DrawRect(0, 0, w, h)
				draw.SimpleText(L("menu_preset_name"), "ui.mainmenu.button", 10, UI:Scale(40), UI_TEXT1)
				draw.SimpleText(L("menu_preset_base"), "ui.mainmenu.button", 10, UI:Scale(100), UI_TEXT1)
				draw.SimpleText(L("menu_zone_material"), "ui.mainmenu.button", 10, UI:Scale(160), UI_TEXT1)
				draw.SimpleText(L("menu_zone_thickness"), "ui.mainmenu.button", 10, UI:Scale(220), UI_TEXT1)
			end

			UI:DrawBanner(pan.tmp, L("menu_add_zone_preset"))

			-- Preset name
			local nameEntry = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, UI_PRIMARY)
			nameEntry:SetFont("ui.mainmenu.button")
			nameEntry:SetTextColor(UI_TEXT2)
			nameEntry:SetText(L("menu_custom_zones"))

			-- Build base preset dropdown
			local baseOps = {}
			for id, data in pairs(theme.themes[THEME_ZONES]) do 
				table.insert(baseOps, {data.name, id})
			end

			local baseDropdown = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), baseOps, 1)
			local materialOps = {
				{L("menu_default"), "zone/default"},
				{L("menu_blue_lightning"), "zone/bluelightning"},
				{L("menu_velocity"), "zone/velocity"}
			}

			local widthOps = { {L("menu_very_thin"), 0.1}, {L("menu_thin"), 0.5}, {L("menu_normal"), 1}, {L("menu_thick"), 3}, {L("menu_chunky"), 5}, {L("menu_very_chunky"), 15} }
			pan.tmp.selectedMaterial = materialOps[1][2]
			local materialDropdown = BuildDropdown(pan.tmp, 10, UI:Scale(182), UI:Scale(380), UI:Scale(30), materialOps, 1)

			function materialDropdown:OnSelect(index, value, data)
				pan.tmp.selectedMaterial = data
			end

			local widthDropdown = BuildDropdown(pan.tmp, 10, UI:Scale(242), UI:Scale(380), UI:Scale(30), widthOps, 2)

			pan.tmp.selectedWidth = widthOps[2][2]

			function widthDropdown:OnSelect(index, value, data)
				pan.tmp.selectedWidth = data
			end

			-- Confirm button
			local confirm = BuildSleekButton(pan.tmp, 10, UI:Scale(290), UI:Scale(380), UI:Scale(30), L("menu_confirm"), function()
				local baseId = select(2, baseDropdown:GetSelected())
				local base = theme.themes[THEME_ZONES][baseId]

				if not base then
					base = { settings = { scheme = {
						["Start Zone"] = Color(0, 230, 0),
						["End Zone"] = Color(180, 0, 0),
						["Bonus Start"] = Color(127, 140, 141),
						["Bonus End"] = Color(52, 73, 118),
					}}}
				end

				local customId = "zones.custom." .. string.lower(string.Replace(nameEntry:GetValue(), " ", "_"))
				theme.registerTheme(THEME_ZONES, customId, nameEntry:GetValue(), {
					isCustom = true,
					scheme = table.Copy(base.settings.scheme),
					material = pan.tmp.selectedMaterial,
					width = pan.tmp.selectedWidth
				})

				theme.setTheme(THEME_ZONES, customId)
				pan.tmp:Remove()
				pan:BuildZoneOptions()
			end)

			-- Cancel button
			local cancel = BuildSleekButton(pan.tmp, 10, UI:Scale(330), UI:Scale(380), UI:Scale(30), L("menu_cancel"), function()
				pan.tmp:Remove()
			end)

		else
			theme.setTheme(THEME_ZONES, data)
			pan:BuildZoneOptions()
		end
	end

    -- Build panel for current theme
    function pan:BuildZoneOptions()
        local selected = theme.getTheme(THEME_ZONES)
        if not selected then return end 

        self.zonePreset = BuildSetting(pan, UI:Scale(2), UI:Scale(138), L("menu_colour_preset"), L("menu_colour_preset_desc"), "dd", {{selected.name, selected.settings.id}}, 1)

        -- Only show pickers if theme is marked as custom
        if selected.settings.isCustom then 
            self:UpdateZoneSettings()
        end
    end

    -- Color pickers (only for custom)
    function pan:UpdateZoneSettings()
        if self.zoneSettings and IsValid(self.zoneSettings) then
            self.zoneSettings:Remove()
        end

        local selected = theme.getTheme(THEME_ZONES)
        if not selected or not istable(selected.settings.scheme) then return end

        self.zoneSettings = pan:Add("DPanel")
        self.zoneSettings:SetPos(UI:Scale(2), UI:Scale(200))
        self.zoneSettings:SetSize(pan:GetWide() - UI:Scale(4), pan:GetTall() - UI:Scale(200))

        self.zoneSettings.Paint = function()
            draw.SimpleText(L("menu_zone_colours"), "ui.mainmenu.title2", 0, 0, color_white, TEXT_ALIGN_LEFT)
        end

        local i = 1
        for k, v in pairs(selected.settings.scheme) do 
            BuildSetting(self.zoneSettings, 0, UI:Scale(30) * i + (UI:Scale(30) * (i - 1)), L(themeLabels[k] or k),
                L("menu_theme_colour_desc", nil, {setting = L(themeLabels[k] or k)}),
                "cp", {v},
                function(col)
                    selected.settings.scheme[k] = col

                    theme.overrides = theme.overrides or {}
                    theme.overrides[THEME_ZONES] = theme.overrides[THEME_ZONES] or {}
                    local id = selected.settings.id
                    theme.overrides[THEME_ZONES][id] = theme.overrides[THEME_ZONES][id] or {}
                    theme.overrides[THEME_ZONES][id][k] = col

                    theme.callUpdate(THEME_ZONES)
                    theme.saveSelections()
                end
            )
            i = i + 1
        end
    end

    pan:BuildZoneOptions()
end
