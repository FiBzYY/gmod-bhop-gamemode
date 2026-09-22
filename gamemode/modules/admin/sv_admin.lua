--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy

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

    if not Admin:CheckAccess(client, command) then return end 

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
        elseif v.typ == "integer" or v.typ == "time" then
            val = tonumber(val)
        end

        built[#built + 1] = val
    end

    if command.func then 
        command.func(client, unpack(built))
    end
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
-- Load Bans
-----------------------------
function Admin:LoadBans()
	Admin.bans = Admin.bans or {}
end

-----------------------------
-- Ban Player
-----------------------------
function Admin:BanPlayer(client, target, time, reason)
    local steamid = isstring(target) and target or target:SteamID()
    local admin = IsValid(client) and client:Name() or "CONSOLE"
    local reasonEsc = reason or "No reason provided"
    local banTime = os.time()
    local unbanTime = time > 0 and (banTime + time) or 0

    local ply = isstring(target) and util.FindPlayer(target) or target

    -- Prevent banning players with equal or higher rank --
    if IsValid(client) and IsValid(ply) and not Admin:CanTarget(client, ply, false) then
        return Admin:Print(client, "You can't ban someone with equal or higher rank!")
    end

    local q = string.format("REPLACE INTO bhop_bans (steamid, reason, admin, ban_time, unban_time, ban_date) VALUES (%s, %s, %s, %d, %d, %d)", SQL:Escape(steamid), SQL:Escape(reasonEsc), SQL:Escape(admin), banTime, unbanTime, banTime)
    SQL:Start(q, function()
        Admin.bans[steamid] = {time = time, reason = reasonEsc, added = banTime}
        local target = util.FindPlayer(steamid)
        if IsValid(target) then target:Kick("You have been banned: " .. reasonEsc) end
        Admin:Print(false, AC, steamid, CW, " was banned by ", AC, admin, CW, " for reason: ", AC, reasonEsc, CW)
    end, function()
        if IsValid(client) then Admin:Print(client, "Ban could not be saved. Please retry.") end
    end)
end

-----------------------------
-- Unban Player
-----------------------------
function Admin:UnbanPlayer(steamid)
    Admin.bans[steamid] = nil
    SQL:Start("DELETE FROM bhop_bans WHERE steamid = " .. SQL:Escape(steamid))
    Admin:Print(false, AC, steamid, CW, " was unbanned.")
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
	for _, v in ipairs(player.GetAll()) do 
		if v:SteamID() == identifier or v:Name() == identifier then
			return v
		end
	end
	return nil
end

function Admin:FindPlayer(name)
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
    if not text then return 0 end 
    text = string.lower(text)

    if text == "forever" or text == "perm" then return 0 end 
    if string.EndsWith(text, "h") then 
        return tonumber(text:sub(1, -2)) * 60 * 60
    elseif string.EndsWith(text, "m") then
        return tonumber(text:sub(1, -2)) * 60
    else
        return tonumber(text) * 60 or 0
    end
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
                    end
                end

                -- Run the command --
                v.func(client, unpack(parsedArgs))
            end)
        end
    end
end
