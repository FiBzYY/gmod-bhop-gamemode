--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy
		file: modules/sv_ljstats.lua
		desc: Server-side jump tracking and strafe statistics.
		Based on Kawaii-LJStats by Miu and olivia:
		https://github.com/KawaiiClan/LJStats/blob/main/kawaii-ljstats.sp
---------------------------------------------------------------------------]]

LJStats = LJStats or {}

local abs, max, round = math.abs, math.max, math.Round
local band, format = bit.band, string.format
local CurTime = CurTime
local bhopTime, maxStrafes = 0.3, 50
local TraceHull = util.TraceHull
local surfEnd = Vector()
local surfTrace = {endpos = surfEnd, mask = MASK_PLAYERSOLID, collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT}
local movementKeys = IN_FORWARD + IN_BACK + IN_MOVELEFT + IN_MOVERIGHT
local strafeNames = {[IN_FORWARD] = "W", [IN_BACK] = "S", [IN_MOVELEFT] = "A", [IN_MOVERIGHT] = "D"}
local heightLimits = {
    Longjump = {-0.01, 1.5}, Countjump = {-0.01, 1.5}, Weirdjump = {-0.01, 1.5},
    Bhopjump = {-2, 2}, Bhop = {-2, 2}, Ladderjump = {-6, 0}
}

-----------------------------
-- Player state
-----------------------------
function LJStats:Reset(client)
    client.lj = nil
end

function LJStats:Invalidate(client, reason)
    local state = client.lj
    if not state then
        state = {bhops = 0}
        client.lj = state
    end

    state.invalid = state.invalid or reason
    state.cleartime = nil

    if state.jump then state.jump.invalid = state.jump.invalid or reason end
    if state.pending then state.pending.invalid = state.pending.invalid or reason end
end

function LJStats:CheckMovement(client)
    local moveType = client:GetMoveType()
    if moveType ~= MOVETYPE_WALK and moveType ~= MOVETYPE_LADDER then
        self:Invalidate(client, "movement type")
        return false
    end

    local info = TIMER.StyleInfo[TIMER:GetStyle(client)]
    local gravity = client:GetGravity()
    local expectedGravity = info and info.gravitymultiplier or 1
    local expectedScale = info and info.timescale or 1
    local baseVelocity = client:GetBaseVelocity()
    local styleBoost = client.lj and client.lj.styleboost
    if gravity == 0 then gravity = 1 end

    if client:WaterLevel() > 0 then
        self:Invalidate(client, "water")
    elseif abs(gravity - expectedGravity) > 0.0001 then
        self:Invalidate(client, "gravity")
    elseif abs(client:GetLaggedMovementValue() - expectedScale) > 0.0001 then
        self:Invalidate(client, "movement speed")
    elseif baseVelocity:LengthSqr() > 0.001 and (not styleBoost or baseVelocity:DistToSqr(styleBoost) > 0.001) then
        self:Invalidate(client, "booster")
    else
        return true
    end

    return false
end

-----------------------------
-- Before movement
-----------------------------
function LJStats:SetupMove(client, data, teleported)
    if client:IsBot() or not client:Alive() then
        self:Reset(client)
        return
    end

    local state = client.lj
    if not state then
        state = {bhops = 0}
        client.lj = state
    end

    local origin = data:GetOrigin()
    local style, mode = TIMER:GetStyle(client), TIMER:GetMode(client)
    if teleported then self:Invalidate(client, "teleport") end

    if state.style and (state.style ~= style or state.mode ~= mode) then
        self:Invalidate(client, "style or mode changed")
    end

    -- Between commands the origin must still match the last movement result.
    -- Map teleports and command/checkpoint relocations cannot join two jumps.
    if state.lastpos and state.lastpos:DistToSqr(origin) > 0.01 then
        self:Invalidate(client, "position changed")
    end

    local valid = self:CheckMovement(client)

    -- The prior command's style impulse may remain until Source consumes it.
    state.styleboost = nil

    local grounded = client:IsOnGround()
    local now = CurTime()

    if grounded and valid then
        state.cleartime = state.cleartime or now
        if now - state.cleartime >= bhopTime then
            state.invalid = nil
            state.bhops = 0
            state.previous = nil
        end
    else
        state.cleartime = nil
    end

    state.style, state.mode = style, mode
    state.origin = origin
    state.speed = data:GetVelocity():Length2D()
    state.grounded = grounded
    state.ladder = client:GetMoveType() == MOVETYPE_LADDER
    state.jumped = false
    state.sample = true

    if client:GetMoveType() ~= MOVETYPE_WALK and not state.ladder then
        state.jump = nil
        state.previous = nil
        state.sample = false
    end
