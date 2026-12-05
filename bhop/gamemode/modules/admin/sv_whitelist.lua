--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

    file: modules/admin/sv_whitelist.lua
    desc: Whitelist module written by fibzy
---------------------------------------------------------------------------]]

-- Neat
WHITELIST = WHITELIST or {}

-----------------------------
-- Cache
-----------------------------
local Iv, hook_Add = IsValid, hook.Add
local bit_bor, tbl_has, tbl_insert = bit.bor, table.HasValue, table.insert

-----------------------------
-- Toggle CVar
-----------------------------
local settings_whitelist = CreateConVar("bhop_whitelist", "0", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Whitelist enabled")

-----------------------------
-- Internal list access
-----------------------------
local function get_list()
    Admin = Admin or {}
    Admin.whitelist = Admin.whitelist or WHITELIST.list or {}
    WHITELIST.list = Admin.whitelist
    return Admin.whitelist
end

-----------------------------
-- Load From Database
-----------------------------
function WHITELIST:LoadFromDatabase()
    local list = get_list()
    SQL:Start("SELECT steamid FROM bhop_whitelist",
        function(rows)
            for _, row in ipairs(rows or {}) do 
                local id = row.steamid
                if id and not tbl_has(list, id) then 
                    tbl_insert(list, id)
                end
            end
        end,
        function(err)
            UTIL:Notify(Color(255, 0, 0), "Whitelist", "MySQL load failed: " .. tostring(err))
        end
    )
end

-----------------------------
-- Is Player Whitelisted
-----------------------------
function WHITELIST:IsPlayerWhitelisted(client)
    if not settings_whitelist:GetBool() then return true end 
    if not Iv(client) or not client:IsPlayer() then return false end 
    if client:IsSuperAdmin() or client:IsBot() then return true end 

    local steamid = client:SteamID()
    -- UTIL:Notify(Color(255, 255, 255), "Whitelist", "Checking whitelist for SteamID: " .. steamid)

    return tbl_has(get_list(), steamid)
end

-----------------------------
-- Kick Non-Whitelisted
-----------------------------
function WHITELIST:KickNonWhitelisted(client)
    if not settings_whitelist:GetBool() then return end 

    if not self:IsPlayerWhitelisted(client) then 
        UTIL:Notify(Color(255, 0, 0), "Whitelist",
        client:Nick() .. " (" .. client:SteamID() .. ") is not whitelisted. Kicking.")
        client:Kick("Sorry, this server is closed!")
    end
end

-----------------------------
-- Networking
-----------------------------
NETWORK:GetNetworkMessage("whitelist", function(client, args)
    SQL:Start("SELECT steamid FROM bhop_whitelist", function(results)
        local out = {}

        for i, row in ipairs(results or {}) do 
            out[i] = row.steamid or "N/A"
        end

        NETWORK:StartNetworkMessage(client, "whitelist_get", unpack(out))
    end)
end)