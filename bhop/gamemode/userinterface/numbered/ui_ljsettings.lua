--[[------------------------------------------------------------------------
    Bunny Hop
        file: userinterface/numbered/ui_ljsettings.lua
        desc: Longjump settings and help using the numbered UI.
---------------------------------------------------------------------------]]

local settings = {
    {"lj_enabled", "LJ stats"},
    {"lj_hud", "Result panel"},
    {"lj_chat", "Chat output"},
    {"lj_console", "Console breakdown"},
    {"lj_observer", "Spectated players"},
    {"lj_bhop", "Repeated bhops"},
    {"lj_all", "Show all (including invalid)"},
    {"lj_sound", "Sounds"}
}

local minimums = {0, 200, 220, 240, 260, 280, 300}

UI:AddListener("ljsettings", function()
    local client = LocalPlayer()
    if not IsValid(client) then return end

    local panel
    local options = {}
    for i, setting in ipairs(settings) do
        local key = setting[1]
        options[i] = {
            name = setting[2],
            bool = SETTING:Get(client, key),
            ["function"] = function()
                SETTING:SetClient(key, not SETTING:Get(client, key))
            end
        }
    end

    local minimumOption = #options + 1
    options[minimumOption] = {
        name = "Minimum distance: " .. SETTING:Get(client, "lj_minimum"),
        ["function"] = function()
            local current = SETTING:Get(client, "lj_minimum")
            local value = 0
            for _, minimum in ipairs(minimums) do
                if minimum > current then
                    value = minimum
                    break
                end
            end

            SETTING:SetClient("lj_minimum", value)
        end
    }

    panel = UI:NumberedUIPanel("Longjump settings", unpack(options))

    function panel:OnThink()
        for i, setting in ipairs(settings) do
            if self.options[i].bool ~= SETTING:Get(client, setting[1]) then
                self:UpdateOptionBool(i)
            end
        end

        local title = "Minimum distance: " .. SETTING:Get(client, "lj_minimum")
        if self.options[minimumOption].name ~= title then self:UpdateOption(minimumOption, title) end
    end
end)

UI:AddListener("ljhelp", function()
    UI:NumberedUIPanel("Longjump help",
        {name = "!lj toggles stats; !ljsettings opens preferences."},
        {name = "!ljpanel toggles the completed-jump panel."},
        {name = "!ljsound toggles sounds for valid LJ/CJ at 260+ units."},
        {name = "LJ / CJ: jump after resting / while starting to duck."},
        {name = "WJ: hop after a fall; BJ: hop after one jump."},
        {name = "Further hops are Bhop; leaving a ladder starts LAJ."},
        {name = "Gain/loss: speed gained/lost in units per second."},
        {name = "Sync: gaining strafe ticks divided by tracked ticks."},
        {name = "Show all includes up/down jumps and marked invalid attempts."},
        {name = "Minimum distance cycles from 0 to 300 units."},
        {name = "Console has each strafe's key, gain, loss, sync and ticks."},
        {name = "This base reports landed jumps; it does not save records."})
end)