end

function LJStats:OnPlayerJump(client)
    local state = client.lj
    if not state or not state.sample then return end

    state.jumped = true
    -- Read the duck transition at the confirmed jump, not from the prior command.
    state.ducking = client:GetInternalVariable("m_bDucking")
end

-----------------------------
-- Takeoff and classification
-----------------------------
function LJStats:BeginJump(client, kind)
    local state = client.lj
    local info = TIMER.StyleInfo[state.style]
    local previous = state.previous
    local chained = previous and state.landtime and CurTime() - state.landtime < bhopTime
    state.bhops = chained and state.bhops + 1 or 0

    if kind == "Longjump" then
        if state.bhops > 1 then
            kind = "Bhop"
        elseif chained then
            if previous.kind == "Drop" then
                kind = "Weirdjump"
            elseif previous.heightdelta > -0.01 then
                kind = "Bhopjump"
            else
                kind = "Bhop"
            end
        elseif state.ducking == true or state.ducking == 1 then
            kind = "Countjump"
        end
    end

    local mins, maxs = client:GetHull()
    local jump = {
        kind = kind, origin = state.origin, pre = state.speed, speed = state.speed,
        maxspeed = state.speed, height = 0, trajectory = 0, gain = 0, loss = 0,
        ticks = 0, synced = 0, rows = {}, width = maxs[1] - mins[1],
        style = state.style, mode = state.mode, invalid = state.invalid,
        previousheight = previous and previous.heightdelta or 0
    }

    state.jump = jump
    state.cleartime = nil

    local boostedStyle = info and (info.jumpvelocity or info.energyboost)
    if kind == "Longjump" and not boostedStyle and state.speed > client:GetRunSpeed() + 30 then
        self:Invalidate(client, "prestrafe")
    elseif kind == "Weirdjump" and abs(jump.previousheight) > 30 then
        self:Invalidate(client, "weirdjump drop")
    end

    return jump
end

