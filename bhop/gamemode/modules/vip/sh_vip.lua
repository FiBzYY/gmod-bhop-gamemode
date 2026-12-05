--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa

		file: modules/vip/sh_vip.lua
		desc: shared VIP Module 
---------------------------------------------------------------------------]]

VIP = VIP or {}
VIP.Features = VIP.Features or {}
VIP.Ranks = {
    [1] = "VIP",
    [2] = "VIP+"
}

-----------------------------
-- Has VIP Access?
-----------------------------
function VIP:HasAccess(client, feature)
    local level = self:GetVIPLevel(client)
    local info = self:GetFeature(feature)
    if not info then return false, 0 end

    return info.access <= level, info.access
end 

-----------------------------
-- Register Features
-----------------------------
function VIP:RegisterFeature(feature, access, commands)
    self.Features[feature] = {
        access = access
    }

    if SERVER then 
        for k, v in pairs(commands) do 
        end 
    end 
end 

-----------------------------
-- Get Features
-----------------------------
function VIP:GetFeature(feature)
    return self.Features[feature] or false 
end 

-----------------------------
-- Get VIP Level
-----------------------------
function VIP:GetVIPLevel(client)
    return client:GetNWInt("vipLevel", 0)
end 

-----------------------------
-- Is Tier?
-----------------------------
function VIP:IsTier(client, ...)
	local level = client:GetNWInt("vipLevel", 0)

	for _, v in ipairs({...}) do 
		if level == v then return true end
	end

	return false
end

-- Paint Feature
VIP:RegisterFeature("paint", 2, {})