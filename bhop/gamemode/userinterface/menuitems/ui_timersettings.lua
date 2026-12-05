local PANEL = {}

-- {name, desc, type, data: {}}
local settings = {
    ["menu_general"] = {
        {"settings_language_title", "settings_language_desc", UISETTING_DROPDOWN, {"jcs_setlang", {{"language_en", "en"}, {"language_fr", "fr"}, {"language_zh_cn", "zh-cn"}}, function()
            return LANG:GetPlayerLang()
        end}},
        {"settings_hudscale_title", "settings_hudscale_desc", UISETTING_DROPDOWN, {"bhop_hudscale", {{"0.5", 0.5}, {"0.6", 0.6}, {"1", 1}, {"1.1", 1.1}, {"1.2", 1.2}} }},
        {"settings_hudscale_mode_title", "settings_hudscale_mode_desc", UISETTING_CVAR, {"bhop_hudscale_mode", "bool"}},
        {"settings_nulls_title", "settings_nulls_desc", UISETTING_DROPDOWN, {"bhop_nulls", {{"settings_nulls_off", 0}, {"settings_nulls_on", 1}, {"settings_nulls_air", 2}, {"settings_nulls_lowjump", 3}, {"settings_nulls_longjump", 4}} }},
        {"settings_release_forward_title", "settings_release_forward_desc", UISETTING_CVAR, {"bhop_release_forward_onjump", "bool"}},
        {"settings_landing_title", "settings_landing_desc", UISETTING_DROPDOWN, {"bhop_landing_mode", {{"settings_landing_default", 0}, {"settings_landing_css", 1}, {"settings_landing_haze", 2}} }},
        {"settings_smoothnoclip_title", "settings_smoothnoclip_desc", UISETTING_CVAR, {"bhop_smoothnoclip", "bool"}},
        {"settings_upjump_noclip_title", "settings_upjump_noclip_desc", UISETTING_CVAR, {"bhop_upjump_noclip", "bool"}},
        {"settings_fullbright_title", "settings_fullbright_desc", UISETTING_CVAR, {"bhop_toggle_fullbright", "bool"}},
        {"settings_autojump_title", "settings_autojump_desc", UISETTING_CVAR, {"bhop_autojump", "bool"}},
    },

    ["settings_timer"] = {
        {"settings_hints_title", "settings_hints_desc", UISETTING_CVAR, {"bhop_hints", "int"}},
        {"settings_hidespec_title", "settings_hidespec_desc", UISETTING_CVAR, {"bhop_hidespec", "bool"}},
        {"settings_truevel_title", "settings_truevel_desc", UISETTING_CVAR, {"bhop_truevel", "bool"}},
        -- {"settings_replay_path_title", "settings_replay_path_desc", UISETTING_MODULE, {"timer_path"}},
        {"settings_timediff_title", "settings_timediff_desc", UISETTING_CVAR, {"bhop_timediff", "bool"}},
        {"settings_stagemsg_title", "settings_stagemsg_desc", UISETTING_MODULE, {"stagemsg"}},
        {"settings_perfprinter_title", "settings_perfprinter_desc", UISETTING_CVAR, {"bhop_perfprinter", "bool"}}
    },

    ["settings_sounds"] = {
        {"settings_chatsound_title", "settings_chatsound_desc", UISETTING_CVAR, {"bhop_chatsound", "bool"}},
        {"settings_wrsounds_title", "settings_wrsounds_desc", UISETTING_CVAR, {"bhop_wrsounds", "bool"}},
        {"settings_badimprovement_title", "settings_badimprovement_desc", UISETTING_CVAR, {"bhop_badimprovement", "bool"}},
        {"settings_zonesounds_title", "settings_zonesounds_desc", UISETTING_CVAR, {"bhop_zonesounds", "bool"}},
        {"settings_footsteps_title", "settings_footsteps_desc", UISETTING_DROPDOWN, {"bhop_footstep_mode", {{"settings_footsteps_all", 0}, {"settings_footsteps_off", 1}, {"settings_footsteps_local", 2}, {"settings_footsteps_others", 3}} }},
        {"settings_gunsounds_title", "settings_gunsounds_desc", UISETTING_CVAR, {"bhop_gunsounds", "bool"}},
        {"settings_falldamage_title", "settings_falldamage_desc", UISETTING_MODULE, {"falldamagesound"}},
    },

    ["settings_view"] = {
        {"settings_viewpunch_title", "settings_viewpunch_desc", UISETTING_CVAR, {"bhop_viewpunch", "bool"}},
        {"settings_thirdperson_title", "settings_thirdperson_desc", UISETTING_CVAR, {"bhop_viewthird", "bool"}}
    }
}


function PANEL:Start()
    local ordered = {}
    for _, section in ipairs({"menu_general", "settings_timer", "settings_sounds", "settings_view"}) do
        ordered[#ordered + 1] = section
        for _, setting in ipairs(settings[section]) do
            ordered[#ordered + 1] = setting
        end
    end

    self:SetSettings(ordered)
end 

vgui.Register("vgui.timersettings", PANEL, "vgui.settingbase")