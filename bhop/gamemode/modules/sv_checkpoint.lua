--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: modules/sv_checkpoint.lua
		desc: checkpoint teleporting and segment mode timer
---------------------------------------------------------------------------]]

-----------------------------
-- Checkpoints Neat
-----------------------------
Checkpoints = Checkpoints or {}

-----------------------------
-- Cache
-----------------------------
local ct, Iv, MOVETYPE_NOCLIP = RealTime, IsValid, MOVETYPE_NOCLIP
local GetTargetName = FindMetaTable("Entity").GetName

-----------------------------
-- Colours
-----------------------------
local col1, col2, TC, noclipcol = Color(255, 50, 50), Color(50, 200, 50), UTIL.Colour["Timer"], Color(255, 100, 100)

-----------------------------
-- Initialize Player
-----------------------------
local function InitializePlayer(client)
    client.checkpoints = {}
    client.checkpoint_current = 0
    client.checkpoint_angles = true
    client.tpReady = true
end

-----------------------------
-- Set Up
-----------------------------
function Checkpoints:SetUp(client)
    if not client.checkpoints then InitializePlayer(client) end
end

-----------------------------
-- Get Current Checkpoints
-----------------------------
function Checkpoints:GetCurrent(client)
    return client.checkpoint_current
end

-----------------------------
-- Set Current Checkpoints
-----------------------------
function Checkpoints:SetCurrent(client, current)
    client.checkpoint_current = current

    local checkpoint = client.checkpoints[current]
    client.checkpointViewRevision = (client.checkpointViewRevision or 0) + 1
    client:SetNWAngle("checkpointView", checkpoint and checkpoint.angles or angle_zero)
    client:SetNWBool("checkpointCrouched", checkpoint and checkpoint.crouched or false)
    client:SetNWInt("checkpointViewRevision", client.checkpointViewRevision)
    client:SetNWBool("checkpointViewReady", checkpoint ~= nil and client.checkpoint_angles == true)
end

