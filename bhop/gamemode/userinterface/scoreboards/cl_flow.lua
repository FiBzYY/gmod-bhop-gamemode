-- Flow SB
surface.CreateFont( "ScoreboardPlayer", { font = "coolvetica", size = 24, weight = 500, antialias = true, italic = false })
surface.CreateFont( "MersText1", { font = "Tahoma", size = 16, weight = 1000, antialias = true, italic = false })
surface.CreateFont( "MersRadial", { font = "coolvetica", size = math.ceil( ScrW() / 34 ), weight = 500, antialias = true, italic = false })

local menu = nil
local con = Timer:GetConvert()

local rank_str = { "un donateur", "un modérateur", "un modérateur", "un modérateur", "un mec de la zone", "un développeur", "le fondateur" }

local icon = {}

icon.muted = Material( "icon32/muted.png" )
icon.access = {
	Material("icon16/heart.png"),
	Material("icon16/heart_add.png"),
	Material("icon16/report_user.png"),
	Material("icon16/shield.png"),
	_C.MaterialID .. "/hammer.png",
	_C.MaterialID .. "/hammer.png",
	_C.MaterialID .. "/baguette.png"
}
icon.rank = {}
for i = 1, 10 do 
	icon.rank[i] = _C.MaterialID .. "/icon_rank" .. tostring(i == 10 and 0 or i) .. ".png" 
end
icon.special = {}
for i = 1, 3 do 
	icon.special[i] = _C.MaterialID .. "/icon_special" .. tostring(i) .. ".png" 
end

local function downloadMaterial(path, callback)
	local url = "https://fastdl.dotshark.dev/materials/" .. path
	http.Fetch(url, function(body, l, headers)
		if not file.Exists(_C.MaterialID, "DATA") then file.CreateDir(_C.MaterialID) end
		file.Write(path, body)
		callback( Material("../data/" .. path) )
		file.Delete(path)
	end)
end

hook.Add("HUDPaint", "LoadScoreboardIcons", function()
	for iconType, value in pairs(icon) do
		if isstring(value) then
			local path = value
			icon[iconType] = Material(path)
			downloadMaterial(path, function(loadedMaterial) 
				icon[iconType] = loadedMaterial 
			end)
		end

		if istable(value) then
			local iconsList = value
			for i, value in ipairs(iconsList) do
				if not isstring(value) then continue end
				local path = value
				icon[iconType][i] = Material(path) 
				downloadMaterial(path, function(loadedMaterial) 
					icon[iconType][i] = loadedMaterial 
				end)
			end
		end
	end

	hook.Remove("HUDPaint", "LoadScoreboardIcons")
end)


local function _AA( szAction, szSID )
	if not IsValid( LocalPlayer() ) then return end
	if Admin:IsAvailable() or LocalPlayer():GetNWInt( "AccessIcon", 0 ) > 2 then
		RunConsoleCommand( "say", "!admin " .. szAction .. " " .. szSID )
	else
		Link:Print( "Admin", "Please open the admin panel before trying to access scoreboard functionality." )
	end
end

