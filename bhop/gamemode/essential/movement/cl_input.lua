--[[----------------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: essential/movement/cl_input.lua
        desc: Handles the angles and yaw for StrafesNET Movement
--------------------------------------------------------------------------------------]]

-- Live mouse input and fixed-boundary steering share a timestamped mouse history.
local LocalPlayer, IsValid = LocalPlayer, IsValid
local abs, floor, angleDifference = math.abs, math.floor, math.AngleDifference
local band, bor, bnot = bit.band, bit.bor, bit.bnot
local directionMask = bor(IN_FORWARD, IN_BACK, IN_MOVELEFT, IN_MOVERIGHT)
local otherButtons = bnot(directionMask)
local mouseYaw, mousePitch = GetConVar("m_yaw"), GetConVar("m_pitch")
local inputClient, input
local commandLimit, commands = 256, {}
local checkpointCommand
local checkpointViews = {}

local function SetInputPlayer(client)
    if inputClient == client then return end
    inputClient, input, commands = client, nil, {}
end

local function CanUseInput(client)
    return IsValid(client) and client:Alive() and client:GetMoveType() == MOVETYPE_WALK
        and not client:InVehicle() and not client:GetNWBool("checkpointHeld", false)
end

local function SameAngles(first, second)
    return second and abs(angleDifference(first[1], second[1])) <= 0.0001 and abs(angleDifference(first[2], second[2])) <= 0.0001 and abs(angleDifference(first[3], second[3])) <= 0.0001
end

local function PrepareInput(client, angles, time, corrected)
    local yawscale, pitchscale = -mouseYaw:GetFloat(), mousePitch:GetFloat()
    local interval = engine.TickInterval()
    local style, mode = TIMER:GetStyle(client), TIMER:GetMode(client)

    -- Source may feed our last simulation command back into the mouse callback.
    -- Only an angle outside both owned cameras is a new native camera anchor.
    local external = corrected or input and not SameAngles(angles, input.lastangles) and not SameAngles(angles, input.view.angles)
    local reset = not input or external or time < input.view.time or input.interval ~= interval or input.style ~= style or input.mode ~= mode or input.view.scale[1] ~= yawscale or input.view.scale[2] ~= pitchscale

    if reset then
        if input and not external then angles = input.view.angles end
        local mouse, scale = {0, 0}, {yawscale, pitchscale}
        input = {view = Movement:CreateInputCamera(mouse, angles, time, scale), camera = Movement:CreateInputCamera(mouse, angles, time, scale), history = Movement:CreateInputHistory(), interval = interval, style = style, mode = mode, buttons = 0, forward = 0, side = 0}
    end
end

local function ApplyInputCommand(cmd, controls)
    cmd:SetViewAngles(controls.angles)
    cmd:SetButtons(bor(band(cmd:GetButtons(), otherButtons), controls.buttons))
    cmd:SetForwardMove(controls.forward)
    cmd:SetSideMove(controls.side)
end

function Movement:QueueCheckpointTeleport(command, holding, request)
    checkpointCommand = {command = command, holding = holding == true, request = request or 0}
end

function Movement:ReleaseCheckpointHold(request)
    if checkpointCommand and checkpointCommand.request == request then
        checkpointCommand.holding = false
        return
    end

    UI:SendCallback("checkpoints", {"release", request})
end

function Movement:BuildCheckpointCommand(cmd)
    local pending = checkpointCommand
    if not pending or cmd:CommandNumber() == 0 then return end

    local client = LocalPlayer()
    if not IsValid(client) or not client:Alive() or client:GetObserverMode() ~= OBS_MODE_NONE then
        checkpointCommand = nil
        return
    end

    if client:GetNWBool("checkpointHeld", false) then return end
    checkpointCommand = nil

    local revision = 0
    local segmented = TIMER:GetMode(client) < 0
    local canTeleport = pending.command == "teleport" or segmented or client:GetNWBool("inPractice", false) or not client.time
    if client:GetNWBool("checkpointViewReady", false) and canTeleport and (not segmented or client:Crouching() == client:GetNWBool("checkpointCrouched", false)) then
        local angles = client:GetNWAngle("checkpointView")
        local previous = self:GetInputView(client) or cmd:GetViewAngles()

        checkpointViews[#checkpointViews + 1] = {
            command = cmd:CommandNumber(),
            pitch = angleDifference(angles[1], previous[1]),
            yaw = angleDifference(angles[2], previous[2])
        }

        revision = client:GetNWInt("checkpointViewRevision", 0)

        -- Replace the old camera/history before sampling held keys for this command.
        SetInputPlayer(client)

        input, commands = nil, {}

        client:SetEyeAngles(angles)
        cmd:SetViewAngles(angles)
    end

    UI:SendCallback("checkpoints", {pending.command, pending.holding, pending.request, cmd:CommandNumber(), revision})
