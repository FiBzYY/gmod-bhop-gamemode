--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

		file: modules/vip/paint/sv_paint.lua
		desc: Paint drawing and map saves
---------------------------------------------------------------------------]]

local ct, OBS_MODE_NONE = CurTime, OBS_MODE_NONE
local PD_COL, PD_SIZE = "jcs_paint_col", "jcs_paint_size"
local maxPoints, batchSize = 8192, 64
local maxBytes = 2 * 1024 * 1024
local drawings = {}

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

    self.PlayerPaintColour[client] = self.Colors[col] and col or 0
    self.PlayerPaintSize[client] = self.Sizes[size + 1] and size or 1
end

-----------------------------
-- One drawing per player and map
-----------------------------
local function GetDrawing(client)
    if not drawings[client] then
        drawings[client] = {points = {}, saved = 0}
    end

    return drawings[client]
end

local function ReadPoints(json)
    if not isstring(json) or #json > maxBytes then return end

    -- Each mark has eight numbers, so a full drawing exceeds the default JSON key limit.
    local points = util.JSONToTable(json, true)
    if not istable(points) or #points == 0 or #points > maxPoints then return end

    for i = 1, #points do
        local p = points[i]
        if not istable(p) or #p ~= 8 then return end
        for j = 1, 8 do
            if not isnumber(p[j]) or not (math.abs(p[j]) < math.huge) then return end
        end
        if p[7] == 0 or not Paint.Colors[p[7]] then return end
        if p[8] == 0 or not Paint.Sizes[p[8] + 1] then return end
    end

    return points
end

