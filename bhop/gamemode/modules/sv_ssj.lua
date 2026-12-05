--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: modules/sv_ssj.lua
		desc: justa's SSJ now works for bots.
---------------------------------------------------------------------------]]

-----------------------------
-- Neat Table
-----------------------------
SSJ = SSJ or {}

-----------------------------
-- Colours
-----------------------------
local col = UTIL.Colour["SSJ"] 

-----------------------------
-- Math funcs
-----------------------------
local ct, mr = CurTime, math.Round
local ma, mm, mx = math.abs, math.min, math.max
local tonumber, tostring = tonumber, tostring
local ba, table_insert = bit.band, table.insert
local fl, fo, ceil = math.floor, string.format, math.ceil
local Vector, IN_JUMP = Vector, 2
local tick, tickcount = engine.TickInterval(), engine.TickCount

-----------------------------
-- Reset all SSJ Data
-----------------------------
function SSJ:ResetData(client)
    client.rawgain = 0
    client.tick = 0
    client.strafesjump = 0
    client.lastkey = nil
	client.maxgain = 0

    client.JSSPct = 0
    client.JSSAbs = 0
    client.JSSTotal = 0

    client.TraveledDistance = Vector(0, 0, 0)
    client.Trajectory = 0

    client.tempDead = 0
    client.totalDeadTime = {}
    client.sentWhen = ""

    client.JumpPeak = 0

    client.jSyncA = 0
    client.jSyncB = 0
    client.jSyncTick = 0
end

-----------------------------
-- Init
-----------------------------
function SSJ:Init(client)
    client.SSJ = {
        Jumps = {},
        JumpList = {},
        Settings = {enabled = SETTING:Get(client, "ssj_enabled"), gain = SETTING:Get(client, "ssj_gain"), prestrafe = SETTING:Get(client, "ssj_prestrafe"), height = SETTING:Get(client, "ssj_height"), speed = SETTING:Get(client, "ssj_speed"), chat = SETTING:Get(client, "ssj_chat"), shorten = SETTING:Get(client, "ssj_shorten"), observer = SETTING:Get(client, "ssj_observer"), time = SETTING:Get(client, "ssj_time"), console = SETTING:Get(client, "ssj_console"),}
    }

    self:ResetData(client)
end

-----------------------------
-- SSJ:OnPlayerJump
-----------------------------
function SSJ:OnPlayerJump(client)
    local jumps = client.SSJ.Jumps
    if not jumps then return end

    table_insert(jumps, self:RetrieveData(client))

    -- Jump Peak
    if #jumps == 1 then 
        client.InitialHeight = client:GetPos()[3]
        client.JumpPeak = client.InitialHeight
    end

    -- Jump to jump time starts and checkpoint rewinds cannot change it.
    local time = ct()
    client.JumpDelta = time - (client.LastJumpTime or time)
    client.LastJumpTime = time

    self:Display(client)
    self:ResetData(client)
end

----------------------------
-- Timer Reset Replay Jumps
----------------------------
function SSJ:ResetJumps(client)
    if not client.SSJ then return end

    client.SSJ.Jumps = {}
    client.SSJ.JumpList = {}
    client.maxgain = 0
    client.JumpDelta = nil
    client.LastJumpTime = nil

    SSJTop:ResetRun(client)
end

-----------------------------
-- SSJ:HandleGround
-----------------------------
function SSJ:HandleGround(client, cmd)
    if not IsValid(client) or not client:Alive() then return end

    local buttons = cmd:GetButtons()
    local jumped = ba(buttons, IN_JUMP) > 0
    local onGround = client:IsFlagSet(FL_ONGROUND)

    client.SSJgroundTicks = client.SSJgroundTicks or 0

    -- On ground
    if onGround then 
        client.SSJgroundTicks = client.SSJgroundTicks + 1

        -- Stayed grounded too long? reset SSJ chain
        if client.SSJgroundTicks > 15 then 
            self:ResetJumps(client)
        end

        -- First jump tick
        if jumped and client.SSJgroundTicks == 1 then 
            client.SSJgroundTicks = 0
        end
    else
        client.SSJgroundTicks = 0
    end
end

----------------------------
-- Retrieve SSJ Data
----------------------------
function SSJ:RetrieveData(client)
    if BOT and BOT.BotPlayer and BOT.BotPlayer[client] then 
        local replayKey = BOT.BotPlayer[client]
        local frame = fl(BOT.BotFrame[replayKey] or 1)
        local data = BOT.BotData[replayKey]

        if data and data[8] and data[8][frame] then 
            local speed = fl(data[8][frame])
            local posZ = data[3] and data[3][frame] or 0
            local gain = data[9] and data[9][frame] or 0
            return {speed, posZ, gain}
        end

        return {0, 0, 0}
    else
        local velocity = client.velocity2D
        local pos = client:GetPos()[3]

        return {velocity, pos}
    end
