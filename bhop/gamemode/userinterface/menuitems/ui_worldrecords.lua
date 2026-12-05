local PANEL = {}

function PANEL:Start()
    self:SetTitle(L("menu_worldrecords_title"))
    self:InitScrollPanel({L("menu_map"), L("menu_tier"), L("menu_time")}, 3, {0, 1, 2})
    self:AddStyleMode(1, 1, true)
    self:SetOptionFunction(function(_, index, data)
        UI:ShowRecordStatistics(self, data.map, self:GetMode(), self:GetStyle())
    end)
    self:RequestData("worldrecords", {self:GetMode(), self:GetStyle()}, function(index, data)
        return {data.map, TIMER:FormatTier(data.tier), TIMER:GetFormatted(tonumber(data.time))}
    end)

    function self:OnUpdate()
        self.recordrequest = nil
        if IsValid(self.tmp) then self.tmp:Remove() end

        self:RequestData("worldrecords", {self:GetMode(), self:GetStyle()}, function(index, data)
            return {data.map, TIMER:FormatTier(data.tier), TIMER:GetFormatted(tonumber(data.time))}
        end)
    end
end 

function PANEL:OnRemove()
    if IsValid(self.tmp) then self.tmp:Remove() end
end

vgui.Register("vgui.worldrecords", PANEL, "vgui.scrollbase")