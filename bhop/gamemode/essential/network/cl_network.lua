--[[-------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: cl_network.lua
		desc: client networking for server sided settings.
---------------------------------------------------------------------------]]

local lp, discord, steam, URL = LocalPlayer, Core.DiscordLink, Core.SteamGroupLink, gui.OpenURL

-----------------------------
--  Cvars
-----------------------------
local setting_badimprovesound = CreateClientConVar("bhop_badimprovement", "0", true, false, "Plays a sound when you dont improve your pb.")
local setting_wrsounds = CreateClientConVar("bhop_wrsounds", "0", true, true, "Plays a sound when someone gets a new world record.")
local setting_wrsoundsvolume = CreateClientConVar("bhop_wrsounds", "0.4", true, false, "Volume controler of world record sounds.")
local setting_zonesounds = CreateClientConVar("bhop_zonesounds", "0", true, false, "Plays a sound when leaving the start zone.")
local setting_targetid = CreateClientConVar("bhop_targetids", "0", true, false, "Shows player names while looking at them.")

-----------------------------
-- WR Sounds
-----------------------------
NETWORK:GetNetworkMessage("WRSounds", function(_, data)
    if not setting_wrsounds:GetBool() then return end 

    local soundPath = "wrsounds/" .. data[1]
    lp():EmitSound(soundPath, 75, 100, setting_wrsoundsvolume:GetFloat())
end)

-----------------------------
-- LJ Sounds
-----------------------------
NETWORK:GetNetworkMessage("LJSound", function(_, data)
    local client = lp()
    if not IsValid(client) or not SETTING:Get(client, "lj_enabled") or not SETTING:Get(client, "lj_sound") then return end

    surface.PlaySound(data[1])
end)

