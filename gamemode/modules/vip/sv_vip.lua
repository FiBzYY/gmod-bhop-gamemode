--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: fibzy and Gravious

		file: modules/vip/sv_vip.lua
		desc: server VIP Module 
---------------------------------------------------------------------------]]

local ti, tr, fo = table.insert, table.remove, string.format

-----------------------------
-- Set a player's VIP access level
-----------------------------
function VIP:SetAccess(client, level, shouldSave)
    level = tonumber(level) or 0 

    client:SetNWInt("vipLevel", level) 
	client:SetNWInt("AccessIcon", 2)

    if shouldSave then 
        local steamid = client:SteamID()
        local q = fo("REPLACE INTO bhop_vips (steamid, level) VALUES('%s', %d)", steamid, level)
        SQL:Start(q)
    end
end

-----------------------------
-- No Empty
-----------------------------
function VIP:NoEmpty(tab)
	for k,v in pairs(tab) do 
		if not v or v == "" then
			table.remove(tab, k)
		end
	end
	
	return tab
end

-----------------------------
-- VIP Set for database
-- DOTO: Make this cleaner
-----------------------------
function VIP:SetVIP(client, nType, szTag, szName, szChat, nRemaining, nID)
    client.IsVIP = true
    client.VIPID = nID
    client:SetNWString("VIPFormattedName", "")
    client:SetNWVector("VIPChatS", Vector(-1, 0, 0))
    client:SetNWVector("VIPChatE", Vector(-1, 0, 0))
    client:SetNWVector("VIPChat", Vector(-1, 0, 0))

    client.VIPRemaining = nRemaining or 0
    client.VIPExpire = client.VIPRemaining == 0 and "Never" or (os.date("%Y-%m-%d %H:%M:%S", os.time() + (client.VIPRemaining or 0) * 60) or "Unknown")

    -- Tag
    if szTag and szTag ~= "" and szTag ~= "NULL" then 
        local tabTag = string.Explode(" ", szTag)
        client.VIPTag = {Vector(tr(tabTag, 1), tr(tabTag, 1), tr(tabTag, 1)), string.Implode(" ", tabTag)}

        client:SetNWString("VIPTag", client.VIPTag[2])
        client:SetNWVector("VIPTagColor", client.VIPTag[1])
    end

    -- Name
    if szName and szName ~= "" and szName ~= "NULL" then 
        if string.sub(szName, 1, 4) == "FMT:" then
            -- Special formatted hex name
            local formattedName = string.sub(szName, 5)
            client:SetNWString("VIPFormattedName", formattedName)

            client.VIPName = {Vector(-1, 0, 0), formattedName}
            client:SetNWString("VIPName", formattedName)
            client:SetNWVector("VIPNameColor", Vector(-1, 0, 0))
        else 
            -- Normal VIP name handling
            local tabName = VIP:NoEmpty(string.Explode(" ", szName))
            local vipLevel = client:GetNWInt("vipLevel", 0)

            if #tabName >= 6 and (vipLevel == 1 or vipLevel == 2) then 
                local customName = false
                if tabName[7] and tostring(tabName[7]) ~= "" and tostring(tabName[7]) ~= " " then
                    customName = true
                end

                client.VIPGradient = {} 
                if tonumber(tabName[4]) and tonumber(tabName[5]) and tonumber(tabName[6]) then
                    client.VIPGradient = {Vector(tr(tabName, 1), tr(tabName, 1), tr(tabName, 1)), Vector(tr(tabName, 1), tr(tabName, 1), tr(tabName, 1)), "Console"}
                    local a, b = client.VIPGradient[1], client.VIPGradient[2]
                    if not a.x or not a.y or not a.z or a.x < 0 or a.y < 0 or a.z < 0 then
                        client.VIPGradient[1] = Vector(-1, 0, 0)
                    end
                    if not b.x or not b.y or not b.z or b.x < 0 or b.y < 0 or b.z < 0 then
                        client.VIPGradient[2] = Vector(-1, 0, 0)
                    end
                end

                client.VIPGradient[3] = customName and string.Implode(" ", tabName) or client:Name()
                client.VIPName = { Vector(257, 0, 0), client.VIPGradient[3] }

                client:SetNWString("VIPName", client.VIPName[2])
                client:SetNWVector("VIPNameColor", client.VIPName[1])
                if client.VIPGradient and client.VIPGradient[1] and client.VIPGradient[2] then
                    client:SetNWVector("VIPGradientS", client.VIPGradient[1])
                    client:SetNWVector("VIPGradientE", client.VIPGradient[2])
                end
            elseif #tabName == 3 then 
                client.VIPName = {Vector(tr(tabName, 1), tr(tabName, 1), tr(tabName, 1)), client:Name()}
                client:SetNWString("VIPName", client.VIPName[2])
                client:SetNWVector("VIPNameColor", client.VIPName[1])
            else
                client.VIPName = { Vector(tr(tabName, 1), tr(tabName, 1), tr(tabName, 1)), string.Implode(" ", tabName) }
                client:SetNWString("VIPName", client.VIPName[2])
                client:SetNWVector("VIPNameColor", client.VIPName[1])
            end
        end
    end

    -- Chat Colours
    if szChat and szChat ~= "" and szChat ~= "NULL" then 
        local tabChat = string.Explode(" ", szChat)

        if #tabChat >= 6 then 
            local r1, g1, b1 = tonumber(tabChat[1]) or 255, tonumber(tabChat[2]) or 255, tonumber(tabChat[3]) or 255
            local r2, g2, b2 = tonumber(tabChat[4]) or 255, tonumber(tabChat[5]) or 255, tonumber(tabChat[6]) or 255
            local vec1, vec2 = Vector(r1, g1, b1), Vector(r2, g2, b2)

            client:SetNWVector("VIPChatS", vec1)
            client:SetNWVector("VIPChatE", vec2)
        elseif #tabChat >= 3 then 
            local r = tonumber(tabChat[1]) or 255
            local g = tonumber(tabChat[2]) or 255
            local b = tonumber(tabChat[3]) or 255

            local vec = Vector(r, g, b)

            client:SetNWVector("VIPChat", vec)
        end
    end
