local PANEL = {}

-- {name, desc, type, data: {}}
local settings = {
    ["settings_main"] = {
        {"ssj_title", "ssj_desc", UISETTING_MODULE, {"ssj_enabled"}},
        {"prestrafe_title", "prestrafe_desc", UISETTING_MODULE, {"ssj_prestrafe"}},
        {"ssj_firstjump_title", "ssj_firstjump_desc", UISETTING_MODULE, {"ssj_firstjump"}},
        {"ssj_jumpfrequency_title", "ssj_jumpfrequency_desc", UISETTING_MODULE, {"ssj_jumpfrequency"}},
        {"ssj_jumponce_title", "ssj_jumponce_desc", UISETTING_MODULE, {"ssj_jumponce"}},
    },

    ["settings_stats"] = {
        {"ssj_height_title", "ssj_height_desc", UISETTING_MODULE, {"ssj_height"}},
        {"ssj_speed_title", "ssj_speed_desc", UISETTING_MODULE, {"ssj_speed"}},
        {"ssj_gain_title", "ssj_gain_desc", UISETTING_MODULE, {"ssj_gain"}},
        {"ssj_strafes_title", "ssj_strafes_desc", UISETTING_MODULE, {"ssj_strafes"}},
        {"ssj_timediff_title", "ssj_timediff_desc", UISETTING_MODULE, {"ssj_timediff"}},
        {"ssj_maxheight_title", "ssj_maxheight_desc", UISETTING_MODULE, {"ssj_maxheight"}},
        {"ssj_time_title", "ssj_time_desc", UISETTING_MODULE, {"ssj_time"}},
        {"ssj_jss_title", "ssj_jss_desc", UISETTING_MODULE, {"ssj_jss"}},
        {"ssj_eff_title", "ssj_eff_desc", UISETTING_MODULE, {"ssj_eff"}},
        {"ssj_sync_title", "ssj_sync_desc", UISETTING_MODULE, {"ssj_sync"}},
        {"ssj_off_title", "ssj_off_desc", UISETTING_MODULE, {"ssj_off"}},
        {"ssj_deadair_title", "ssj_deadair_desc", UISETTING_MODULE, {"ssj_deadair"}},
    },

    ["settings_messages"] = {
        {"ssj_chat_title", "ssj_chat_desc", UISETTING_MODULE, {"ssj_chat"}},
        {"ssj_shorten_title", "ssj_shorten_desc", UISETTING_MODULE, {"ssj_shorten"}},
        {"ssj_console_title", "ssj_console_desc", UISETTING_MODULE, {"ssj_console"}},
        {"ssj_observer_title", "ssj_observer_desc", UISETTING_MODULE, {"ssj_observer"}},
    }
}

function PANEL:Start()
    self:SetSettings(settings)
end

vgui.Register("vgui.strafesettings", PANEL, "vgui.settingbase")