end

----------------------------
-- Calculate Stats
----------------------------
function SSJ:CalculateStats(client, jumps, curVel, curHeight, curGain, isBot)
    local jumpCount = #jumps
    local diffSpeed = 0
    local diffHeight = 0
    local gain = 0
    local prevSpeed = 0
    local strafesperjump = client.strafesjump or 0
    local oldData = jumps[jumpCount - 1]

    -- Timing Delta
    local jumpDelta = client.JumpDelta or 0

    -- Max Height
    local maxHeight = client.JumpPeak - client.InitialHeight

    -- Previous
    if oldData then 
        local oldVel = oldData[1] or 0
        local oldPos = oldData[2] or 0

        prevSpeed = mr(oldVel)
        diffSpeed = mr((curVel or 0) - oldVel)
        diffHeight = mr((curHeight or 0) - oldPos)
    end

    -- Gain
    if not isBot then 
        if client.tick and client.tick > 0 then 
            gain = (client.rawgain / client.tick) * 100
            gain = fl(gain * 100 + 0.5) / 100
        else
            gain = 0
        end

        if gain > (client.maxgain or 0) then client.maxgain = gain end
        if gain > (client.timergain or 0) then client.timergain = gain end

        client.lastBotGain = gain
    else
        client.lastBotGain = (curGain and curGain > 0) and curGain or (client.lastBotGain or 0)
        gain = client.lastBotGain
    end

    -- JSS
    local avgJSSAbs = (client.JSSAbs or 0) / mx((client.JSSTotal or 1), 1)
    local jssPerformance = (1 - ma(avgJSSAbs - 1)) * 100

    -- Efficiency
    local traveledDist = (client.TraveledDistance and client.TraveledDistance:Length2D()) or 0
    local trajectory = client.Trajectory
    local distance = mm(traveledDist, trajectory)
    local efficiency = (distance > 0 and trajectory > 0) and (gain * distance) / trajectory or 0
    efficiency = fl(efficiency * 100 + 0.5) / 100

    -- Dead Air Time
    local totalDeadAir = 0
    local strafes = tonumber(client.strafes) or 0
    for i = 1, strafes do 
        if not client.totalDeadTime or not client.totalDeadTime[i] then continue end
        totalDeadAir = totalDeadAir + (client.totalDeadTime[i] or 0)
    end

    -- Jump Sync
    local synctick = mx(client.jSyncTick or 0, 1)
    local jsync = mr((((client.jSyncB / synctick) * 100) + ((client.jSyncA / synctick) * 100)) / 2, 2)
    local strafesperjump = client.strafesjump or 0

    -- Time
    local time = 0
    if client.startTick then 
        local tickint = tick
        local ticks = tickcount() - client.startTick
        time = (ticks * tickint) - (client.startOffset or 0)
    end

    -- Dead Air Time
    local parts = {}
    for i = 1, strafes do 
        local dead = client.totalDeadTime and client.totalDeadTime[i]

        if dead then 
            totalDeadAir = totalDeadAir + dead
            local dir = (i % 2 == 1) and "R" or "L"
            table_insert(parts, {dir, dead})
        end
    end

    -- SSJTop
    SSJTop:SSJTopCalculate(client, jumpCount, curVel, gain, diffSpeed, jsync, jumpDelta, isBot)

    return {
        oldData = oldData,
        diffSpeed = diffSpeed,
        diffHeight = diffHeight,
        gain = gain,
        prevSpeed = prevSpeed,
        strafesperjump = strafesperjump,
        efficiency =  efficiency,
        maxHeight = maxHeight,
        totalDeadAir = totalDeadAir,
        deadAirParts = parts,
        jumpDelta = jumpDelta,
        jssPerformance = jssPerformance,
        jsync = jsync,
        time = time
    }
end

