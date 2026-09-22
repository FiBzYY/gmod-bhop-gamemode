local PANEL = {}

-- {name, desc, type, data: {}}
local settings = {
    {"misc_chatbox_title", "misc_chatbox_desc", UISETTING_CVAR, {"bhop_chatbox", "bool"}},
    {"misc_showkeys_title", "misc_showkeys_desc", UISETTING_CVAR, {"bhop_showkeys", "bool"}},
    {"misc_keys_position_title", "misc_keys_position_desc", UISETTING_CVAR, {"bhop_showkeys_position", "int"}},
    {"misc_keys_interval_title", "misc_keys_interval_desc", UISETTING_CVAR, {"bhop_showkeys_interval", "int"}},
    {"misc_perfprinter_title", "misc_perfprinter_desc", UISETTING_CVAR, {"bhop_perfprinter", "bool"}}
}

function PANEL:Start()
    self:SetSettings(settings)
end 

vgui.Register("vgui.miscsettings", PANEL, "vgui.settingbase")