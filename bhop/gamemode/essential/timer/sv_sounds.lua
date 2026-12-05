--[[-------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential/timer/sv_sounds.lua
		desc: Handling all timer sounds.
---------------------------------------------------------------------------]]

-- Math funcs
local pairs, ipairs, table_insert = pairs, ipairs, table.insert

-- Kawaii's Longjump/Countjump distance thresholds, highest match wins.
local ljSounds = {
    {distance = 260, path = "lj/nyaa1.wav"},
    {distance = 262, path = "lj/nyaa2.wav"},
    {distance = 264, path = "lj/nyaa3.wav"},
    {distance = 266, path = "lj/nyaa4.wav"},
    {distance = 268, path = "lj/nyaa5.wav"}
}

-----------------------------
--  Load WR Sounds
-----------------------------
function TIMER:LoadSounds()
    timer_sounds = {}

    local foundSounds = file.Find("sound/wrsounds/*", "GAME")
    for _, snd in ipairs(foundSounds) do 
        local fullPath = "wrsounds/" .. snd

        resource.AddFile("sound/" .. fullPath)

        if not table.HasValue(TIMER.ExcludeWRSounds, fullPath) then 
            table_insert(timer_sounds, snd)
            util.PrecacheSound(fullPath)
        end
    end
end

-----------------------------
--  Load Zone Sounds
-----------------------------
function TIMER:LoadZoneSounds()
    zone_sounds = {}

    local foundSounds = file.Find("sound/timer/*", "GAME")
    for _, snd in ipairs(foundSounds) do
        local fullPath = "timer/" .. snd

        resource.AddFile("sound/" .. fullPath)

        table_insert(zone_sounds, snd)
        util.PrecacheSound(fullPath)
    end
end

-----------------------------
--  Load LJ Sounds
-----------------------------
function TIMER:LoadLJSounds()
    for _, sound in ipairs(ljSounds) do
        resource.AddFile("sound/" .. sound.path)
    end
end

function TIMER:GetLJSound(distance)
    for i = #ljSounds, 1, -1 do
        local sound = ljSounds[i]
        if distance >= sound.distance then return sound.path end
    end
end

-----------------------------
--  Get Next Sound
-----------------------------
function TIMER:GetNextSound()
    if #timer_sounds == 0 then return "" end 
    return timer_sounds[math.random(#timer_sounds)]
end

-----------------------------
--  Broadcast Sound
-----------------------------
function TIMER:Broadcast()
    local soundPath = TIMER:GetNextSound()
    if soundPath == "" then return end 

    NETWORK:StartNetworkMessage(nil, "WRSounds", soundPath)
end

-----------------------------
--  Apply Soundscape Mute
-----------------------------
function TIMER:ApplySoundscape(client, mode)
    if not IsValid(client) then return end

    local block = mode >= 1
    for _, ent in ipairs(ents.FindByClass("env_soundscape")) do 
        ent:SetPreventTransmit(client, block)
    end

    for _, ent in ipairs(ents.FindByClass("env_soundscape_proxy")) do 
        ent:SetPreventTransmit(client, block)
    end
end