end

NETWORK:GetNetworkMessage("checkpointInput", function(_, data)
    if #checkpointViews == 0 then return end
    for _, view in ipairs(checkpointViews) do
        if view.command == data[1] then view.accepted = data[2] end
    end

    local pitch, yaw = 0, 0
    for _, view in ipairs(checkpointViews) do
        if view.accepted == nil then return end
        if view.accepted then
            pitch, yaw = 0, 0
        else
            pitch, yaw = pitch + view.pitch, yaw + view.yaw
        end
    end

    checkpointViews = {}

    if pitch == 0 and yaw == 0 then return end

    -- Roll back rejected turns after the latest accepted tap, preserving fresh mouse input.
    local client = LocalPlayer()
    if not IsValid(client) or not client:Alive() then return end
    local angles = Movement:GetInputView(client) or client:EyeAngles()

    angles[1] = math.Clamp(angles[1] - pitch, -89, 89)
    angles[2] = math.NormalizeAngle(angles[2] - yaw)
    input, commands = nil, {}

    client:SetEyeAngles(angles)
end)

function Movement:ApplyInputMouse(cmd, x, y, angles, time)
    local client = LocalPlayer()
    SetInputPlayer(client)

    if not CanUseInput(client) then
        if input then input, commands = nil, {} end
        return
    end

    PrepareInput(client, angles, time)

    local view = input.view

    -- This hook owns mouse-to-angle conversion. Returning true prevents native
    -- conversion from applying the same delta again. Sensitivity is already in x/y.
    view:Advance({view.mouse[1] + x, view.mouse[2] + y}, time)
    input.history:Post(time, view.mouse, input.buttons, input.forward, input.side)
    angles[1], angles[2], angles[3] = view.angles[1], view.angles[2], view.angles[3]

    cmd:SetViewAngles(angles)
    cmd:SetMouseX(x)
    cmd:SetMouseY(y)

    return true
end

function Movement:GetInputView(client)
    if input and client == inputClient and CanUseInput(client) then
        local angles = input.view.angles

        -- CalcView may modify roll never expose the stored camera for mutation.
        return Angle(angles[1], angles[2], angles[3])
    end
end

function Movement:BuildInputCommand(cmd, time, corrected)
    local client = LocalPlayer()

    SetInputPlayer(client)

    if not CanUseInput(client) then
        if input then input, commands = nil, {} end
        return
    end

    local command = cmd:CommandNumber()
    local cached = command > 0 and commands[command % commandLimit]
    if cached and cached.command ~= command then cached = nil end

    -- Fresh mouse events already updated the live camera in InputMouseApply.
    -- Reusing a command must not treat its older angles as a new camera anchor.
    if cached then
        ApplyInputCommand(cmd, cached)
        if input then input.lastangles = cmd:GetViewAngles() end
        return
    end

    if input and command > 0 and input.command and command < input.command then
        input.anchorcommand, input.anchortime = nil, nil
        commands = {}
    end

    -- An explicit command correction must replace the live camera too, even
    -- when the corrected angle happens to match the last simulation command.
    PrepareInput(client, cmd:GetViewAngles(), time, corrected)

    input.buttons = band(cmd:GetButtons(), directionMask)
    input.forward, input.side = cmd:GetForwardMove(), cmd:GetSideMove()
    input.view.time = time
    input.history:Post(time, input.view.mouse, input.buttons, input.forward, input.side)

    if command > 0 then
        local interval = input.interval

        if not input.anchorcommand then
            input.anchorcommand, input.anchortime = command, time - interval
        end

        local target = input.anchortime + (command - input.anchorcommand) * interval

        -- Skip suspended input boundaries without queuing old steering after focus returns.
        local skipped = floor((time - target) / interval) - 1
        if skipped > 0 then
            local offset = skipped * interval
            input.anchortime = input.anchortime + offset
            target = target + offset
        end

        local mouse = input.history:GetMousePos(target)
        if mouse then
            input.camera:Advance(mouse, target)
        else
            -- Source cannot wait for an endpoint. Adopt the current complete camera
            -- and restart the command clock without rewinding the live view.
            input.camera = self:CreateInputCamera(input.view.mouse, input.view.angles, time, input.view.scale)
            input.anchorcommand, input.anchortime = command, time - interval
        end

        -- Only the mouse camera uses history. Nulls must receive this command's
        -- current physical keys, not an older snapshot of an opposing press.
        local output = {command = command, angles = Angle(input.camera.angles[1], input.camera.angles[2], input.camera.angles[3]), buttons = input.buttons, forward = input.forward, side = input.side}

        ApplyInputCommand(cmd, output)

        output.angles = cmd:GetViewAngles()
        commands[command % commandLimit] = output
        input.command = command
    else
        cmd:SetViewAngles(input.view.angles)
    end

    input.lastangles = cmd:GetViewAngles()
end