local function PutPlayerItem( self, pList, ply, mw )
	local btn = vgui.Create( "DButton" )
	btn.player = ply
	btn.ctime = CurTime()
	btn:SetTall( 32 )
	btn:SetText( "" )
	
	function btn:Paint( w, h )
		surface.SetDrawColor( 0, 0, 0, 0 )
		surface.DrawRect( 0, 0, w, h )

		surface.SetDrawColor( self.BoxColor or Color( 150, 150, 150 ) )
		surface.DrawOutlinedRect( 0, 0, w, h )

		if IsValid( ply ) and ply:IsPlayer() then
			local s = 0

			local nRank = ply:GetNWInt( "Rank", -1 )
			local Rank = _C.Ranks[ nRank ]
			if not Rank then Rank = { "En attente...", Color( 255, 255, 255 ) } end
			local TimerText = string.sub( Core:StyleName( ply:GetNWInt( "Style", _C.Style.Normal ) ), 1, 1 ) .. " - " .. con( ply:GetNWFloat( "Record", 0 ) )
			local ColorSpec = ply:GetNWInt( "Spectating", 0 ) == 1 and Color( 180, 180, 180 ) or Color( 255, 255, 255 )
			
			draw.DrawText( Rank[ 1 ], "ScoreboardPlayer", s + 11, 9, Color( 0, 0, 0 ), TEXT_ALIGN_LEFT )
			draw.DrawText( Rank[ 1 ], "ScoreboardPlayer", s + 10, 8, Rank[ 2 ], TEXT_ALIGN_LEFT )
			
			s = s + mw + 56
			
			local nAccess = ply:GetNWInt( "AccessIcon", 0 )
			if nAccess > 0 then
				surface.SetMaterial( icon.access[ nAccess ] )
				surface.SetDrawColor( Color( 255, 255, 255 ) )
				surface.DrawTexturedRect( s + 4, h / 2 - 8, 16, 16 )
				s = s + 20
			end

			if ply:IsMuted() or ply:GetNWBool( "AdminGag", false ) then
				surface.SetMaterial( icon.muted )
				surface.SetDrawColor( Color( 255, 255, 255 ) )
				surface.DrawTexturedRect( s + 4, h / 2 - 16, 32, 32 )
				s = s + 32
			end

			if nRank > 1 then
				surface.SetMaterial( icon.rank[ ply:GetNWInt( "SubRank", 1 ) ] )
				surface.SetDrawColor( Color( 255, 255, 255 ) )
				surface.DrawTexturedRect( s + 4, h / 2 - 14, 32, 32 )
				s = s + 32
			end

			local PlayerName = ply:Name()
			if ply:IsBot() then
				local szName = ply:GetNWString( "BotName", "Loading..." )
				if szName == "Awaiting playback..." then 
					szName = "En attente d'un enregistrement..."
				elseif szName == "Loading..." then
					szName = "Chargement..."
				else
					szName = "de " .. szName
					local pos = ply:GetNWInt( "WRPos", 0 )
					if pos > 0 then
						szName = "#" .. pos .. " Run " .. szName
					else
						szName = "Run " .. szName
					end
				end
				if not self.BoxColor then self.BoxColor = Rank[ 2 ] or Color( 255, 0, 0 ) end
				PlayerName = szName
			end
			
			draw.DrawText( PlayerName, "ScoreboardPlayer", s + 11, 9, Color( 0, 0, 0 ), TEXT_ALIGN_LEFT )
			draw.DrawText( PlayerName, "ScoreboardPlayer", s + 10, 8, ColorSpec, TEXT_ALIGN_LEFT )
			
			surface.SetFont( "ScoreboardPlayer" )
			local wt, ht = surface.GetTextSize( TimerText )
			local wx = 105 - wt
			local o = w - wt - (wx * 2) - menu.RecordOffset
				
			draw.DrawText( TimerText, "ScoreboardPlayer", o + 1, 9, Color( 0, 0, 0 ), TEXT_ALIGN_RIGHT )
			draw.DrawText( TimerText, "ScoreboardPlayer", o, 8, Color( 255, 255, 255 ), TEXT_ALIGN_RIGHT )
			
			local nSpecial = ply:GetNWInt( "SpecialRank", 0 )
			if nSpecial > 0 then
				surface.SetMaterial( icon.special[nSpecial] )
				surface.SetDrawColor( Color( 255, 255, 255 ) )
				surface.DrawTexturedRect( o + 4, h / 2 - 16, 32, 32 )
			end
			
			draw.DrawText( ply:Ping(), "ScoreboardPlayer", w - 9, 9, Color( 0, 0, 0 ), TEXT_ALIGN_RIGHT )
			draw.DrawText( ply:Ping(), "ScoreboardPlayer", w - 10, 8, Color( 255, 255, 255 ), TEXT_ALIGN_RIGHT )
		end
	end

	function btn:DoClick()
		GAMEMODE:DoScoreboardActionPopup( ply )
	end
	
	pList:AddItem( btn )