end

-----------------------------
-- Always set VIP on spawn
-----------------------------
function VIP:LoadVIPLevel(client)
    client:SetNWInt("vipLevel", 0)
    client:SetNWVector("VIPChat", Vector(-1, 0, 0))
    client:SetNWString("VIPName", client:Name())
    client:SetNWVector("VIPNameColor", Vector(-1 ,0, 0))

    local steamid = client:SteamID()
    SQL:Start("SELECT * FROM bhop_vips WHERE steamid = '" .. steamid .. "'", function(data)
        if not IsValid(client) or not data or not data[1] then return end

        local d = data[1]
        local level = tonumber(d.level) or 0

        client:SetNWInt("vipLevel", level)
        client:SetNWInt("AccessIcon", 2)

        VIP:SetVIP(client, level, d.tag or "", d.name or "", d.chat or "", tonumber(d.expires) or 0, -1)
    end)
end

-----------------------------
-- Networking
-----------------------------
local function CanCustomizeVIP(client)
	return IsValid(client) and VIP:IsTier(client, 1, 2)
end

NETWORK:GetNetworkMessage("SaveVipName", function(client, data)
	if not CanCustomizeVIP(client) then return end

	local name = data[1] 
	local col = data[2] 
	if not isstring(name) or not (istable(col) or isvector(col)) then return end
	client:SetNWString("VIPFormattedName", "")

	if name == "" or name == " " then 
		client:SetNWString("VIPName", client:Name())
		client:SetNWVector("VIPNameColor", Vector(-1, 0, 0))
		SQL:Start("UPDATE bhop_vips SET name = NULL WHERE steamid = " .. SQL:Escape(client:SteamID()))
		return
	end

	local vec = Vector(col.r or col.x or 0, col.g or col.y or 0, col.b or col.z or 0)

	client:SetNWString("VIPName", name)
	client:SetNWVector("VIPNameColor", vec)

	local szName = string.format("%d %d %d %s", vec.x, vec.y, vec.z, name)
	local steamid = client:SteamID()
	SQL:Start("UPDATE bhop_vips SET name = " .. SQL:Escape(szName) .. " WHERE steamid = '" .. steamid .. "'")
end)

