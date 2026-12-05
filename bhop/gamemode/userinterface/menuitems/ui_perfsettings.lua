local PANEL = {}

-- {name, desc, type, data = {cvar_name, "bool"}}
local settings = {
    ["settings_graphics"] = {
        {"performance_sky_title", "performance_sky_desc", UISETTING_CVAR, {"bhop_3dsky_toggle", "bool"}},
        {"performance_shadows_title", "performance_shadows_desc", UISETTING_CVAR, {"r_shadows", "bool"}},
        {"performance_specular_title", "performance_specular_desc", UISETTING_CVAR, {"mat_specular", "bool"}},
        {"performance_decals_title", "performance_decals_desc", UISETTING_CVAR, {"bhop_disabledecals", "bool"}},
        {"performance_muzzleflash_title", "performance_muzzleflash_desc", UISETTING_CVAR, {"bhop_muzzleflash", "bool"}},
        {"performance_motionblur_title", "performance_motionblur_desc", UISETTING_CVAR, {"mat_motion_blur_enabled", "bool"}}
    },

    ["settings_performance"] = {
        {"performance_multicore_title", "performance_multicore_desc", UISETTING_CVAR, {"gmod_mcore_test", "bool"}},
        {"performance_particles_title", "performance_particles_desc", UISETTING_CVAR, {"r_drawflecks", "bool"}},
        {"performance_lighting_title", "performance_lighting_desc", UISETTING_CVAR, {"r_dynamic", "bool"}},
        {"performance_bloom_title", "performance_bloom_desc", UISETTING_CVAR, {"mat_disable_bloom", "bool"}},
        {"performance_animations_title", "performance_animations_desc", UISETTING_CVAR, {"bhop_disable_anims", "bool"}}
    },

    ["settings_visibility"] = {
        {"performance_fog_title", "performance_fog_desc", UISETTING_CVAR, {"bhop_fog", "bool", true}},
        {"performance_players_title", "performance_players_desc", UISETTING_CVAR, {"bhop_showplayers", "bool"}},
        {"performance_gore_title", "performance_gore_desc", UISETTING_CVAR, {"violence_hblood", "bool"}},
    },

    ["settings_water"] = {
        {"performance_water_title", "performance_water_desc", UISETTING_CVAR, {"bhop_water_toggle", "bool"}},
    }
}

function PANEL:Start()
    self:SetSettings(settings)
end 

vgui.Register("vgui.perfsettings", PANEL, "vgui.settingbase")