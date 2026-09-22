--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/vip//paint.sv_paint.lua
		desc: server paint Module 
---------------------------------------------------------------------------]]

local ct, OBS_MODE_NONE = CurTime, OBS_MODE_NONE
local PD_COL, PD_SIZE = "jcs_paint_col", "jcs_paint_size"

local function CanPaint(client)
    if not IsValid(client) then return false end
    return VIP:HasAccess(client, "paint")
end

-----------------------------
-- Paint Load On Join
-----------------------------
function Paint:PaintOnJoin(client)
    local col = tonumber(client:GetPData(PD_COL, 0)) or 0
    local size = tonumber(client:GetPData(PD_SIZE, 1)) or 1

    Paint.PlayerPaintColour[client] = col
    Paint.PlayerPaintSize[client] = size
end

-----------------------------
-- +Paint Command
-----------------------------
concommand.Add("+paint", function(client)
    if not CanPaint(client) then return end

    local tr = Paint:TraceEye(client)
    if tr then
        Paint.LastPaintPos[client] = tr.HitPos
    end
    Paint.PaintingHeld[client] = true 
end)

-----------------------------
-- -Paint Command
-----------------------------
concommand.Add("-paint", function(client)
    Paint.PaintingHeld[client] = false 
end)

local nextPaintTick = {}

function Paint:RemovePlayer(client)
    nextPaintTick[client] = nil
    self.LastPaintPos[client] = nil
    self.PaintingHeld[client] = nil
    self.PlayerPaintColour[client] = nil
    self.PlayerPaintSize[client] = nil
end

-----------------------------
-- Handle Paint Drawing
-----------------------------
function Paint:PaintDrawing(client, cmd)
    if not Paint.PaintingHeld[client] then return end 
    if not CanPaint(client) then
        Paint.PaintingHeld[client] = false
        return
    end

    if not client:Alive() or client:GetObserverMode() ~= OBS_MODE_NONE then return end

    -- Throttle per-player --
    nextPaintTick[client] = nextPaintTick[client] or 0
    if ct() < nextPaintTick[client] then return end 
    nextPaintTick[client] = ct() + Paint.TickInterval

    local tr = Paint:TraceEye(client)
    if not tr or not tr.Hit then return end 

    if not Paint.LastPaintPos[client] or Paint.LastPaintPos[client]:DistToSqr(tr.HitPos) > Paint.Distance then
        Paint.LastPaintPos[client] = tr.HitPos
        Paint:AddPaint(client, Paint.PlayerPaintColour[client], Paint.PlayerPaintSize[client])
    end
end

-----------------------------
-- Open Menu
-----------------------------
local function PaintOpen(client, args)
    local allowed, level = VIP:HasAccess(client, "paint")
    if not allowed then 
        PLAYER:Print(client, "You need to be ", UTIL.Colour["Notification"], VIP.Ranks[level] or "VIP+", color_white, " to use the paint system.")
        return
    end

    NETWORK:StartNetworkMessage(client, "paint", 1, 0)
end
Command:Register({"paint", "painter", "spray"}, PaintOpen)

-----------------------------
-- Networking
-----------------------------
NETWORK:GetNetworkMessage("paintCallback", function(client, data)
    if not CanPaint(client) then return end

    local key = data[1] 
    local var = data[2] 

    if key == 2 then 
        local oldSize = Paint.PlayerPaintSize[client] or 1
        local newID = (oldSize == 1 and 2) or (oldSize == 2 and 3) or 1
        Paint.PlayerPaintSize[client] = newID
        client:SetPData(PD_SIZE, newID)
        local sizeMap = {[1] = 16, [2] = 32, [3] = 64}
        local newSize = sizeMap[newID] or 16

        NETWORK:StartNetworkMessage(client, "paint", 2, newSize)
    elseif key == 3 then 
        Paint.PlayerPaintColour[client] = var or 0
        client:SetPData(PD_COL, Paint.PlayerPaintColour[client])
    end
end)
