--[[-------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: sv_notifications.lua
		desc: Notifing players with timer messages
---------------------------------------------------------------------------]]

-- Cache
local tonumber, ipairs = tonumber, ipairs
local insert, remove = table.insert, table.remove
local RD, TC = Color(255, 0, 0), UTIL.Colour["Timer"]
local retention = 3600 * 24 * 14

local function sq(str)
    return SQL:Escape(str)
end

TIMER.PendingWRNotifs = TIMER.PendingWRNotifs or {}
TIMER.NotificationCache = TIMER.NotificationCache or {}
TIMER.NotificationDeletes = TIMER.NotificationDeletes or {}

--------------------------------------------
-- Load saved notifications once at startup
--------------------------------------------
function TIMER:LoadNotifications(callback)
    if self.NotificationsReady or self.NotificationsLoading then
        if callback then callback(self.NotificationsReady == true) end
        return
    end

    self.NotificationsLoading = true

    SQL:Start("SELECT uid, map, name, style, mode, difference, date, time FROM bhop_notifications WHERE date >= " .. (os.time() - retention), function(rows)
        self.NotificationsLoading = nil
        if not rows then
            if callback then callback(false) end
            return
        end

        local cache = {}
        for _, row in ipairs(rows) do
            if row.uid and row.uid ~= "" then
                cache[row.uid] = cache[row.uid] or {}
                insert(cache[row.uid], row)
            end
        end

        self.NotificationCache = cache
        self.NotificationsReady = true

        for _, client in ipairs(player.GetHumans()) do
            if client.notifypending then self:NotifysPlayer(client) end
        end

        if callback then callback(true) end
    end, function()
        self.NotificationsLoading = nil
        if callback then callback(false) end
    end)
end

-----------------------------------------
-- Notifies player if their WR is beaten
-----------------------------------------
function TIMER:NotifysPlayer(client)
    if not IsValid(client) or client:IsBot() then return end

    if not self.NotificationsReady or self.NotificationsSaving then
        client.notifypending = true
        return
    end

    client.notifypending = nil

    local steamid = client:SteamID()
    local cutoff = os.time() - retention
    local data = {}
    local saved = self.NotificationCache[steamid]

    if saved then
        for _, row in ipairs(saved) do
            if (tonumber(row.date) or 0) >= cutoff then insert(data, row) end
        end
        self.NotificationCache[steamid] = nil
        self.NotificationDeletes[steamid] = true
    end

    -- Include WRs beaten this map, before the queue has reached SQL.
    for i = #self.PendingWRNotifs, 1, -1 do
        local row = self.PendingWRNotifs[i]
        if row.uid == steamid then
            if (tonumber(row.date) or 0) >= cutoff then insert(data, row) end
            remove(self.PendingWRNotifs, i)
        end
    end

    if #data == 0 then return end

    table.sort(data, function(a, b)
        return (tonumber(a.date) or 0) < (tonumber(b.date) or 0)
    end)

    self:Print(client, LANG:Chat("beaten_maps", client, nil, {highlight = TC}))

    for _, row in ipairs(data) do
        local style, mode = tonumber(row.style) or 1, tonumber(row.mode) or 1
        local styleName = self.StyleInfo[math.abs(style)] and self:GetFullStateByStyleMode(style, mode) or "Unknown"
        local wrTime = row.time and self:GetFormatted(tonumber(row.time)) or "???"
        local diffStr = row.difference and self:GetFormatted(tonumber(row.difference)) or "???"

        self:Print(client, color_white, "- [", TC, os.date("%Y-%m-%d", tonumber(row.date) or 0), color_white, "] ", TC, row.map or "???", color_white, " on ", TC, styleName, color_white, " by ", TC, row.name or "???", color_white, " - ", TC, wrTime, color_white, " (-", RD, diffStr, color_white, ")")
    end
end

-----------------------------------------
-- Persist unread notifications at map change
-----------------------------------------
function TIMER:WriteNotificationsToDB(callback)
    -- Also supports installing this file during an already-running map.
    if not self.NotificationsReady then
        self:LoadNotifications(function(loaded)
            if loaded then
                self:WriteNotificationsToDB(callback)
            elseif callback then
                callback(false)
            end
        end)

        return
    end

    if self.NotificationsSaving then
        if callback then callback(false) end

        return
    end

    self.NotificationsSaving = true

    local cutoff = os.time() - retention

    local function releasePlayers()
        self.NotificationsSaving = nil
        for _, client in ipairs(player.GetHumans()) do
            if client.notifypending then self:NotifysPlayer(client) end
        end
    end

    local function failed()
        releasePlayers()
        if callback then callback(false) end
    end

    local function saveNext()
        local uid = next(self.NotificationDeletes)

        if uid then
            SQL:Start("DELETE FROM bhop_notifications WHERE uid = " .. sq(uid), function()
                self.NotificationDeletes[uid] = nil
                saveNext()
            end, failed)

            return
        end

        local row = self.PendingWRNotifs[1]
        if row then
            if (tonumber(row.date) or 0) < cutoff then
                remove(self.PendingWRNotifs, 1)
                return saveNext()
            end

            local query = string.format([[INSERT INTO bhop_notifications (uid, map, name, style, mode, difference, date, time) VALUES (%s, %s, %s, %d, %d, %.8f, %d, %.8f)]], sq(row.uid), sq(row.map), sq(row.name), tonumber(row.style) or 1, tonumber(row.mode) or 1, tonumber(row.difference) or 0, tonumber(row.date) or 0, tonumber(row.time) or 0)
            SQL:Start(query, function()
                remove(self.PendingWRNotifs, 1)
                self.NotificationCache[row.uid] = self.NotificationCache[row.uid] or {}
                insert(self.NotificationCache[row.uid], row)
                saveNext()
            end, failed)

            return
        end

        -- A player who joined during saving can consume newly saved rows.
        -- Flush those removals too before allowing the level change.
        releasePlayers()

        if next(self.NotificationDeletes) or #self.PendingWRNotifs > 0 then
            self.NotificationsSaving = true
            return saveNext()
        end

        if callback then callback(true) end
    end

    SQL:Start("DELETE FROM bhop_notifications WHERE date < " .. cutoff, saveNext, failed)
end