-----------------------------
-- Per-strafe speed and sync
-----------------------------
function LJStats:TrackStrafe(client, data, jump, speed)
    local state = client.lj
    local key = band(data:GetButtons(), movementKeys)

    -- Like Kawaii, only a single cardinal key begins a strafe. Releasing it
    -- or overlapping keys keeps the current row instead of adding fake strafes.
    if strafeNames[key] and key ~= jump.key then
        if #jump.rows == maxStrafes then
            self:Invalidate(client, "strafe limit")
            return
        end

        jump.key = key
        jump.rows[#jump.rows + 1] = {key = strafeNames[key], ticks = 0, synced = 0, gain = 0, loss = 0, speed = speed}
    end

    jump.ticks = jump.ticks + 1
    local row = jump.rows[#jump.rows]
    if not row then return end

    local delta = speed - state.speed
    row.ticks = row.ticks + 1
    row.speed = speed

    -- This is speed gained/lost in units/s, not SSJ's wishspeed coefficient.
    if delta > 0 then
        row.gain = row.gain + delta
        row.synced = row.synced + 1
        jump.gain = jump.gain + delta
        jump.synced = jump.synced + 1
    else
        row.loss = row.loss - delta
        jump.loss = jump.loss - delta
    end
end

-----------------------------
-- Surf contact
-----------------------------
function LJStats:IsSurfing(client, origin)
    surfTrace.start = origin
    surfEnd[1], surfEnd[2], surfEnd[3] = origin[1], origin[2], origin[3] - 2
    surfTrace.mins, surfTrace.maxs = client:OBBMins(), client:OBBMaxs()
    surfTrace.filter = client

    local trace = TraceHull(surfTrace)
    if not trace.Hit or trace.StartSolid or trace.AllSolid then return false end

    local normal = trace.HitNormal[3]
    -- Trace normals are floats; include rounding at Source's walkable cutoff.
    if normal <= 0 or normal + 0.000001 >= Movement.MinStandableZNrm then return false end

    -- Measure the gap perpendicular to the ramp, allowing collision rounding.
    return (origin[3] - trace.HitPos[3]) * normal <= 0.1
end

-----------------------------
-- Landing
-----------------------------
function LJStats:FinishJump(client, origin)
    local state = client.lj
    local jump = state.jump
    local x, y = origin[1] - jump.origin[1], origin[2] - jump.origin[2]

    jump.distance = math.sqrt(x * x + y * y) + (jump.kind == "Ladderjump" and 0 or jump.width)
    jump.heightdelta = origin[3] - jump.origin[3]
    jump.sync = jump.ticks > 0 and jump.synced / jump.ticks * 100 or 0
    jump.label = jump.kind

    local limits = heightLimits[jump.kind]
    if limits and jump.heightdelta > limits[2] then
        jump.label = jump.kind == "Longjump" and "Upjump" or "Up " .. jump.kind
        jump.offheight = true
    elseif limits and jump.heightdelta < limits[1] then
        jump.label = jump.kind == "Longjump" and "Dropjump" or "Drop " .. jump.kind
        jump.offheight = true
    end

    state.landtime = CurTime()
    state.previous = jump
    state.pending = jump.kind ~= "Drop" and jump or nil
    state.jump = nil
end

function LJStats:FinishMove(client, data)
    local state = client.lj
    if not state or not state.sample then return end
    state.sample = false

    if not client:Alive() then
        self:Reset(client)
        return
    end

    self:CheckMovement(client)

    -- Wait through the command after landing: SetupMove runs before Source
    -- confirms an autobhop. Keep the landing history for Bhopjump classification,
    -- but do not display or save the preceding Longjump when it bounces straight off.
    local pending = state.pending
    state.pending = nil
    if pending and not (pending.kind == "Longjump" and state.jumped) then
        LJTop:Track(client, pending)
        self:Display(client, pending)
    end

    local moveType = client:GetMoveType()
    if moveType ~= MOVETYPE_WALK and moveType ~= MOVETYPE_LADDER then
        state.jump = nil
        return
    end

    local origin, velocity = data:GetOrigin(), data:GetVelocity()
    local grounded = client:IsOnGround()
    local ladder = moveType == MOVETYPE_LADDER
    local jump = state.jump

    if not jump then
        if state.ladder and not ladder and not grounded then
            jump = self:BeginJump(client, "Ladderjump")
        elseif state.jumped then
            jump = self:BeginJump(client, "Longjump")
        elseif state.grounded and not grounded and not ladder then
            jump = self:BeginJump(client, "Drop")
        end
    end

    if jump then
        if jump.kind ~= "Surfjump" then
            local surfing = not grounded and not ladder and self:IsSurfing(client, origin)
            jump.surfticks = surfing and (jump.surfticks or 0) + 1 or 0

            -- A single ramp clip is not a surf. Keep confirmed surfing through landing.
            if jump.surfticks >= 2 then jump.kind = "Surfjump" end
        end

        local speed = velocity:Length2D()
        jump.speed = speed
        jump.maxspeed = max(jump.maxspeed, speed)
        jump.height = max(jump.height, origin[3] - jump.origin[3])
        local x, y = origin[1] - state.origin[1], origin[2] - state.origin[2]
        jump.trajectory = jump.trajectory + math.sqrt(x * x + y * y)

        self:TrackStrafe(client, data, jump, speed)

        if grounded or ladder then
            self:FinishJump(client, origin)
        end
    end

    state.lastpos = origin
end

-----------------------------
-- Completed jump output
-----------------------------
function LJStats:Display(client, jump)
    local recipients = {}

    for _, target in ipairs(player.GetHumans()) do
        local watching = target:GetObserverTarget() == client and SETTING:Get(target, "lj_observer")

        if SETTING:Get(target, "lj_enabled") and (target == client or watching) then
            local all = SETTING:Get(target, "lj_all")
            local bhop = jump.kind ~= "Bhop" or SETTING:Get(target, "lj_bhop")
            local minimum = math.Clamp(tonumber(SETTING:Get(target, "lj_minimum")) or 0, 0, 300)
            local height = not jump.offheight or jump.kind == "Longjump"

            if bhop and (all or (not jump.invalid and height and jump.distance >= minimum)) then
                recipients[#recipients + 1] = target
            end
        end
    end

    if #recipients == 0 then return end

    local soundPath
    if not jump.invalid and not jump.offheight and (jump.kind == "Longjump" or jump.kind == "Countjump") then
        soundPath = TIMER:GetLJSound(jump.distance)
    end

    local syncs, speeds, gains = {}, {}, {}
    local label = jump.label .. (jump.invalid and " (invalid)" or "")
    local summary = format("%s [%s] %.2f units | Pre: %.2f | Max: %.2f | Strafes: %d | Sync: %.2f%% | Gain: +%.2f / -%.2f", client:Nick(), label, jump.distance, jump.pre, jump.maxspeed, #jump.rows, jump.sync, jump.gain, jump.loss)
    local colour = UTIL.Colour["Timer"]

    local message = {
        client:Nick() .. " [" .. label .. "] ", colour, format("%.2f", jump.distance), color_white,
        " units | Pre: ", colour, format("%.2f", jump.pre), color_white,
        " | Max: ", colour, format("%.2f", jump.maxspeed), color_white,
        " | Strafes: ", colour, tostring(#jump.rows), color_white,
        " | Sync: ", colour, format("%.2f%%", jump.sync), color_white,
        " | Gain: ", colour, format("+%.2f", jump.gain), color_white,
        " / ", colour, format("-%.2f", jump.loss), color_white
    }

    local lines = {summary, format("Height: %.2f | Height delta: %.2f | Trajectory: %.2f | Style: %s | Mode: %d", jump.height, jump.heightdelta, jump.trajectory, TIMER:TranslateStyle(jump.style), jump.mode)}

    if jump.invalid then lines[#lines + 1] = "Invalid: " .. jump.invalid end
    lines[#lines + 1] = "Strafe  Key    Speed      Gain      Loss      Sync    Ticks"

    for i, row in ipairs(jump.rows) do
        local sync = row.ticks > 0 and row.synced / row.ticks * 100 or 0
        syncs[i], speeds[i], gains[i] = round(sync, 2), round(row.speed, 2), round(row.gain - row.loss, 2)
        lines[#lines + 1] = format("%6d  %3s  %7.2f  +%7.2f  -%7.2f  %6.2f%%  %5d", i, row.key, row.speed, row.gain, row.loss, sync, row.ticks)
    end

    local console = table.concat(lines, "\n")
    for _, target in ipairs(recipients) do
        if soundPath and SETTING:Get(target, "lj_sound") then
            NETWORK:StartNetworkMessage(target, "LJSound", soundPath)
        end

        if SETTING:Get(target, "lj_chat") then
            UTIL:Print(target, "Timer", unpack(message))
        end

        if SETTING:Get(target, "lj_console") then
            UTIL:AddConsole(target, "Timer", console)
        end

        if SETTING:Get(target, "lj_hud") then
            NETWORK:StartNetworkMessage(target, "LJStats", label, round(jump.distance, 2), syncs, speeds, round(jump.sync, 2), gains)
        end
    end
end