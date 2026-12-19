--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: justa

		file: userinterface/cl_themes.lua
		desc: this file isn't completed at all this is just temporary.
---------------------------------------------------------------------------]]

-- Zones
Settings:Register("StartZone", Color(0, 230, 0))
Settings:Register("EndZone", Color(180, 0, 0))
Settings:Register("BonusStart", Color(127, 140, 141))
Settings:Register("BonusEnd", Color(52, 73, 118))

-----------------------------
-- Module
-----------------------------
if not Theme then 
	Theme = {}
	local themes = {}
	Theme.themes = themes

	-- Register Theme
	function Theme:Register(ty, id, name, options)
		themes[id] = {name = name, ty = ty, options = options}

		-- We're just gonna piggyback off cl_settings 
		Settings:Register(id, themes[id])
		self:SetupPreference(id, options)
	end

	-- Translate id to idk 
	function Theme:Translate(id)
		if themes[id] then 
			return themes[id].name 
		else 
			return "????"
		end
	end

	-- theres no uh way to make preference atm 
	function Theme:SetupPreference(id, ops)
		if id == "nui.kawaii" then
			Settings:Register('preference.'..id, "Grey")
			return
		end

		if ops["Default"] then
			Settings:Register('preference.'..id, "Default")
			return
		end

		if ops.Regular then
			Settings:Register('preference.'..id, "Regular")
			return
		end

		local idk 
		for k, v in pairs(ops) do 
			if istable(v) and v["Colours"] then
				idk = k 
				break 
			end
		end
		Settings:Register('preference.'..id, idk)
	end

	function Theme:BuildNew(ty, name, id, basePreset, ops)
		Settings:SetValue('preference.'..id, name)

		-- copy the preset so it doesn't modify the original
		themes[id].options[name] = table.Copy(ops)
		themes[id].options[name].isCustom = true

		Settings:SetValue(id, themes[id])
		self:RemoveCache()
	end

	function Theme:UpdateValue(id, pref, mod, k, v)
		-- print(id, pref, mod, k, v)

		if not themes[id] or not themes[id].options[pref] then 
			local saved = Settings:GetValue(id)
			if saved and saved.options and saved.options[pref] then 
				themes[id] = saved
			else
				return
			end
		end

		themes[id].options[pref][mod][k] = v
		Settings:SetValue(id, themes[id])
	end

	function Theme:DeletePreset(id, name)
		local data = Settings:GetValue(id)
		if not data or not data.options then return end

		local preset = data.options[name]
		if not preset or not preset.isCustom then 
			return 
		end

		data.options[name] = nil

		local prefID = "preference." .. id
		local current = Settings:GetValue(prefID)

		if current == name then
			local fallback = data.options.Default and "Default" or data.options.Regular and "Regular" or next(data.options)
			if fallback then
				Settings:SetValue(prefID, fallback)
			end
		end

		Settings:SetValue(id, nil)
		Settings:SetValue(id, data)

		themes[id] = data

		self:RemoveCache()
	end

	-- Add settings for selected HUD, Scoreboard, UI and Numbered UI
	Settings:Register('selected.hud', 'hud.momentum', {'hud.flow', 'hud.momentum', 'hud.css', 'hud.simple'})

	-- HUD themes
	Theme:Register("HUD", "hud.flow", "Flow Network (Re-Design)", {
		["Kawaii"] = {
			["Colours"] = {
				["Primary Colour"] = Color(31, 31, 34, 170),
				["Secondary Colour"] = Color(32, 32, 36, 170),
				["Accent Colour"] = Color(80, 30, 40, 170),
				["Text Colour"] = color_white,
				["Outlines Colour"] = color_black
			},

			["Toggles"] = {
				["Outlines"] = true,
				["Strafe HUD"] = true,
			}
		},

		["Transparent"] = {
			["Colours"] = {
				["Primary Colour"] = Color(44, 44, 44, 170),
				["Secondary Colour"] = Color(38, 38, 38, 170),
				["Accent Colour"] = Color(80, 30, 40, 170),
				["Text Colour"] = color_white,
				["Outlines Colour"] = color_black
			},

			["Toggles"] = {
				["Outlines"] = false,
				["Strafe HUD"] = true,
			}
		},

		["Grey"] = {
			["Colours"] = {
				["Primary Colour"] = Color(44, 44, 44, 255),
				["Secondary Colour"] = Color(38, 38, 38, 255),
				["Accent Colour"] = Color(80, 30, 40, 255),
				["Text Colour"] = color_white,
				["Outlines Colour"] = color_black
			},

			["Toggles"] = {
				["Outlines"] = false,
				["Strafe HUD"] = true
			}
		}
	})

	Theme:Register("HUD", "hud.momentum", "Momentum Mod", {
		["Regular"] = {
			["Colours"] = {
				["Box Colour"] = Color(0, 0, 0, 100),
				["Speed Positive"] = Color(0, 160, 200),
				["Speed Negative"] = Color(200, 0, 0),
				["Text Colour #1"] = color_white,
				["Text Colour #2"] = Color(0, 160, 200),
				["Outlines Colour"] = Color(0, 0, 0)
			},

			["Toggles"] = {
				["Outlines"] = false,
				["Draw Background"] = true
			}
		}
	})

	-- HUD themes
	Theme:Register("HUD", "hud.css", "Counter Strike: Source", {
		["Regular"] = {
			["Colours"] = {
				["Text Colour"] = color_white,
			},

			["Toggles"] = {
				["Draw Background"] = true
			},
		}
	})

	Theme:Register("HUD", "hud.simple", "Simplistic", {
		["Regular"] = {
			["Colours"] = {
				["Text Colour"] = color_white
			},

			["Toggles"] = {
				["Timer"] = true,
				["Zone Status"] = true,
				["Style"] = true,
				["Stage"] = true,
				["Spectator HUD"] = true,
				["Top Left"] = true,
				["Bottom Left"] = true,
				["Bottom Right"] = true
			}
		},

		["Minimal"] = {
			["Colours"] = {
				["Text Colour"] = color_white
			},

			["Toggles"] = {
				["Timer"] = true,
				["Zone Status"] = true,
				["Style"] = true,
				["Stage"] = true,
				["Spectator HUD"] = true,
				["Top Left"] = false,
				["Bottom Left"] = false,
				["Bottom Right"] = false
			}
		}
	})

	Settings:Register("selected.nui", "nui.kawaii", { "nui.kawaii", "nui.css"})

	-- Numbered UI Themes
	Theme:Register("NumberedUI", "nui.css", "Counter Strike: Source", {
		Regular = {
			["Colours"] = {
				["Primary Colour"] = Color(20, 20, 20, 150),
				["Title Colour"] = color_white,
				["Secondary Colour"] = Color(38, 38, 38, 255),
				["Text Colour"] = Color(255, 255, 255),
				["Accent Colour"] = Color(160, 90, 50)
			},

			["Toggles"] = {}
		}
	})

	-- Kawaii
	Theme:Register("NumberedUI", "nui.kawaii", "Kawaii Clan", {
		["Dark"] = {
			["Colours"] = {
				["Primary Colour"] = Color(27, 27, 27, 255),
				["Secondary Colour"] = Color(21, 21, 21, 255),
				["Accent Colour"] = Color(200, 100, 100, 255),
				["Text Colour"] = color_white,
				["Title Colour"] = color_white
			},

			["Toggles"] = {}
		},

		["Grey"] = {
			["Colours"] = {
				["Primary Colour"] = Color(47, 47, 47, 255),
				["Secondary Colour"] = Color(38, 38, 38, 255),
				["Accent Colour"] = Color(200, 100, 100, 255),
				["Text Colour"] = color_white,
				["Title Colour"] = color_white
			},

			["Toggles"] = {}
		},

		["Clear"] = {
			["Colours"] = {
				["Primary Colour"] = Color(47, 47, 47, 100),
				["Secondary Colour"] = Color(38, 38, 38, 100),
				["Accent Colour"] = Color(200, 100, 100, 255),
				["Text Colour"] = color_white,
				["Title Colour"] = color_white
			},

			["Toggles"] = {}
		},

		["Light"] = {
			["Colours"] = {
				["Primary Colour"] = Color(240, 240, 250),
				["Secondary Colour"] = Color(40, 40, 40),
				["Accent Colour"] = Color(255, 0, 0, 255),
				["Text Colour"] = color_black,
				["Title Colour"] = color_white
			},

			["Toggles"] = {}
		},

		["Kawaii"] = {
			["Colours"] = {
				["Primary Colour"] = Color(31, 31, 34, 170),
				["Secondary Colour"] = Color(32, 32, 36, 170),
				["Accent Colour"] = Color(80, 30, 40, 170),
				["Text Colour"] = color_white,
				["Outlines Colour"] = color_black
			},

			["Toggles"] = {
				["Outlines"] = true,
			}
		}
	})


	-- UI Themes
	Theme:Register("UI", "ui.dark", "Dark", {
		["Colours"] = {
			["Primary Colour"] = Color(30, 30, 30, 255),
			["Secondary Colour"] = Color(27, 27, 27, 255),
			["Tri Colour"] = Color(21, 21, 21, 255),
			["Accent Colour"] = Color(0, 160, 200),
			["Text Colour"] = color_white,
			["Text Colour 2"] = color_white,
			["Outlines Colour"] = color_black,
			["Outlines Colour 2"] = color_black
		},

		["Toggles"] = {
			["Outlines"] = false
		}
	})


	-- UI Themes
	Theme:Register("UI", "ui.grey", "Grey", {
		["Colours"] = {
			["Primary Colour"] = Color(47, 47, 47, 255),
			["Secondary Colour"] = Color(44, 44, 44, 255),
			["Tri Colour"] = Color(38, 38, 38, 255),
			["Accent Colour"] = Color(160, 40, 40, 255),
			["Text Colour"] = color_white,
			["Text Colour 2"] = color_white,
			["Outlines Colour"] = color_black,
			["Outlines Colour 2"] = Color(30, 30, 30)
		},

		["Toggles"] = {
			["Outlines"] = false
		}
	})

	Theme:Register("UI", "ui.transparent", "Transparent", {
		["Colours"] = {
			["Primary Colour"] = Color(47, 47, 47, 150),
			["Secondary Colour"] = Color(44, 44, 44, 150),
			["Tri Colour"] = Color(38, 38, 38, 150),
			["Accent Colour"] = Color(160, 40, 40, 150),
			["Text Colour"] = color_white,
			["Text Colour 2"] = color_white,
			["Outlines Colour"] = color_black,
			["Outlines Colour 2"] = Color(30, 30, 30, 150)
		},

		["Toggles"] = {
			["Outlines"] = false
		}
	})


	Theme:Register("UI", "ui.light", "Light", {
		["Colours"] = {
			["Primary Colour"] = Color(240, 240, 250),
			["Secondary Colour"] = Color(235, 235, 235),
			["Tri Colour"] = Color(40, 40, 40),
			["Accent Colour"] = Color(200, 100, 100, 255),
			["Text Colour"] = color_black,
			["Text Colour 2"] = color_white,
			["Outlines Colour"] = color_white,
			["Outlines Colour 2"] = color_black
		},

		["Toggles"] = {
			["Outlines"] = false
		}
	})

	Theme:Register("UI", "ui.clear", "Transparent", {
		["Colours"] = {
			["Primary Colour"] = Color(47, 47, 47, 80),
			["Secondary Colour"] = Color(44, 44, 44, 80),
			["Tri Colour"] = Color(38, 38, 38, 255),
			["Accent Colour"] = Color(80, 30, 40, 255),
			["Text Colour"] = color_white,
			["Text Colour 2"] = color_white,
			["Outlines Colour"] = color_black,
			["Outlines Colour 2"] = Color(30, 30, 30)
		},

		["Toggles"] = {
			["Outlines"] = false
		}
	})

	Theme:Register("UI", "ui.default", "Default", {
		["Colours"] = {
			["Primary Colour"] = Color(47, 47, 47, 255),
			["Secondary Colour"] = Color(44, 44, 44, 255),
			["Tri Colour"] = Color(38, 38, 38, 255),
			["Accent Colour"] = Color(0, 160, 200),
			["Text Colour"] = color_white,
			["Text Colour 2"] = color_white,
			["Outlines Colour"] = color_black,
			["Outlines Colour 2"] = Color(30, 30, 30)
		},

		["Toggles"] = {
			["Outlines"] = false
		}
	})

	-- Edited: fibzy add scoreboard changable
	Settings:Register("selected.scoreboard", "scoreboard.kawaii", {"scoreboard.kawaii"})

	-- Scoreboard
	Theme:Register("Scoreboard", "scoreboard.kawaii", "Default", {
		HasMulti = true,
		["Clear"] = {
			["Colours"] = {
				["Primary Colour"] = Color(38, 38, 38, 100),
				["Secondary Colour"] = Color(44, 44, 44, 100),
				["Tri Colour"] = Color(47, 47, 47, 100),
				["Accent Colour"] = Color(0, 160, 200, 100),
				["Outlines Colour"] = color_black,
				["Text Colour"] = color_white,
				["Text Colour 2"] = Color(200, 200, 200)
			},

			["Toggles"] = {
				["Outlines"] = false
			}
		},

		["Default"] = {
			["Colours"] = {
				["Primary Colour"] = Color(47, 47, 47, 255),
				["Secondary Colour"] = Color(44, 44, 44, 255),
				["Tri Colour"] = Color(38, 38, 38, 255),
				["Accent Colour"] = Color(0, 160, 200),
				["Outlines Colour"] = color_black,
				["Text Colour"] = color_white,
				["Text Colour 2"] = color_black
			},

			["Toggles"] = {
				["Outlines"] = false
			}
		},

		["Light"] = {
			["Colours"] = {
				["Primary Colour"] = Color(240, 240, 250, 255),
				["Secondary Colour"] = Color(235, 235, 235, 255),
				["Tri Colour"] = Color(200, 200, 200, 255),
				["Accent Colour"] = Color(0, 160, 200),
				["Text Colour"] = color_black,
				["Text Colour 2"] = color_white,
				["Outlines Colour"] = color_white,
				["Outlines Colour 2"] = color_black
			},

			["Toggles"] = {
				["Outlines"] = false 
			}
		},

		["Kawaii"] = {
			["Colours"] = {
				["Primary Colour"] = Color(31, 31, 34, 170),
				["Secondary Colour"] = Color(32, 32, 36, 170),
				["Tri Colour"] = Color(32, 32, 36, 170),
				["Accent Colour"] = Color(80, 30, 40, 170),
				["Text Colour"] = color_black,
				["Text Colour 2"] = color_white,
				["Outlines Colour"] = color_white,
				["Outlines Colour 2"] = color_black
			},

			["Toggles"] = {
				["Outlines"] = true 
			}
		}
	})

	local cache = {}
	function Theme:GetOptions(id)
		local preference = Settings:GetValue('preference.'..id)
		if not preference and id == "nui.kawaii" then return "Grey" end
		return preference
	end

	function Theme:RemoveCache()
		cache = {}
	end

	-- Get preferance
	local sel = "nui.kawaii"
	local selop = "Grey"
	local sel2 = "scoreboard.kawaii"
	local selop2 = "Default"
	local sel3 = "hud.momentum"
	local selop3 = "Grey"
	local selop4 = "Regular"

	local fallbackHUD = {
		["Colours"] = { ["Text Colour"] = color_white },
		["Toggles"] = {}
	}

	function Theme:GetPreference(id, base)
		if (id == "UI") then 
			return themes["ui.default"].options
		elseif (id == "NumberedUI") then 
			local t = Settings:GetValue("selected.nui") or sel
			local themeData = themes[t]
			if not themeData then return {}, t end 

			local thms = themeData.options
			local sub = self:GetOptions(t) or base

			return thms[sub] or thms[selop] or thms[selop4] or thms[next(thms)], t
		elseif (id == "Scoreboard") then 
			local sel = Settings:GetValue("selected.scoreboard") or "scoreboard.kawaii"
			local themeData = themes[sel]
			if not themeData then return {}, sel end 

			local selop = Settings:GetValue("preference." .. sel) or "Default"
			local options = themeData.options or {}

			return options[selop] or options["Default"] or options[next(options)], sel
		elseif (id == "HUD") then 
			local hudid = Settings:GetValue('selected.hud') or sel3
			local themeData = themes[hudid]
			if not themeData or not themeData.options then
				hudid = "hud.simple"
				themeData = themes[hudid]
			end

			if not themeData or not themeData.options then return fallbackHUD, hudid end

			local selectedPreset = base or self:GetOptions(hudid)
			local thms = self:Get(hudid)
			local selected = thms[selectedPreset] or thms.Regular or thms[next(thms)]

			if not selected or not selected.Colours then
				hudid = "hud.simple"
				thms = themes[hudid] and themes[hudid].options or {}
				selected = thms[selop4] or thms[next(thms)]
			end

			return selected or fallbackHUD, hudid
		end
	end

	-- Get theme for id
	function Theme:Get(id)
		local registered = themes[id]
		local saved = Settings:GetValue(id)
		if not saved or not saved.options then return registered.options end

		-- Settings load after registration. Keep every custom preset alongside new built-ins.
		if registered.ty == "HUD" and registered ~= saved then
			for name, preset in pairs(registered.options) do
				if not saved.options[name] or not saved.options[name].isCustom then
					saved.options[name] = preset
				end
			end

			if id == "hud.simple" then
				for _, preset in pairs(saved.options) do
					preset.Toggles = preset.Toggles or {}
					for key, value in pairs(registered.options.Regular.Toggles) do
						if preset.Toggles[key] == nil then preset.Toggles[key] = value end
					end
				end
			end

			themes[id] = saved
		end

		return saved.options
	end
end