-----------------------------
-- VIP Chat Colours/Name
-----------------------------
NETWORK:GetNetworkMessage("SaveVipChat", function(client, data)
	if not CanCustomizeVIP(client) then return end

	local col = data[1] 

	if not istable(col) or not col.r then return end 
	local vec = Vector( math.Clamp(col.r, 0, 255), math.Clamp(col.g, 0, 255), math.Clamp(col.b, 0, 255))

	client:SetNWVector("VIPChat", vec)
	client:SetNWVector("VIPChatS", Vector(-1, 0, 0))
	client:SetNWVector("VIPChatE", Vector(-1, 0, 0))

	local steamid = client:SteamID()
	local chatColor = fo("%d %d %d", vec.x, vec.y, vec.z)
	SQL:Start("UPDATE bhop_vips SET chat = " .. SQL:Escape(chatColor) .. " WHERE steamid = '" .. steamid .. "'")
end)

-----------------------------
-- VIP Tag Colours/Name
-----------------------------
NETWORK:GetNetworkMessage("SaveVipTag", function(client, data)
	if not CanCustomizeVIP(client) then return end

	local tagText = data[1] 
	local tagCol = data[2] 
	local steamid = client:SteamID()

	if not tagText or tagText == "" then 
		client:SetNWString("VIPTag", "")
		client:SetNWVector("VIPTagColor", Vector(-1, 0, 0))

		SQL:Start("UPDATE bhop_vips SET tag = NULL WHERE steamid = '" .. steamid .. "'")
		return
	end

	if not tagCol or not tagCol.r then return end 

	local vec = Vector(math.Clamp(tagCol.r, 0, 255), math.Clamp(tagCol.g, 0, 255), math.Clamp(tagCol.b, 0, 255))

	client:SetNWString("VIPTag", tagText)
	client:SetNWVector("VIPTagColor", vec)

	local saveStr = string.format("%d %d %d %s", vec.x, vec.y, vec.z, tagText)
	SQL:Start("UPDATE bhop_vips SET tag = " .. SQL:Escape(saveStr) .. " WHERE steamid = '" .. steamid .. "'")
end)

-----------------------------
-- VIP Hex Colours/Name
-----------------------------
NETWORK:GetNetworkMessage("SaveVipNameFormatted", function(client, data)
	if not CanCustomizeVIP(client) then return end

	local nameStr = data[1] or ""
	if not isstring(nameStr) or #nameStr < 3 then return end

	-- Store under a different key so it doesn't clash with the Vector one --
	client:SetNWString("VIPFormattedName", nameStr)
	client:SetNWString("VIPName", nameStr)
	client:SetNWVector("VIPNameColor", Vector(-1, 0, 0))

	local steamid = client:SteamID()
	local szName = SQL:Escape("FMT:" .. nameStr)

	SQL:Start("UPDATE bhop_vips SET name = " .. szName .. " WHERE steamid = '" .. steamid .. "'")
end)

-----------------------------
-- VIP Name Gradient Colours
-----------------------------
NETWORK:GetNetworkMessage("SaveVipGradient", function(client, data)
    if not CanCustomizeVIP(client) then return end

    local col1 = data[1] 
    local col2 = data[2] 
    local grvname = data[3] 
    if not isstring(grvname) then return end
    if grvname == "" then grvname = client:Name() end
    local steamid = client:SteamID()

    if not istable(col1) or not col1.r then return end 
    if not istable(col2) or not col2.r then return end 

    local r1,g1,b1 = math.Clamp(col1.r,0,255), math.Clamp(col1.g,0,255), math.Clamp(col1.b,0,255)
    local r2,g2,b2 = math.Clamp(col2.r,0,255), math.Clamp(col2.g,0,255), math.Clamp(col2.b,0,255)

    local saveStr = fo("%d %d %d %d %d %d %s", r1,g1,b1, r2,g2,b2, grvname)
    SQL:Start("UPDATE bhop_vips SET name = " .. SQL:Escape(saveStr) .. " WHERE steamid = '" .. steamid .. "'")

    client:SetNWVector("VIPGradientS", Vector(r1,g1,b1))
    client:SetNWVector("VIPGradientE", Vector(r2,g2,b2))
    client:SetNWString("VIPName", grvname)
    client:SetNWString("VIPFormattedName", "")
    client:SetNWVector("VIPNameColor", Vector(257,0,0))
end)