end

local function ListPlayers( self, pList, mw )
	local players = player.GetAll()
	table.sort( players, function( a, b )
		if not a or not b then return false end
		local ra, rb = a:GetNWInt( "Rank", 1 ), b:GetNWInt( "Rank", 1 )
		if ra == rb then
			return a:GetNWInt( "SpecialRank", 0 ) > b:GetNWInt( "SpecialRank", 0 )
		else
			return ra > rb
		end
	end )

	for k,v in pairs( pList:GetCanvas():GetChildren() ) do
		if IsValid( v ) then
			v:Remove()
		end
	end

	for k,ply in pairs( players ) do
		PutPlayerItem( self, pList, ply, mw )
	end
		
	pList:GetCanvas():InvalidateLayout()
end

local function CreateTeamList( parent, mw )
	local pList
	
	local pnl = vgui.Create("DPanel", parent)
	pnl:DockPadding(8, 8, 8, 8)
	
	function pnl:Paint(w, h) 
		surface.SetDrawColor(GUIColor.LightGray)
		surface.DrawRect(2, 2, w - 4, h - 4)
	end

	pnl.RefreshPlayers = function()
		ListPlayers(self, pList, mw)
	end

	local headp = vgui.Create("DPanel", pnl)
	headp:DockMargin(0, 0, 0, 4)
	headp:Dock(TOP)
	function headp:Paint() end

	local rank = vgui.Create("DLabel", headp)
	rank:SetText("Rang")
	rank:SetFont("Trebuchet24")
	rank:SetTextColor(GUIColor.Header)
	rank:SetWidth(50)
	rank:Dock(LEFT)
	
	local player = vgui.Create("DLabel", headp)
	player:SetText("Joueur")
	player:SetFont("Trebuchet24")
	player:SetTextColor(GUIColor.Header)
	player:SetWidth(70)
	player:DockMargin(mw + 14, 0, 0, 0)
	player:Dock(LEFT)
	
	local ping = vgui.Create("DLabel", headp)
	ping:SetText("Ping")
	ping:SetFont("Trebuchet24")
	ping:SetTextColor(GUIColor.Header)
	ping:SetWidth(50)
	ping:DockMargin(0, 0, 0, 0)
	ping:Dock(RIGHT)

	local timer = vgui.Create("DLabel", headp)
	timer:SetText("Record")
	timer:SetFont("Trebuchet24")
	timer:SetTextColor(GUIColor.Header)
	timer:SetWidth(80)
	timer:DockMargin(0, 0, 80 + menu.RecordOffset, 0)
	timer:Dock(RIGHT)
	
	pList = vgui.Create("DScrollPanel", pnl)
	pList:Dock(FILL)

	local canvas = pList:GetCanvas()
	function canvas:OnChildAdded(child)
		child:Dock(TOP)
		child:DockMargin(0, 0, 0, 4)
	end

	return pnl
end