-----------------------------
-- Next Checkpoints
-----------------------------
function Checkpoints:Next(client)
    local current = self:GetCurrent(client)
    if not client.checkpoints[current + 1] then return end 
    self:SetCurrent(client, current + 1)
    UI:SendToClient(client, "checkpoints", true, current + 1, #client.checkpoints)
end

-----------------------------
-- Previous Checkpoints
-----------------------------
function Checkpoints:Previous(client)
    local current = self:GetCurrent(client)
    if not client.checkpoints[current - 1] then return end 
    self:SetCurrent(client, current - 1)

    UI:SendToClient(client, "checkpoints", true, current - 1, #client.checkpoints)
end

-----------------------------
-- Reorder From
-----------------------------
function Checkpoints:ReorderFrom(client, index, method)
    if method == "add" then 
        for i = #client.checkpoints, index, -1 do 
            client.checkpoints[i + 1] = client.checkpoints[i]
        end
    elseif method == "del" then 
        local newcheckpoints = {}
        local i = 1
        for k, v in pairs(client.checkpoints) do 
            newcheckpoints[i] = v
            i = i + 1
        end
        client.checkpoints = newcheckpoints
    end
end

-----------------------------
-- Save Checkpoint
-----------------------------
function Checkpoints:Save(client)
    self:SetUp(client)
    if client.checkpointRestore or client.tpReady == false then return end

    -- If spectating, use target
    local d = Iv(client:GetObserverTarget()) and client:GetObserverTarget() or client
    local vel, pos, angles = d:GetVelocity(), d:GetPos(), d:EyeAngles()
    local current, crouching = self:GetCurrent(client), client:Crouching()
	local segmented = TIMER:IsSegmentedMode(client)
	local savedInPractice = segmented and client:GetNWBool("inPractice", false)
	local checkpointJumps = segmented and TIMER:GetJumps(client) or nil
	local checkpointSync = segmented and TIMER:GetSyncState(client) or nil
	local landingState = segmented and Movement:GetLandingState(client) or nil

    if segmented and client:GetMoveType() == MOVETYPE_NOCLIP then 
        UTIL:Print(client, "Timer", "You can't save segment checkpoints while in ", noclipcol, "noclip", color_white, ".")
        return
    end

    if client:GetObserverMode() ~= OBS_MODE_NONE then 
        UTIL:Print(client, "Timer", "You can't set ", TC, "checkpoints", color_white, " while spectating.")
        return
    end

    local checkpointTime = 0
    local checkpointTick = engine.TickCount()

    if client.running and client.startTick then
        checkpointTime = TIMER:GetTime(client)
    end

    local stageState
    if segmented and client.running and not savedInPractice and TIMER.GetStageCheckpointState then
        stageState = TIMER:GetStageCheckpointState(client, checkpointTick)
    end

    local checkpoint

	-- Practice checkpoints are still useful, but they must never carry replay
	-- frame data that could be restored as part of a valid segmented run.
    if segmented and client.running and not savedInPractice then 
        local frame = (BOT and BOT.GetFrame) and BOT:GetFrame(client) or 0
        local startedFrame = (BOT and BOT.GetStartedFrame) and BOT:GetStartedFrame(client) or 1

        checkpoint = {
            vel = vel,
            pos = pos,
            angles = angles,
            time = checkpointTime,
            frame = frame,
            startedFrame = startedFrame,
            jumps = checkpointJumps,
            syncState = checkpointSync,
            landingState = landingState,
            stageState = stageState,
            crouched = crouching,
			practice = false
        }
    else
        checkpoint = {
            vel = vel,
            pos = pos,
            angles = angles,
            time = checkpointTime,
            jumps = checkpointJumps,
            syncState = checkpointSync,
            landingState = landingState,
            crouched = crouching,
			practice = savedInPractice
        }
    end

    checkpoint.mpbhopblock = d.mpbhopblock
    checkpoint.mpbhopremaining = d.mpbhoptime and d.mpbhoptime - CurTime()
    checkpoint.grounded = client:IsOnGround()
    checkpoint.gravity = client:GetGravity()
    checkpoint.boosterstate = Movement:GetBoosterState(client)
    checkpoint.unrealstate = Movement:GetUnrealState(client)
    checkpoint.targetname = GetTargetName(client)
    checkpoint.classname = client:GetClass()

    if GAMEMODE.MapData.SaveCheckpoint then
        checkpoint.mapstate = GAMEMODE.MapData:SaveCheckpoint(client)
    end

    if eventqueuefix then
        checkpoint.events = eventqueuefix.GetClientEvents(client)
    end

    table.insert(client.checkpoints, current + 1, checkpoint)
    self:SetCurrent(client, current + 1)

    UI:SendToClient(client, "checkpoints", true, current + 1, #client.checkpoints)

    if client.showtargetname then
        TIMER:Print(client, string.format("Checkpoint %d saved map targetname: %q, classname: %q (events %s).",
            current + 1, checkpoint.targetname, checkpoint.classname, checkpoint.events and "saved" or "unavailable"))
    end

    return current + 1
end

-----------------------------
-- Teleport to Checkpoint
-----------------------------
function Checkpoints:Teleport(client, holding, request, command, revision)
    self:SetUp(client)
	local segmented = TIMER:IsSegmentedMode(client)

    if client.tpReady == false then return end
    if not client:Alive() then return end
    if holding and (not isnumber(request) or request < 1 or request % 1 ~= 0) then return end

    if command ~= nil then
        if not isnumber(command) or command < 1 or command % 1 ~= 0 then return end
        if command > (client.checkpointLastCommand or 0) + 256 then return end
        if revision ~= 0 and revision ~= client.checkpointViewRevision then return end
    end

    if not client.checkpoints or #client.checkpoints < 1 then 
        UTIL:Print(client, "Timer", "Set a ", TC, "checkpoint", color_white, " first.")
        return
    end

    if client:GetObserverMode() ~= OBS_MODE_NONE then 
        UTIL:Print(client, "Timer", "You can't set ", TC, "checkpoints", color_white, " while spectating.")
        return
    end

    local current = self:GetCurrent(client)
    local data = client.checkpoints[current]

    if not data then return end

    if segmented then 
        local wasCrouched = data.crouched
        local isCrouched = client:Crouching()

        if wasCrouched ~= isCrouched then 
            UTIL:Print(client, "Timer", "To teleport here, you must be ", wasCrouched and col1 or col2, wasCrouched and "crouching" or "standing", color_white, " like when you saved this segment.")
            return
        end
    end

    NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"InStartZone"}, {false})

    client.segmentNoclip = nil
    client.bypassReset = true
    client.segmentAwaitingResume = nil

    local pos, vel, angles, time = data.pos, data.vel, data.angles, data.time
    if not pos or not vel or not angles or (segmented and not time) then return end

    -- The teleport is committed by the matching SetupMove so position, velocity,
    -- timer state and the replay frame all change on the same movement tick.
    client.tpReady = false
    client.teleportData = data
    client.teleportCommand = command
    client.teleportView = command ~= nil and revision ~= 0
    client.teleportMoveType = client:GetMoveType()
    client.teleportCollisionGroup = client:GetCollisionGroup()
    client.checkpointRestore = nil
    client.checkpointHold = holding or nil
    client.checkpointRequest = holding and request or nil
    client.checkpointMode = TIMER:GetMode(client)
    client.checkpointStyle = TIMER:GetStyle(client)

    return true
end

function Checkpoints:EndHold(client, request)
    if not client.checkpointHold or request ~= client.checkpointRequest then return end
    client.checkpointHold = nil
    client.checkpointRequest = nil
end

function Checkpoints:CancelHold(client, resume)
    client.checkpointRequest = nil
    client.checkpointHold = nil
    if resume and client.checkpointRestore then return end

    if client.checkpointRestore and eventqueuefix then
        eventqueuefix.SetClientEventsPaused(client, false)
    end

    client.checkpointRestore = nil
    client.teleportData = nil
    client.tpReady = true
    client:SetNWBool("checkpointHeld", false)
    self:RestoreTeleportPlayerState(client)
end

-----------------------------
-- Restore Teleport Player State
-----------------------------
function Checkpoints:RestoreTeleportPlayerState(client)
    client.teleportMoveType = nil
    client.teleportCollisionGroup = nil
    client.teleportCommand = nil
    client.teleportView = nil
end

-----------------------------
-- Process Pending Teleport
-----------------------------
function Checkpoints:ProcessPendingTeleport(client, mv, cmd)
    if cmd:CommandNumber() > 0 then client.checkpointLastCommand = cmd:CommandNumber() end

    if client.checkpointRestore or client.tpReady == false then
        if not client:Alive() or client:GetObserverMode() ~= OBS_MODE_NONE
            or client:GetMoveType() ~= client.teleportMoveType
            or TIMER:GetMode(client) ~= client.checkpointMode or TIMER:GetStyle(client) ~= client.checkpointStyle then
            self:CancelHold(client)
            return nil, false, false
        end
    end

    -- Commands queued before the client's camera change belong to the old run.
    if client.teleportCommand and cmd:CommandNumber() < client.teleportCommand then return nil, false end

    local resuming = client.checkpointRestore ~= nil
    if resuming then
        if client.checkpointHold then return nil, false, true end

        client.teleportData = client.checkpointRestore
        client.checkpointRestore = nil
        client.tpReady = false
    end

    if client.tpReady ~= false then return nil, false end

    local teleportData = client.teleportData
    if not teleportData then
        client.tpReady = true
        self:RestoreTeleportPlayerState(client)
        return nil, false
    end

    local pos = teleportData.pos
    local vel = teleportData.vel
    local angles = teleportData.angles
	local holding = client.checkpointHold == true
	local segmented = TIMER:IsSegmentedMode(client)
	local validSegmentCheckpoint = segmented and teleportData.practice ~= true and teleportData.frame ~= nil

	-- Practice changes only when the teleport is actually committed. A
	-- checkpoint captured after noclip remains practice after teleporting;
	-- only a checkpoint captured during a valid segment can resume the run.
	if segmented then
		client:SetNWBool("inPractice", not validSegmentCheckpoint)
	else
		client:SetNWBool("inPractice", true)
	end

    -- Restore before movement/replay sampling. Synchronized commands already
    -- carry the new camera; direct server calls still need an angle override.
    SSJTop.Teleported[client] = true

    local previousName = client.showtargetname and GetTargetName(client)
    local previousClass = client.showtargetname and client:GetClass()
    local restoredEvents

    -- Destination trigger filters must see the saved progress, not the later run.
    if teleportData.targetname ~= nil then
        client:SetName(teleportData.targetname)
    end
    if teleportData.classname ~= nil then
        -- Use the map's input directly so the classname changes before trigger checks.
        client:Input("AddOutput", client, client, "classname " .. teleportData.classname)
    end

    if eventqueuefix then
        -- SetPos can activate destination triggers. Replace their outputs with
        -- the snapshot after flushing the departure's pending EndTouch outputs.
        client:SetPos(pos, true)
        restoredEvents = teleportData.events and eventqueuefix.SetClientEvents(client, teleportData.events)
        if not restoredEvents then
            eventqueuefix.ClearClientEvents(client)
        end

        eventqueuefix.SetEventsTimescale(client, TIMER:GetTimeScale(client))
        eventqueuefix.SetClientEventsPaused(client, holding)
    end

    -- Trigger callbacks during the move must not overwrite the saved progress.
    -- Saved delayed name changes stay in the restored queue and run on resume.
    if teleportData.targetname ~= nil then
        client:SetName(teleportData.targetname)
    end
    if teleportData.classname ~= nil then
        client:Input("AddOutput", client, client, "classname " .. teleportData.classname)
    end

    if client.showtargetname then
        local events = not eventqueuefix and "unavailable" or not teleportData.events and "not saved" or restoredEvents and "restored" or "restore failed"
        TIMER:Print(client, string.format("Checkpoint %s map targetname: %q -> %q (saved %q; events %s).",
            resuming and "release" or "restore", previousName, GetTargetName(client), teleportData.targetname or "(not saved)", events))
        TIMER:Print(client, string.format("Checkpoint map classname: %q -> %q (saved %q).",
            previousClass, client:GetClass(), teleportData.classname or "(not saved)"))
    end

    if teleportData.gravity ~= nil then
        client:SetGravity(teleportData.gravity)
    end
    client.boosterrestore = teleportData.boosterstate and table.Copy(teleportData.boosterstate) or nil

    if GAMEMODE.MapData.RestoreCheckpoint then
        GAMEMODE.MapData:RestoreCheckpoint(client, teleportData.mapstate)
    end

    mv:SetOrigin(pos)
    mv:SetVelocity(vel)

    -- Air checkpoints must not inherit ground contact from the departure point.
    if not teleportData.grounded then
        client:SetGroundEntity(NULL)
        client:RemoveFlags(FL_ONGROUND)
    end

    if client.checkpoint_angles and angles then
        if client.teleportView and not holding and not resuming then
            -- This command already contains the saved camera plus any fresh mouse input.
            angles = cmd:GetViewAngles()
        else
            client:SetEyeAngles(angles)
        end
        mv:SetMoveAngles(angles)
    end

    client.prevPos = Vector(pos[1], pos[2], pos[3])

    -- Landing and telefix state from the departure point cannot follow the restore.
    Movement:SetLandingState(client, teleportData.landingState)
    Movement:SetUnrealState(client, teleportData.unrealstate)

    client.PendingTeleDest = nil
    client.mpbhopblock = teleportData.mpbhopblock
    client.mpbhoptime = teleportData.mpbhopremaining and CurTime() + teleportData.mpbhopremaining

    -- Restore the saved clock on entry and release so held time is excluded.
    if teleportData.time and teleportData.time > 0 then
        local elapsedTicks = teleportData.time / (engine.TickInterval() * TIMER:GetTimeScale(client))
        client.startTick = engine.TickCount() - elapsedTicks
        client.startOffset = 0
        client.running = true
        client.finished = false

        NETWORK:StartNetworkMessage(nil, "UpdateMultiVar", client, {"time", "finished"}, {teleportData.time, false})
    else
        client.startTick = nil
        client.running = false
    end

    -- Segmented checkpoints rewind run stats along with the timer and replay.
    -- Restore the displayed count without adding jumps to achievement progress.
    if segmented and teleportData.jumps ~= nil then
        TIMER:SetJumps(client, teleportData.jumps, true)
    end

    if segmented and teleportData.syncState then
        TIMER:SetSyncState(client, teleportData.syncState)
    end

    if validSegmentCheckpoint and teleportData.stageState and TIMER.RestoreStageCheckpoint then
        TIMER:RestoreStageCheckpoint(client, teleportData.stageState)
    elseif TIMER.ResetStageRun then
        TIMER:ResetStageRun(client)
    end

    if segmented then
        client.canResumeSegmentRun = validSegmentCheckpoint and true or nil

        if validSegmentCheckpoint and teleportData.frame and not client:GetNWBool("inPractice", false) then
            local startedFrame = teleportData.startedFrame

            if not startedFrame and teleportData.time then
                local elapsedFrames = math.floor(teleportData.time / engine.TickInterval())
                startedFrame = math.max(teleportData.frame - elapsedFrames, 1)
            end

            if not resuming then
                BOT:StripFromFrame(client, teleportData.frame, startedFrame)
            end

            if not holding and not client.teleportView and client.checkpoint_angles and angles then
                -- Start the angle bridge with the first moving frame, never held frames.
                BOT:BeginReplayAngleBridge(client, teleportData.frame, angles)
            end
        end
    end

    client.finished = nil
    client.tpReady = true
    client.teleportData = nil

    if holding then
        -- Holds skip recording and movement; taps resume on this same command.
        client.checkpointRestore = teleportData
        client:SetNWVector("checkpointPos", pos)
        client:SetNWVector("checkpointVelocity", vel)
        client:SetNWAngle("checkpointAngles", client.checkpoint_angles and angles or cmd:GetViewAngles())
        client:SetNWFloat("checkpointTime", teleportData.time or 0)
        client:SetNWInt("checkpointButtons", teleportData.crouched and IN_DUCK or 0)
        client:SetNWBool("checkpointHeld", true)
    else
        client:SetNWBool("checkpointHeld", false)
        self:RestoreTeleportPlayerState(client)
    end

    return client.checkpoint_angles and angles or nil, true, holding
end

-----------------------------
-- Clear Checkpoints
-----------------------------
function Checkpoints:Clear(client)
    self:SetUp(client)
    self:CancelHold(client, true)

    local hadCheckpoints = #client.checkpoints > 0

    self:SetCurrent(client, 0)
    client.checkpoints = {}
    client.bypassReset = nil

    return hadCheckpoints
end

-----------------------------
-- Reset Checkpoints
-----------------------------
function Checkpoints:Reset(client)
    local hadCheckpoints = self:Clear(client)

    UI:SendToClient(client, "checkpoints", true, false)

    return hadCheckpoints
end

-----------------------------
-- Exit Menu
-----------------------------
function Checkpoints:Exit(client)
    self:EndHold(client, client.checkpointRequest)
    UTIL:Print(client, "Server", "You can reopen this panel with !checkpoint.")
	UI:SendToClient(client, "checkpoints", "close")
end

-----------------------------
-- Delete the checkpoints
-----------------------------
function Checkpoints:Delete(client)
    self:SetUp(client)
    if #client.checkpoints < 1 then return end 
    if #client.checkpoints == 1 then return self:Reset(client) end 

    local current = self:GetCurrent(client)
    client.checkpoints[current] = nil
    self:ReorderFrom(client, current, "del")

    if current ~= 1 and not client.checkpoints[current - 1] then 
        current = current + 1
    elseif current ~= 1 then
        current = current - 1
    end

    self:SetCurrent(client, current)

    UI:SendToClient(client, "checkpoints", true, self:GetCurrent(client), #client.checkpoints)

    local label = TIMER:IsSegmentedMode(client) and "Segment" or "Checkpoint"
    UTIL:Print(client, "Timer", label .. " removed.")
end

-----------------------------
--  Checkpoints Menu
-----------------------------
UI:AddListener("checkpoints", function(client, data)
    local id = data[1]
    local teleported
    if id == "release" then
        Checkpoints:EndHold(client, data[2])
    elseif id == "teleport" then
        teleported = Checkpoints:Teleport(client, data[2] == true, data[3], data[4], data[5])
    elseif id == "save" then
        Checkpoints:Save(client)
    elseif id == "tp" then 
    local now = ct()
    local cooldown = 3

    if not TIMER:IsSegmentedMode(client) and not client:GetNWBool("inPractice", false) and client.time then 
        if client.nextTPConfirm and now < client.nextTPConfirm then 
            teleported = Checkpoints:Teleport(client, data[2] == true, data[3], data[4], data[5])
            client.nextTPConfirm = nil
            UTIL:Print(client, "Timer", "You're now in ", TC, "practice mode", color_white, ". Your times WILL NOT be saved and will be only displayed to you!")
        else
            client.nextTPConfirm = now + cooldown
            UTIL:Print(client, "Timer", "Are you sure you want to teleport? This will ", TC, "enable", color_white, " practice mode! Press again within " .. cooldown .. "s to confirm.")
        end
    else
        teleported = Checkpoints:Teleport(client, data[2] == true, data[3], data[4], data[5])
    end

    elseif id == "next" then 
        Checkpoints:Next(client)
    elseif id == "prev" then 
        Checkpoints:Previous(client)
    elseif id == "del" then 
        Checkpoints:Delete(client)
    elseif id == "reset" then 
        local now = ct()
        local cooldown = 3

        if client.nextResetConfirm and now < client.nextResetConfirm then
            Checkpoints:Reset(client)
            client.nextResetConfirm = nil
            UTIL:Print(client, "Timer", "All ", TC, "checkpoints", color_white, " have been reset.")
        else
            client.nextResetConfirm = now + cooldown
            UTIL:Print(client, "Timer", "Are you sure you wish to reset your ", TC, "checkpoints", color_white,"? Press again within " .. cooldown .. "s to confirm.")
        end
    elseif id == "angles" then 
        Checkpoints:SetUp(client)
        client.checkpoint_angles = not client.checkpoint_angles
        Checkpoints:SetCurrent(client, Checkpoints:GetCurrent(client))
        UI:SendToClient(client, "checkpoints", "angles", client.checkpoint_angles)
    elseif id == "close" then 
        Checkpoints:Exit(client)
    end

    if (id == "tp" or id == "teleport") and isnumber(data[4]) then
        NETWORK:StartNetworkMessage(client, "checkpointInput", data[4], teleported == true)
    end
end)

hook.Add("PlayerSpawn", "CheckpointHold", function(client)
    Checkpoints:CancelHold(client)
end)

hook.Add("PlayerDeath", "CheckpointHold", function(client)
    Checkpoints:CancelHold(client)

    if eventqueuefix then
        eventqueuefix.ClearClientEvents(client)
    end
end)