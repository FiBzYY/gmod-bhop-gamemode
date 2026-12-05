--[[-------------------------------------------------------------------------
	Bunny Hop 
        file by: justa improved by fibzy

		file: sh_network.lua
		desc: build networking handling.
---------------------------------------------------------------------------]]

local netId = "NetworkProtocol"
local netIdEncoded = "NetworkProtocolEncoded"
local netIdEpectatorInput = "BhopMonitorInput"

-- Network
if SERVER then
    util.AddNetworkString(netId)
    util.AddNetworkString(netIdEncoded)
    util.AddNetworkString(netIdEpectatorInput)
    util.AddNetworkString("BhopSpectatorTrainers")
end

-----------------------------
-- Tables
-----------------------------
NETWORK = NETWORK or {}
NETWORK.Debug = NETWORK.Debug or false

local DATA = DATA or {}
UI = UI or {}

-----------------------------
-- Cache
-----------------------------
local net_Start, net_WriteString, net_WriteTable = net.Start, net.WriteString, net.WriteTable
local net_WriteUInt, net_WriteData = net.WriteUInt, net.WriteData
local net_SendToServer, net_Broadcast = net.SendToServer, net.Broadcast
local net_Send = SERVER and net.Send
local net_Receive, net_ReadString, net_ReadTable = net.Receive, net.ReadString, net.ReadTable
local net_ReadUInt, net_ReadData, insert = net.ReadUInt, net.ReadData, table.insert

------------------------------------------------------
--  Start Network Message(target, "ID", subID, ...)
------------------------------------------------------
function NETWORK:StartNetworkMessage(net_tgt, net_id, ...)
    local net_contents = {...}

    net_Start(netId)
    net_WriteString(net_id)
    net_WriteTable(net_contents)

    if CLIENT then 
        net_SendToServer()
    elseif SERVER and not net_tgt then 
        net_Broadcast()
    else
       net_Send(net_tgt)
    end
end

-----------------------------
-- Encoding
-----------------------------
function NETWORK:Encode(tbl)
    local j = util.TableToJSON(tbl)
    local c = util.Compress(j)

    return c
end

function NETWORK:StartEncodedNetworkMessage(net_tgt, net_id, net_content)
    local len = #net_content

    net_Start(netIdEncoded)
    net_WriteString(net_id)
    net_WriteUInt(len, 32)
    net_WriteData(net_content, len)

    if CLIENT then 
        net_SendToServer()
    elseif SERVER and not net_tgt then 
        net_Broadcast()
    else
        net_Send(net_tgt)
    end
end

------------------------------------------------------
--  Get Network Message
------------------------------------------------------
function NETWORK:GetNetworkMessage(id, func)
    DATA[id] = func 
end

------------------------------------------------------
--  Add Listener
------------------------------------------------------
function NETWORK:AddListener(channel, subId, func)
    DATA[channel] = DATA[channel] or {} 
    DATA[channel][subId] = func
end

------------------------------------------------------
--  Dispatch
------------------------------------------------------
local function Dispatch(cl, network_id, args_table)
    local handler = DATA[network_id]
    if not handler then 
    if NETWORK.Debug then UTIL:Print(cl, "Network", "No handler for ID:", network_id) end
        return
    end

    if isfunction(handler) then 
    if NETWORK.Debug then UTIL:Print(cl, "Network", "Flat:", network_id) end
        return handler(cl, args_table)
    end

    if istable(handler) then 
    local subId = args_table[1]
    if subId == nil then 
        if NETWORK.Debug then UTIL:Print(cl, "Network", "Channel missing ID:", network_id) end
        return
    end

    local newargs = {} 
    for k = 2, #args_table do 
        newargs[#newargs + 1] = args_table[k]
    end

    local sub = handler[subId]
    if not sub then 
        if NETWORK.Debug then UTIL:Print(cl, "Network", "No Subhandler", subId, " in channel", network_id) end
        return
    end

    if NETWORK.Debug then UTIL:Print(cl, "Network", "Channel ", network_id, " Sub ", subId) end 
        return sub(cl, newargs)
    end

    if NETWORK.Debug then UTIL:Print(cl, "Network", "Invalid handler type for ", network_id) end 
end

-----------------------------
-- Receivers
-----------------------------
net_Receive(netId, function(len, cl)
    local network_id = net_ReadString()
    local ok, network_data = pcall(net_ReadTable)
    if not ok then
        local _, remaining = net.BytesLeft()
        local sender = SERVER and IsValid(cl) and cl:SteamID() or "server"

        -- Keep the original error visible, with the message that failed to decode.
        error(string.format("[Network] Failed to read %q from %s (%d bits, %d bits left): %s",
            network_id, sender, len, remaining or 0, tostring(network_data)), 0)
    end

    Dispatch(cl, network_id, network_data)
end)

-----------------------------
-- Receivers Encoded
-----------------------------
net_Receive(netIdEncoded, function(_, cl)
    local network_id = net_ReadString()
    local network_len = net_ReadUInt(32)
    local network_data = net_ReadData(network_len)

    -- Decode table
    local ok, decoded = pcall(function()
        return util.JSONToTable(util.Decompress(network_data))
    end)

    if not ok then 
    if NETWORK.Debug then UTIL:Print(cl, "Network", "Decode fail for ", network_id) end
        return
    end

    Dispatch(cl, network_id, decoded)
end)

-----------------------------
-- UI Convenience
-----------------------------
function UI:SendToClient(client, uiId, ...)
    NETWORK:StartNetworkMessage(client, "UI", uiId, ...)
end

function UI:SendCallback(handle, data)
    NETWORK:StartNetworkMessage(false, "UI", handle, unpack(data))
end

function UI:AddListener(id, func)
    NETWORK:AddListener("UI", id, func)
end

function UI:CallListener(id, cl, data)
    local ch = DATA["UI"]
    if not ch then return end 
    local fn = ch[id]
    if not fn then return end 

    fn(cl, data)
end
