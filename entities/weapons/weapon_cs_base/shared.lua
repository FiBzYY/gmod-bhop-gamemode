if SERVER then
	SWEP.Weight = 5
	SWEP.AutoSwitchTo = false
	SWEP.AutoSwitchFrom = false
end

local setting_muzzle = CreateClientConVar("bhop_muzzleflash", "0", true, false)
local setting_wepfov = CreateClientConVar("bhop_weaponfov", "82", true, false) -- 74

if CLIENT then
	SWEP.DrawAmmo = true
	SWEP.DrawCrosshair = false
	SWEP.ViewModelFlip = true
	SWEP.CSMuzzle = false
	SWEP.ViewModelFOV = setting_wepfov:GetFloat()

    cvars.AddChangeCallback("bhop_weaponfov", function(_, _, new)
        local wep = LocalPlayer():GetActiveWeapon()

        if IsValid(wep) then 
            wep.ViewModelFOV = tonumber(new) or 82
        end
    end, "bhop_weaponfov_update")

	surface.CreateFont("CSKillIcons", {font="csd", weight = "500", size = ScreenScale(30), antialiasing = true, additive = true})
	surface.CreateFont("CSSelectIcons", {font="csd", weight = "500", size = ScreenScale(60), antialiasing = true, additive = true})
end

SWEP.Author = "Counter-Strike"
SWEP.Contact = ""
SWEP.Purpose = ""
SWEP.Instructions = ""

SWEP.Spawnable = false
SWEP.AdminSpawnable = false

SWEP.Primary.Sound = Sound("Weapon_AK47.Single")
SWEP.Primary.Recoil = 1.5
SWEP.Primary.Damage = 40
SWEP.Primary.NumShots = 1
SWEP.Primary.Cone = 0.02
SWEP.Primary.Delay = 0.15

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.NextSecondaryAttack = 0
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.IconLetter = "c"

function SWEP:Initialize()
	if SERVER then
		self:SetNPCMinBurst(30)
		self:SetNPCMaxBurst(30)
		self:SetNPCFireRate(0.01)
	end
	
	self:SetWeaponHoldType(self.HoldType)
	self.Weapon:SetNetworkedBool("Ironsights", false)
end

-- Reload does nothing
function SWEP:Reload()
	self.Weapon:DefaultReload(ACT_VM_RELOAD)
	self:SetIronsights( false )
end

-- Think does nothing
function SWEP:Think() end

-- PrimaryAttack
function SWEP:PrimaryAttack()
	self.Weapon:SetNextSecondaryFire(CurTime() + self.Primary.Delay)
	self.Weapon:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	
	if not self:CanPrimaryAttack() then return end
	
	-- Play shoot sound
	self.Weapon:EmitSound(self.Primary.Sound)
	
	-- Shoot the bullet
	self:CSShootBullet( self.Primary.Damage, self.Primary.Recoil, self.Primary.NumShots, self.Primary.Cone)
	
	-- Remove 1 bullet from our clip
	self:TakePrimaryAmmo(1)
	self:SetClip1(self:GetMaxClip1())

	if self.Owner:IsNPC() then return end
	
	-- Punch the player's view
	self.Owner:ViewPunch(Angle(math.Rand(-0.2,-0.1) * self.Primary.Recoil, math.Rand(-0.1,0.1) *self.Primary.Recoil, 0))

	if ((game.SinglePlayer() and SERVER) or CLIENT) then
		self.Weapon:SetNetworkedFloat("LastShootTime", CurTime())
	end
end

