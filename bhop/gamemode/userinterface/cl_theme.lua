--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: userinterface/cl_hud.lua
		desc: new theme manager for ui changes.

        DOTO: old theme manager replace with new cl_theme?
---------------------------------------------------------------------------]]

-----------------------------
-- Theme Types
-----------------------------
THEME_HUD = 1
THEME_SCOREBOARD = 2
THEME_UI = 3
THEME_NUMBEREDUI = 4
THEME_ZONES = 5

theme = {}
theme.settings = {}

theme.themes = {
    [THEME_HUD] = {},
    [THEME_SCOREBOARD] = {},
    [THEME_UI] = {},
    [THEME_NUMBEREDUI] = {},
    [THEME_ZONES] = {}
}

theme.selected = {
    [THEME_HUD] = nil,
    [THEME_SCOREBOARD] = nil,
    [THEME_UI] = nil,
    [THEME_NUMBEREDUI] = nil,
    [THEME_ZONES] = nil
}

-----------------------------
-- Register Type
-----------------------------
function theme.registerType(id, name, ...)
    local ops = {...}
    
    theme.settings[id] = {
        selected = nil,
        ops = ops
    }
end 

-----------------------------
-- Register Type -> Main
-----------------------------
theme.registerType(THEME_UI, "Main UI",
    {
        schemeInfo = {
            ["Primary"] = "The primary colour of the user interface.",
            ["Secondary"] = "The secondary colour of the user interface.",
            ["Tri"] = "",
            ["Accent"] = "The accent colour of the user interface.\nExample: buttons, selected items etc."
        },

        globals = {
            ["Scale"] = {}
        }
    }
)

theme.registerType(THEME_HUD, "HUD", {

-----------------------------
-- Register Type -> Zones
-----------------------------
theme.registerType(THEME_ZONES, "Zones",
    {
        schemeInfo = {
            ["Start Zone"] = "Colour for normal start zone.",
            ["End Zone"]   = "Colour for normal end zone.",
            ["Bonus Start"] = "Colour for bonus start zone.",
            ["Bonus End"]   = "Colour for bonus end zone."
        }
    }
)


})


-- Others
theme.registerType(THEME_SCOREBOARD, "Scoreboard")
theme.registerType(THEME_NUMBEREDUI, "Numbered UI")

-----------------------------
-- Register Theme
-----------------------------
function theme.registerTheme(type, id, name, settings)
    settings.id = id 

    theme.themes[type][id] = {
        name = name, 
        settings = settings
    }

    if settings.isDefault then 
        theme.selected[type] = id
    end 
end 

-----------------------------
-- Main UI Themes
-----------------------------
theme.registerTheme(THEME_UI, "ui.dark", "Dark", 
    {
        isDefault = true,

        scheme = {
            ["Primary"] = Color(47, 47, 47, 255),
            ["Secondary"] = Color(44, 44, 44, 255),
            ["Tri"] = Color(38, 38, 38, 255),
            ["Accent"] = Color(0, 160, 200),
            ["Highlight"] = Color(57, 57, 57, 255),
            ["Main Text"] = color_white,
            ["Secondary Text"] = Color(200, 200, 200),
            ["Outline"] = color_black
        },

        toggles = {
            ["Outlines"] = false
        }
    }
)

theme.registerTheme(THEME_UI, "ui.light", "Light", 
    {
        scheme = {
            ["Primary"] = Color(150, 150, 150, 255),
            ["Secondary"] = Color(235, 235, 235, 255),
            ["Tri"] = Color(200, 200, 200, 255),
            ["Accent"] = Color(0, 160, 200),
            ["Highlight"] = Color(40, 40, 40, 255),
            ["Main Text"] = color_black,
            ["Secondary Text"] = Color(20, 20, 20),
            ["Outline"] = color_black
        },

        toggles = {
            ["Outlines"] = false
        }
    }
)

theme.registerTheme(THEME_UI, "ui.clear", "Clear", 
    {
        scheme = {
            ["Primary"] = Color(47, 47, 47, 100),
            ["Secondary"] = Color(44, 44, 44, 100),
            ["Tri"] = Color(38, 38, 38, 100),
            ["Accent"] = Color(0, 160, 200),
            ["Highlight"] = Color(57, 57, 57, 255),
            ["Main Text"] = color_white,
            ["Secondary Text"] = Color(200, 200, 200),
            ["Outline"] = color_black
        },

        toggles = {
            ["Outlines"] = false
        }
    }
)

