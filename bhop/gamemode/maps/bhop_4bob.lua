local MAP = {}

-- Command numbers from scripts/vscripts/bob4_bhop.nut in the original BSP.
local teleports = {
    [0] = "stage1", [1] = "stage3", [2] = "stage2", [3] = "stage4",
    [5] = "stage16", [7] = "stage17_start", [8] = "stage6", [9] = "stage5",
    [11] = "stage8", [12] = "stage7", [16] = "stage9", [17] = "stage10",
    [18] = "stage11", [21] = "stage12", [22] = "stage13", [23] = "stage14",
    [32] = "stage17", [42] = "stage15", [44] = "bonus1_s1", [45] = "fade_room",
    [46] = "bonus1_s2", [47] = "bonus1_s3", [48] = "bonus1_s4", [49] = "end"
}

local boosts = {
    [4] = Vector(0, 0, 75),
    [10] = Vector(0, 350, 0),
    [14] = Vector(0, 0, 280),
    [19] = Vector(0, 0, 300),
    [20] = Vector(0, 0, 400),
    [24] = Vector(600, 0, 0),
    [25] = Vector(0, 0, 340),
    [27] = Vector(20, 0, 15),
    [28] = Vector(-810, 0, 0),
    [29] = Vector(0, 0, -4000),
    [30] = Vector(0, 0, 255),
    [31] = Vector(0, 0, 600),
    [33] = Vector(0, 0, 500),
    [34] = Vector(0, 0, 650),
    [35] = Vector(0, 0, 550),
    [36] = Vector(450, 0, 0),
    [37] = Vector(0, 0, 545),
    [39] = Vector(0, -300, 0),
    [41] = Vector(0, -900, 0),
    [43] = Vector(-600, 0, 0)
}

local pushes = {[15] = 175, [26] = 50}
local destinations, states = {}, {}

-- Keep the original output order, delays and fire counts in the engine queue.
function MAP:EntityKeyValue(ent, key, value)
    if ent:GetClass() ~= "trigger_multiple" then return end

    local id, timing = value:match("^script_bhop,RunScriptCode,C%((%d+)%),(.+)$")
    if id then return "!activator,Bob4," .. id .. "," .. timing end
end

local function SetupTriggers()
    destinations, states = {}, {}
    for _, ent in ipairs(ents.FindByClass("info_teleport_destination")) do
        destinations[ent:GetName()] = ent
    end

    for _, ent in ipairs(ents.FindByClass("trigger_multiple")) do
        local name = ent:GetName()
        local track = name == "bhop_anti" or name == "bhop_timer_2"
        if not track and name ~= "bhop_single" and name ~= "bhop_single_reset" then continue end
        if ent.boblinked then continue end

        ent.boblinked = true
        ent:Fire("AddOutput", "OnStartTouch !activator:Bob4:enter:0:-1")
        if track then ent:Fire("AddOutput", "OnEndTouch !activator:Bob4:leave:0:-1") end
    end
end

MAP.InitPostEntity = SetupTriggers
hook.Add("PostCleanupMap", "bhop_4bob.Triggers", SetupTriggers)

local function ResetPlayer(client)
    states[client] = nil
end

hook.Add("PlayerSpawn", "bhop_4bob.Reset", ResetPlayer)
hook.Add("PlayerDeath", "bhop_4bob.Reset", ResetPlayer)
hook.Add("PlayerDisconnected", "bhop_4bob.Reset", ResetPlayer)

-- EventQueueFix restores the pending outputs. The pad history and clocks live here.
function MAP:SaveCheckpoint(client)
    if not states[client] then return end

    local state = table.Copy(states[client])
    state.saved = CurTime()
    return state
end

function MAP:RestoreCheckpoint(client, saved)
    if not saved then return ResetPlayer(client) end

    local state = table.Copy(saved)
    local elapsed = CurTime() - state.saved
    if state.nextfire then state.nextfire = state.nextfire + elapsed end
    if state.landed then state.landed = state.landed + elapsed end

    for id, expires in pairs(state.cooldown) do
        state.cooldown[id] = expires + elapsed
    end

    if state.pushes then
        for _, push in ipairs(state.pushes) do
            if push.last then push.last = push.last + elapsed end
        end
    end

    states[client] = state
end

local function Teleport(client, trigger, dest)
    if not IsValid(dest) then return end

    local angles = dest:GetAngles()
    local velocity = client:GetAbsVelocity()
    velocity:Rotate(Angle(0, angles[2] - client:EyeAngles()[2], 0))

    GAMEMODE:AcceptInput(client, "teleported", client, trigger)
    client.PendingTeleDest = nil
    client:SetGroundEntity(NULL)
    client:RemoveFlags(FL_ONGROUND)
    client:SetPos(dest:GetPos(), true)
    client:SetEyeAngles(angles)
    client:SetAbsVelocity(velocity)
end

local function LimitSpeed(client, limit, stopJump)
    local velocity = client:GetAbsVelocity()
    local speed = velocity:Length2D()
    if speed > limit then
        local scale = limit / speed
        velocity[1], velocity[2] = velocity[1] * scale, velocity[2] * scale
    end

    if stopJump then velocity[3] = 0 end
    client:SetAbsVelocity(velocity)