--  Name: SWEP:CSShootBullet( )
function SWEP:CSShootBullet( dmg, recoil, numbul, cone )
	numbul = numbul or 1
	cone = cone or 0.01

	local bullet = {}
	bullet.Num = numbul
	bullet.Src = self.Owner:GetShootPos() -- Source
	bullet.Dir = self.Owner:GetAimVector() -- Dir of bullet
	bullet.Spread = Vector(cone, cone, 0) -- Aim Cone
	bullet.Trace = 4 -- Show a tracer on every x bullets 
	bullet.Force = 0 -- Amount of force to give to phys objects
	bullet.Damage = dmg
	
	local owner = self.Owner
	local slf = self

	bullet.Callback = function(a, b, c)
		if SERVER and b.HitPos then
			local tracedata = {}
			tracedata.start = b.StartPos
			tracedata.endpos = b.HitPos + (b.Normal * 2)
			tracedata.filter = a
			tracedata.mask = MASK_PLAYERSOLID
			local trace = util.TraceLine(tracedata)
			
			if IsValid(trace.Entity) then
				if trace.Entity:GetClass() == "func_button" then
					trace.Entity:TakeDamage(dmg, a, c:GetInflictor())
					trace.Entity:TakeDamage(dmg, a, c:GetInflictor())
				elseif trace.Entity:GetClass() == "func_physbox_multiplayer" then
					trace.Entity:TakeDamage(dmg, a, c:GetInflictor())
				end
			end
		end
	end

	self.Owner:FireBullets(bullet)
	self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK) -- View model animation
	self.Owner:SetAnimation(PLAYER_ATTACK1) -- 3rd Person Animation
	
	local flash = setting_muzzle:GetBool()
    self.CSMuzzleFlashes = flash

	if self.Owner:IsNPC() then return end
	
	-- CUSTOM RECOIL
	if ((game.SinglePlayer() and SERVER) or (not game.SinglePlayer() and CLIENT and IsFirstTimePredicted())) then
		local eyeang = self.Owner:EyeAngles()
		eyeang.pitch = eyeang.pitch - recoil
		self.Owner:SetEyeAngles(eyeang)
	end
end

-- Checks the objects before any action is taken
-- This is to make sure that the entities haven't been removed
function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
	draw.SimpleText(self.IconLetter, "CSSelectIcons", x + wide / 2, y + tall * 0.2, Color(255, 210, 0), TEXT_ALIGN_CENTER)
	
	-- try to fool them into thinking they're playing a Tony Hawks game
	draw.SimpleText(self.IconLetter, "CSSelectIcons", x + wide/2 + math.Rand(-4, 4), y + tall * 0.2 + math.Rand(-14, 14), Color( 255, 210, 0, math.Rand(10, 120)), TEXT_ALIGN_CENTER)
	draw.SimpleText(self.IconLetter, "CSSelectIcons", x + wide/2 + math.Rand(-4, 4), y + tall * 0.2 + math.Rand(-9, 9), Color( 255, 210, 0, math.Rand(10, 120)), TEXT_ALIGN_CENTER)
end

local setting_bobcycle = CreateClientConVar("cl_bobcycle", "0.8", true, false)
local setting_bob = CreateClientConVar("cl_bob", "0.002", true, false)
local setting_bobup = CreateClientConVar("cl_bobup", "0.5", true, false)
local settings_nogun = CreateClientConVar("bhop_nogun", "0", true, false, "Hides weapons while still using them.")
local setting_sway = CreateClientConVar("bhop_weaponsway", 1, true, false, "Controls how weapon view models move.", 0, 1)
local setting_viewpunch = CreateClientConVar("bhop_viewpunch", "1", true, false)
local setting_cssway = CreateClientConVar("bhop_cssweaponsway", "1", true, false)

local IRONSIGHT_TIME = 0.25
local bobtime = 0
local lastbobtime = 0
local lastspeed = 0
local cycle = 0

-----------------------------
-- No Weapon sway
-----------------------------
local sway = setting_sway:GetBool()
cvars.AddChangeCallback("bhop_weaponsway", function(cvar, prev, new)
	sway = (new == "1") 
end)

-----------------------------
-- CSS Weapon sway
-----------------------------
local cssway = setting_cssway:GetBool()
cvars.AddChangeCallback("bhop_cssweaponsway", function(cvar, prev, new)
	cssway = (new == "1") 
end)

