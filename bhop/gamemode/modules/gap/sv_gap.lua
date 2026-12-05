--[[------------------------------------------------------------------------
     Bunny Hop
		    file by: fibzy

		    file: modules/gap/sv_gap.lua
		    desc: Ported gap from CS:S
---------------------------------------------------------------------------]]

-----------------------------
-- Open Menu
-----------------------------
local function GapOpen(client, args)
    local level = client:GetNWInt("vipLevel", 0) 
    if level < 1 then 
        PLAYER:Print(client, "You need to be ",  UTIL.Colour["Notification"], "VIP [Level 1] ", color_white, "or higher to use the paint system.")
        return
    end

    NETWORK:StartNetworkMessage(client, "gap", 1, 0)
end
Command:Register({"gap", "gaphelper"}, GapOpen)

-----------------------------
-- Networking
-----------------------------
NETWORK:GetNetworkMessage("gapCallback", function(client, data)
    local key = data[1] 
    local var = data[2] 

    if key == 2 then 
        local oldSize = Paint.PlayerPaintSize[client] or 1
        local newID = (oldSize == 1 and 2) or (oldSize == 2 and 3) or 1
        Paint.PlayerPaintSize[client] = newID
        client:SetPData(PD_SIZE, newID)
        local sizeMap = {[1] = 16, [2] = 32, [3] = 64}
        local newSize = sizeMap[newID] or 16

        NETWORK:StartNetworkMessage(client, "gap", 2, newSize)
    elseif key == 3 then 
        Paint.PlayerPaintColour[client] = var or 0
        client:SetPData(PD_COL, Paint.PlayerPaintColour[client])
    end
end)