function GM:ScoreboardShow()
	if IsValid( menu ) then
		menu:SetVisible(true)
		
		if menu.Players then
			menu.Players:RefreshPlayers()
		end
	else
		menu = vgui.Create("DFrame")
		menu:SetSize(ScrW() * 0.5, ScrH() * 0.8)
		menu:Center()
		menu:SetKeyboardInputEnabled(false)
		menu:SetDeleteOnClose(false)
		menu:SetDraggable(false)
		menu:ShowCloseButton(false)
		menu:SetTitle("")
		menu:DockPadding(4, 4, 4, 4)
		menu.RecordOffset = ((ScrW() - 1280) / 64) * 8
		
		function menu:PerformLayout()
			menu.Players:SetWidth(self:GetWide())
		end

		function menu:Paint()
			surface.SetDrawColor(GUIColor.DarkGray)
			surface.DrawRect(0, 0, menu:GetWide(), menu:GetTall())
		end

		menu.Credits = vgui.Create("DPanel", menu)
		menu.Credits:Dock(TOP)
		menu.Credits:DockPadding(8, 6, 8, 0)
		
		function menu.Credits:Paint()
		end

		local name = Label( ("Le %s pas ouf"):format(_C.GameType), menu.Credits )
		name:Dock(LEFT)
		name:SetFont("MersRadial")
		name:SetTextColor(GUIColor.Header)
		
		function name:PerformLayout()
			surface.SetFont(self:GetFont())
			local w, h = surface.GetTextSize(self:GetText())
			self:SetSize(w, h)
		end

		local cred = vgui.Create( "DButton", menu.Credits )
		cred:Dock(RIGHT)
		cred:SetFont("MersText1")
		cred:SetText("Serveur de DotShark\nGamemode original de Gravious") -- No thank you. Keep this. You can add a "modified by" but please don't remove my name.
		cred.PerformLayout = name.PerformLayout
		cred:SetTextColor(GUIColor.White)
		cred:SetDrawBackground( false )
		cred:SetDrawBorder( false )
		cred.DoClick = function()
			gui.OpenURL( "http://steamcommunity.com/id/Gravious_/" )
		end

		function menu.Credits:PerformLayout()
			surface.SetFont(name:GetFont())
			local w,h = surface.GetTextSize(name:GetText())
			self:SetTall(h)
		end

		menu.ServerInfos = vgui.Create("DPanel", menu)
		menu.ServerInfos:Dock(BOTTOM)
		menu.ServerInfos:SetTall(30)
		menu.ServerInfos:DockPadding(8, 3, 8, 0)
		
		function menu.ServerInfos:Paint()
		end

		local players = vgui.Create("DLabel", menu.ServerInfos)
		players:Dock(LEFT)
		players:SetFont("Trebuchet24")
		players.NumSlots = game.MaxPlayers() - 2
		players:SetTextColor(GUIColor.White)
		players.PerformLayout = name.PerformLayout

		function players:Think()
			if menu.IsClickable then
				self:SetText( player.GetCount() - 2 .. "/" .. self.NumSlots .. " joueurs (2 bots)" )
			else
				self:SetText("")
			end
		end

		local timeleft = vgui.Create("DLabel", menu.ServerInfos)
		timeleft:SetFont("Trebuchet24")
		timeleft:SetTextColor(GUIColor.White)

		function timeleft:Think()
			local left = Cache.NextMapVote - CurTime()
			if not menu.IsClickable then
				self:SetText("Cliquez pour interagir avec le scoreboard")
			elseif left > 0 then
				self:SetText("Vote dans " .. string.ToMinutesSeconds(left) .. "s" )
			else
				self:SetText("Vote en cours")
			end
		end

		function timeleft:PerformLayout()
			surface.SetFont( self:GetFont() )
			local w, h = surface.GetTextSize( self:GetText() )
			self:SetPos(ScrW() * 0.24 - w * 0.5, 3)
			self:SetSize(w, h)
		end

		local map = vgui.Create("DButton", menu.ServerInfos)
		map:Dock(RIGHT)
		map:SetFont("Trebuchet24")
		map:SetTextColor(GUIColor.White)
		map:SetDrawBackground(false)
		map:SetDrawBorder(false)
		map.PerformLayout = name.PerformLayout

		function map:Think()
			if menu.IsClickable then
				self:SetText( "Map : " .. game.GetMap() )
			else
				self:SetText("")
			end
		end

		function map:DoClick()
			SetClipboardText( game.GetMap() )
		end

		surface.SetFont("ScoreboardPlayer")
		local mw,mh = surface.GetTextSize("Retrieving...")
		
		menu.Players = CreateTeamList(menu, mw)
		menu.Players:Dock(FILL)
		
		if menu.Players then
			menu.Players:RefreshPlayers()
		end
	end
end

