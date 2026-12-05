--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: ClazStudio edited by fibzy

		file: modules/misc/cl_soundstopper.lua
		desc: stops all looping sounds on maps
---------------------------------------------------------------------------]]

local ct, MAXRADIUS = CurTime, 5000

-- Cvars
local setting_mutemapmusic = CreateClientConVar("bhop_mute_map_music", "0", true, true, "1 = mute soundscapes after reconnect 2, 3 = also mute ambient_generic")
local setting_mutemapmusicduration = CreateClientConVar("bhop_mute_map_music_duration", "7.5", true, false, "In mode 2 mute if greater", 0)
local soundscape_fadetime = GetConVar("soundscape_fadetime"):GetInt()
local startMute = setting_mutemapmusic:GetBool()

cvars.AddChangeCallback("bhop_mute_map_music", function(_, old, val)
    local mute = (val ~= "0")

    if mute then 
        RunConsoleCommand("stopsound")

        local t = ct() + soundscape_fadetime
        hook.Add("Think", "SoundscapeFadeStop", function()
            if ct() >= t then
                RunConsoleCommand("stopsound")
                hook.Remove("Think", "SoundscapeFadeStop")
            end
        end)
    else
        startMute = false
    end

    if (old ~= "0") ~= mute then 
        NETWORK:StartNetworkMessage(false, "justa_soundscape_mode", tonumber(val) or 0)
    end
end)

function Core.EndMuteMusic()
	if not setting_mutemapmusic:GetBool() then
		return
	end
	
	if not startMute then
		timer.Simple(soundscape_fadetime, function()
			RunConsoleCommand("stopsound")
		end)
	end
	
	if setting_mutemapmusic:GetInt() > 1 then
		timer.Simple(0.01, function()
			RunConsoleCommand("stopsound")
		end)
	end
end

function Core.StartMuteMusic()
    local mode = setting_mutemapmusic:GetInt()

    NETWORK:StartNetworkMessage(false, "justa_soundscape_mode", mode)

    if mode > 1 then 
        local t = ct() + 0.01

        hook.Add("Think", "StopSoundscape", function()
            if ct() >= t then
                RunConsoleCommand("stopsound")
                hook.Remove("Think", "StopSoundscape")
            end
        end)
    end
end

NETWORK:GetNetworkMessage("bhop_mute_map_music", function(_, args)
    local length = args[1]
    local global = args[2]
    local looped = args[3]
    local sound = args[4]

    if not setting_mutemapmusic:GetBool() then return end

    if length == 0 and not startMute then 
        local stopTime = ct() + soundscape_fadetime

        hook.Add("Think", "StopMapMusic", function()
            if ct() >= stopTime then 
                RunConsoleCommand("stopsound")
                hook.Remove("Think", "StopMapMusic")
            end
        end)

        return
    end

    local mode = setting_mutemapmusic:GetInt()
    if mode == 0 then return end

    if looped or sound == "" or (global and mode == 3) then 
        RunConsoleCommand("stopsound")
    end

    local duration = SoundDuration(sound)
    local ext = #sound > 3 and string.sub(string.lower(sound), #sound - 3) or ""
    if ext == ".mp3" then 
        duration = duration * 3
    end

    if (duration == 180 and global) or (duration > setting_mutemapmusicduration:GetFloat() and global) then
        RunConsoleCommand("stopsound")
    end
end)