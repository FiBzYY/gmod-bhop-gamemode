-- DO TO: Menu clicking Maps left and personal records have lag.
-- DO TO: Move to pan. do the same lag fix as nominate UI or fix RequestData scrolling networking

local PANEL = {}

function PANEL:Start()
    self:SetTitle("Showing personal records")
    self:InitScrollPanel({"Map", "Tier", "Time"}, 3, {0, 1, 2})
    self:AddStyleMode(1, 1, true)
    self:RequestData("personalrecords", {self:GetMode(), self:GetStyle()}, function(index, data)
        return {data.map, TIMER:FormatTier(data.tier), TIMER:GetFormatted(tonumber(data.time))}
    end)

    function self:OnUpdate()
        self:RequestData("personalrecords", {self:GetMode(), self:GetStyle()}, function(index, data)
            return {data.map, TIMER:FormatTier(data.tier), TIMER:GetFormatted(tonumber(data.time))}
        end)
    end
end 

vgui.Register("vgui.personalrecords", PANEL, "vgui.scrollbase")
