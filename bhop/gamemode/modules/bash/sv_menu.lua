local MESSAGE = "Bash_SourceModMenu"
local activeMenus = {}
local nextMenuID = 0

util.AddNetworkString(MESSAGE)

local MENU = {}
MENU.__index = MENU

function MENU:SetTitle(title)
	self.title = tostring(title or "")
end

function MENU:AddItem(key, label, disabled)
	key = tostring(key or "")
	label = label or (key == "cancel" and "Back" or key)

	self.items[#self.items + 1] = {
		key = key,
		label = tostring(label),
		disabled = disabled == true
	}
end

function MENU:Display(client)
	if not IsValid(client) then return end

	activeMenus[client] = self
	self.client = client

	net.Start(MESSAGE)
		net.WriteBool(true)
		net.WriteUInt(self.id, 32)
		net.WriteString(self.title)
		net.WriteUInt(#self.items, 12)

		for i = 1, #self.items do
			local item = self.items[i]
			net.WriteString(item.key)
			net.WriteString(item.label)
			net.WriteBool(item.disabled)
		end
	net.Send(client)
end

function MENU:Close()
	local client = self.client
	if not IsValid(client) or activeMenus[client] ~= self then return end

	activeMenus[client] = nil

	net.Start(MESSAGE)
		net.WriteBool(false)
	net.Send(client)
end

local function SourceModMenu(handler)
	nextMenuID = nextMenuID + 1

	return setmetatable({
		id = nextMenuID,
		title = "",
		items = {},
		handler = handler
	}, MENU)
end

net.Receive(MESSAGE, function(_, client)
	local id = net.ReadUInt(32)
	local key = net.ReadString()
	local menu = activeMenus[client]

	if not menu or menu.id ~= id then return end

	if key == "cancel" then
		activeMenus[client] = nil
		menu.handler(menu, client, "cancel", key)
		return
	end

	local selected
	for i = 1, #menu.items do
		local item = menu.items[i]
		if item.key == key and not item.disabled then
			selected = item
			break
		end
	end

	if not selected then return end

	activeMenus[client] = nil
	menu.handler(menu, client, "select", selected.key)
end)

hook.Add("PlayerDisconnected", MESSAGE, function(client)
	activeMenus[client] = nil
end)

return SourceModMenu
