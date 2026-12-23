--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: justa edited by fibzy

		file: essential/zones/cl_zoneeditor.lua
		desc: The Zone Editor administrators can use.
---------------------------------------------------------------------------]]

-- Local Player
local lp = LocalPlayer

-----------------------------
-- Translate Zone
-----------------------------
local translated = {
	["start"] = "Start Zone",
	["end"] = "End Zone",
	["bStart"] = "Bonus Start Zone",
	["bEnd"] = "Bonus End Zone",
	["anticheat"] = "Anticheat Zone",
	["nanticheat"] = "Normal Anticheat Zone",
	["banticheat"] = "Bonus Anticheat Zone",
	["tpzonestart"] = "Teleport Entrance Zone",
	["tpzoneend"] = "Teleport Exit Zone",
	["restart"] = "Reset Zone",
	["booster"] = "Booster Zone",
	["helper"] = "Helper Zone",
	["stage"] = "Stage Zone",
}

local function TranslateZone(zoneid)
	return translated[zoneid]
end

-----------------------------
-- Table Zone Edit
-----------------------------
ZEdit = ZEdit or {}
ZEdit.selected = ZEdit.selected or "start"
ZEdit.List = ZEdit.List or {}
ZEdit.Ents = ZEdit.Ents or {}

-----------------------------
-- Options for Select Zone
-----------------------------
ZEdit.SelectZoneOptions = {
	{"start"},
	{"end"},
	{"bStart"},
	{"bEnd"},
	{"anticheat"},
	{"nanticheat"},
	{"banticheat"},
	{"tpzonestart"},
	{"tpzoneend"},
	{"restart"},
	{"booster"},
	{"helper"},
	{"stage"}
}

ZEdit.snaptogrid = 1 
ZEdit.snaptogrid_options = {1, 2, 4, 8, 16, 32, 64}
ZEdit.placementmode = 1 
ZEdit.offset = 0
ZEdit.heightmode = 0
ZEdit.fixedheight = Core.ZoneHeight
local placementModes = {"Click", "Player Position", "Polygon"}

-----------------------------
-- Key delay/limit
-----------------------------
local keydelay = 0.2
local keylimit = false
local lastMenuKey = -1
local col = Color(255, 130, 0)

-----------------------------
-- Math funcs
-----------------------------
local min, max = math.min, math.max

function ZEdit:ChangeSnap()
	ZEdit.snaptogrid = ZEdit.snaptogrid + 1
	if ZEdit.snaptogrid > table.Count(ZEdit.snaptogrid_options) then 
		ZEdit.snaptogrid = 1 
	end 
end 

function ZEdit:GetPos()
	local p = lp():GetEyeTrace().HitPos
	if ZEdit.placementmode == 2 then 
		p = lp():GetPos()
	end 

	if ZEdit.snaptogrid == 1 then 
		p.y = p.y 
		p.x = p.x + ZEdit.offset
	else 
		local o = ZEdit.snaptogrid_options[ZEdit.snaptogrid]
		p.x = p.x - (p.x % o) + ZEdit.offset
		p.y = p.y - (p.y % o) + ZEdit.offset
	end 

	return p
end 

function ZEdit:StartPlacements()
	ZEdit.StartPlacement = ZEdit:GetPos()
end 

