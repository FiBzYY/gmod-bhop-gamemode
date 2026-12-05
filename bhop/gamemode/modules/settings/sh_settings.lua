--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: modules/settings/sh_settings.lua
		desc: MySQL stored player settings module
---------------------------------------------------------------------------]]

SETTING = SETTING or {}
SETTING.types = SETTING.types or {}

SETTINGTYPE_STR = 1
SETTINGTYPE_INT = 2 
SETTINGTYPE_BOOL = 3

local lp = LocalPlayer

-----------------------------
-- Register Settings
-----------------------------
function SETTING:Register(setting, ty, default)
    self.types[setting] = {ty = ty, default = default}
end 

-----------------------------
-- Get Settings
-----------------------------
function SETTING:Get(client, setting)
    if not client.settings then return self.types[setting].default end 
    if client.settings[setting] ~= nil then
        return client.settings[setting]
    else
        return self.types[setting].default 
    end
end 

-----------------------------
-- Convert To
-----------------------------
function SETTING:ConvertTo(setting, value)
    if not self.types[setting] then return end 
    local ty = self.types[setting].ty 

    if ty == SETTINGTYPE_STR then 
        return value 
    elseif ty == SETTINGTYPE_INT then 
        return tostring(value)
    elseif ty == SETTINGTYPE_BOOL then 
        return value and "1" or "0"
    end 
end 

-----------------------------
-- Convert From
-----------------------------
function SETTING:ConvertFrom(setting, value)
    if not self.types[setting] then return end 
    local ty = self.types[setting].ty 

    if ty == SETTINGTYPE_STR then 
        return value 
    elseif ty == SETTINGTYPE_INT then 
        return tonumber(value)
    elseif ty == SETTINGTYPE_BOOL then 
        return tonumber(value) == 1 and true or false 
    end 
end 

if CLIENT then 
    function SETTING:SetClient(setting, value)
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        ply.settings = ply.settings or {}
        ply.settings[setting] = value 

        NETWORK:StartNetworkMessage(false, "SettingSet", setting, value)
    end 

    NETWORK:GetNetworkMessage("SettingsBulk", function(_, data)
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local settings = data[1]

        ply.settings = ply.settings or {}

        for setting, value in pairs(settings) do
            ply.settings[setting] = value
        end

        ply.settings_loaded = true
    end)
end

-----------------------------
-- SSJ Settings
-----------------------------
SETTING:Register("ssj_enabled", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_prestrafe", SETTINGTYPE_BOOL, true)
SETTING:Register("ssj_firstjump", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_jumpfrequency", SETTINGTYPE_INT, 1)
SETTING:Register("ssj_jumponce", SETTINGTYPE_INT, 6)
SETTING:Register("ssj_height", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_speed", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_gain", SETTINGTYPE_BOOL, true)
SETTING:Register("ssj_strafes", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_jss", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_eff", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_sync", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_off", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_chat", SETTINGTYPE_BOOL, true)
SETTING:Register("ssj_hud", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_console", SETTINGTYPE_BOOL, true)
SETTING:Register("ssj_observer", SETTINGTYPE_BOOL, true)
SETTING:Register("ssj_timediff", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_time", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_deadair", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_shorten", SETTINGTYPE_BOOL, false)
SETTING:Register("ssj_maxheight", SETTINGTYPE_BOOL, false)

-----------------------------
-- Longjump Settings
-----------------------------
SETTING:Register("lj_enabled", SETTINGTYPE_BOOL, false)
SETTING:Register("lj_chat", SETTINGTYPE_BOOL, true)
SETTING:Register("lj_console", SETTINGTYPE_BOOL, true)
SETTING:Register("lj_hud", SETTINGTYPE_BOOL, true)
SETTING:Register("lj_sound", SETTINGTYPE_BOOL, true)
SETTING:Register("lj_observer", SETTINGTYPE_BOOL, true)
SETTING:Register("lj_bhop", SETTINGTYPE_BOOL, false)
SETTING:Register("lj_all", SETTINGTYPE_BOOL, false)
SETTING:Register("lj_minimum", SETTINGTYPE_INT, 0)

-----------------------------
-- Timer Settings
-----------------------------
SETTING:Register("timer_path", SETTINGTYPE_BOOL, false)
SETTING:Register("autorestart_pb", SETTINGTYPE_BOOL, false)
SETTING:Register("autorestart_finish", SETTINGTYPE_BOOL, false)

-----------------------------
-- Strafe Trainer
-----------------------------
SETTING:Register("trainer_enabled", SETTINGTYPE_BOOL, false)

-----------------------------
-- Misc
-----------------------------
SETTING:Register("nogun", SETTINGTYPE_BOOL, false)
SETTING:Register("nodecals", SETTINGTYPE_BOOL, false)
SETTING:Register("falldamagesound", SETTINGTYPE_BOOL, false)

-----------------------------
-- Stages
-----------------------------
SETTING:Register("stagemsg", SETTINGTYPE_BOOL, true)