-----------------------------
-- VIP Chat Gradient Colours
-----------------------------
NETWORK:GetNetworkMessage("SaveVipChatGradient", function(client, data)
    if not CanCustomizeVIP(client) then return end

    local col1, col2 = data[1], data[2] 
    if not col1 or not col1.r or not col2 or not col2.r then return end

    local vec1 = Vector(math.Clamp(col1.r, 0, 255), math.Clamp(col1.g, 0, 255), math.Clamp(col1.b, 0, 255))
    local vec2 = Vector(math.Clamp(col2.r, 0, 255), math.Clamp(col2.g, 0, 255), math.Clamp(col2.b, 0, 255))

    client:SetNWVector("VIPChatS", vec1)
    client:SetNWVector("VIPChatE", vec2)
    client:SetNWVector("VIPChat", Vector(-1, 0, 0))

    local steamid = client:SteamID()
    local saveStr = fo("%d %d %d %d %d %d", vec1.x, vec1.y, vec1.z, vec2.x, vec2.y, vec2.z)

    SQL:Start("UPDATE bhop_vips SET chat = " .. SQL:Escape(saveStr) .. " WHERE steamid = '" .. steamid .. "'")
end)

-----------------------------
-- COMMANDS		           --
-----------------------------
-- Console command to explain how to use the VIP name formatting
-----------------------------
concommand.Add("vipname_help", function(client, cmd, args)
	if not IsValid(client) or not VIP:IsTier(client, 1, 2) then return end

	client:PrintMessage(HUD_PRINTCONSOLE, "Use vipname_set to set your custom name/tag.")
	client:PrintMessage(HUD_PRINTCONSOLE, "Use hexcode colors in this format: ^FFFFFFtext")
	client:PrintMessage(HUD_PRINTCONSOLE, "^FFFFFFhi^000000hi - prints (white)hi(black)hi")
	client:PrintMessage(HUD_PRINTCONSOLE, "Use {name} to auto-fill your actual Steam name.")
	client:PrintMessage(HUD_PRINTCONSOLE, "Use viptext_set [hexcode] to set your chat text color.")
end)

-----------------------------
-- Vip Name Set HEX
-----------------------------
concommand.Add("vipname_set", function(client, cmd, args)
	if not IsValid(client) or not VIP:IsTier(client, 1, 2) then return end 

	local nameStr = table.concat(args, " ")
	if nameStr == "" or #nameStr < 3 then
		client:PrintMessage(HUD_PRINTCONSOLE, "Name too short, bruv.")
		return
	end

	-- Set NW for immediate effect --
	client:SetNWString("VIPFormattedName", nameStr)

	-- Update the SQL value so it's restored later --
	local steamid = client:SteamID()
	local escaped = SQL:Escape("FMT:" .. nameStr)
	SQL:Start("UPDATE bhop_vips SET name = " .. escaped .. " WHERE steamid = '" .. steamid .. "'")

	client:PrintMessage(HUD_PRINTCONSOLE, "VIP name set to: " .. nameStr)
end)

-----------------------------
-- Set plain HEX chat text color
-----------------------------
concommand.Add("viptext_set", function(client, cmd, args)
	if not IsValid(client) or not VIP:IsTier(client, 1, 2) then return end 

	local hex = args[1] or ""
	hex = hex:gsub("[^%x]", ""):sub(1, 6)

	if not hex:match("^%x%x%x%x%x%x$") then 
		client:PrintMessage(HUD_PRINTCONSOLE, "Invalid HEX code! Example: FFFFFF")
		return
	end

	local r = tonumber(hex:sub(1, 2), 16) or 255
	local g = tonumber(hex:sub(3, 4), 16) or 255
	local b = tonumber(hex:sub(5, 6), 16) or 255
	local vec = Vector(r, g, b)

	client:SetNWVector("VIPChat", vec)

	local steamid = client:SteamID()
	local chatColor = fo("%d %d %d", r, g, b)
	SQL:Start("UPDATE bhop_vips SET chat = " .. SQL:Escape(chatColor) .. " WHERE steamid = '" .. steamid .. "'")

	client:PrintMessage(HUD_PRINTCONSOLE, "Chat color set to #" .. hex:upper())
end)