function ZEdit:AddPolygonPoint()
    local pos = self:GetPos()
    self.Points = self.Points or {}
    local previous = self.Points[#self.Points]

    if previous and previous[1] == pos[1] and previous[2] == pos[2] then return end
    if not self.StartPlacement then self.StartPlacement = pos end
    self.Points[#self.Points + 1] = {pos[1], pos[2]}
end

function ZEdit:FinishPolygon(heightPos)
    local polygon, err = Zones:BuildPolygon(self.Points)
    if not polygon then return UTIL:AddMessage("Admin", err) end

    if self.heightmode == 1 and not heightPos then
        self.PolygonHeight = true
        return UTIL:AddMessage("Admin", "Outline closed. Click the height of the other face to finish the zone.")
    end

    local bottom = self.StartPlacement[3]
    local top = bottom + (self.heightmode == 2 and self.fixedheight or Core.ZoneHeight)

    if self.heightmode == 1 then bottom, top = min(bottom, heightPos[3]), max(bottom, heightPos[3]) end
    if top <= bottom then return UTIL:AddMessage("Admin", "The zone must have a positive height.") end

    local encoded = NETWORK:Encode({self.selected, polygon.points, bottom, top, self.OPTION or 1})
    if #encoded > 60000 then return UTIL:AddMessage("Admin", "This outline exceeds the network message size. Use fewer corners.") end

    NETWORK:StartEncodedNetworkMessage(false, "admin.polygon", encoded)
    self.Placing, self.StartPlacement, self.PolygonHeight, self.Points = false, false, false, nil
end

-----------------------------
-- Finish Placement
-----------------------------
function ZEdit:FinishPlacement(ePos)
	if not ZEdit.Placing then 
		return UTIL:AddMessage("Admin", "You are not placing a zone and thus cannot finish a zone placement.")
	end

	-- We're no longer placing something.
	ZEdit.Placing = false
	local sPos = ZEdit.StartPlacement
	local mins = Vector(min(sPos.x, ePos.x), min(sPos.y, ePos.y), min(sPos.z, ePos.z))
	local maxs

	if ZEdit.heightmode == 0 then 
		maxs = Vector(max(sPos.x, ePos.x), max(sPos.y, ePos.y), sPos.z + Core.ZoneHeight)
	elseif ZEdit.heightmode == 1 then 
		maxs = Vector(max(sPos.x, ePos.x), max(sPos.y, ePos.y), max(sPos.z, ePos.z))
	else
		maxs = Vector(max(sPos.x, ePos.x), max(sPos.y, ePos.y), sPos.z + ZEdit.fixedheight)
	end

	ZEdit.StartPlacement = false 

	-- Now we send this to the server.
	NETWORK:StartNetworkMessage(false, "admin.zones", "newzone", {ZEdit.selected, sPos, ePos, mins, maxs, ZEdit.OPTION or ""})
end

-----------------------------
-- Zone lists and ID prompts
-----------------------------
local function OpenZoneList(field, title, description, columns)
	local panel = UI:ScrollableUIPanel(title, description, nil, columns, true)
	ZEdit[field] = panel

	local prompt
	function panel:RequestID(label, callback)
		if IsValid(prompt) then
			prompt:MoveToFront()
			return
		end

		prompt = UI:SimpleInputBox(label, function(text)
			if ZEdit[field] ~= self or not IsValid(self) then return end

			prompt = nil
			callback(tonumber(text))
		end, true)
	end

	function panel:OnExit()
		if IsValid(prompt) then prompt:Remove() end
		if ZEdit[field] == self then ZEdit[field] = false end
		gui.EnableScreenClicker(false)
	end

	return panel
end

-----------------------------
-- Draw function
-----------------------------
function ZEdit:Draw()
	-- Title
	draw.SimpleText("Zone Management Tool", "hud.zedit.title", UI:Scale(14), UI:Scale(10), col, TEXT_ALIGN_LEFT)

	-- Function to draw an option nicely
	local options = {} 
	function draw_option(text, c, cust)
		local height = UI:Scale(36 + #options * 24)
		draw.SimpleText((cust or (#options + 1)) .. " | " .. text, "hud.zedit", UI:Scale(14), height + UI:Scale(10), c or color_white, TEXT_ALIGN_LEFT)
		table.insert(options, text)
	end

	local txt = (ZEdit.heightmode == 0 and "Default") or (ZEdit.heightmode == 1 and "Live Position") or "Arrow Keys"
	local clr = (ZEdit.heightmode ~= 0) and col or nil
	local zoneName = TranslateZone(self.selected)
	if self.selected == "bStart" or self.selected == "bEnd" or self.selected == "stage" then
		zoneName = zoneName .. " " .. (tonumber(self.OPTION) or 1)
	end

	-- Draw our options on the top left hand of the screen.
	draw_option("Select Zone", self.SelectZone and col)

    local placingPolygon = self.Placing and self.placementmode == 3

	draw_option((placingPolygon and "Finish Polygon (" or "Place New Zone (") .. zoneName .. ")", self.Placing and col)
	draw_option("Cancel Placement")
	draw_option("Zone Height Adjustment: " .. txt, clr)
	draw_option("Snap to Grid: " .. ZEdit.snaptogrid_options[ZEdit.snaptogrid] .. "px")
	draw_option("Placement Mode: " .. placementModes[ZEdit.placementmode])
	draw_option("Remove Zone")
	draw_option("Set zone offset: "..ZEdit.offset.." units")
	draw_option("Exit Management Tool", color_white, "0")

    if placingPolygon then
        local text = self.PolygonHeight and "Left click: set height | Backspace: reopen outline" or "Left click: add corner | Right click: finish | Backspace: undo"
        draw.SimpleText(text, "hud.zedit", UI:Scale(14), UI:Scale(280), col, TEXT_ALIGN_LEFT)
        draw.SimpleText((self.Points and #self.Points or 0) .. " corners placed", "hud.zedit", UI:Scale(14), UI:Scale(304), color_white, TEXT_ALIGN_LEFT)
    end

	-- Setup
	local funcs = {}
	local step = 32

	-- Event 
	local function press_event()
		local key = -1

		-- Get current key down
		for id = 1, 10 do
			if input.IsKeyDown(id) then
				key = id - 1
				break
			end
		end

		-- Check if player is typing
		if (lp and IsValid(lp()) and lp():IsTyping()) or gui.IsConsoleVisible() then
			key = -1
		end

		-- Call custom function set by the option
		if (key > 0) and (key <= 8) and key ~= lastMenuKey and (not keylimit) and (not ZEdit.SelectZone) and (not ZEdit.RemoveZone) then
			funcs[key]()

			-- Reset delay
			keylimit = true
			timer.Simple(keydelay, function()
				-- Bug fix
				keylimit = false
			end)
		elseif key == 0 and (not ZEdit.SelectZone) and (not ZEdit.RemoveZone) then 
			funcs[0]()
		end
        lastMenuKey = key

		-- arrow keys
		if ZEdit.heightmode == 2 and not keylimit then
			if not vgui.GetKeyboardFocus() then
		
				if input.IsKeyDown(KEY_UP) then
					ZEdit.fixedheight = ZEdit.fixedheight + step
					UTIL:AddMessage("Admin", "Zone Height: " .. ZEdit.fixedheight)

					keylimit = true
					timer.Simple(keydelay, function()
						keylimit = false
					end)

					return
				end

				if input.IsKeyDown(KEY_DOWN) then
					ZEdit.fixedheight = math.max(1, ZEdit.fixedheight - step)
					UTIL:AddMessage("Admin", "Zone Height: " .. ZEdit.fixedheight)

					keylimit = true
					timer.Simple(keydelay, function()
						keylimit = false
					end)

					return
				end

			end
		end
	end

	-- Select Zone
	funcs[1] = function()
		-- Select Zone already open, so we don't open it.
		if ZEdit.SelectZone then return end 

		-- If we're in something else
		if ZEdit.Placing then 
			return UTIL:AddMessage("Admin", "You must first stop placing a zone before changing your selection.")
		end

		-- Turn it on
		local panel = OpenZoneList("SelectZone", "Select a Zone", "Select a zone to select it.", {
			{"Zone"}, 1, {0}
		})

		-- Pretty Options
		local pOptions = {}
		local pOptionsID = {}
		for k, v in pairs(ZEdit.SelectZoneOptions) do 
			local translated = TranslateZone(v[1])
			table.insert(pOptions, {translated})
			pOptionsID[translated] = v[1]
		end

		-- Add
		for k, v in pairs(pOptions) do 
			UI:MapScrollable(panel.ScrollPanel, v, {1, {0}}, function()
				local zoneType = pOptionsID[v[1]]

				if zoneType ~= "bStart" and zoneType ~= "bEnd" and zoneType ~= "stage" then
					ZEdit.selected = zoneType
					panel:Exit()
					return
				end

				local label = zoneType == "stage" and "Stage" or "Bonus"
				panel:RequestID("Please input the " .. label .. " ID (default = 1)", function(id)
					if not id or id < 1 or id > 65535 or id % 1 ~= 0 then
						return UTIL:AddMessage("Admin", "Invalid " .. label .. " ID entered, please try again.")
					end

					ZEdit.OPTION = id
					ZEdit.selected = zoneType
					panel:Exit()
				end)
			end)
		end
	end

	-- Place New Zone
	funcs[2] = function()
		if ZEdit.Placing then 
            if ZEdit.placementmode == 3 then
                return ZEdit:FinishPolygon(ZEdit.PolygonHeight and ZEdit:GetPos() or nil)
            end

			return UTIL:AddMessage("Admin", "You are already placing a zone.")
		end

		-- Start placement
        if ZEdit.placementmode == 3 then
            UTIL:AddMessage("Admin", "Click corners around the outline. Right-click to connect the last corner to the first. Backspace removes the last corner.")
        else
		    UTIL:AddMessage("Admin", "You are now placing a zone, click once to start your placement and click again to finish it.")
        end

		ZEdit.Points, ZEdit.PolygonHeight, ZEdit.StartPlacement = nil, false, false
		ZEdit.Placing = true
	end

	-- Enable height adjust
	funcs[4] = function() 
		ZEdit.heightmode = ZEdit.heightmode + 1

		if ZEdit.heightmode > 2 then 
			ZEdit.heightmode = 0
		end
		if ZEdit.heightmode ~= 1 then ZEdit.PolygonHeight = false end

		local p = (ZEdit.heightmode == 0 and "Default") or (ZEdit.heightmode == 1 and "Live") or "Arrow Keys Up and Down"

		UTIL:AddMessage("Admin", "Zone Height Mode: " .. p)
	end

	-- Cancel Placement
	funcs[3] = function()
		if not ZEdit.Placing then
			return UTIL:AddMessage("Admin", "You are not placing a zone and thus cannot cancel a zone placement.")
		end

		ZEdit.Placing = false
		ZEdit.StartPlacement = false 
        ZEdit.Points, ZEdit.PolygonHeight = nil, false

		UTIL:AddMessage('Admin', 'Your zone placement has been cancelled.')
	end

	-- Snap 
	funcs[5] = function()
		ZEdit:ChangeSnap()
		local option = ZEdit.snaptogrid_options[ZEdit.snaptogrid]

		UTIL:AddMessage("Admin", "The editor will now snap every " .. option .. " pixels.")
	end

	funcs[6] = function() 
        if ZEdit.Placing then return UTIL:AddMessage("Admin", "Finish or cancel this zone before changing placement mode.") end
        ZEdit.placementmode = ZEdit.placementmode % #placementModes + 1
		local p = placementModes[ZEdit.placementmode]

		UTIL:AddMessage("Admin", "The editor will now go by " .. p)
	end 

	funcs[7] = function()
		local panel = OpenZoneList("RemoveZone", "Remove Zone", "Select a zone to remove it.", {
			{"ZoneID", "Zone Type"}, 2, {0, 1}
		})

		for k, v in pairs(ZEdit.List) do
			UI:MapScrollable(panel.ScrollPanel, {k, v[3]}, nil, function()
				panel:RequestID("Confirm ZoneID", function(id)
					if not id then return end

					if id == k then
						NETWORK:StartNetworkMessage(false, "admin.removezone", k)
					end

					panel:Exit()
				end)
			end)
		end
	end 

	funcs[8] = function()
		ZEdit.offset = (ZEdit.offset == 0 and 1 or 0)
		UTIL:AddMessage("Admin", "Offset set to "..ZEdit.offset.." units.")
	end

	-- Exit
	funcs[0] = function()
		ZEdit.Placing = false
		ToggleZoneEditor()
	end

	-- Yep
	press_event()
end

-----------------------------
-- Drawing a Zone
-----------------------------
local mouseButtons = {}
local undoHeld = false

function MousePressed(button)
    button = button or MOUSE_LEFT
    local down = input.IsMouseDown(button)
    local pressed = down and not mouseButtons[button]
    mouseButtons[button] = down
    return pressed
end 

local function DrawCursor(center, size, col)
    render.SetMaterial(Material("zone/default"))

    local x = Vector(size, 0, 0)
    local y = Vector(0, size, 0)
    local z = Vector(0, 0, size)

    render.DrawBeam(center - x, center + x, 0.2, 0, 1, col)
    render.DrawBeam(center - y, center + y, 0.2, 0, 1, col)
    render.DrawBeam(center - z, center + z, 0.2, 0, 1, col)
end

function Render:ZEditZones()
    local left, right = MousePressed(MOUSE_LEFT), MousePressed(MOUSE_RIGHT)
    local undo = input.IsKeyDown(KEY_BACKSPACE)
    local undoPressed = undo and not undoHeld
    undoHeld = undo
    local editing = not vgui.GetKeyboardFocus() and not gui.IsConsoleVisible() and not ZEdit.SelectZone and not ZEdit.RemoveZone

	if ZEdit.Placing and ZEdit.placementmode == 3 then
        if editing then
            if undoPressed then
                if ZEdit.PolygonHeight then
                    ZEdit.PolygonHeight = false
                elseif ZEdit.Points and #ZEdit.Points > 0 then
                    table.remove(ZEdit.Points)
                    if #ZEdit.Points == 0 then ZEdit.StartPlacement = false end
                end
            elseif left then
                if ZEdit.PolygonHeight then ZEdit:FinishPolygon(ZEdit:GetPos()) else ZEdit:AddPolygonPoint() end
            elseif right then
                ZEdit:FinishPolygon(ZEdit.PolygonHeight and ZEdit:GetPos() or nil)
            end
        end

        if ZEdit.Placing then
            local pos = ZEdit:GetPos()
            local points = {}
            for i, point in ipairs(ZEdit.Points or {}) do points[i] = point end
            if not ZEdit.PolygonHeight then points[#points + 1] = {pos[1], pos[2]} end
            local bottom = ZEdit.StartPlacement and ZEdit.StartPlacement[3] or pos[3]
            local top = bottom + (ZEdit.heightmode == 2 and ZEdit.fixedheight or Core.ZoneHeight)
            if ZEdit.PolygonHeight and ZEdit.heightmode == 1 then bottom, top = min(bottom, pos[3]), max(bottom, pos[3]) end
            DrawCursor(Vector(pos[1], pos[2], ZEdit.PolygonHeight and pos[3] or bottom), 8, color_white)
            UTIL:DrawPolygon(points, bottom, top, TIMER.ZoneColours[ZEdit.selected], false, true)
        end
	elseif ZEdit.Placing and editing and left then
		if not ZEdit.StartPlacement then 
			ZEdit:StartPlacements()
		else 
			ZEdit:FinishPlacement(ZEdit:GetPos())
		end 
	elseif ZEdit.Placing then
		local sPos = ZEdit.StartPlacement or ZEdit:GetPos()
		local ePos = ZEdit:GetPos()

		local mins = Vector(min(sPos.x, ePos.x), min(sPos.y, ePos.y), min(sPos.z, ePos.z))

		local maxs

		if ZEdit.heightmode == 0 then
			maxs = Vector(max(sPos.x, ePos.x), max(sPos.y, ePos.y), sPos.z + Core.ZoneHeight)
		elseif ZEdit.heightmode == 1 then
			maxs = Vector(max(sPos.x, ePos.x), max(sPos.y, ePos.y), max(sPos.z, ePos.z))
		else
			maxs = Vector(max(sPos.x, ePos.x), max(sPos.y, ePos.y), sPos.z + ZEdit.fixedheight)
		end

		DrawCursor(ePos, 8, Color(255, 255, 255))

		UTIL:DrawZone(mins, maxs, TIMER.ZoneColours[ZEdit.selected], false, nil, true)
	end

	if ZEdit.state then 
		local recordsAng = LocalPlayer():EyeAngles()
		recordsAng:RotateAroundAxis(LocalPlayer():EyeAngles():Right(), 90)
		recordsAng:RotateAroundAxis(LocalPlayer():EyeAngles():Forward(), 90)
		recordsAng.roll = 90

		for k, v in pairs(ZEdit.List) do 
			local pos = (v[1] + v[2]) / 2

			cam.Start3D2D( pos, recordsAng, 0.10 )
			
			draw.SimpleText("Zone ID: " .. k, "zedit.cam", 0, -UI:Scale(50), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText("Zone Type: " .. v[3], "zedit.cam", 0, UI:Scale(50), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			cam.End3D2D()
		end 
	end 
end

-----------------------------
-- Toggling Zone Editor 
-----------------------------
function ToggleZoneEditor()
	ZEdit.StartPlacement = false 
    ZEdit.Placing, ZEdit.PolygonHeight, ZEdit.Points = false, false, nil
	ZEdit.state = (not ZEdit.state)

	UTIL:AddMessage("Admin", "You have ", ZEdit.state and "entered" or "exited", " the ", col, "Zone Management Tool", color_white, ".")

	if ZEdit.state then 
		UTIL:AddMessage("Admin", "Your timer has been permanently disabled until this tool is disabled.")

		NETWORK:StartNetworkMessage(false, "admin.getzones")
	else
		if IsValid(ZEdit.SelectZone) then ZEdit.SelectZone:Exit() end
		if IsValid(ZEdit.RemoveZone) then ZEdit.RemoveZone:Exit() end

		UTIL:AddMessage('Admin', 'Your timer has been restored.')
	end
end

NETWORK:GetNetworkMessage("admin.retrievezones", function(_, data)
	ZEdit.List = data[1]
    Zones.Shapes, Zones.IncomingShapes = {}, {}
end)

NETWORK:GetNetworkMessage("zones.polygon", function(_, data)
    local id, points, bottom, top, first, last = unpack(data)
    Zones.IncomingShapes = Zones.IncomingShapes or {}
    Zones.Shapes = Zones.Shapes or {}

    if first then Zones.IncomingShapes[id] = {} end
    local incoming = Zones.IncomingShapes[id]
    if not incoming then return end
    for _, point in ipairs(points) do incoming[#incoming + 1] = point end
    if not last then return end
    local shape = Zones:BuildPolygon(incoming)

    Zones.IncomingShapes[id] = nil
    if shape then Zones.Shapes[id] = {shape = shape, bottom = bottom, top = top} end
end)

-----------------------------
-- Getting stuff from the server
-----------------------------
NETWORK:GetNetworkMessage("ZEdit", function(_, arguments)
	local id = arguments[1]

	-- Toggling Zone Editor
	if id == "toggle" then 
		ToggleZoneEditor()
	end
end)

NETWORK:GetNetworkMessage("zones.avaliable", function(_, data)
	local modes = data[1]
	TIMER.modes = modes 

	TIMER.zones = {}
	for k, v in pairs(ents.FindByClass("ent_timer")) do 
		table.insert(TIMER.zones, v)
	end 
end)