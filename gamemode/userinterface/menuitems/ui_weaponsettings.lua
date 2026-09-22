local PANEL = {}

-- {name, desc, type, data: {}}
local settings = {
    {"weapons_pickup_title", "weapons_pickup_desc", UISETTING_MODULE, {"nogun"}},
    {"weapons_sounds_title", "weapons_sounds_desc", UISETTING_CVAR, {"bhop_gunsounds", "bool"}},
    {"weapons_flip_title", "weapons_flip_desc", UISETTING_CVAR, {"bhop_flipweapons", "bool"}},
    {"weapons_sway_title", "weapons_sway_desc", UISETTING_CVAR, {"bhop_weaponsway", "bool"}},
    {"weapons_autoshoot_title", "weapons_autoshoot_desc", UISETTING_CVAR, {"bhop_autoshoot", "bool"}},
    {"weapons_muzzleflash_title", "weapons_muzzleflash_desc", UISETTING_CVAR, {"bhop_muzzleflash", "bool"}},
    {"weapons_hide_title", "weapons_hide_desc", UISETTING_CVAR, {"bhop_nogun", "bool"}},
    {"weapons_crosshair_title", "weapons_crosshair_desc", UISETTING_CVAR, {"bhop_crosshair", "bool"}}
}

function PANEL:Start()
    self:SetSettings(settings)
end 

vgui.Register("vgui.weaponsettings", PANEL, "vgui.settingbase")