function SWEP:GetViewModelPosition(pos, ang)
	local pos = Vector(pos[1], pos[2], pos[3])
	local ang = Angle(ang.p, ang.y, ang.r)
    local viewPunch = setting_viewpunch:GetBool()
	local CustomCSS = setting_cssway:GetBool()

	if CustomCSS then
		-- Disable BobScale since we overwrite
		self.SwayScale = 1
		self.BobScale = 0

		if setting_bobcycle:GetFloat() <= 0 or setting_bobup:GetFloat() <= 0 or setting_bobup:GetFloat() >= 1 then 
			return pos, ang
		end

		-- No sway
		if not setting_sway:GetBool() then 
			self.SwayScale = 0
			self.BobScale = 0

			return pos, ang
		end

		-- View punch fix
		if not viewPunch then 
			ang.r = 0
		end

		local bobCycle = setting_bobcycle:GetFloat()
		local bobUp = setting_bobup:GetFloat()
		local curTime = CurTime()

		-- Find the speed of the player
		local speed = LocalPlayer():GetVelocity():Length2D()
		local flmaxSpeedDelta = math.max(0, (curTime - lastbobtime) * 320)

		speed = math.Clamp(speed, lastspeed - flmaxSpeedDelta, lastspeed + flmaxSpeedDelta)
		speed = math.Clamp(speed, -320, 320)

		lastspeed = speed

		local bob_offset = math.Remap(speed, 0, 320, 0.0, 1.0)
		bobtime = bobtime + (curTime - lastbobtime) * bob_offset
		lastbobtime = curTime

		-- Calculate the vertical bob
		cycle = bobtime - math.floor(bobtime / (bobCycle * 2)) * (bobCycle * 2)
		cycle = cycle / (bobCycle * 2)

		if (cycle < bobUp) then 
			cycle = math.pi * cycle / bobUp
		else
			cycle = math.pi + math.pi * (cycle - bobUp) / (1.0 - bobUp)
		end

		local g_lateralBob = speed * 0.005
		g_lateralBob = g_lateralBob * 0.3 + g_lateralBob * 0.7 * math.sin(cycle)
		g_lateralBob = math.Clamp(g_lateralBob, -7.0, 4.0)

		-- Calculate the vertical bob
		cycle = bobtime - math.floor(bobtime / bobCycle) * bobCycle
		cycle = cycle / bobCycle

		if cycle < bobUp then 
			cycle = math.pi * cycle / bobUp
		else
			cycle = math.pi + math.pi * (cycle - bobUp) / (1 - bobUp)
		end

		local g_verticalBob = speed * 0.005
		g_verticalBob = g_verticalBob * 0.3 + g_verticalBob * 0.7 * math.sin(cycle)
		g_verticalBob = math.Clamp(g_verticalBob, -7, 4)

		local forward = ang:Forward()

		pos = pos + forward * (g_verticalBob * 0.4)

		-- Z bob a bit more
		pos[3] = pos[3] + g_verticalBob * 0.1

		-- bob the angles
		ang.r = ang.r + g_verticalBob * 0.5
		ang.p = ang.p - g_verticalBob * 0.4
		ang.y = ang.y - g_lateralBob * 0.3
	end

	-- zoom fix for strafesnet
	if Core.MovementType == 3 then 
		pos = pos - ang:Forward() * 5.5 
	end

	return pos, ang
end

-- No gun
function SWEP:PreDrawViewModel(vm, wep, ply)
	local noGun = settings_nogun:GetBool()
    if noGun then 
        return true
    end
end

--SetIronsights
function SWEP:SetIronsights(b)
	self.Weapon:SetNetworkedBool("Ironsights", b)
end

--SecondaryAttack
--[[function SWEP:SecondaryAttack()
	if not self.IronSightsPos then return end
	if self.NextSecondaryAttack > CurTime() then return end
	
	bIronsights = not self.Weapon:GetNetworkedBool("Ironsights", false)
	
	self:SetIronsights(bIronsights)
	self.NextSecondaryAttack = CurTime() + 0.3
end]]--

