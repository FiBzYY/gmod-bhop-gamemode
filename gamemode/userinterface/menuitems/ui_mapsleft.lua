-- DO TO: Menu clicking Maps left and personal records have lag.
-- DO TO: Move to pan. do the same lag fix as nominate UI or fix RequestData scrolling networking

local PANEL = {}

local function Nominate(mp)
    return function()
        LocalPlayer():ConCommand("say !nominate " .. mp)
        UI:ToggleMainmenu()
    end
end

function PANEL:Start()
    self:SetTitle("Showing maps left")
    self:InitScrollPanel({"Map", "Tier"}, 2, {0, 1})
    self:AddStyleMode(1, 1, true)

    self:SetOptionFunction(function(self, index, data)
        if data and data.map then
            Nominate(data.map)()
        end
    end)

    self:RequestData("mapsleft", {self:GetMode(), self:GetStyle()}, function(index, data)
        return {data.map, TIMER:FormatTier(data.tier)}
    end)

    function self:OnUpdate()
        self:RequestData("mapsleft", {self:GetMode(), self:GetStyle()}, function(index, data)
            return {data.map, TIMER:FormatTier(data.tier)}
        end)
    end
end

vgui.Register("vgui.mapsleft", PANEL, "vgui.scrollbase")