function GM:DoScoreboardActionPopup( ply )
	if not IsValid( ply ) then return end
	local actions, open = vgui.Create("DarkMenu"), true

	if ply != LocalPlayer() then	
		if not ply:IsBot() then
			local nAccess = ply:GetNWInt( "AccessIcon", 0 )
			if nAccess > 0 then
				local admin = actions:AddOption("Ce joueur est " .. rank_str[ nAccess ])
				admin:SetMaterial(icon.access[nAccess])
				actions:AddSpacer()
			end
		
			local mute = actions:AddOption(ply:IsMuted() and "Unmute" or "Mute")
			mute:SetIcon("icon16/sound_mute.png")
			function mute:DoClick()
				if IsValid(ply) then
					ply:SetMuted(!ply:IsMuted())
				end
			end
			
			local chatmute = actions:AddOption(ply.ChatMuted and "Unmute chat" or "Mute chat")
			chatmute:SetIcon("icon16/keyboard_delete.png")
			function chatmute:DoClick()
				if IsValid(ply) then
					ply.ChatMuted = not ply.ChatMuted
					Link:Print( "Général", ply:Name() .. " has been " .. (ply.ChatMuted and "chat muted" or "chat unmuted") )
				end
			end
			
			local profile = actions:AddOption("Voir le profil")
			profile:SetIcon("icon16/vcard.png")
			function profile:DoClick()
				if IsValid(ply) then
					ply:ShowProfile()
				end
			end

			local playTime = actions:AddOption("Voir le temps de jeu")
			playTime:SetIcon("icon16/time.png")
			function playTime:DoClick()
				if PlayTimeModule then
					PlayTimeModule.PrintPlayerPlayTime(ply)
				end
			end
		else
			local bot = actions:AddOption("Ce joueur est un bot")
			bot:SetIcon("icon16/control_end.png")
			actions:AddSpacer()
			
			local szURI = ply:GetNWString( "ProfileURI", "None" )
			if szURI != "None" then
				local uri = actions:AddOption("Voir le profil du joueur")
				uri:SetIcon("icon16/vcard.png")
				function uri:DoClick()
					gui.OpenURL( "http://steamcommunity.com/profiles/" .. szURI )
				end
			end
		end
		
		local spec = actions:AddOption("Regarder le joueur")
		spec:SetIcon("icon16/eye.png")
		function spec:DoClick()
			if IsValid(ply) then
				RunConsoleCommand( "spectate", ply:SteamID(), ply:Name() )
			end
		end
		
		if IsValid( LocalPlayer() ) and LocalPlayer().Style and LocalPlayer().Style == _C.Style.Practice then
			local tpto = actions:AddOption("Se téléporter au joueur")
			tpto:SetIcon("icon16/lightning_go.png")
			function tpto:DoClick()
				if IsValid(ply) then
					RunConsoleCommand( "say", "!tp " .. ply:Name() )
				end
			end
		end
	else
		open = false
	end
	
	if open and IsValid( LocalPlayer() ) and LocalPlayer():IsAdmin() then
		actions:AddSpacer()

		local Option1 = actions:AddOption("Copier le nom")
		Option1:SetIcon("icon16/page_copy.png")
		function Option1:DoClick()
			local name = ply:IsBot() and ply:GetNWString("BotName", "Inconnu") or ply:Name()
			SetClipboardText( name )
		end
		
		local Option3 = actions:AddOption("Copier le SteamID")
		Option3:SetIcon("icon16/page_copy.png")
		function Option3:DoClick()
			local steamID = ply:IsBot() and ply:GetNWString("NSteamID", "NONE") or ply:SteamID()
			SetClipboardText( steamID )
		end

		actions:AddSpacer()
		
		local Option4 = actions:AddOption("Déplacer en mode spectateur")
		Option4:SetIcon("icon16/eye.png")
		function Option4:DoClick()
			_AA( "spectator", ply:SteamID() )
		end
		
		local Option4a = actions:AddOption("Enlever les armes")
		Option4a:SetIcon("icon16/delete.png")
		function Option4a:DoClick()
			_AA( "strip", ply:SteamID() )
		end
		
		local Option4b = actions:AddOption("Monitor sync")
		Option4b:SetIcon("icon16/eye.png")
		function Option4b:DoClick()
			_AA( "monitor", ply:SteamID() )
		end
		
		local Option5 = actions:AddOption((ply.ChatMuted and "Unm" or "M") .. "ute ce joueur")
		Option5:SetIcon("icon16/keyboard_" .. (not ply.ChatMuted and "delete" or "add") .. ".png")
		function Option5:DoClick()
			_AA( "mute", ply:SteamID() )
		end
		
		local muted = ply:GetNWBool( "AdminGag", false )
		local Option6 = actions:AddOption((muted and "Ung" or "G") .. "ag ce joueur")
		Option6:SetIcon("icon16/sound" .. (not muted and "_mute" or "") .. ".png")
		function Option6:DoClick()
			_AA( "gag", ply:SteamID() )
		end
		
		local Option7 = actions:AddOption("Kick ce joueur")
		Option7:SetIcon("icon16/door_out.png")
		function Option7:DoClick()
			_AA( "kick", ply:SteamID() )
		end
		
		local Option8 = actions:AddOption("Ban ce joueur")
		Option8:SetIcon("icon16/report_user.png")
		function Option8:DoClick()
			_AA( "ban", ply:SteamID() )
		end
	end

	if open then
		actions:Open()
	end
