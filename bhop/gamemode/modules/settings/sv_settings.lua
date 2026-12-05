--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/settings/sv_settings.lua
		desc: SQL stored player settings module
---------------------------------------------------------------------------]]

local function NormalizeValue(setting, value)
    local info = SETTING.types[setting]
    if not info then return end

    if info.ty == SETTINGTYPE_STR then
        if type(value) ~= "string" then return end
        return value
    elseif info.ty == SETTINGTYPE_INT then
        local number = tonumber(value)
        if not number then return end
        if setting == "lj_minimum" then
            if number ~= number then return end
            number = math.Clamp(number, 0, 300)
        end

        return math.floor(number)
    elseif info.ty == SETTINGTYPE_BOOL then
        if type(value) == "boolean" then return value end
        if value == 1 or value == "1" or value == "true" then return true end
        if value == 0 or value == "0" or value == "false" then return false end
    end
end

function SETTING:Set(client, setting, value)
    value = NormalizeValue(setting, value)

    if not IsValid(client) or value == nil then return end

    client.settings = client.settings or {}
    client.settings[setting] = value

    self:Save(client, setting, value)

    NETWORK:StartNetworkMessage(client, "SettingsBulk", { [setting] = value })
    return value
end

NETWORK:GetNetworkMessage("SettingSet", function(client, data)
    SETTING:Set(client, data[1], data[2])
end)

-----------------------------
-- Settings Save
-----------------------------
function SETTING:Save(client, setting, value)
    local sid64 = client:SteamID64()

    if self.types[setting] and self.types[setting].ty == SETTINGTYPE_BOOL then 
        local raw = value
        value = (raw == true or raw == 1 or raw == "1" or raw == "true")
    end

    local strVal = self:ConvertTo(setting, value)
    if strVal == nil then return end

    SQL:Start(string.format(
        "INSERT INTO bhop_settings (steamid64, setting, value) VALUES (%s, %s, %s)",
        SQL:Escape(sid64),
        SQL:Escape(setting),
        SQL:Escape(strVal)
    ) .. SQL:Upsert("steamid64, setting", "value = VALUES(value)"))
end

function PLAYER:LoadSettings(client)
    if not IsValid(client) then return end

    SQL:Start("SELECT setting, value FROM bhop_settings WHERE steamid64 = '" .. client:SteamID64() .. "'", function(data)
        if not IsValid(client) or not data then return end

        client.settings = client.settings or {}

        local sendTbl = {}

        for i = 1, #data do 
            local row = data[i]

            local setting = row.setting
            local val = SETTING:ConvertFrom(setting, row.value)

            client.settings[setting] = val
            sendTbl[setting] = val
        end

        NETWORK:StartNetworkMessage(client, "SettingsBulk", sendTbl)
    end)
end

-----------------------------
-- Save on disconnected
-----------------------------
function PLAYER:SaveAllSettings(client)
    if not client.settings then return end

    for setting, value in pairs(client.settings) do 
        SETTING:Save(client, setting, value)
    end
end