-- DrawHUD
-- Just a rough mock up showing how to draw your own crosshair.
local setting_crosshair = CreateClientConVar("bhop_crosshair", "1", true, false)
local setting_gap = CreateClientConVar("bhop_cross_gap", "1", true, false)
local setting_thick = CreateClientConVar("bhop_cross_thick", "0", true, false)
local setting_length = CreateClientConVar("bhop_cross_length", "1", true, false)
local setting_colourR = CreateClientConVar("bhop_cross_color_r", "0", true, false)
local setting_colourG = CreateClientConVar("bhop_cross_color_g", "255", true, false)
local setting_colourB = CreateClientConVar("bhop_cross_color_b", "0", true, false)
local setting_colourA = CreateClientConVar("bhop_cross_opacity", "255", true, false)

function SWEP:DrawHUD()
	-- No crosshair when ironsights is on
	if self.Weapon:GetNetworkedBool("Ironsights") then return end

	if not setting_crosshair:GetBool() then 
		self.DrawCrosshair = true 
	else
		self.DrawCrosshair = false
	end

	if not setting_crosshair:GetBool() then return end
	
	local x, y

	-- If we're drawing the local player, draw the crosshair where they're aiming,
	-- instead of in the center of the screen.
	if self.Owner == LocalPlayer() and self.Owner:ShouldDrawLocalPlayer() then 
		local tr = util.GetPlayerTrace(self.Owner)
		tr.mask = bit.bor(CONTENTS_SOLID,CONTENTS_MOVEABLE,CONTENTS_MONSTER,CONTENTS_WINDOW,CONTENTS_DEBRIS,CONTENTS_GRATE,CONTENTS_AUX)
		local trace = util.TraceLine(tr)
		
		local coords = trace.HitPos:ToScreen()
		x, y = coords.x, coords.y
	else
		x, y = ScrW() / 2.0, ScrH() / 2.0
	end
	
	local scale = 10 * self.Primary.Cone
	
	-- Scale the size of the crosshair according to how long ago we fired our weapon
	local LastShootTime = self.Weapon:GetNetworkedFloat( "LastShootTime", 0)
	scale = scale * (2 - math.Clamp((CurTime() - LastShootTime) * 5, 0.0, 1.0))

	surface.SetDrawColor(setting_colourR:GetInt(), setting_colourG:GetInt(), setting_colourB:GetInt(), setting_colourA:GetInt())
	
	-- Draw an awesome crosshair
	local gap = 40 * (scale * setting_gap:GetInt())
	local length = gap + 20 * (scale * setting_length:GetInt())
	local thick = setting_thick:GetInt()

	if thick > 0 then 
		for i = -thick, thick do 
			surface.DrawLine(x - length, y + i, x - gap, y + i)
			surface.DrawLine(x + length, y + i, x + gap, y + i)
			surface.DrawLine(x + i, y - length, x + i, y - gap)
			surface.DrawLine(x + i, y + length, x + i, y + gap)
		end
	else
		surface.DrawLine(x - length, y, x - gap, y)
		surface.DrawLine(x + length, y, x + gap, y)
		surface.DrawLine(x, y - length, x, y - gap)
		surface.DrawLine(x, y + length, x, y + gap)
	end
end

-- onRestore
-- Loaded a saved game (or changelevel)
function SWEP:OnRestore()
	self.NextSecondaryAttack = 0
	self:SetIronsights(false)
end

-- FireAnimationEvent
function SWEP:FireAnimationEvent(pos, ang, event, options)
    if event == 5001 or event == 5011 or event == 5021 or event == 5031 then
        if not setting_muzzle:GetBool() then return true end

        local data = EffectData()
        data:SetFlags(0)
        data:SetEntity(self:GetOwner():GetViewModel())
        data:SetAttachment(math.floor((event - 4991) / 10))
        data:SetScale(1)

        if self.CSMuzzleX then 
            util.Effect("CS_MuzzleFlash_X", data)
        else
            util.Effect("CS_MuzzleFlash", data)
        end

        return true
    end
end