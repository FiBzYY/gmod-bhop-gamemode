local PANEL = {}

-- {name, desc, type, data: {}}
local settings = {
    ["trainer_css_section"] = {
        {"trainer_enabled_title", "trainer_enabled_desc", UISETTING_CVAR, {"bhop_strafetrainer", "bool"}},
        {"trainer_interval_title", "trainer_interval_desc", UISETTING_CVAR, {"bhop_strafetrainer_interval", "int"}},
        {"trainer_ground_title", "trainer_ground_desc", UISETTING_CVAR, {"bhop_strafetrainer_ground", "bool"}},
    },

    ["trainer_momentum_section"] = {
        {"trainer_mode_title", "trainer_mode_desc", UISETTING_DROPDOWN, {"bhop_strafesync_mode", {{"disabled", 0}, {"trainer_bar_full", 1}, {"trainer_bar_half", 2}, {"trainer_bar_indicator", 3}, {"trainer_bar_sync", 4}} }},
        {"trainer_dynamic_title", "trainer_dynamic_desc", UISETTING_CVAR, {"bhop_strafesync_dynamic", "bool"}},
        {"trainer_flip_title", "trainer_flip_desc", UISETTING_CVAR, {"bhop_strafesync_flip", "bool"}},
        {"trainer_gaincolour_title", "trainer_gaincolour_desc", UISETTING_CVAR, {"bhop_strafesync_gaincolor", "bool"}}
    },

    ["trainer_keys_section"] = {
        {"trainer_hiterror_title", "trainer_hiterror_desc", UISETTING_CVAR, {"bhop_hiterrormeter", "bool"}}
    },

    ["Roblox Gauge"] = {
        {"Gauge", "If it’s in the blue ur strafing too slow and red is too fast. Keep it in the middle as best as you can.", UISETTING_CVAR, {"bhop_gauge", "bool"}}
    },

    ["trainer_landing_section"] = {
        {"trainer_landing_title", "trainer_landing_desc", UISETTING_CVAR, {"bhop_landing_prediction", "bool"}},
        {"trainer_landing_live_title", "trainer_landing_live_desc", UISETTING_CVAR, {"bhop_landing_prediction_live", "bool"}}
    },

    ["Dead Zones"] = {
        {"Dead Zones", "Draw velocity and deadzone markers in the camera.", UISETTING_CVAR, {"bhop_deadzones", "bool"}}
    }
}

function PANEL:Start()
    self:SetSettings(settings)
end

vgui.Register("vgui.trainsettings", PANEL, "vgui.settingbase")