end

local function Touch(client, trigger, state, entering)
    local name = trigger:GetName()
    if name == "bhop_single" then
        if state.singles[trigger] then
            state.singles[trigger] = nil
            trigger:Fire("FireUser1", "", 0, client, trigger)
        else
            state.singles[trigger] = true
        end
    elseif name == "bhop_single_reset" then
        state.singles = {}
    elseif name == "bhop_timer_2" then
        state.timer = entering and trigger or nil
        state.nextfire = entering and CurTime() + 2 or nil
    elseif name == "bhop_anti" then
        state.anti = entering and trigger or nil
        state.jumped, state.landed = false, nil
        state.grounded = client:IsOnGround()
        if entering then LimitSpeed(client, 200) end
    end
end

local function RunCommand(client, trigger, state, id)
    local boost, push = boosts[id], pushes[id]
    if boost or push then
        local now = CurTime()
        if state.cooldown[id] and now < state.cooldown[id] then return end
        state.cooldown[id] = now + 0.05
    end

    if push then
        state.pushes = state.pushes or {}
        local start = not client:IsOnGround() and CurTime() or nil
        table.insert(state.pushes, {force = push, last = start, remaining = 0.5})
    else
        local velocity = client:GetAbsVelocity()
        if boost then
            -- These two pads boost along the player's horizontal travel direction.
            if id == 27 or id == 36 then
                local yaw = velocity:Length2D() > 1 and velocity:Angle()[2] or client:EyeAngles()[2]
                boost = Vector(boost)
                boost:Rotate(Angle(0, yaw, 0))
            end

            velocity:Add(boost)
        elseif id == 6 then
            velocity[3] = 0
        elseif id == 13 then
            velocity[1], velocity[2] = 0, 0
        elseif id == 38 then
            velocity[1], velocity[2] = 0, -1500
        elseif id == 40 then
            velocity[1] = 775
        else
            return
        end

        client:SetAbsVelocity(velocity)
    end

    GAMEMODE:AcceptInput(client, "pushed", client, trigger)
end

hook.Add("AcceptInput", "bhop_4bob.Commands", function(client, input, activator, caller, value)
    if string.lower(input) ~= "bob4" then return end
    if client ~= activator or not client:IsPlayer() or client:IsBot() or not client:Alive() then return true end
    if client:Team() == TEAM_SPECTATOR or client.checkpointRestore then return true end
    if not IsValid(caller) or caller:GetClass() ~= "trigger_multiple" then return true end

    local id = tonumber(value)
    if teleports[id] then
        Teleport(client, caller, destinations[teleports[id]])
        return true
    end

    local state = states[client]
    if not state then
        state = {singles = {}, cooldown = {}}
        states[client] = state
    end

    if value == "enter" or value == "leave" then
        Touch(client, caller, state, value == "enter")
    elseif id then
        RunCommand(client, caller, state, id)
    end

    return true
end)

local function UpdatePushes(client, state, now)
    local grounded = client:IsOnGround()
    local total, gravityTime = 0, 0
    for i = #state.pushes, 1, -1 do
        local push = state.pushes[i]
        if not push.last then
            if not grounded then push.last = now end
            continue
        end

        local dt = math.min(now - push.last, push.remaining)
        if dt <= 0 then continue end
        total = total + push.force * dt
        gravityTime = math.max(gravityTime, dt)
        push.last = now
        push.remaining = push.remaining - dt
        if push.remaining <= 0 then table.remove(state.pushes, i) end
    end

    if #state.pushes == 0 then state.pushes = nil end
    if total == 0 then return end

    -- Both pushes cancel world gravity while airborne, once even if they overlap.
    local velocity = client:GetAbsVelocity()
    velocity[3] = velocity[3] + total + (grounded and 0 or 800 * gravityTime)
    client:SetAbsVelocity(velocity)
end

local function UpdateAnti(client, state, now)
    local grounded = client:IsOnGround()
    if grounded then
        state.landed = state.landed or now
        if now - state.landed >= 0.1 then state.jumped = false end
    else
        state.landed = nil
        if state.grounded and client:GetAbsVelocity()[3] > 50 then
            if state.jumped then
                state.anti:Fire("FireUser1", "", 0, client, state.anti)
                LimitSpeed(client, 100, true)
            end
            state.jumped = true
        end
    end

    state.grounded = grounded
end

hook.Add("Tick", "bhop_4bob.Think", function()
    local now = CurTime()
    for client, state in pairs(states) do
        if not state.anti and not state.pushes and not state.timer then continue end
        if not IsValid(client) or not client:Alive() or client:Team() == TEAM_SPECTATOR then
            states[client] = nil
            continue
        end
        if client.checkpointRestore then continue end

        if IsValid(state.anti) then UpdateAnti(client, state, now) end
        if state.pushes then UpdatePushes(client, state, now) end
        if IsValid(state.timer) and now >= state.nextfire then
            state.nextfire = state.nextfire + 2
            state.timer:Fire("FireUser1", "", 0, client, state.timer)
        end
    end
end)

return MAP