-----------------------------
-- Register Zone Themes
-----------------------------
theme.registerTheme(THEME_ZONES, "zones.default", "Default Zones", 
    {
        isDefault = true,
        scheme = {
            ["Start Zone"] = Color(255, 255, 255),
            ["End Zone"] = Color(255, 0, 0),
            ["Bonus Start"] = Color(127, 140, 141),
            ["Bonus End"] = Color(52, 73, 118)
    },

    material = "zone/default",
    width = 1
})

theme.registerTheme(THEME_ZONES, "zones.kawaii", "Kawaii Zones", 
{
    scheme = {
        ["Start Zone"] = Color(0, 255, 150),
        ["End Zone"] = Color(255, 80, 80),
        ["Bonus Start"] = Color(80, 80, 255),
        ["Bonus End"] = Color(200, 50, 255)
    },

    material = "zone/default",
    width = 1,
    simple = false
})

theme.registerTheme(THEME_ZONES, "zones.blacky", "Blacky Zones", 
{
    scheme = {
        ["Start Zone"] = Color(0, 150, 0),
        ["End Zone"] = Color(150, 0, 0),
        ["Bonus Start"] = Color(0, 0, 255),
        ["Bonus End"] = Color(255, 0, 0)
    },

    material = "zone/bluelightning",
    width = 15,
    simple = false
})

theme.registerTheme(THEME_ZONES, "zones.velocity", "Velocity Zones", 
{
    scheme = {
        ["Start Zone"] = Color(255, 255, 255),
        ["End Zone"] = Color(255, 0, 0),
        ["Bonus Start"] = Color(127, 140, 141),
        ["Bonus End"] = Color(52, 73, 118)
    },

    material = "zone/velocity",
    width = 10,
    simple = true
})

-------------------------------------------------------
-- Huds have some seperate distinct parts to them
-- Seperating them allows for the most customisability
-------------------------------------------------------
MODULE_MAIN = 1 
MODULE_MAPINFO = 2 
MODULE_KEYS = 3 
MODULE_SSJHUD = 4 
MODULE_STRAFETRAIN = 5 
MODULE_SPECS = 6

-----------------------------
-- Momentum HUD
-----------------------------
theme.registerTheme(THEME_HUD, "hud.momentum", "Momentum",
    {
        base = nil,

        modules = {

        }
    }
)

-----------------------------
-- Call Quick Update
-----------------------------
function theme.callUpdate(type)
    hook.Run("theme.update", type, theme.getTheme(type))
end 

-----------------------------
-- Set Theme
-----------------------------
function theme.setTheme(type, schemeId) 
    if not theme.themes[type] or not theme.themes[type][schemeId] then return end

    theme.selected[type] = schemeId 
    theme.saveSelections()
    theme.callUpdate(type)
end

-----------------------------
-- Get Theme
-----------------------------
function theme.getTheme(type)
    local selected = theme.selected[type] 
    return theme.themes[type][selected]
end 

local themeSaveFile = "timer/themes.txt"

-----------------------------
-- Save Theme
-----------------------------
function theme.saveSelections()
    local data = {
        selected = theme.selected,
        overrides = theme.overrides or {},
        custom = {}
    }

    -- Save all custom themes
    for type, themes in pairs(theme.themes) do 
        for id, t in pairs(themes) do 
            if t.settings and t.settings.isCustom then 
                data.custom[type] = data.custom[type] or {}
                data.custom[type][id] = {
                    name = t.name,
                    settings = {
                        isCustom = true,
                        scheme = t.settings.scheme,
                        material = t.settings.material,
                        width = t.settings.width,
                        simple = t.settings.simple
                    }
                }
            end
        end
    end

    file.CreateDir("timer")
    file.Write(themeSaveFile, util.TableToJSON(data, true))
end

function theme.loadSelections()
    if not file.Exists(themeSaveFile, "DATA") then return end 

    local raw = file.Read(themeSaveFile, "DATA")
    local data = util.JSONToTable(raw)
    if not istable(data) then return end 

    for type, themes in pairs(data.custom or {}) do 
        for id, t in pairs(themes) do
            theme.registerTheme(type, id, t.name, t.settings)
        end
    end

    for type, schemeId in pairs(data.selected or {}) do 
        if theme.themes[type] and theme.themes[type][schemeId] then
            theme.selected[type] = schemeId
        end
    end

    theme.overrides = data.overrides or {}
    for type, themes in pairs(theme.overrides) do 
        for id, scheme in pairs(themes) do 
            if theme.themes[type] and theme.themes[type][id] then 
                theme.themes[type][id].settings.scheme = scheme
            end
        end
    end
end

function theme.InitializeSelections()
    theme.loadSelections()

    for type, schemeId in pairs(theme.selected) do 
        if schemeId then 
            theme.callUpdate(type)
        end
    end
end