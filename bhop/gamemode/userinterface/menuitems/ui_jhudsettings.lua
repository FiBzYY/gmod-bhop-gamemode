local PANEL = {}

-- {name, desc, type, data: {}}
local settings = {
    {"jhud_enabled_title", "jhud_enabled_desc", UISETTING_MODULE, {"ssj_hud"}},
    {"jhud_momentum_title", "jhud_momentum_desc", UISETTING_CVAR, {"bhop_jhudmom", "bool"}},
    {"jhud_kawaii_title", "jhud_kawaii_desc", UISETTING_CVAR, {"bhop_kawaiijhud", "bool"}},
    {"jhud_fade_title", "jhud_fade_desc", UISETTING_CVAR, {"bhop_ssj_fadeduration", "bar", 0, 10, 2}},
    {"jhud_speedcolours_title", "jhud_speedcolours_desc", UISETTING_CVAR, {"bhop_speecolors", "float"}},
    {"jhud_offsets_title", "jhud_offsets_desc", UISETTING_CVAR, {"bhop_offsets", "bool"}},
    {"jhud_firstjump_title", "jhud_firstjump_desc", UISETTING_CVAR, {"bhop_fjthud", "bool"}},
    {"jhud_scroll_title", "jhud_scroll_desc", UISETTING_CVAR, {"bhop_perfprinter_hud", "bool"}}
}

function PANEL:Start()
    self:SetSettings(settings)
end 

vgui.Register("vgui.jhudsettings", PANEL, "vgui.settingbase")