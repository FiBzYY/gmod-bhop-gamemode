--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/admin/sv_admin.lua
		desc: Admin module written for all server sided admin functions
---------------------------------------------------------------------------]]

-- Bans Cache
Admin.bans = Admin.bans or {}
Admin.Owners = {["STEAM_0:1:48688711"] = true}

-----------------------------
-- Get Rank Level
-----------------------------
function Admin:GetRankLevel(rank)
    return table.KeyFromValue(AccessTree, rank) or 0
end

-----------------------------
-- Command Setup
-----------------------------
NETWORK:GetNetworkMessage("admin", function(client, args)
    local sub = args[1]
    if sub ~= "command" then return end

    local cmd = args[2]
    local cmdArgs = args[3]

    if not (isstring(cmd) or isnumber(cmd)) then return end
    if type(cmdArgs) ~= "table" then return end

    if isnumber(cmd) then 
        local data = Admin.commands[cmd]
        if not data then return end
        cmd = data.prefixes[1]
    end

    local command = Admin:GetCommandByPrefix(cmd)
    if not command then return end

    if not Admin:CheckAccess(client, command) then
        return Admin:Print(client, "You don't have access to this command.")
    end

    local built = {}
    for k, v in ipairs(command.arguments or {}) do 
        local val = cmdArgs[k]

        if val == nil and v.default == "self" then
            val = client
        end

        if v.typ == "player" then 
            if isstring(val) then 
                val = util.FindPlayer(val)
            end
        elseif v.typ == "time" then
            val = Admin:ParseTime(val or v.default)
            if not val then
                return Admin:Print(client, "Enter a valid ban duration, such as 30, 30m, 1h or forever.")
            end
        elseif v.typ == "integer" then
            val = tonumber(val) or v.default
        elseif v.typ == "string" and v.id == "reason" then
            val = isstring(val) and string.Trim(val) or ""
            if val == "" then val = v.default or "" end
            if v.len and #val > v.len then
                val = utf8.force(string.sub(val, 1, v.len))
            end
        end

        built[k] = val
    end

    if command.recordtype then
        if not isstring(cmdArgs[4]) then return end
        built[4] = cmdArgs[4]
    end

    if command.func then 
        command.func(client, unpack(built, 1, math.max(#command.arguments, #built)))
    end
end)

-----------------------------
-- Record Removal Lists
-----------------------------
function Admin:SendRecordList(client, command, request, first)
    if first == 1 then
        local entries = {}
        if command.recordtype == "replay" then
            for _, info in pairs(BOT.BotInfo) do
                if not info.Time or info.Time <= 0 or not info.SteamID then continue end
                entries[#entries + 1] = {info.SteamID, info.Name or info.SteamID, info.Style, info.Mode, string.format("%.17g", info.Time)}
            end
        else
            for style, modes in pairs(TIMER.FinishCache[game.GetMap()] or {}) do
                for mode, records in pairs(modes) do
                    local placements = {}
                    for index, time in ipairs(records.times) do
                        if not placements[time] then placements[time] = index end
                    end
                    for steamid, time in pairs(records.timesByUID) do
                        entries[#entries + 1] = {steamid, TIMER.PlayerLookup[steamid] or steamid, style, mode,
                            string.format("%.17g", time), placements[time]}
                    end
                end
            end
        end

        table.sort(entries, function(a, b)
            if a[4] ~= b[4] then return a[4] < b[4] end
            if a[3] ~= b[3] then return a[3] < b[3] end
            if a[5] ~= b[5] then return tonumber(a[5]) < tonumber(b[5]) end
            return a[1] < b[1]
        end)
        client.adminrecords = {command = command.id, request = request, entries = entries, first = 1}
    end

    local list = client.adminrecords
    if not list or list.command ~= command.id or list.request ~= request or list.first ~= first then return end

    local page = {}
    for i = first, math.min(first + 99, #list.entries) do page[#page + 1] = list.entries[i] end
    list.first = first + #page
    NETWORK:StartNetworkMessage(client, "AdminRecordList", command.id, request, first, #list.entries, page)
    if list.first > #list.entries then client.adminrecords = nil end
end

NETWORK:GetNetworkMessage("AdminRecordList", function(client, args)
    local command = isnumber(args[1]) and Admin.commands[args[1]]
    local request, first = args[2], args[3]
    if not command or not command.recordtype or not Admin:CheckAccess(client, command) then return end
    if not isnumber(request) or not isnumber(first) or first < 1 or first ~= math.floor(first) then return end
    if not TIMER.FinishCacheReady then
        NETWORK:StartNetworkMessage(client, "AdminRecordList", command.id, request, 1, 0, {}, L("menu_records_loading", client))
        return
    end

    Admin:SendRecordList(client, command, request, first)
end)

-----------------------------
-- Set User Rank
-----------------------------
function Admin:SetUserRank(client, rank, shouldSave)
    rank = rank or "user"
    client.rank = rank

    if shouldSave and IsValid(client) and client:IsPlayer() and not client:IsBot() then 
        local steamID = client:SteamID()

        SQL:Start("REPLACE INTO bhop_admins (`steam`, `rank`) VALUES('" .. steamID .. "', '" .. rank .. "')")
        Admin.Levels[steamID] = rank
    end

    NETWORK:StartNetworkMessage(false, "admin", "rank", client, rank)
end
-----------------------------
-- Admin Print
-----------------------------
function Admin:Print(target, ...)
    local msg = {...}

    -- Support optional table-style input too
    if #msg == 1 and istable(msg[1]) then 
        msg = msg[1]
    end

    -- If no target, broadcast to all
    if target == false then 
        for _, ply in ipairs(player.GetHumans()) do
            UTIL:Print(ply, "Admin", unpack(msg))
        end
    else
        UTIL:Print(target, "Admin", unpack(msg))
    end
end

-----------------------------
-- Ban SteamIDs
-----------------------------
local function BanSteamID(steamid)
    if not isstring(steamid) then return end

    steamid = string.upper(string.Trim(steamid))
    if #steamid > 32 then return end

    local parity, account = string.match(steamid, "^STEAM_[01]:([01]):(%d+)$")
    account = tonumber(account)
    if not account or account > 2147483647 then return end

    return "STEAM_0:" .. parity .. ":" .. string.format("%.0f", account)
end

local banPending = {}

-----------------------------
-- Ban Player
-----------------------------
function Admin:BanPlayer(client, target, time, reason)
    if not isstring(target) then
        if not IsValid(target) or not target:IsPlayer() or target:IsBot() then
            return Admin:Print(client, "Select a valid player.")
        end
        target = target:SteamID()
    end

    local steamid = BanSteamID(target)
    if not steamid then
        return Admin:Print(client, "Enter a valid SteamID, for example STEAM_0:0:99796223. No spaces or extra text inside the ID.")
    end

    local banTime = os.time()
    time = tonumber(time)
    if not time or time ~= time or time < 0 or time > 2147483647 - banTime or time ~= math.floor(time) then
        return Admin:Print(client, "Enter a valid ban duration in whole seconds; 0 means permanent.")
    end

    if not Admin.LevelsReady then
        return Admin:Print(client, "Admin ranks are still loading. Please retry.")
    end

    local targetPlayer = player.GetBySteamID(steamid)
    local rank = Admin.Owners[steamid] and "owner" or Admin.Levels[steamid] or "user"
    if IsValid(targetPlayer) then rank = Admin:GetUserRank(targetPlayer).id end
    if IsValid(client) and Admin:GetRankLevel(rank) >= Admin:GetRankLevel(Admin:GetUserRank(client).id) then
        return Admin:Print(client, "You can't ban someone with equal or higher rank!")
    end

    if banPending[steamid] then
        return Admin:Print(client, "A ban change for that SteamID is still saving. Please retry.")
    end

    local admin = IsValid(client) and client:Name() or "CONSOLE"
    reason = isstring(reason) and reason or "No reason provided"
    local unbanTime = time > 0 and (banTime + time) or 0

    local q = string.format("REPLACE INTO bhop_bans (steamid, reason, admin, ban_time, unban_time, ban_date) VALUES (%s, %s, %s, %d, %d, %d)", SQL:Escape(steamid), SQL:Escape(reason), SQL:Escape(admin), banTime, unbanTime, banTime)
    banPending[steamid] = true
    SQL:Start(q, function()
        banPending[steamid] = nil
        Admin.bans[steamid] = {time = time, reason = reason, added = banTime}
        local target = player.GetBySteamID(steamid)
        if IsValid(target) then target:Kick("You have been banned: " .. reason) end

        local duration = time == 0 and " permanently" or " for " .. tostring(time / 60) .. " minute(s)"
        Admin:Print(false, AC, steamid, CW, " was banned by ", AC, admin, CW, duration .. " for reason: ", AC, reason, CW)
    end, function()
        banPending[steamid] = nil
        if IsValid(client) then Admin:Print(client, "Ban could not be saved for " .. steamid .. ". Check the server console for the SQL error.") end
    end)
end

-----------------------------
-- Unban Player
-----------------------------
function Admin:UnbanPlayer(steamid, client)
    steamid = BanSteamID(steamid)
    if not steamid then
        if IsValid(client) then Admin:Print(client, "Enter a valid SteamID with no spaces or extra text inside the ID.") end
        return
    end

    if banPending[steamid] then
        if IsValid(client) then Admin:Print(client, "A ban change for that SteamID is still saving. Please retry.") end
        return
    end

    banPending[steamid] = true
    SQL:Start("DELETE FROM bhop_bans WHERE steamid = " .. SQL:Escape(steamid), function()
        banPending[steamid] = nil
        Admin.bans[steamid] = nil
        Admin:Print(false, AC, steamid, CW, " was unbanned.")
    end, function()
        banPending[steamid] = nil
        if IsValid(client) then Admin:Print(client, "Unban could not be saved for " .. steamid .. ". Check the server console for the SQL error.") end
    end)
end

-----------------------------
-- Load Bans
-----------------------------
function Admin:LoadBans()
    Admin.bans = {}

    SQL:Start("SELECT * FROM bhop_bans", function(results) 
        if not istable(results) then return end 
        for _, row in ipairs(results) do 
            Admin.bans[row.steamid] = {time = tonumber(row.unban_time) == 0 and 0 or tonumber(row.unban_time) - tonumber(row.ban_time), reason = row.reason, added = tonumber(row.ban_time)}
        end
    end)
end

-----------------------------
-- Load Admins
-----------------------------
function Admin:LoadAdmins()
    Admin.Levels = {}
    Admin.LevelsReady = false

    SQL:Start("SELECT steam, `rank` FROM bhop_admins", function(results)
        if not results or not istable(results) then return end 

        for _, row in ipairs(results) do 
            local steamid = row.steam
            local raw = tostring(row.rank or "user"):gsub('"', ''):gsub("'", "")
            local rank = string.lower(raw)

            if not table.HasValue(AccessTree, rank) then
	            rank = "user"
            end

            Admin.Levels[steamid] = rank
        end
        Admin.LevelsReady = true
        TIMER:PublishPlayerStats()
    end)
end

function Admin:SetAdminRank(client)
    if not IsValid(client) then return end 
    local sid = client:SteamID()

    if Admin.Owners[sid] then 
        Admin:SetUserRank(client, "owner")
        return
    end

    local rank = Admin.Levels[sid] or "user"
    Admin:SetUserRank(client, rank)
end

-----------------------------
-- Ban List UI
-----------------------------
NETWORK:GetNetworkMessage("banlist", function(client, args)
    SQL:Start("SELECT * FROM bhop_bans", function(results)
        local banlist = {} 

        for i, row in ipairs(results or {}) do 
            local steamid = row.steamid or "N/A" 
            local reason = row.reason or "Unknown" 
            local banTime = tonumber(row.ban_time) or 0 
            local unbanTime = tonumber(row.unban_time) or 0 
            local bantime = tonumber(row.ban_date) or 0 

            banlist[i] = {name = steamid, reason = reason, start = bantime, time = banTime}
        end

        NETWORK:StartNetworkMessage(client, "banlist_get", unpack(banlist))
    end)
end)

-----------------------------
-- Find a Player
-----------------------------
function util.FindPlayer(identifier)
    -- A scoreboard selection must never match a nickname after the player leaves.
    if Admin:ValidSteamID(identifier) == identifier then
        return player.GetBySteamID(identifier)
    end

	for _, v in ipairs(player.GetAll()) do 
		if v:SteamID() == identifier or v:Name() == identifier then
			return v
		end
	end
	return nil
end

function Admin:FindPlayer(name)
    if not isstring(name) then return end
    name = name:lower()
    for _, ply in ipairs(player.GetAll()) do 
        if string.find(ply:Nick():lower(), name, 1, true) then
            return ply
        end
    end
    return nil
end

-----------------------------
-- Parse Time
-----------------------------
function Admin:ParseTime(text)
    if text == nil then return 0 end
    if not isstring(text) and not isnumber(text) then return end
    text = string.lower(string.Trim(tostring(text)))

    if text == "forever" or text == "perm" then return 0 end

    local multiplier = 60
    if string.EndsWith(text, "h") then
        multiplier = 3600
        text = text:sub(1, -2)
    elseif string.EndsWith(text, "m") then
        text = text:sub(1, -2)
    end

    local duration = tonumber(text)
    if not duration or duration ~= duration or duration < 0 or duration == math.huge then return end

    return duration * multiplier
end

-----------------------------
-- Initialize Commands
-----------------------------
function Admin:InitializeCommands()
    for _, v in pairs(self.commands) do 
        for _, prefix in pairs(v.prefixes) do 
            concommand.Add(prefix, function(client, cmd, args)
                if not IsValid(client) or not client:IsPlayer() then return end 

                -- Check access --
                if not Admin:CheckAccess(client, v) then
                    Admin:Print(client, "You don't have access to this command.")
                    return
                end

                -- Parse arguments --
                local parsedArgs = {}
                for i, argInfo in ipairs(v.arguments) do
                    local val = args[i]
                    if argInfo.remainder and val then
                        val = table.concat(args, " ", i)
                    end

                    if argInfo.typ == "player" then 
                        parsedArgs[i] = Admin:FindPlayer(val)
                    elseif argInfo.typ == "integer" then 
                        parsedArgs[i] = tonumber(val) or argInfo.default or 0
                    elseif argInfo.typ == "string" then 
                        parsedArgs[i] = val or argInfo.default or ""
                    elseif argInfo.typ == "steamid" then 
                        parsedArgs[i] = val
                    elseif argInfo.typ == "time" then 
                        parsedArgs[i] = Admin:ParseTime(val or "forever")
                        if not parsedArgs[i] then
                            return Admin:Print(client, "Enter a valid ban duration, such as 30, 30m, 1h or forever.")
                        end
                    end
                end

                -- Run the command --
                v.func(client, unpack(parsedArgs, 1, #v.arguments))
            end)
        end
    end
end