-----------------------------
-- Bad Improvement Sounds
-----------------------------
NETWORK:GetNetworkMessage("BadImprovement", function()
    if not setting_badimprovesound:GetBool() then return end 

    if TIMER.ExcludeWRSounds and #TIMER.ExcludeWRSounds > 0 then
        local soundPath = TIMER.ExcludeWRSounds[math.random(1, #TIMER.ExcludeWRSounds)]
        lp():EmitSound(soundPath, 75, 100)
    end
end)

-----------------------------
--  Exit zone Sounds
-----------------------------
NETWORK:GetNetworkMessage("ZoneExitSound", function()
    if setting_zonesounds:GetBool() then 
        surface.PlaySound("timer/start.mp3")
    end
end)

-----------------------------
--  Discord URL
-----------------------------
NETWORK:GetNetworkMessage("OpenDiscord", function()
    URL(discord)
end)

-----------------------------
--  Steam Group
-----------------------------
NETWORK:GetNetworkMessage("OpenSteamGroup", function()
    URL(steam)
end)

-----------------------------
--  Water FX
-----------------------------
NETWORK:GetNetworkMessage("ToggleWaterFX", function()
    local cvar = GetConVar("bhop_water_toggle")
    local new = cvar:GetInt() == 1 and 0 or 1

    RunConsoleCommand("bhop_water_toggle", tostring(new))

    if new == 1 then 
        UTIL:AddMessage("Settings", "Disabled Water reflections/refractions.")
    else
        UTIL:AddMessage("Settings", "Enabled Water reflections/refractions.")
    end
end)

-----------------------------
--  3dSky FX
-----------------------------
NETWORK:GetNetworkMessage("Toggle3dSkyFX", function()
    local cvar = GetConVar("bhop_3dsky_toggle")
    local new = cvar:GetInt() == 1 and 1 or 0

    RunConsoleCommand("bhop_3dsky_toggle", new)

    if new == 1 then 
        UTIL:AddMessage("Settings", "Disabled 3dskybox.")
    else
        UTIL:AddMessage("Settings", "Enabled 3dskybox.")
    end
end)

-----------------------------
--  Map Music
-----------------------------
NETWORK:GetNetworkMessage("ToggleMapMusic", function()
    local cvar = GetConVar("bhop_mute_map_music")
    local current = cvar:GetInt()
    local new = (current ~= 0) and 0 or 2

    RunConsoleCommand("bhop_mute_map_music", tostring(new))

    if new == 0 then 
        UTIL:AddMessage("Settings", "Enabled map music.")
    else
        UTIL:AddMessage("Settings", "Muted map music.")
    end
end)

-----------------------------
--  Edge Helper
-----------------------------
NETWORK:GetNetworkMessage("ToggleEdgeHelper", function()
    local cvar = GetConVar("bhop_edgehelper")
    local new = cvar:GetInt() == 1 and 0 or 1

    RunConsoleCommand("bhop_edgehelper", tostring(new))

    if new == 1 then 
        UTIL:AddMessage("Settings", "Enabled edge helper.")
    else
        UTIL:AddMessage("Settings", "Disabled edge helper.")
    end
end)

-----------------------------
--  Training Toggles
-----------------------------
NETWORK:GetNetworkMessage("ToggleLandingPrediction", function()
    local cvar = GetConVar("bhop_landing_prediction")
    local new = cvar:GetInt() == 1 and 0 or 1

    RunConsoleCommand("bhop_landing_prediction", cvar:GetBool() and "0" or "1")

    if new == 1 then 
        UTIL:AddMessage("Settings", "You have enabled the hitmarker gauge. The red hitbox represents where you will collide if you dont change direction.")
    end
end)

-----------------------------
--  Roblox Gauge
-----------------------------
NETWORK:GetNetworkMessage("ToggleGauge", function()
    local cvar = GetConVar("bhop_gauge")
    local new = cvar:GetInt() == 1 and 0 or 1

    RunConsoleCommand("bhop_gauge", cvar:GetBool() and "0" or "1")

    if new == 1 then 
        UTIL:AddMessage("Settings", "Try to keep the needle in the white area. red means you're moving the mouse too fast, blue means too slow.")
    end
end)

-----------------------------
--  Time Difference
-----------------------------
NETWORK:GetNetworkMessage("ToggleTimeDiff", function()
    local cvar = GetConVar("bhop_timediff")
    local new = cvar:GetInt() == 1 and 0 or 1

    RunConsoleCommand("bhop_timediff", cvar:GetBool() and "0" or "1")

    if new == 1 then 
        UTIL:AddMessage("Settings", "Timer difference is now been shown.")
    end
end)

-----------------------------
--  Jump Sounds
-----------------------------
NETWORK:GetNetworkMessage("ToggleJumpSounds", function()
    local cvar = GetConVar("bhop_footstep_mode")
    RunConsoleCommand("bhop_footstep_mode", cvar:GetInt() == 1 and "0" or "1")
end)

-----------------------------
--  Land Fix
-----------------------------
NETWORK:GetNetworkMessage("ToggleLandFix", function()
    local cvar = GetConVar("bhop_landing_mode")
    local new = cvar:GetInt() == 1 and 2 or 1

    RunConsoleCommand("bhop_landing_mode", tostring(new))
end)

-----------------------------
--  Gravity Prediction
-----------------------------
NETWORK:GetNetworkMessage("gravpred", function(_, args)
    gravityMultiplier = args[1] or 1
end)

-----------------------------
--  Clear Decals
-----------------------------
NETWORK:GetNetworkMessage("ClearDecals", function(_, args)
	RunConsoleCommand("r_cleardecals")
    UTIL:AddMessage("Settings", "Decals now has been cleared.")
end)

-----------------------------
--  Toggle Reveal
-----------------------------
NETWORK:GetNetworkMessage("ToggleReveal", function(_, args)
	UTIL.VIPReveal = not UTIL.VIPReveal
    UTIL:AddMessage("Settings", "All true VIP names will now " .. (UTIL.VIPReveal and "" or "no longer ") .. "be shown.")
end)

-----------------------------
--  Toggle Target IDs
-----------------------------
NETWORK:GetNetworkMessage("ToggleTargetIDs", function(_, args)
	local new = 1 - setting_targetid:GetInt()
	RunConsoleCommand("bhop_targetids", new)
    UTIL:AddMessage("Settings", "You have " .. (new == 0 and "disabled" or "enabled") .. " player labels.")
end)

-----------------------------
--  Show Keys Helper
-----------------------------
NETWORK:GetNetworkMessage("ToggleShowKeys", function()
    local cvar = GetConVar("bhop_showkeys")
    local new = cvar:GetInt() == 1 and 0 or 1

    RunConsoleCommand("bhop_showkeys", tostring(new))

    if new == 1 then 
        UTIL:AddMessage("Settings", "Enabled show keys.")
    else
        UTIL:AddMessage("Settings", "Disabled show keys.")
    end
end)