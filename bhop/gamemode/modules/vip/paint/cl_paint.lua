--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: justa

		file: modules/vip/paint/cl_paint.lua
		desc: Paint menu
---------------------------------------------------------------------------]]

local currentPainting = false
local currentSize = 16
local currentColour = 0

-----------------------------
-- Paint Callback
-----------------------------
local function PaintCallback(key, var)
    return function()
        if key == 1 then
            currentPainting = not currentPainting
            LocalPlayer():ConCommand(currentPainting and "+paint" or "-paint")
            UI.Paint:UpdateOption(1, currentPainting and "-paint" or "+paint")
            return
        end

        if key == 3 then
            currentColour = var
            Paint:OpenMenu()
        end

        NETWORK:StartNetworkMessage(false, "paintCallback", key, var)
    end
end

-----------------------------
-- Switch Paint Colour
-----------------------------
local function SwitchPaintColour()
    UI.Paint:UpdateTitle("Paint - Choose Colour")
    UI.Paint.options = {}

    for id = 0, #Paint.Colors do
        UI.Paint.options[id + 1] = {
            name = Paint.Colors[id][1],
            ["function"] = PaintCallback(3, id)
        }
    end

    UI.Paint:ForceNextPrevious()

    function UI.Paint:OnPrevious(firstPage)
        if firstPage then return Paint:OpenMenu() end
        self:UpdateLongestOption()
    end
end

-----------------------------
-- Paint Menu
-----------------------------
function Paint:OpenMenu()
    local options = {
        {name = currentPainting and "-paint" or "+paint", ["function"] = PaintCallback(1)},
        {name = "Size: " .. currentSize .. "px", ["function"] = PaintCallback(2)},
        {name = "Colour: " .. self.Colors[currentColour][1], ["function"] = SwitchPaintColour},
        {name = "Save Paint", ["function"] = PaintCallback(4)},
        {name = "Load Paint", ["function"] = PaintCallback(5)}
    }

    if not IsValid(UI.Paint) then
        UI.Paint = UI:NumberedUIPanel("Paint", unpack(options))
        return
    end

    UI.Paint.options = options
    UI.Paint.page = 1
    UI.Paint:UpdateTitle("Paint")
    UI.Paint:RemoveNextPrevious()
end

-----------------------------
-- Networking
-----------------------------
NETWORK:GetNetworkMessage("paint", function(_, data)
    if data[1] == 1 then
        currentSize, currentColour, currentPainting = data[2], data[3], data[4]
        Paint:OpenMenu()
    elseif data[1] == 2 then
        currentSize = data[2]
        if IsValid(UI.Paint) and not UI.Paint.hasPages then
            UI.Paint:UpdateOption(2, "Size: " .. currentSize .. "px")
        end
    end
end)