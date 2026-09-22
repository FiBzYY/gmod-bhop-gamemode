--[[--------------------------------------------------------------
	 Bunny Hop
		by: fibzy (www.steamcommunity.com/id/fibzy_)

		file: sv_reports.lua
		desc: Reports from clients about bugs or cheated times.
----------------------------------------------------------------]]

local fo, fl = string.format, math.floor

-----------------------------
-- Send a Report
-----------------------------
function TIMER:SendReport(client, reportType, msg, targetSteamID)
    if not IsValid(client) or not isstring(msg) or msg == "" or #msg > 8000 then return end
    if not isnumber(reportType) or reportType ~= fl(reportType) or reportType < 0 or reportType > 255 then return end

    if targetSteamID ~= nil and not isstring(targetSteamID) then return end
    if client.nextreport and CurTime() < client.nextreport then return end

    client.nextreport = CurTime() + 10

    local steamid = SQL:Escape(client:SteamID())
    local target = SQL:Escape(targetSteamID or "")
    local name = SQL:Escape(client:Nick())
    local message = SQL:Escape(msg)
    local map = SQL:Escape(game.GetMap())
    local server = SQL:Escape(GetHostName())
    local date = os.time()

    local query = fo([[INSERT INTO bhop_reports (steamid, target_steamid, name, type, message, map, server, date) VALUES (%s, %s, %s, %d, %s, %s, %s, %d)]], steamid, target, name, reportType, message, map, server, date)
    SQL:Start(query, function(success)
        if success == false or not IsValid(client) then
            return
        end

        UTIL:Print(client, "Notification", "Report saved, Admins are reviewing it now.")

        if Admin:HasAccessLevel(client, "admin") then self:SendReportList(client) end
    end)
end

-----------------------------
-- Send Reported List
-----------------------------
function TIMER:SendReportList(client)
    if not IsValid(client) or not Admin:HasAccessLevel(client, "admin") then return end
    local map = SQL:Escape(game.GetMap())

    local query = fo([[SELECT id, name, steamid, target_steamid, message, date, status, type FROM bhop_reports ORDER BY date DESC LIMIT 100]], map)
    SQL:Start(query, function(data)
        if not IsValid(client) or not Admin:HasAccessLevel(client, "admin") then return end
        local list = {}

        for i = 1, #(data or {}) do 
            local row = data[i]
            list[i] = {id = tonumber(row.id), name = row.name, steamid = row.steamid, target_steamid = row.target_steamid, type = tonumber(row.type), message = row.message, date = tonumber(row.date), status = tonumber(row.status) or 0}
        end

        NETWORK:StartNetworkMessage(client, "ReportList", unpack(list))
    end)
end

-----------------------------
-- Report Status
-----------------------------
function TIMER:UpdateReportStatus(client, reportID, status)
    if not IsValid(client) or not Admin:HasAccessLevel(client, "admin") then return end
    if not reportID or reportID < 1 or reportID ~= fl(reportID) then return end
    if status ~= 0 and status ~= 1 and status ~= 2 then return end

    local query = fo([[UPDATE bhop_reports SET status = %d WHERE id = %d]], status, reportID)
    SQL:Start(query, function()
        if not IsValid(client) then return end
        UTIL:Print(client, "Notification", "Report updated has been updated.")
        self:SendReportList(client)
    end)
end

-----------------------------
-- Submit a Report
-----------------------------
NETWORK:GetNetworkMessage("SubmitReport", function(client, args)
    local reportID = tonumber(args[1])
    local msg = args[2]
    local targetSteamID = args[3]

    if not reportID or not msg or msg == "" then return end

    TIMER:SendReport(client, reportID, msg, targetSteamID)
end)

-----------------------------
-- Delete a Report
-----------------------------
function TIMER:DeleteReport(client, reportID)
    if not IsValid(client) or not Admin:HasAccessLevel(client, "admin") then return end
    if not reportID or reportID < 1 or reportID ~= fl(reportID) then return end

    local query = fo([[DELETE FROM bhop_reports WHERE id = %d]], reportID)

    SQL:Start(query, function()
        if not IsValid(client) then return end
        UTIL:Print(client, "Notification", "Report fully removed. Clean work mate.")

        self:SendReportList(client)
    end)
end