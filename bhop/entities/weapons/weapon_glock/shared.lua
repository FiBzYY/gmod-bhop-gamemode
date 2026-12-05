if CLIENT then
	SWEP.DrawAmmo = true
	SWEP.DrawCrosshair = true
	SWEP.ViewModelFlip = true
end

SWEP.PrintName = "Glock"
SWEP.HoldType = "pistol"
SWEP.Base = "weapon_cs_base"
SWEP.Category = "Counter-Strike"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.ViewModel = "models/weapons/v_pist_glock18.mdl"
SWEP.WorldModel = "models/weapons/w_pist_glock18.mdl"
SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.IronSightsPos = Vector(4.3, -2, 2.7)
SWEP.NextToggleTime = 0

SWEP.Primary = {
	Sound = Sound("Weapon_Glock.Single"),
	Recoil = 1.8,
	Damage = 16,
	NumShots = 1,
	Cone = 0.03,
	ClipSize = 16,
	Delay = 0.05,
	DefaultClip = 21,
    MaxAmmo = 999,
	Automatic = false,
	Ammo = "pistol"
}

SWEP.Secondary = {
    ClipSize = 0,
    DefaultClip = 0,
	Automatic = false,
	Ammo = "none"
}

local weaponNotice = ""
local weaponNoticeTime = 0

local function PlayerPostThink(ply)
	if not IsValid(ply) or not ply.GetActiveWeapon then return end
	local weapon = ply:GetActiveWeapon()
	if IsValid(weapon) and weapon.IsGlock then
		weapon:FireExtraBullets()
	end
end
hook.Add("PlayerPostThink", "ProcessFire", PlayerPostThink)

function SWEP:Initialize()
	self.IsGlock = true
end

function SWEP:CSSGlockShoot(dmg, recoil, numbul, cone, anim)
	numbul = numbul or 1
	cone = cone or 0.01

	local bullet = {
		Num = numbul,
		Src = self.Owner:GetShootPos(),
		Dir = self.Owner:GetAimVector(),
		Spread = Vector(cone, cone, 0),
		Tracer = 999,
		Force = 999,
		Damage = dmg,
	}

	if SERVER then
		local owner = self.Owner

		local tracedata = {
			start = owner:GetShootPos(),
			endpos = owner:GetShootPos() + owner:GetAimVector() * 8192,
			filter = owner,
			mask = MASK_ALL
		}

		local trace = util.TraceLine(tracedata)

		if IsValid(trace.Entity) then
			local class = trace.Entity:GetClass()

			if class == "func_button" or class == "func_physbox_multiplayer" then
				trace.Entity:TakeDamage(dmg, owner, self)
			end
		end
	end

	self.Owner:FireBullets(bullet)

	if anim then
		if self:GetDTInt(0) == 1 then
			self:SendWeaponAnim(ACT_VM_SECONDARYATTACK)
		else
			self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
		end
	end

    local flash = GetConVar("bhop_muzzleflash"):GetBool()
    self.CSMuzzleFlashes = flash
	self.Owner:SetAnimation(PLAYER_ATTACK1)

	if self.Owner:IsNPC() then return end
end

function SWEP:FireExtraBullets()
	if Movement and Movement:GetUnrealConfig(self:GetOwner()) then return end
	if self:GetDTInt(0) == 1 and self.ShootNext and self.NextShoot < CurTime() and self.ShotsLeft > 0 then
		self:GlockShoot(false)
	end
end

function SWEP:GlockShoot(showanim)
	if self:GetDTInt(0) == 1 then self.ShootNext = false end
	if not self:CanPrimaryAttack() then return end
	if Movement and Movement.UnrealShoot then Movement:UnrealShoot(self:GetOwner(), self) end

	self.Weapon:EmitSound(self.Primary.Sound)

	self:CSSGlockShoot(self.Primary.Damage, self.Primary.Recoil, self.Primary.NumShots, self.Primary.Cone, showanim)
	self:TakePrimaryAmmo(1)

	self:SetClip1(self:GetMaxClip1())

	if self.Owner:IsNPC() then return end

	if (game.SinglePlayer() and SERVER) or CLIENT then
		self:SetNetworkedFloat("LastShootTime", CurTime())
	end

	if self:GetDTInt(0) == 1 and self.ShotsLeft > 0 and not self.ShootNext then
		self.ShootNext = true
		self.ShotsLeft = self.ShotsLeft - 1
	end

	self.NextShoot = CurTime() + 0.04
end

function SWEP:PrimaryAttack()
	if Movement and Movement:GetUnrealConfig(self:GetOwner()) then self:SetDTInt(0, 0) end
	self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)

	if self:GetDTInt(0) == 1 then
		self:SetNextPrimaryFire(CurTime() + 0.5)
		self.ShotsLeft = 3
		self.NextShoot = CurTime() + 0.04
	else
		self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	end

	self:GlockShoot(true)
end

function SWEP:SecondaryAttack()
end

if SERVER then
	util.AddNetworkString("WeaponModeNotification")
end

function SWEP:ToggleFireMode()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    if Movement and Movement:GetUnrealConfig(owner) then return end

    local mode = (self:GetDTInt(0) == 1) and 0 or 1
    self:SetDTInt(0, mode)

    if SERVER then
        net.Start("WeaponModeNotification")
		net.WriteString(mode == 1 and "Switched to burst-fire mode" or "Switched to semi-automatic")
        net.Send(owner)
    end

	if CLIENT and IsFirstTimePredicted() then 
		self:EmitSound("ui/buttonclick.wav", 60, 100, 1, CHAN_ITEM)
	end
end

function SWEP:LimitMaxAmmo()
    if self:Ammo1() > self.Primary.MaxAmmo then
        self.Owner:SetAmmo(self.Primary.MaxAmmo, self.Primary.Ammo)
    end
end

function SWEP:Think()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

	self:LimitMaxAmmo()

    if owner:KeyDown(IN_ATTACK2) then
        if CurTime() >= (self.NextToggleTime or 0) then
            self:ToggleFireMode()
            self.NextToggleTime = CurTime() + 0.4
        end
    end
end

if CLIENT then
    local weaponNotice = ""
    local weaponNoticeTime = 0

    local function DrawWeaponModeNotice()
        if CurTime() > weaponNoticeTime then
            hook.Remove("HUDPaint", "DrawWeaponModeNotice")
            return
        end

        draw.SimpleText(weaponNotice, "HUDFont", ScrW() / 2, ScrH() * 0.3, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    net.Receive("WeaponModeNotification", function()
        weaponNotice = net.ReadString()
        weaponNoticeTime = CurTime() + 1
        hook.Add("HUDPaint", "DrawWeaponModeNotice", DrawWeaponModeNotice)
    end)
end