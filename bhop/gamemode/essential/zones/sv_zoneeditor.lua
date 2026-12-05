--[[------------------------------------------------------------
   Bunny Hop
		file by: fibzy

		file: sv_editedtor.lua
		desc: Editing zones setup and cache for Bunny Hop.
---------------------------------------------------------------]]

-- Cache locaks
local Vector, Iv, ipairs, RENDERMODE_TRANSALPHA = Vector, IsValid, ipairs, RENDERMODE_TRANSALPHA
local table_sort, table_insert = table.sort, table.insert

-- Colour
local col, defZoneHeight = Color(255, 255, 0), Core.ZoneHeight

-----------------------------
--  Start Placing
-----------------------------
function Zones:StartSet(client, zoneType)
    self.Editor[client] = {Active = true, Type = zoneType}

    NETWORK:StartNetworkMessage(client, "ZEdit", {"start", zoneType})
    UTIL:Notify(client, col, "Zones", "Started placing zone type " .. zoneType)
end

-----------------------------
--  Finish Placing
-----------------------------
function Zones:FinishSet(client, extra)
	local editor = self.Editor[client]

	if editor and editor.Start and editor.End then 
		self:SaveZoneToDatabase(editor, function(success)
			if success then 
				self:Reload(client)
			else
				UTIL:Notify(client, col, "Zones", "Failed to update zone.")
			end
		end)
	else
		UTIL:Notify(client, col, "Zones", "Error: Missing Start or End point, or editor is inactive!")
	end
end

-----------------------------
--  Check set
-----------------------------
function Zones:CheckSet(client, finish, extra)
    if self.Editor[client] then 
        if finish then 
            self:FinishSet(client, extra)
        end
        return true
    end

    return false
end

-----------------------------
--  Cancel the zone placement
-----------------------------
function Zones:CancelSet(client, force)
    self.Editor[client] = nil 

    -- Tell client to stop editor
    NETWORK:StartNetworkMessage(client, "ZEdit", {"cancel"})
    UTIL:Notify(client, col, "Zones", "Cancelled zone placement.")
end

-----------------------------
--  Reload Zones
-----------------------------
function Zones:ReloadZones()
    if self:Reload() then
        UTIL:Notify(col, "Zones", "Zones successfully reloaded!")
    end
end
