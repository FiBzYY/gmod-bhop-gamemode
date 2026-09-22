local showPeakHeightCVar = CreateClientConVar("bhop_showpeakheight", "0", true, false, "Toggle peak height display")

local prevHeight = {}
local groundHeight = {}
local peakReached = {}

local function PeakReached(height)
    if showPeakHeightCVar:GetBool() then
        UTIL:AddMessage("Timer", string.format("Peak height: %.2f", height))
    end
end

function PeakHeight(client, cmd)
    if client == LocalPlayer() then 
        local pos = client:GetPos()
        local vel = client:GetVelocity()[3]

        if client:IsOnGround() then
            prevHeight[client] = -99999999
            groundHeight[client] = pos[3]
            peakReached[client] = false
            return
        end

        local height = pos[3] - (groundHeight[client] or 0)

        if vel > 0 then
            prevHeight[client] = height
        elseif vel < 0 and not peakReached[client] then
            PeakReached(prevHeight[client] or 0)
            peakReached[client] = true
        end
    end
end