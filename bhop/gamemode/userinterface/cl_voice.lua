--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: userinterface/cl_voice.lua
		desc: display custom voice box.
	
		DOTO: Scale with UI:Scale
---------------------------------------------------------------------------]]

local isMuted, CW = Material("icon32/muted.png"), Color(255, 255, 255)
local PANEL, PlayerVoicePanels = {}, {}

function PANEL:Init()
	self.LabelName = vgui.Create("DLabel", self)
	self.LabelName:SetFont("ui.mainmenu.button")
	self.LabelName:Dock(FILL)
	self.LabelName:DockMargin(8, 0, 0, 0)
	self.LabelName:SetTextColor(CW)

	self.Avatar = vgui.Create("AvatarImage", self)
	self.Avatar:Dock(LEFT)
	self.Avatar:SetSize(32, 32)
	self.Avatar.PaintOver = function(s, w, h)
		if not self.client.muted then return end
		surface.SetMaterial(isMuted)
		surface.SetDrawColor(CW)
		surface.DrawTexturedRect(0, 0, w, h)
	end

	self.Color = color_transparent
	self:SetSize(230, 30 + 10)
	self:DockPadding(5, 5, 5, 5)
	self:DockMargin(0, 2, 0, 2)
	self:Dock(BOTTOM)
end

function PANEL:Setup(client)
	self.client = client
	self.LabelName:SetText(client:Nick())
	self.Avatar:SetPlayer(client)
	self.Color = team.GetColor(client:Team())
	
	self:InvalidateLayout()
	self.LastVoiceVolume = self.client:VoiceVolume()
end

function PANEL:Paint(w, h)
	if not IsValid(self.client) then return end
	draw.RoundedBox(0, 0, 0, w, h, UI_SECONDARY)
	draw.RoundedBox(0, 5, 5, w - 10, h - 10, UI_PRIMARY)

	local voiceVolume = math.min(self.client:VoiceVolume() * 2, 1)
	local ft = RealFrameTime()

	if voiceVolume > self.LastVoiceVolume then 
		voiceVolume = math.min(voiceVolume, self.LastVoiceVolume + 5 * ft)
	else
		voiceVolume = math.max(voiceVolume, self.LastVoiceVolume - 5 * ft)
	end

	draw.RoundedBox(0, 35, 5, voiceVolume * (w - 40), h - 10, UI_ACCENT)
	self.LastVoiceVolume = voiceVolume
end

function PANEL:Think()
	if IsValid(self.client) then 
		self.LabelName:SetText(self.client:Nick())
	end
end
derma.DefineControl("VoiceNotify", "", PANEL, "DPanel")

function GM:PlayerStartVoice(client)
	if not IsValid(g_VoicePanelList) then return end
	
	GAMEMODE:PlayerEndVoice(client)

	if IsValid(PlayerVoicePanels[client]) then return end
	if not IsValid(client) then return end

	local pnl = g_VoicePanelList:Add("VoiceNotify")
	pnl:Setup(client)
	
	PlayerVoicePanels[client] = pnl
end

local function VoiceClean()
	for k, v in pairs(PlayerVoicePanels) do 
		if not IsValid(k) then 
			GAMEMODE:PlayerEndVoice(k)
		end
	end
end
timer.Create("VoiceClean", 1, 0, VoiceClean)

function GM:PlayerEndVoice(client)
	if IsValid(PlayerVoicePanels[client]) then 
		PlayerVoicePanels[client]:Remove()
		PlayerVoicePanels[client] = nil
	end
end

local function CreateVoiceVGUI()
	g_VoicePanelList = vgui.Create("DPanel")
	g_VoicePanelList:ParentToHUD()
	g_VoicePanelList:SetPos(ScrW() - 270, 80)
	g_VoicePanelList:SetSize(235, ScrH() - 250)
	g_VoicePanelList:SetPaintBackground(false)
end
hook.Add("InitPostEntity", "CreateVoiceVGUI", CreateVoiceVGUI)