----------------------------
-- SSJ Display
----------------------------
function SSJ:Display(client)
    local jumps = client.SSJ.Jumps
    local jumpCount = #jumps
    local jumpData = jumps[jumpCount]
    local curVel, curHeight, curGain = jumpData[1] or 0, jumpData[2] or 0, jumpData[3] or 0
    local stats = self:CalculateStats(client, jumps, curVel, curHeight, curGain, client:IsBot())
    local timerJumps = Core.PlayerJumps[client]

    -- Recipients
    local recipients = {client}
    for _, v in ipairs(player.GetAll()) do 
        if v ~= client and v:GetObserverTarget() == client and SETTING:Get(v, "ssj_observer") then 
            table_insert(recipients, v)
        end
    end

    for _, v in ipairs(recipients) do 
        if SETTING:Get(v, "ssj_hud") then 
            if jumpCount == 1 and not SETTING:Get(v, "ssj_prestrafe") then 
            elseif jumpCount == 1 then
                NETWORK:StartNetworkMessage(v, "SSJ", curVel, 0, nil, nil)
            else
               NETWORK:StartNetworkMessage(v, "SSJ", curVel, stats.diffSpeed, stats.gain, stats.prevSpeed, jumpCount)
            end
        end

        local jumpFrequency = tonumber(SETTING:Get(v, "ssj_jumpfrequency") or 1)
        local jumpOnce = tonumber(SETTING:Get(v, "ssj_jumponce") or 0)
        local showFirstJump = SETTING:Get(v, "ssj_prestrafe")

        if jumpOnce > 0 then 
            if jumpCount ~= jumpOnce and not (showFirstJump and jumpCount == 1) then 
                continue
            end
        else
            if (jumpCount > 1 and jumpCount % jumpFrequency ~= 0) or (not showFirstJump and jumpCount == 1) then 
                continue
            end
        end

        local shorten, showFJT = SETTING:Get(v, "ssj_shorten"), SETTING:Get(v, "ssj_firstjump")
        local str = {}

        -- Jump one
        if jumpCount == 1 then 
            table_insert(str, "Prestrafe: ")
            table_insert(str, col)
            table_insert(str, tostring(mr(curVel)))
            table_insert(str, color_white)

            if showFJT and timerJumps == 1 then 
                if not client.inStartZone then 
                    table_insert(str, " | FJT: ")
                    table_insert(str, col)
                    table_insert(str, tostring(client.fjt or 0))
                    table_insert(str, color_white)
                end
            end
        else
            table_insert(str, shorten and "J: " or "Jumps: ") 
            table_insert(str, col)
            table_insert(str, tostring(jumpCount))
            table_insert(str, color_white)
            table_insert(str, shorten and " | S: " or " | Speed: ")
            table_insert(str, col)
            table_insert(str, tostring(mr(curVel)))
            table_insert(str, color_white)
        end

        -- Display stats
        if stats.oldData then 
            if SETTING:Get(v, "ssj_speed") then 
                table_insert(str, shorten and " | ∆S: " or " | Speed ∆: ")
                table_insert(str, col)
                table_insert(str, tostring(stats.diffSpeed))
                table_insert(str, color_white)
            end
  
            if SETTING:Get(v, "ssj_height") then 
                table_insert(str, shorten and " | H: " or " | Height ∆: ")
                table_insert(str, col)
                table_insert(str, tostring(stats.diffHeight))
                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_strafes") then 
                table_insert(str, shorten and " | Strfs: " or " | Strafes: ")
                table_insert(str, col)
                table_insert(str, tostring(stats.strafesperjump))
                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_gain") then 
                table_insert(str, shorten and " | G: " or " | Gain: ")
                table_insert(str, col)
                table_insert(str, tostring(stats.gain) .. "%")
                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_timediff") then 
                table_insert(str, shorten and " | TΔ: " or " | Time ∆: ")
                table_insert(str, col)
                table_insert(str, TIMER:GetFormatted(stats.jumpDelta, 5))
                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_maxheight") then 
                table_insert(str, shorten and " | MH: " or " | Max Height: ")
                table_insert(str, col)
                table_insert(str, fo("%.1f", stats.maxHeight))
                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_time") then 
                table_insert(str, shorten and " | T: " or " | Time: ")
                table_insert(str, col)
                table_insert(str, TIMER:GetFormatted(stats.time, 5))
                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_jss") then 
                table_insert(str, shorten and " | JSS: " or " | JSS: ")
                table_insert(str, col)
                table_insert(str, fo("%.2f%%", stats.jssPerformance))
                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_eff") then 
                table_insert(str, shorten and " | Eff: " or " | Efficiency: ")
                table_insert(str, col)
                table_insert(str, fo("%.2f%%", stats.efficiency))
                table_insert(str, color_white)
             end

             if SETTING:Get(v, "ssj_deadair") then 
                table_insert(str, color_white)
                if not shorten then 
                    table_insert(str, " | Dead Air Time: ")
                else
                    table_insert(str, " | DAT: ")
                end

                table_insert(str, col)
                table_insert(str, tostring(stats.totalDeadAir) .. "t")

                for _, dat in ipairs(stats.deadAirParts) do 
                    table_insert(str, color_white)
                    table_insert(str, " | " .. dat[1] .. ": ")
                    table_insert(str, col)
                    table_insert(str, tostring(dat[2]))
                end

                table_insert(str, color_white)
            end

            if SETTING:Get(v, "ssj_sync") then 
                table_insert(str, shorten and " | S: " or " | Sync: ")
                table_insert(str, col)
                table_insert(str, fo("%.2f%%", stats.jsync))
                table_insert(str, color_white)
            end
        end

        if SETTING:Get(v, "ssj_enabled") then 
            if SETTING:Get(v, "ssj_chat") then 
                UTIL:Print(v, "SSJ", unpack(str))
            elseif SETTING:Get(v, "ssj_console") then 
                UTIL:AddConsole(v, "SSJ", unpack(str))
            end
        end
    end
end