--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa edited by fibzy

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

    -- If spectating, use target
    local d = Iv(client:GetObserverTarget()) and client:GetObserverTarget() or client
    local vel, pos, angles = d:GetVelocity(), d:GetPos(), d:EyeAngles()
    local current, crouching = self:GetCurrent(client), client:Crouching()
	local segmented = TIMER:IsSegmentedMode(client)
	local savedInPractice = segmented and client:GetNWBool("inPractice", false)
	local checkpointJumps = segmented and TIMER:GetJumps(client) or nil
	local checkpointSync = segmented and TIMER:GetSyncState(client) or nil
	local landingState = segmented and {
		grounded = client.csswasGround,
		offset = client.cssLandingOffset,
		jump = client.cssJumpState,
		applied = client.hazeLandingApplied
	} or nil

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

    table.insert(client.checkpoints, current + 1, checkpoint)
    self:SetCurrent(client, current + 1)

    UI:SendToClient(client, "checkpoints", true, current + 1, #client.checkpoints)
end

-----------------------------
-- Teleport to Checkpoint
-----------------------------
function Checkpoints:Teleport(client)
    self:SetUp(client)
	local segmented = TIMER:IsSegmentedMode(client)

    if client.tpReady == false then return end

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

    -- The teleport is committed by the next SetupMove so position, velocity,
    -- timer state and the replay frame all change on the same movement tick.
    client.tpReady = false
    client.teleportData = data
    client.teleportMoveType = client:GetMoveType()
    client.teleportCollisionGroup = client:GetCollisionGroup()
end

-----------------------------
-- Restore Teleport Player State
-----------------------------
function Checkpoints:RestoreTeleportPlayerState(client)
    client.teleportMoveType = nil
    client.teleportCollisionGroup = nil
end

-----------------------------
-- Process Pending Teleport
-----------------------------
function Checkpoints:ProcessPendingTeleport(client, mv, cmd)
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

    -- Apply every part of the checkpoint to this movement sample. In
    -- particular, the replay angle override prevents CMoveData:GetAngles()
    -- (which still contains the incoming command angle) from being paired
    -- with the checkpoint position.
    SSJTop.Teleported[client] = true
    mv:SetOrigin(pos)
    mv:SetVelocity(vel)

    if client.checkpoint_angles and angles then
        client:SetEyeAngles(angles)
        mv:SetMoveAngles(angles)
    end

    client.prevPos = Vector(pos[1], pos[2], pos[3])

    -- Landing and telefix state from the departure point cannot follow the restore.
    local landingState = teleportData.landingState
    client.csswasGround = landingState and landingState.grounded
    client.cssLandingOffset = landingState and landingState.offset
    client.cssJumpState = landingState and landingState.jump
    client.hazeLandingApplied = landingState and landingState.applied
    client.PendingTeleDest = nil

    -- Rewind the timer and replay before SetupMove records this same sample.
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
    -- SetJumps also broadcasts the restored value to the player and spectators.
    if segmented and teleportData.jumps ~= nil then
        TIMER:SetJumps(client, teleportData.jumps)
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

            BOT:StripFromFrame(client, teleportData.frame, startedFrame)

            if client.checkpoint_angles and angles then
                -- Smooth only the saved replay. The player is never frozen or
                -- delayed while queued view commands settle after teleporting.
                BOT:BeginReplayAngleBridge(client, teleportData.frame, angles)
            end
        end
    end

    client.finished = nil
    client.tpReady = true
    client.teleportData = nil

    self:RestoreTeleportPlayerState(client)

    -- The caller skips only timer processing on this tick. Replay recording
    -- must still run with this returned angle so the splice is atomic.
    return client.checkpoint_angles and angles or nil, true
end

-----------------------------
-- Clear Checkpoints
-----------------------------
function Checkpoints:Clear(client)
    self:SetUp(client)

    local hadCheckpoints = #client.checkpoints > 0

    self:SetCurrent(client, 0)
    client.checkpoints = {}
    client.teleportData = nil
    client.tpReady = true
    client.bypassReset = nil

    self:RestoreTeleportPlayerState(client)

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
        self:SetCurrent(client, current + 1)
    elseif current ~= 1 then
        self:SetCurrent(client, current - 1)
    end

    UI:SendToClient(client, "checkpoints", true, self:GetCurrent(client), #client.checkpoints)
    local label = TIMER:IsSegmentedMode(client) and "Segment" or "Checkpoint"
    UTIL:Print(client, "Timer", label .. " removed.")
end

-----------------------------
--  Checkpoints Menu
-----------------------------
UI:AddListener("checkpoints", function(client, data)
    local id = data[1]
    if id == "save" then 
        Checkpoints:Save(client)
    elseif id == "tp" then 
    local now = ct()
    local cooldown = 3

    if not TIMER:IsSegmentedMode(client) and not client:GetNWBool("inPractice", false) and client.time then 
        if client.nextTPConfirm and now < client.nextTPConfirm then 
            Checkpoints:Teleport(client)
            client.nextTPConfirm = nil
            UTIL:Print(client, "Timer", "You're now in ", TC, "practice mode", color_white, ". Your times WILL NOT be saved and will be only displayed to you!")
        else
            client.nextTPConfirm = now + cooldown
            UTIL:Print(client, "Timer", "Are you sure you want to teleport? This will ", TC, "enable", color_white, " practice mode! Press again within " .. cooldown .. "s to confirm.")
        end
    else
        Checkpoints:Teleport(client)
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
        UI:SendToClient(client, "checkpoints", "angles", client.checkpoint_angles)
    elseif id == "close" then 
        Checkpoints:Exit(client)
    end
end)
