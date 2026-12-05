--[[------------------------------------------------------------------------
    Bunny Hop
        file: userinterface/numbered/ui_autorestart.lua
        desc: Saved automatic restart options.
---------------------------------------------------------------------------]]

local settings = {
    {"autorestart_pb", "When over your PB"},
    {"autorestart_finish", "After finishing a run"}
}

UI:AddListener("autorestart", function()
    local client = LocalPlayer()
    if not IsValid(client) then return end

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

    local panel = UI:NumberedUIPanel("Auto restart", unpack(options))

    function panel:OnThink()
        for i, setting in ipairs(settings) do
            if self.options[i].bool ~= SETTING:Get(client, setting[1]) then
                self:UpdateOptionBool(i)
            end
        end
    end
end)