local function LoadDrawing(client, drawing, rows)
    if not rows or not rows[1] then
        PLAYER:Print(client, "You have no saved paint on this map.")
        return
    end

    local points = ReadPoints(rows[1].points)
    if not points then
        PLAYER:Print(client, "Your saved paint could not be read.")
        return
    end

    -- Replace the saved portion only. Keep marks drawn since the last save or load.
    local count = #points
    if count + #drawing.points - drawing.saved > maxPoints then
        PLAYER:Print(client, "Your saved and unsaved paint exceed the " .. maxPoints .. " mark limit.")
        return
    end

    for i = drawing.saved + 1, #drawing.points do
        points[#points + 1] = drawing.points[i]
    end

    drawing.points = points
    drawing.saved = count
    drawing.nextPoint = 1
    drawing.nextBatch = 0
    if count > batchSize * 20 then
        PLAYER:Print(client, "Loading " .. count .. " paint marks...")
    end
end

local function RequestPaint(client, save)
    local steamID = client:SteamID64()
    if not steamID or steamID == "0" then return end

    local drawing = GetDrawing(client)
    local cooldown = save and "nextSave" or "nextLoad"
    if ct() < (drawing[cooldown] or 0) then return end
    drawing[cooldown] = ct() + 2

    if drawing.pending or drawing.nextPoint then
        PLAYER:Print(client, "Please wait for your paint to finish saving or loading.")
        return
    end

    local map = SQL:Escape(game.GetMap())
    local uid = SQL:Escape(steamID)
    local count = #drawing.points
    local query
    if save then
        if count == 0 then
            PLAYER:Print(client, "You haven't painted anything on this map yet.")
            return
        end
        if count == drawing.saved then
            PLAYER:Print(client, "Your paint is already saved.")
            return
        end

        local json = util.TableToJSON(drawing.points)
        if not json or #json > maxBytes then
            PLAYER:Print(client, "Your paint could not be saved.")
            return
        end

        query = "INSERT INTO bhop_paint (steamid64, map, points) VALUES ("
            .. uid .. ", " .. map .. ", " .. SQL:Escape(json) .. ")"
            .. SQL:Upsert("steamid64, map", "points = VALUES(points)")
    else
        query = "SELECT points FROM bhop_paint WHERE steamid64 = " .. uid .. " AND map = " .. map
    end

    drawing.pending = true
    SQL:Start(query, function(rows)
        drawing.pending = false
        if drawings[client] ~= drawing or not CanPaint(client) then return end

        if save then
            -- Marks added while SQL was running belong to the next save.
            drawing.saved = count
            PLAYER:Print(client, "Saved " .. count .. " paint marks for this map.")
        else
            LoadDrawing(client, drawing, rows)
        end
    end, function()
        drawing.pending = false
        if drawings[client] ~= drawing or not CanPaint(client) then return end
        PLAYER:Print(client, save and "Your paint could not be saved." or "Your paint could not be loaded.")
    end)
end

-- Replay privately in small batches, even when the brush is off.
local function SendPaintBatch(client, drawing)
    if not CanPaint(client) then
        drawing.nextPoint = nil
        return
    end

    local batch = {}
    local last = math.min(drawing.nextPoint + batchSize - 1, drawing.saved)
    for i = drawing.nextPoint, last do
        batch[#batch + 1] = drawing.points[i]
    end

    local encoded = NETWORK:Encode(batch)
    if not encoded or #encoded > 60000 then
        drawing.nextPoint = nil
        PLAYER:Print(client, "Your paint could not be loaded.")
        return
    end

    NETWORK:StartEncodedNetworkMessage(client, "PaintLoad", encoded)
    if last == drawing.saved then
        drawing.nextPoint = nil
        PLAYER:Print(client, "Loaded " .. last .. " paint marks for this map.")
    else
        drawing.nextPoint = last + 1
        drawing.nextBatch = ct() + 0.05
    end
end

-----------------------------
-- +Paint Command
-----------------------------
concommand.Add("+paint", function(client)
    if not CanPaint(client) or Paint.PaintingHeld[client] then return end

    Paint.LastPaintPos[client] = nil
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
    drawings[client] = nil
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
    local drawing = drawings[client]
    if drawing and drawing.nextPoint and ct() >= drawing.nextBatch then
        SendPaintBatch(client, drawing)
    end

    if not self.PaintingHeld[client] then return end
    if not CanPaint(client) then
        self.PaintingHeld[client] = false
        return
    end

    if not client:Alive() or client:GetObserverMode() ~= OBS_MODE_NONE then return end

    -- Throttle per-player --
    nextPaintTick[client] = nextPaintTick[client] or 0
    if ct() < nextPaintTick[client] then return end 
    nextPaintTick[client] = ct() + Paint.TickInterval

    local tr = self:TraceEye(client)
    if not tr or not tr.Hit or tr.HitSky then return end

    local pos, normal = tr.HitPos, tr.HitNormal
    local last = self.LastPaintPos[client]
    if last and last:DistToSqr(pos) <= self.Distance then return end
    self.LastPaintPos[client] = pos

    -- Resolve random brushes once so the saved marks match the live decals.
    local colour, size = self.PlayerPaintColour[client], self.PlayerPaintSize[client] or 1
    if colour == 0 or not self.Colors[colour] then colour = math.random(1, #self.Colors) end
    if size == 0 then size = math.random(1, #self.Sizes - 1) end

    drawing = drawing or GetDrawing(client)
    local points = drawing.points
    if #points < maxPoints then
        points[#points + 1] = {pos[1], pos[2], pos[3], normal[1], normal[2], normal[3], colour, size}
    elseif not drawing.warned then
        drawing.warned = true
        PLAYER:Print(client, "Only the first " .. maxPoints .. " paint marks can be saved. New marks are temporary.")
    end

    NETWORK:StartNetworkMessage(nil, "PaintDecal", pos, normal, colour, size)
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

    local size = Paint.PlayerPaintSize[client] or 1
    local colour = Paint.PlayerPaintColour[client]
    if not Paint.Colors[colour] then colour = 0 end

    NETWORK:StartNetworkMessage(client, "paint", 1, Paint.Sizes[size + 1][3], colour, Paint.PaintingHeld[client] or false)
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

        NETWORK:StartNetworkMessage(client, "paint", 2, Paint.Sizes[newID + 1][3])
    elseif key == 3 and isnumber(var) and Paint.Colors[var] then
        Paint.PlayerPaintColour[client] = var
        client:SetPData(PD_COL, var)
    elseif key == 4 or key == 5 then
        RequestPaint(client, key == 4)
    end
end)
