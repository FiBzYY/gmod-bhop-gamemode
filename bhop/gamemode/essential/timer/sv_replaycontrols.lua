--[[-------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy

		file: essential/sb_replaycontrols.lua
		desc: replay controls for changing replay speeds and frames.
---------------------------------------------------------------------------]]

local BOT_SPEED, BOT_STATUS, BOT_TIME, BOT_SKIP = 1, 2, 3, 4
local Iv = IsValid

-----------------------------
-- Bot Controls
-----------------------------
NETWORK:GetNetworkMessage("botcontrols", function(client, data)
    local uid = data[1]
    local controlType = data[2]
    local value = data[3]

    -- UID
    local replayKey
    local bot
    for plBot, rKey in pairs(BOT.BotPlayer) do 
        if Iv(plBot) and plBot.uid == uid then
            replayKey = rKey
            bot = plBot
            break
        end
    end

    if not replayKey or not Iv(bot) then return end

    if controlType == BOT_STATUS then 
        local paused = not BOT.PausedBots[replayKey]
        BOT.PausedBots[replayKey] = paused and true or nil
        BOT.PausedBots[bot] = paused and true or nil

        bot:SetRenderMode(RENDERMODE_NORMAL)
        BOT:SyncReplayClock(replayKey, BOT.BotFrame[replayKey], paused)

        NETWORK:StartNetworkMessage(client, "botcontrols_response")
    elseif controlType == BOT_SKIP then 
        local currentFrame = BOT.BotFrame[replayKey] or 1
        local skip = tonumber(value) or 1
        BOT:SetReplayFrame(replayKey, currentFrame + skip)

        NETWORK:StartNetworkMessage(client, "botcontrols_response")
    elseif controlType == BOT_SPEED then 
        local rate = tonumber(value) or 1
        if rate == 0 then return end

        BOT.BotSpeed[replayKey] = rate
        BOT.BotDirection[replayKey] = nil

        local info = BOT.BotInfo[replayKey]
        if info and rate < 0 then
            info.BotCooldown = nil
            info.CompletedRun = nil
        end

        BOT:SyncReplayClock(replayKey, BOT.BotFrame[replayKey])

        NETWORK:StartNetworkMessage(client, "botcontrols_response")
    elseif controlType == BOT_TIME then
        local targetFrame = BOT:GetReplayFrameFromTime(replayKey, value)
        if targetFrame then
            BOT:SetReplayFrame(replayKey, targetFrame)
        end

        NETWORK:StartNetworkMessage(client, "botcontrols_response")
    end
end)