local PANEL = {}

function PANEL:Start()
    self:SetTitle("Your world records")
    self:InitScrollPanel({"Map", "Tier", "Time"}, 3, {0, 1, 2})
    self:AddStyleMode(1, 1, true)
    self:RequestData("worldrecords", {self:GetMode(), self:GetStyle()}, function(index, data)
        return {data.map, TIMER:FormatTier(data.tier), TIMER:GetFormatted(tonumber(data.time))}
    end)

    function self:OnUpdate()
        self:RequestData("worldrecords", {self:GetMode(), self:GetStyle()}, function(index, data)
            return {data.map, TIMER:FormatTier(data.tier), TIMER:GetFormatted(tonumber(data.time))}
        end)
    end
end 

vgui.Register("vgui.worldrecords", PANEL, "vgui.scrollbase")
