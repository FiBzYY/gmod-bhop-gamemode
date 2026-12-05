--[[----------------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: essential/movement/sh_input.lua
        desc: Handles the angles and yaw for StrafesNET Movement
--------------------------------------------------------------------------------------]]

-- Linear mouse camera. Angles use Source degrees; time never scales mouse gain.
local Camera = {}
Camera.__index = Camera
local clamp = math.Clamp

Camera.debugGetMousePos = nil

local pi2 = math.pi / 2
local MaxAngle = pi2
local MinAngle = pi2

function Camera:Move(x, y)
    local yaw = self.angles[2] + x * self.scale[1]
    self.angles[1] = clamp(self.angles[1] + y * self.scale[2], -89, 89)
    self.angles[2] = (yaw + 180) % 360 - 180
end

function Camera:RobloxMove(delta, dt)
    local coef = self.Sens * self:GetFov() / 11520
    local CameraAngles = self.CameraAngles
    local x = self.CameraAngles.x - coef * self.VSensMul * delta.y

    --self.Angles = Vector(x > self.MaxAngle and self.MaxAngle or x < self.MinAngle and self.MinAngle or x, or CameraAngles.y - coef * delta.x, 0 )
end

function Camera:MoveTo(mouse)
    local lastmouse = self.mouse

    if lastmouse then
        self:Move(mouse[1] - lastmouse[1], mouse[2] - lastmouse[2])
    else
        self:Move(mouse[1], mouse[2])
    end

    self.mouse = mouse
end

function Camera:Advance(mouse, time)
    self:MoveTo(mouse)
    self.time = time
end

function Camera:Age(dt)
    local AnglesVelocity = self.AnglesVelocity
     if AnglesVelocity ~= Vector() then
        local CameraAngles = self.Angles
        local x = CameraAngles.x + AnglesVelocity.x * dt
    
        -- self.Angles = Vector(x > self.MaxAngle and self.MaxAngle or x < self.MinAngle and self.MinAngle or x, or CameraAngles.y - coef * delta.x, 0 )
    end
end

function Camera:SetTime(Time)
    local LastTime = self.Time

    if self.LastTime then
        if LastTime > Time then 
            self:Age(Time - LastTime)
        end
    else
        -- Assume last time = 0
        self:Age(Time)
    end

    self.Time = Time
end

function Movement:CreateInputCamera(mouse, angles, time, scale)
    return setmetatable({mouse = mouse, angles = Angle(angles[1], angles[2], angles[3]), time = time, scale = scale}, Camera)
end

local History = {}
History.__index = History
local sampleLimit, min = 256, math.min

local function lerpInput(Input0, Input1, PhysTime)
    local t0 = Input0[1]

    return UTIL:Vector2Lerp(Input0[2].m, Input1[2].m, (PhysTime - t0) / (Input1[1] - t0))
end

function History:Post(time, mouse, buttons, forward, side)
    local sample = self.samples[self.index]
    if not sample or sample.time ~= time then
        self.index = self.index % sampleLimit + 1
        self.count = min(self.count + 1, sampleLimit)
        sample = self.samples[self.index] or {}
        self.samples[self.index] = sample
    end

    sample.time, sample.mouse = time, mouse
    sample.buttons, sample.forward, sample.side = buttons, forward, side
end

function History:GetMousePos(Time)
    local C0, C1

    local Newer = self.samples[self.index]
    if not Newer then return end

    if Time > Newer.time then return end

    if Time == Newer.time then
        C0 = Newer
    else
        C1 = Newer

        for offset = 1, self.count - 1 do
            local Older = self.samples[(self.index - offset - 1) % sampleLimit + 1]

            if Time == Older.time then
                C0 = Older
                C1 = nil
                break
            end

            if Time > Older.time then
                C0 = Older
                break
            end

            C1 = Older
        end
    end

    if not C0 then return end

    if C1 and Time then
        local t = (Time - C0.time) / (C1.time - C0.time)

        if self.debugGetMousePos then
            if t - t ~= 0 then
                print("GetMousePos divide by 0")
            end

            if t < 0 or 1 < t then
                -- print("GetMousePos Extrapolating t=", t)
            end
        end

        return UTIL:Vector2Lerp(C0.mouse, C1.mouse, t), C0
    else
        -- print("GetMousePos External")
        return C0.mouse, C0
    end
end

function History:GetOldestTime()
    local sample = self.samples[(self.index - self.count) % sampleLimit + 1]
    return sample and sample.time
end

function Movement:CreateInputHistory()
    return setmetatable({samples = {}, index = 0, count = 0}, History)
end

function Movement:UseInputCamera(client, cmd)
    local camera = client.movementcamera

    if not camera then
        camera = self:CreateInputCamera({0, 0}, cmd:GetViewAngles(), nil, {0, 0})
        client.movementcamera = camera
    end

    -- Commands carry the completed simulation camera through server movement and
    -- prediction. Restore it each pass never integrate mouse again here.
    local angles = cmd:GetViewAngles()

    camera.angles[1] = angles[1]
    camera.angles[2] = angles[2]
    camera.angles[3] = angles[3]

    return camera
end