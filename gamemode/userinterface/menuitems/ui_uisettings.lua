function CreateHUDMenu(pan)
	-- Needed
	function pan:Reset()
		pan.preset.dd:Remove()
		pan.preset:Remove()

		if (pan.tmp) then 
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
	local selectedhud = BuildSetting(pan, UI:Scale(2), UI:Scale(46), 'Selected HUD', 'This setting controls the style of HUD you would like to use.', 'dd', yeboi, current)

	-- Toggles
	local showhud = BuildSetting(pan, UI:Scale(2), 0, 'Show HUD', 'Draw the timer HUD.')
	showhud:SetTall(UI:Scale(38))
	UI:CheckBox(showhud, showhud:GetWide() - UI:Scale(38), 0, UI:Scale(38), GetConVar("bhop_hud"):GetBool(), function(value)
		RunConsoleCommand("bhop_hud", value and "1" or "0")
		local phrase = value and "settings_enabled" or "settings_disabled"
		UTIL:AddMessage(L("settings"), unpack(LANG:Chat(phrase, nil, {setting = "bhop_hud"}, {highlight = UI_ACCENT})))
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
		table.insert(prests, {'Add new...', 'new'})

		-- Preset
		pan.preset = BuildSetting(pan, UI:Scale(2), UI:Scale(100), 'Theme Preset', 'Choose a HUD theme preset or add your own.', 'dd', prests, a)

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
					draw.SimpleText('Preset Name', 'ui.mainmenu.button', 10, UI:Scale(40), UI.mainmenu.themec['Text Colour'])
					draw.SimpleText('Preset Base', 'ui.mainmenu.button', 10, UI:Scale(100), UI.mainmenu.themec['Text Colour'])
				end

				UI:DrawBanner(pan.tmp, 'Add new preset')
				local col = UI.mainmenu.themec['Primary Colour']
				col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

				-- preset name 
				local name = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, col)
				name:SetFont('ui.mainmenu.button')
				name:SetTextColor(UI.mainmenu.themec['Text Colour 2'])

				-- base 
				local base = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), bases)

				-- Continue 
				local go = BuildSleekButton(pan.tmp, 10, UI:Scale(180), UI:Scale(380), UI:Scale(30), 'Create Preset', function()
					local name = name:GetValue()
					local basePreset = base:GetValue()
					local build = Theme:GetPreference('HUD', basePreset)
					Theme:BuildNew('HUD', name, select(2, selectedhud.dd:GetSelected()), basePreset, build)
					Settings:SetValue('preference.'..select(2, selectedhud.dd:GetSelected()), name)
					pan.preset.dd:AddChoice(name, name)
					pan.preset.dd:ChooseOption(name, #prests + 1)
					pan.tmp:Remove()
				end)
				local exit = BuildSleekButton(pan.tmp, 10, UI:Scale(220), UI:Scale(380), UI:Scale(30), 'Cancel', function() pan.tmp:Remove() end)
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

			local theme = Theme:GetPreference('HUD')
			if not theme.isCustom then return end

			local hudid = Settings:GetValue("selected.hud")
			local preset = Settings:GetValue("preference." .. hudid)

			local delete = BuildSleekButton(pan, 2, UI:Scale(150), pan:GetWide() - UI:Scale(4), UI:Scale(30), "Delete Preset", function()
				local themeData = Settings:GetValue(hudid)
				if not themeData or not themeData.options[preset] then return end

				if not themeData.options[preset].isCustom then 
					return 
				end

				Theme:DeletePreset(hudid, preset)
				pan:Reset()
				pan:BuildOptionsOffHUD()

			end)

			pan.settings = pan:Add('DPanel')
			pan.settings:SetPos(UI:Scale(2), UI:Scale(200))
			pan.settings:SetSize(pan:GetWide() - UI:Scale(4), pan:GetTall() - UI:Scale(200))
			pan.settings.Paint = function()
				draw.SimpleText("Colour Selection", "ui.mainmenu.title2", 0, 0, color_white, TEXT_ALIGN_LEFT)
				draw.SimpleText("Toggles Selection", "ui.mainmenu.title2", 0, (pan.settinamount or 0) * UI:Scale(26) + (UI:Scale(10) * ((pan.settinamount or 0) - UI:Scale(1))) + UI:Scale(16), color_white, TEXT_ALIGN_LEFT)
			end 

			-- get dem colours boiiiiii
			local i = 1
			local SETTINZ = {}
			for k, v in pairs(theme.Colours) do 
				BuildSetting(pan.settings, 0, UI:Scale(380) * i + (UI:Scale(10) * (i - 1)), k, 'This controls the \"'..k.."\" variable.", 'cp', {v}, function(col, self)
					Theme:UpdateValue(select(2, selectedhud.dd:GetSelected()), select(2, pan.preset.dd:GetSelected()), 'Colours', k, col)
				end)
				i = i + 1
			end
			pan.settinamount = i
			for k, v in pairs(theme.Toggles) do 
				BuildSetting(pan.settings, 0, UI:Scale(25) * i + (UI:Scale(10) * (i - 1)) + UI:Scale(46), k, 'This toggles the "'.. k ..'" variable.', 'tg', v)

				local settingPanel = pan.settings:GetChildren()[#pan.settings:GetChildren()]
				if settingPanel and settingPanel.tg then
					settingPanel.tg.OnMousePressed = function(self)
						self.togglestate = not self.togglestate

						local hudid = Settings:GetValue("selected.hud")
						local preset = Settings:GetValue("preference." .. hudid)

						Theme:UpdateValue(hudid, preset, "Toggles", k, self.togglestate)

						if pan and pan.UpdateSettingsPanel then
							timer.Simple(0, function()
								pan:UpdateSettingsPanel()
							end)
						end
					end
				end

				i = i + 1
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
	local selectedhud = BuildSetting(pan, UI:Scale(2), 0, 'Selected Numbered UI', 'This setting controls the style of Num UI you would like to use.', 'dd', yeboi, current)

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
		table.insert(prests, {'Add new...', 'new'})

		-- Preset
		pan.preset = BuildSetting(pan, UI:Scale(2), UI:Scale(46), 'Theme Preset', 'Choose a Num UI theme preset or add your own.', 'dd', prests, a)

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
					draw.SimpleText('Preset Name', 'ui.mainmenu.button', 10, UI:Scale(40), UI.mainmenu.themec['Text Colour'])
					draw.SimpleText('Preset Base', 'ui.mainmenu.button', 10, UI:Scale(100), UI.mainmenu.themec['Text Colour'])
				end

				UI:DrawBanner(pan.tmp, 'Add new preset')
				local col = UI.mainmenu.themec['Primary Colour']
				col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

				-- preset name 
				local name = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, col)
				name:SetFont('ui.mainmenu.button')
				name:SetTextColor(UI.mainmenu.themec['Text Colour 2'])

				-- base 
				local base = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), bases)

				local exit = BuildSleekButton(pan.tmp, 10, UI:Scale(220), UI:Scale(380), UI:Scale(30), 'Cancel', function() pan.tmp:Remove() end)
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
				draw.SimpleText("Colour Selection", "ui.mainmenu.title2", 0, 0, color_white, TEXT_ALIGN_LEFT)
				draw.SimpleText("Toggles Selection", "ui.mainmenu.title2", 0, (pan.settinamount or 0) * UI:Scale(30) + (UI:Scale(10) * ((pan.settinamount or 0) - 1)) + UI:Scale(16), color_white, TEXT_ALIGN_LEFT)
			end 

			-- get dem colours boiiiiii
			local i = 1
			local SETTINZ = {}
			for k, v in pairs(theme.Colours) do 
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)), k, 'This controls the \"'.. k .."\" variable.", 'cp', {v}, function(col, self)
					Theme:UpdateValue(select(2, selectedhud.dd:GetSelected()), select(2, pan.preset.dd:GetSelected()), 'Colours', k, col)
				end)
				i = i + 1
			end
			pan.settinamount = i
			for k, v in pairs(theme.Toggles) do 
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)) + UI:Scale(46), k, 'This toggles the \"'.. k .."\" variable.", 'tg', v)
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
	local selectedhud = BuildSetting(pan, UI:Scale(2), 0, 'Selected Scoreboard', 'This setting controls the style of scoreboard you would like to use.', 'dd', yeboi, current)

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
		table.insert(prests, {"Add new...", "new"})

		-- Dropdown with presets
		pan.preset = BuildSetting(pan, UI:Scale(2), UI:Scale(46), 'Theme Preset', 'Choose a scoreboard theme preset or add your own.', 'dd', prests, selectedIndex)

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
					draw.SimpleText('Preset Name', 'ui.mainmenu.button', 10, UI:Scale(40), UI.mainmenu.themec['Text Colour'])
					draw.SimpleText('Preset Base', 'ui.mainmenu.button', 10, UI:Scale(100), UI.mainmenu.themec['Text Colour'])
				end

				UI:DrawBanner(pan.tmp, 'Add new preset')
				local col = UI.mainmenu.themec['Primary Colour']
				col = Color(col.r + 10, col.g + 10, col.b + 10, 255)

				local name = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, col)
				-- preset name 
				name:SetFont('ui.mainmenu.button')
				name:SetTextColor(UI.mainmenu.themec['Text Colour 2'])

				-- base 
				local base = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), bases)

				-- Continue 
				local go = BuildSleekButton(pan.tmp, 10, UI:Scale(180), UI:Scale(380), UI:Scale(30), 'Create Preset', function()
					local name = name:GetValue()
					local basePreset = base:GetValue()
					local build = Theme:GetPreference('Scoreboard', basePreset)
					Theme:BuildNew('Scoreboard', name, select(2, selectedhud.dd:GetSelected()), basePreset, build)
					Settings:SetValue('preference.'..select(2, selectedhud.dd:GetSelected()), name)
					pan.preset.dd:AddChoice(name, name)
					pan.preset.dd:ChooseOption(name, #prests + 1)
					pan.tmp:Remove()
				end)
				local exit = BuildSleekButton(pan.tmp, 10, UI:Scale(220), UI:Scale(380), UI:Scale(30), 'Cancel', function() pan.tmp:Remove() end)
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
				draw.SimpleText("Colour Selection", "ui.mainmenu.title2", 0, 0, color_white)
				draw.SimpleText("Toggles Selection", "ui.mainmenu.title2", 0, (pan.settinamount or 0) * UI:Scale(30) + (UI:Scale(10) * ((pan.settinamount or 0) - 1)) + UI:Scale(16), color_white)
			end

			local i = 1
			for k, v in pairs(theme.Colours) do
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)), k, "This controls the '" .. k .. "' variable.", "cp", {v}, function(col)
					Theme:UpdateValue(select(2, selectedhud.dd:GetSelected()), select(2, pan.preset.dd:GetSelected()), "Colours", k, col)
				end)
				i = i + 1
			end
			pan.settinamount = i

			for k, v in pairs(theme.Toggles) do
				BuildSetting(pan.settings, 0, UI:Scale(30) * i + (UI:Scale(10) * (i - 1)) + UI:Scale(46), k, "This toggles the '" .. k .. "' variable.", "tg", v)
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
	local options = {{ "Dark Theme", "ui.dark" }, { "Light Theme", "ui.light" }, { "Clear Theme", "ui.clear" }}
    local ops = BuildSetting(pan, 0, 0, "Main UI Theme", "Choose a main ui theme preset.", "dd", options, currentTheme)

    function ops.dd:OnSelect(index, name, data)
        Settings:SetValue("selected.uitheme", data)
        theme.setTheme(THEME_UI, data)
    end

	function pan:Paint(w, h) end
