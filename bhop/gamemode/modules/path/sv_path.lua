--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/path/sv_path.lua
		desc: BOT Path networking
---------------------------------------------------------------------------]]

local ct, OBS_MODE_NONE = CurTime, OBS_MODE_NONE
local round = math.Round
local PD_PATHENABLE, PD_PATHCOL, PD_PATHSIZE = "jcs_path_enabled", "jcs_path_col", "jcs_path_size"
local FULL_PATH_MAX_BYTES = 60000

function PATH:RemovePlayer(client)
    for _, name in ipairs({"clientenabled", "clientstyle", "clientmode", "clientrecord", "clienttype",
        "pathenabled", "markerenabled", "clientmarkersize"}) do
        self[name][client] = nil
    end
end

-----------------------------
-- Pack Replay Path
-----------------------------
local function PackReplayPath(frames, step)
    local packed = {}
    local lastFrame

    for i = 1, #frames, step do
        local pos = frames[i]
        if not pos then continue end

        packed[#packed + 1] = {
            round(pos[1], 1),
            round(pos[2], 1),
            round(pos[3], 1)
        }

        lastFrame = i
    end

    -- Keep the end of the route when adaptive sampling skips the final point.
    if lastFrame ~= #frames then
        local pos = frames[#frames]
        if pos then
            packed[#packed + 1] = {
                round(pos[1], 1),
                round(pos[2], 1),
                round(pos[3], 1)
            }
        end
    end

    return packed
end

local function PackReplayLandings(landings)
    local packed = {}

    for i = 1, #landings do
        local landing = landings[i]
        local pos = landing and landing.pos
        if not pos then continue end

        packed[#packed + 1] = {
            round(pos[1], 1),
            round(pos[2], 1),
            round(pos[3], 1),
            landing.jump or 0,
            landing.crouch and 1 or 0,
            landing.crouchboost and 1 or 0
        }
    end

    return packed
end

local function EncodeFullPath(frames, landings)
    local packedLandings = PackReplayLandings(landings)
    local step = 1
    local encoded

    repeat
        encoded = NETWORK:Encode({PackReplayPath(frames, step), packedLandings, "full"})

        if not encoded or #encoded <= FULL_PATH_MAX_BYTES or step >= #frames then
            break
        end

        step = step * 2
    until false

    if encoded and #encoded > FULL_PATH_MAX_BYTES then return end

    return encoded
end

-----------------------------
-- Paint Load On Join
-----------------------------
function PATH:PathOnJoin(client)
    PATH.clientenabled[client] = (tonumber(client:GetPData(PD_PATHENABLE, 0)) or 0) == 1

    UpdateClientPath(client)
end

-----------------------------
-- Send Replay Path
-----------------------------
function PATH:SendReplayPath(client, key, pathType)
    pathType = pathType or "lines"
    self.ReplayCache = self.ReplayCache or {}
    local source = BOT.BotData[key]
    if not source then
        self.ReplayCache[key] = nil
        NETWORK:StartNetworkMessage(client, "pathClear")
        return
    end
    local cache = self.ReplayCache[key]
    if not cache or cache.source ~= source then
        cache = {source = source, landings = BOT:GetAllLandings(key)}
        self.ReplayCache[key] = cache
    end
    local landings = cache.landings

    if pathType == "lines" then
        if not landings or #landings == 0 then
            NETWORK:StartNetworkMessage(client, "pathClear")
            return
        end

        NETWORK:StartNetworkMessage(client, "showPath", landings, pathType)
    else
        local frames = cache.frames
        if not frames then
            frames = BOT:GetFullPath(key)
            cache.frames = frames
        end
        if not frames or #frames == 0 then
            NETWORK:StartNetworkMessage(client, "pathClear")
            return
        end

        if cache.encoded == nil then cache.encoded = EncodeFullPath(frames, landings or {}) or false end
        local encoded = cache.encoded
        if not encoded then
            NETWORK:StartNetworkMessage(client, "pathClear")
            return
        end

        NETWORK:StartEncodedNetworkMessage(client, "showPath", encoded)
    end
end

-----------------------------
-- Update Client Path
-----------------------------
function UpdateClientPath(client)
    if not PATH.clientenabled[client] then
        NETWORK:StartNetworkMessage(client, "pathClear")
        return
    end

    local style = PATH.clientstyle[client] or client.style or 1
    local mode = PATH.clientmode[client] or client.mode or 1
    local key = style .. "_" .. mode

    local pathType = (PATH.clienttype[client] == 2) and "full" or "lines"

    PATH:SendReplayPath(client, key, pathType)
end

-----------------------------
-- Path Networking
-----------------------------
NETWORK:GetNetworkMessage("pathCallback", function(client, data)
    local key = data[1]
    local value = data[2]
    if key == 1 and not isbool(value) then return end
    if key == 3 and (not isnumber(value) or value ~= math.floor(value) or value == 0 or math.abs(value) > 127) then return end
    if key == 4 and not TIMER:IsValidStyle(value) then return end

    if key == 1 then 
        PATH.clientenabled[client] = value

        client:SetPData(PD_PATHENABLE, value and 1 or 0)

        NETWORK:StartNetworkMessage(client, "pathmenu", 1, value)

        UpdateClientPath(client)
    elseif key == 3 then 
        PATH.clientmode[client] = value

        NETWORK:StartNetworkMessage(client, "pathmenu", 3, value)

        UpdateClientPath(client)
    elseif key == 4 then 
        PATH.clientstyle[client] = value

        NETWORK:StartNetworkMessage(client, "pathmenu", 4, value)

        UpdateClientPath(client)
    end
end)

-----------------------------
-- Path Settings Networking
-----------------------------
NETWORK:GetNetworkMessage("pathSettingsCallback", function(client, data)
    local key = data[1]
    local value = data[2]
    if key == 2 and value ~= 1 and value ~= 2 then return end

    if key == 1 then 
        PATH.pathenabled[client] = not (PATH.pathenabled[client] or false)
        NETWORK:StartNetworkMessage(client, "pathSettingsMenu", 1, PATH.pathenabled[client])

        UpdateClientPath(client)
    elseif key == 2 then 
        PATH.clienttype[client] = value

        NETWORK:StartNetworkMessage(client, "pathSettingsMenu", 2, value)

        UpdateClientPath(client)
    end
end)

-----------------------------
-- Marker Networking
-----------------------------
NETWORK:GetNetworkMessage("markerSettingsCallback", function(client, data)
    local key = data[1]
    local value = data[2]
    if key == 4 and (not isnumber(value) or value < 1 or value > 128 or value ~= value) then return end

    if key == 1 then 
        PATH.markerenabled[client] = not (PATH.markerenabled[client] or false)
        NETWORK:StartNetworkMessage(client, "markerSettingsMenu", 1, PATH.markerenabled[client])

        UpdateClientPath(client)
    elseif key == 4 then 
        PATH.clientmarkersize[client] = value
        NETWORK:StartNetworkMessage(client, "markerSettingsMenu", 4, value)

        UpdateClientPath(client)
    end
end)

-----------------------------
-- Path Command
-----------------------------
local function PathOpen(client, args)
   NETWORK:StartNetworkMessage(client, "pathmenu", 1, PATH.clientenabled[client])
end
Command:Register({"showlines", "showtrail", "trail", "viewtrail", "path"}, PathOpen)