end

function GM:ScoreboardHide()
	if IsValid( menu ) then 
		menu:Close() 
		menu.IsClickable = false
		gui.EnableScreenClicker(false)
	end 
end
function GM:HUDDrawScoreBoard() end

hook.Add("CreateMove", "ClickableScoreBoard", function(cmd)
	if not ( IsValid(menu) and menu:IsVisible() ) then return end
	if not ( cmd:KeyDown(IN_ATTACK) or cmd:KeyDown(IN_ATTACK2) ) then return end
	if not menu.IsClickable then 
		menu.IsClickable = true
		gui.EnableScreenClicker(true)
	end
	cmd:RemoveKey(IN_ATTACK)
	cmd:RemoveKey(IN_ATTACK2)
end)

local DarkMenu = {
	AddOption = function(self, strText, funcFunction)
		local pnl = vgui.Create( "DMenuOption", self )
		pnl:SetMenu( self )
		pnl:SetText( strText )
		pnl:SetTextColor( Color(255, 255, 255) )
		pnl.Paint = self.OptionPaint
		if ( funcFunction ) then pnl.DoClick = funcFunction end
	
		self:AddPanel( pnl )
	
		return pnl
	end,

	OptionPaint = function(panel, w, h)
		if ( panel.m_bBackground && ( panel.Hovered || panel.Highlight) ) then
			local margin, outline = 2, 1
			surface.SetDrawColor(_C.ImportantColor)
			surface.DrawRect(margin, margin, w - margin * 2, h - margin * 2)

			surface.SetDrawColor(255, 255, 255, 100)
			surface.DrawRect(margin, margin, w - margin * 2, outline)
			surface.DrawRect(margin, h - margin - outline, w - margin * 2, outline)
			surface.DrawRect(margin, margin + outline, outline, h - 2 * margin - 2 * outline)
			surface.DrawRect(w - margin - outline, margin + outline, outline, h - 2 * margin - 2 * outline)
		end
	end,

	AddSpacer = function(self, strText, funcFunction)
		local pnl = vgui.Create( "DPanel", self )
		pnl.Paint = function( p, w, h )
			surface.SetDrawColor(255, 255, 255, 100)
			surface.DrawRect( 0, 0, w, h )
		end
	
		pnl:SetTall( 1 )
		self:AddPanel( pnl )
	
		return pnl
	end,

	Paint = function(self, w, h)
		surface.SetDrawColor(GUIColor.DarkGray) 
		surface.DrawRect(0, 0, w, h)

		local outline = 1
		surface.SetDrawColor(255, 255, 255, 100)
		surface.DrawRect(0, 0, w, outline)
		surface.DrawRect(0, h - outline, w, outline)
		surface.DrawRect(0, outline, outline, h - 2 * outline)
		surface.DrawRect(w - outline, outline, outline, h - 2 * outline)
	end
}

vgui.Register("DarkMenu", DarkMenu, "DMenu")