end

local settings = {
    {"Show Zones", "Draw timer zones.", UISETTING_CVAR, {"bhop_zones", "bool"}},
    {"Anticheats", "Displays anticheat zones.", UISETTING_CVAR, {"bhop_anticheats", "bool"}}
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
    table.insert(ops, {"Add new...", "new"})

    -- Get current selection index
    local currentIndex = 1
    for i, v in ipairs(ops) do 
        if v[2] == currentId then
            currentIndex = i
            break
        end
    end

    -- Dropdown for selecting zone theme
    local zoneSelect = BuildSetting(pan, 2, UI:Scale(100), "Zone Theme", "Choose which colour scheme the zones should use.", "dd", ops, currentIndex)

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
				draw.SimpleText("Preset Name", "ui.mainmenu.button", 10, UI:Scale(40), UI_TEXT1)
				draw.SimpleText("Base Preset", "ui.mainmenu.button", 10, UI:Scale(100), UI_TEXT1)
				draw.SimpleText("Zone Material", "ui.mainmenu.button", 10, UI:Scale(160), UI_TEXT1)
				draw.SimpleText("Zone Thickness", "ui.mainmenu.button", 10, UI:Scale(220), UI_TEXT1)
			end

			UI:DrawBanner(pan.tmp, "Add new Zone Preset")

			-- Preset name
			local nameEntry = UI:TextBox(pan.tmp, 10, UI:Scale(62), UI:Scale(380), UI:Scale(30), false, UI_PRIMARY)
			nameEntry:SetFont("ui.mainmenu.button")
			nameEntry:SetTextColor(UI_TEXT2)
			nameEntry:SetText("My Custom Zones")

			-- Build base preset dropdown
			local baseOps = {}
			for id, data in pairs(theme.themes[THEME_ZONES]) do 
				table.insert(baseOps, {data.name, id})
			end

			local baseDropdown = BuildDropdown(pan.tmp, 10, UI:Scale(122), UI:Scale(380), UI:Scale(30), baseOps, 1)
			local materialOps = {
				{"Default", "zone/default"},
				{"Blue Lightning", "zone/bluelightning"},
				{"Velocity", "zone/velocity"}
			}

			local widthOps = { {"Very Thin", 0.1}, {"Thin", 0.5}, {"Normal", 1}, {"Thick", 3}, {"Chunky", 5}, {"Very Chunky", 15} }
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
			local confirm = BuildSleekButton(pan.tmp, 10, UI:Scale(290), UI:Scale(380), UI:Scale(30), "Confirm", function()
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
			local cancel = BuildSleekButton(pan.tmp, 10, UI:Scale(330), UI:Scale(380), UI:Scale(30), "Cancel", function()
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

        self.zonePreset = BuildSetting(pan, UI:Scale(2), UI:Scale(138), "Colour Preset", "Adjust the current zone colour scheme.", "dd", {{selected.name, selected.settings.id}}, 1)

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
            draw.SimpleText("Zone Colours", "ui.mainmenu.title2", 0, 0, color_white, TEXT_ALIGN_LEFT)
        end

        local i = 1
        for k, v in pairs(selected.settings.scheme) do 
            BuildSetting(self.zoneSettings, 0, UI:Scale(30) * i + (UI:Scale(30) * (i - 1)), k,
                "This controls the colour for " .. k .. ".",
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