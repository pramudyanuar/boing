--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))
local UpgradeCards = require(ReplicatedStorage:WaitForChild("UpgradeCards"))
local BounceUI = require(script.Parent:WaitForChild("BounceUI"))
local SkyWorld = require(script.Parent:WaitForChild("SkyWorld"))
local VisualJuice = require(script.Parent:WaitForChild("VisualJuice"))
local AudioManager = require(script.Parent:WaitForChild("AudioManager"))
local CompanionProps = require(script.Parent:WaitForChild("CompanionProps"))

type JudgmentGrade = BounceUI.JudgmentGrade
type UpgradeCardDef = UpgradeCards.UpgradeCardDef

local localPlayer = Players.LocalPlayer
-- Enforce comfortable third-person camera zoom cap so players never zoom outside the map!
localPlayer.CameraMaxZoomDistance = 24
localPlayer.CameraMinZoomDistance = 4
local remotesFolder = ReplicatedStorage:WaitForChild("BounceRemotes")
local updateStatsRemote = remotesFolder:WaitForChild("UpdateStats") :: RemoteEvent
local setBouncingRemote = remotesFolder:WaitForChild("SetBouncing") :: RemoteEvent
local unlockEndingRemote = remotesFolder:WaitForChild("UnlockEnding") :: RemoteEvent
local afkTrainRemote = remotesFolder:WaitForChild("AfkTrainEvent") :: RemoteEvent
local monetizationEvent = remotesFolder:WaitForChild("MonetizationEvent") :: RemoteEvent
local getProfileFunc = remotesFolder:WaitForChild("GetProfile") :: RemoteFunction
local finishRunFunc = remotesFolder:WaitForChild("FinishRun") :: RemoteFunction
local buyOrEquipBedFunc = remotesFolder:WaitForChild("BuyOrEquipBed") :: RemoteFunction
local rebirthFunc = remotesFolder:WaitForChild("Rebirth") :: RemoteFunction
local adminActionFunc = remotesFolder:WaitForChild("AdminAction") :: RemoteFunction
local claimDailyLoginFunc = remotesFolder:WaitForChild("ClaimDailyLogin") :: RemoteFunction
local claimDailyMissionFunc = remotesFolder:WaitForChild("ClaimDailyMission") :: RemoteFunction
local requestMonetizationFunc = remotesFolder:WaitForChild("RequestMonetization") :: RemoteFunction
local hatchEggFunc = remotesFolder:WaitForChild("HatchEgg") :: RemoteFunction
local equipPetFunc = remotesFolder:WaitForChild("EquipPet") :: RemoteFunction
local evolvePetFunc = remotesFolder:WaitForChild("EvolvePet") :: RemoteFunction

local ui = BounceUI.Create()
local juice = VisualJuice.Create()
local audio = AudioManager.Create()
local companions = CompanionProps.Create()
local rng = Random.new()

-- =============================================================================
-- AUDIO SETUP (Delegated to AudioManager: Dynamic BGM + Wind + Layered SFX!)
-- =============================================================================
ui:OnToggleMusic(function(enabled: boolean)
	audio:SetMusicEnabled(enabled)
end)

ui:OnToggleSfx(function(enabled: boolean)
	audio:SetSfxEnabled(enabled)
end)

ui:OnUIClick(function()
	audio:PlayUIClick()
end)

local function playBounceAudio(grade: JudgmentGrade, comboCount: number, isCritical: boolean): ()
	audio:PlayBounce(grade, comboCount, isCritical)
end

-- =============================================================================
-- BED REFERENCES, FIRE EFFECT & SQUASH-AND-STRETCH ANIMATION (Isolated closure for clean register count!)
-- =============================================================================
local origMattressSize: Vector3
local origMattressCF: CFrame
local skyWorld: SkyWorld.SkyWorldHandle
local applyBedVisuals: (tier: BounceConfig.BedTier) -> ()
local setBedFireEnabled: (enabled: boolean) -> ()
local playBedSquash: (intensity: number, isPerfect: boolean) -> ()

;(function()
local bounceBed = Workspace:WaitForChild("BounceBed") :: Model
local mattress = (bounceBed:WaitForChild("Mattress", 10) or bounceBed.PrimaryPart) :: BasePart
local bouncePad = bounceBed:FindFirstChild("BouncePad") :: BasePart?
local perfectSparkles: ParticleEmitter? = nil
if bouncePad then
	local attach = bouncePad:FindFirstChild("BurstAttachment")
	if attach then
		local emitter = attach:FindFirstChild("PerfectSparkles")
		if emitter and emitter:IsA("ParticleEmitter") then
			perfectSparkles = emitter
		end
	end
end

origMattressSize = mattress.Size
origMattressCF = mattress.CFrame
local origMattressColor = mattress.Color
local origPadCF = if bouncePad then bouncePad.CFrame else nil
local origPadColor = if bouncePad then bouncePad.Color else Color3.fromRGB(100, 245, 255)

local approxRestY = origMattressCF.Position.Y + origMattressSize.Y * 0.5 + 3.0
skyWorld = SkyWorld.Create(origMattressCF.Position, approxRestY)

local bedFrame = bounceBed:FindFirstChild("BedFrame") :: BasePart?
local bedFire: Fire? = nil
local bedFireLight: PointLight? = nil
local bedSpecialEmitter: ParticleEmitter? = nil
local bedSpecialLight: PointLight? = nil

-- Custom Blender 3D .FBX Bed Hot-Swap & 3-SubMesh Animation State
local activeCustomBed: Model? = nil
local customSpringsPart: BasePart? = nil
local customTopPart: BasePart? = nil
local origCustomSpringsSize: Vector3? = nil
local origCustomSpringsCF: CFrame? = nil
local origCustomTopSize: Vector3? = nil
local origCustomTopCF: CFrame? = nil

local function setProceduralBedVisible(visible: boolean): ()
	for _, desc in ipairs(bounceBed:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Transparency = if visible then 0 else 1
		elseif desc:IsA("Decal") then
			desc.Transparency = if visible then 0 else 1
		end
	end
end

local function clearCustomBed(): ()
	if activeCustomBed then
		activeCustomBed:Destroy()
		activeCustomBed = nil
	end
	customSpringsPart = nil
	customTopPart = nil
	origCustomSpringsSize = nil
	origCustomSpringsCF = nil
	origCustomTopSize = nil
	origCustomTopCF = nil
end

local function tryMountCustom3DBed(tier: BounceConfig.BedTier): boolean
	local bedModelsFolder = ReplicatedStorage:FindFirstChild("BedModels")
	if not bedModelsFolder then
		return false
	end
	local modelName = BounceConfig.BED_MODEL_NAMES[tier.Id]
	if not modelName then
		return false
	end
	local template = bedModelsFolder:FindFirstChild(modelName)
	if not template or not template:IsA("Model") then
		return false
	end

	clearCustomBed()
	local clone = template:Clone()
	clone.Name = "CustomBounceBedVisual"
	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanCollide = false
			desc.CanTouch = false
			desc.CanQuery = false
		end
	end
	clone.Parent = Workspace

	-- Align bottom-center onto Bedroom rug (headboard natively faces back wall -Z!)
	clone:PivotTo(CFrame.new(origMattressCF.Position.X, -0.8, origMattressCF.Position.Z))
	local bboxCF, bboxSize = clone:GetBoundingBox()
	local desiredBottomCenter = Vector3.new(origMattressCF.Position.X, -0.8, origMattressCF.Position.Z)
	local currentBottomCenter = Vector3.new(bboxCF.Position.X, bboxCF.Position.Y - bboxSize.Y * 0.5, bboxCF.Position.Z)
	local delta = desiredBottomCenter - currentBottomCenter
	clone:PivotTo(clone:GetPivot() + delta)

	-- Find the 3 animatable Blender sub-meshes (*_Base stays planted, *_Springs & *_Top animate!)
	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("BasePart") then
			if string.find(desc.Name, "_Springs", 1, true) then
				customSpringsPart = desc
				origCustomSpringsSize = desc.Size
				origCustomSpringsCF = desc.CFrame
			elseif string.find(desc.Name, "_Top", 1, true) then
				customTopPart = desc
				origCustomTopSize = desc.Size
				origCustomTopCF = desc.CFrame
			end
		end
	end

	activeCustomBed = clone
	setProceduralBedVisible(false)
	return true
end

applyBedVisuals = function(tier: BounceConfig.BedTier): ()
	origMattressColor = tier.MattressColor
	origPadColor = tier.PadColor

	local mounted3D = tryMountCustom3DBed(tier)
	if not mounted3D then
		clearCustomBed()
		setProceduralBedVisible(true)
	end

	mattress.Color = tier.MattressColor
	mattress.Material = tier.MattressMaterial
	local topDecal = mattress:FindFirstChild("MattressTopDecal")
	if topDecal and topDecal:IsA("Decal") then
		topDecal.Texture = tier.TopTexture
	end
	if bouncePad then
		bouncePad.Color = tier.PadColor
	end
	if bedFrame then
		bedFrame.Color = tier.FrameColor
	end

	if bedSpecialEmitter then
		bedSpecialEmitter:Destroy()
		bedSpecialEmitter = nil
	end
	if bedSpecialLight then
		bedSpecialLight:Destroy()
		bedSpecialLight = nil
	end

	if tier.SpecialEffect == "Lightning" then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "LightningBedSparks"
		emitter.Rate = 22
		emitter.Lifetime = NumberRange.new(0.25, 0.55)
		emitter.Speed = NumberRange.new(6, 14)
		emitter.SpreadAngle = Vector2.new(90, 90)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 250, 140)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 235, 255)),
		})
		emitter.LightEmission = 1
		emitter.Parent = mattress
		bedSpecialEmitter = emitter

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(120, 235, 255)
		light.Brightness = 0.65
		light.Range = 14
		light.Shadows = false
		light.Parent = mattress
		bedSpecialLight = light
	elseif tier.SpecialEffect == "GravityPortal" then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "GravityPortalParticles"
		emitter.Rate = 34
		emitter.Lifetime = NumberRange.new(0.5, 1.1)
		emitter.Speed = NumberRange.new(4, 12)
		emitter.SpreadAngle = Vector2.new(60, 60)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(235, 145, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(165, 65, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(95, 185, 255)),
		})
		emitter.LightEmission = 1
		emitter.Parent = mattress
		bedSpecialEmitter = emitter

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(185, 85, 255)
		light.Brightness = 0.8
		light.Range = 15
		light.Shadows = false
		light.Parent = mattress
		bedSpecialLight = light
	end
end

setBedFireEnabled = function(enabled: boolean): ()
	if enabled then
		if not bedFire then
			local fire = Instance.new("Fire")
			fire.Name = "BakarKasurFire"
			fire.Size = 11
			fire.Heat = 12
			fire.Color = Color3.fromRGB(255, 130, 30)
			fire.SecondaryColor = Color3.fromRGB(255, 45, 20)
			fire.Parent = mattress
			bedFire = fire
		end
		if not bedFireLight then
			local light = Instance.new("PointLight")
			light.Name = "BakarKasurLight"
			light.Color = Color3.fromRGB(255, 120, 40)
			light.Brightness = 0.9
			light.Range = 16
			light.Shadows = false
			light.Parent = mattress
			bedFireLight = light
		end
		mattress.Color = Color3.fromRGB(220, 75, 40)
	else
		if bedFire then
			bedFire:Destroy()
			bedFire = nil
		end
		if bedFireLight then
			bedFireLight:Destroy()
			bedFireLight = nil
		end
		mattress.Color = origMattressColor
	end
end

local squashToken = 0

playBedSquash = function(intensity: number, isPerfect: boolean): ()
	squashToken += 1
	local myToken = squashToken

	local squashY = origMattressSize.Y * (1 - 0.32 * intensity)
	local stretchXZ = 1 + 0.14 * intensity
	local squashedSize = Vector3.new(origMattressSize.X * stretchXZ, squashY, origMattressSize.Z * stretchXZ)
	local yDrop = (origMattressSize.Y - squashY) * 0.5
	local squashedCF = origMattressCF * CFrame.new(0, -yDrop, 0)

	local downInfo = TweenInfo.new(0.065, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local upInfo = TweenInfo.new(0.32, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)

	local downTween = TweenService:Create(mattress, downInfo, {
		Size = squashedSize,
		CFrame = squashedCF,
	})
	downTween:Play()

	-- Also animate the Royal VIP Sultan Mattress elastically when bouncing in VIP Arena!
	local lobbyW = Workspace:FindFirstChild("LobbyWorld")
	local vipW = if lobbyW then lobbyW:FindFirstChild("VipArenaWorld") else nil
	local vipPad = if vipW then vipW:FindFirstChild("VipBounceBedPad") else nil
	if vipPad and vipPad:IsA("BasePart") then
		local vOrigSize = (vipPad:GetAttribute("OrigSize") :: Vector3?) or vipPad.Size
		local vOrigCF = (vipPad:GetAttribute("OrigCF") :: CFrame?) or vipPad.CFrame
		if not vipPad:GetAttribute("OrigSize") then
			vipPad:SetAttribute("OrigSize", vOrigSize)
			vipPad:SetAttribute("OrigCF", vOrigCF)
		end
		local vSquashY = vOrigSize.Y * (1 - 0.34 * intensity)
		local vDrop = (vOrigSize.Y - vSquashY) * 0.5
		local vDown = TweenService:Create(vipPad, downInfo, {
			Size = Vector3.new(vOrigSize.X * stretchXZ, vSquashY, vOrigSize.Z * stretchXZ),
			CFrame = vOrigCF * CFrame.new(0, -vDrop, 0),
			Color = if isPerfect then Color3.fromRGB(255, 214, 72) else Color3.fromRGB(162, 74, 255),
		})
		vDown:Play()
		vDown.Completed:Connect(function()
			if squashToken ~= myToken then
				return
			end
			TweenService:Create(vipPad, upInfo, {
				Size = vOrigSize,
				CFrame = vOrigCF,
				Color = Color3.fromRGB(132, 52, 238),
			}):Play()
		end)
	end

	-- Animate imported Blender 3D .FBX/.mesh sub-meshes (*_Springs compresses, *_Top squashes & drops!)
	if customSpringsPart and origCustomSpringsSize and origCustomSpringsCF then
		local spY = origCustomSpringsSize.Y * (1 - 0.45 * intensity)
		local spDrop = (origCustomSpringsSize.Y - spY) * 0.5
		TweenService:Create(customSpringsPart, downInfo, {
			Size = Vector3.new(origCustomSpringsSize.X * (1 + 0.08 * intensity), spY, origCustomSpringsSize.Z * (1 + 0.08 * intensity)),
			CFrame = origCustomSpringsCF * CFrame.new(0, -spDrop, 0),
		}):Play()
		local sm = customSpringsPart:FindFirstChildOfClass("SpecialMesh")
		if sm then
			TweenService:Create(sm, downInfo, {
				Scale = Vector3.new(1 + 0.08 * intensity, 1 - 0.45 * intensity, 1 + 0.08 * intensity),
			}):Play()
		end
	end
	if customTopPart and origCustomTopSize and origCustomTopCF then
		local tpY = origCustomTopSize.Y * (1 - 0.25 * intensity)
		local tpDrop = 0.65 * intensity
		TweenService:Create(customTopPart, downInfo, {
			Size = Vector3.new(origCustomTopSize.X * stretchXZ, tpY, origCustomTopSize.Z * stretchXZ),
			CFrame = origCustomTopCF * CFrame.new(0, -tpDrop, 0),
		}):Play()
		local sm = customTopPart:FindFirstChildOfClass("SpecialMesh")
		if sm then
			TweenService:Create(sm, downInfo, {
				Scale = Vector3.new(stretchXZ, 1 - 0.25 * intensity, stretchXZ),
			}):Play()
		end
	end

	if bouncePad and origPadCF then
		TweenService:Create(bouncePad, downInfo, {
			CFrame = origPadCF * CFrame.new(0, -yDrop * 1.4, 0),
			Color = if isPerfect then Color3.fromRGB(95, 255, 160) else origPadColor,
		}):Play()
	end

	if isPerfect and perfectSparkles then
		perfectSparkles:Emit(24)
	end

	downTween.Completed:Connect(function()
		if squashToken ~= myToken then
			return
		end
		TweenService:Create(mattress, upInfo, {
			Size = origMattressSize,
			CFrame = origMattressCF,
		}):Play()

		if customSpringsPart and origCustomSpringsSize and origCustomSpringsCF then
			TweenService:Create(customSpringsPart, upInfo, {
				Size = origCustomSpringsSize,
				CFrame = origCustomSpringsCF,
			}):Play()
			local sm = customSpringsPart:FindFirstChildOfClass("SpecialMesh")
			if sm then
				TweenService:Create(sm, upInfo, { Scale = Vector3.new(1, 1, 1) }):Play()
			end
		end
		if customTopPart and origCustomTopSize and origCustomTopCF then
			TweenService:Create(customTopPart, upInfo, {
				Size = origCustomTopSize,
				CFrame = origCustomTopCF,
			}):Play()
			local sm = customTopPart:FindFirstChildOfClass("SpecialMesh")
			if sm then
				TweenService:Create(sm, upInfo, { Scale = Vector3.new(1, 1, 1) }):Play()
			end
		end

		if bouncePad and origPadCF then
			TweenService:Create(bouncePad, upInfo, {
				CFrame = origPadCF,
				Color = origPadColor,
			}):Play()
		end
	end)
end
end)() -- end Bed internals closure

-- =============================================================================
-- PERMANENT META-PROGRESSION PROFILE & GDD RUN STATE
-- =============================================================================
local ownedBeds: { [string]: boolean } = { KasurKapuk = true }
local equippedBedId = "KasurKapuk"
local ownedShoes: { [string]: boolean } = { SandalJepit = true }
local equippedShoeId = "SandalJepit"
local ownedWings: { [string]: boolean } = { TanpaSayap = true }
local equippedWingId = "TanpaSayap"
local petInventory: { BounceUI.PetInstance } = {}
local equippedPetUids: { string } = {}
local hasExtraPetSlots = false
local luckState = {
	HasLuckyPass = false,
	HasSuperLuckyPass = false,
	HasTripleHatch = false,
	HasAutoHatch = false,
	HasVipArena = false,
	InVipArena = false,
	EquippedTrail = "Trail_None",
	PotionMult = 1.0,
	PotionEndsAt = 0,
	LastBoardLuck = -1,
	EventLuckMult = 1.0,
	EventPowerMult = 1.0,
	IndexPowerBonus = 0.0,
	IndexLuckBonus = 0.0,
	FriendCount = 0,
	HitStopTimer = 0.0,
	RetentionUI = nil :: any,
}
local unlockedEndings: { [string]: boolean } = {}
local totalRebirths = 0

local totalCoins = 0
local totalJumpSkill = 0
local bestHeightMeters = 0
local loginStreak = 0
local dailyLoginClaimedDay = 0
local dailyMissionProgress: { [string]: number } = {}
local totalRunsCount = 0
local totalPerfectsCount = 0
local careerQuestClaimed: { [string]: boolean } = {}
local dailyMissionClaimed: { [string]: boolean } = {}
local hasDoubleCoins = false
local hasVIP = false
local runPerfectCount = 0
local usedReviveThisRun = false
local activeObstacleIdx: number? = nil
local activeObstacleLabel: string? = nil

-- Dynamic Gravity Element State (isolated in 1 table local to stay well below Luau 200-register cap!)
local gravState = {
	lastZoneMin = -1,
	zeroGTimer = 0,
	isHoldingSlamKey = false,
	isHoldingSlamBtn = false,
	isHoldingGlide = false,
	slamArmed = false,
	slamBonusRatio = 0,
}

ui:OnGravitySlamHold(function(holding: boolean)
	gravState.isHoldingSlamBtn = holding
end)

-- Per-run state (resets on every new run)
local isBouncing = false
local currentApexMeters = BounceConfig.BASE_HEIGHT_METERS
local currentHeightMeters = 0
local combo = 0 -- C (combo points: PERFECT +1, GOOD +0.5, MISS 0)
local runMaxCombo = 0
local perfectStreak = 0 -- 10 consecutive PERFECTs -> Fever Mode (Koin x3 + Pelangi!)
local cardStacks: { [string]: number } = {}
local shields = 0
local runLives = BounceConfig.STARTING_LIVES
local runLevel = 1
local runXP = 0
local runScore = 0
local runSkyCoins = 0
local runMaxAltitude = 0
local successfulBounces = 0
local freeRerollsLeft = 1
local kometComboUnlocked = false
local roofShattered = false
local jamWekerTimer = 0
local bakarKasurSurviveSec = 0
local rocketExtraMeters = 0

local pendingLevelUps = 0
local isPausedForDraft = false
local isGameOver = false
local activeDraftCards: { UpgradeCardDef } = {}

-- Rocket Pillow state
local rocketFuel = 1.0
local isHoldingRocket = false
local rocketEmitter: ParticleEmitter? = nil

-- Charred character state (for Ayam Panggang Game Over!)
local savedCharColors: { [BasePart]: Color3 } = {}
local charSmoke: Smoke? = nil

local nextMilestoneIndex = 1
local trueEndingTriggered = false
local alienEndingTriggered = false

local function getEquippedBed(): BounceConfig.BedTier
	return BounceConfig.GetBedTier(equippedBedId)
end

local function getEquippedShoe(): BounceConfig.ShoeTier
	return BounceConfig.GetShoeTier(equippedShoeId)
end

local function getEquippedWing(): BounceConfig.WingTier
	return BounceConfig.GetWingTier(equippedWingId)
end

local function getEquippedPetInstances(): { CompanionProps.ActivePetEntry }
	local byUid: { [string]: BounceUI.PetInstance } = {}
	for _, inst in ipairs(petInventory) do
		byUid[inst.Uid] = inst
	end
	local list: { CompanionProps.ActivePetEntry } = {}
	for _, uid in ipairs(equippedPetUids) do
		local inst = byUid[uid]
		if inst then
			table.insert(list, { Uid = inst.Uid, PetId = inst.PetId, Evolve = inst.Evolve, Enchant = (inst :: any).Enchant } :: any)
		end
	end
	return list
end

local function getCurrentLuckInfo(): (number, number)
	local rem = math.max(0, math.floor(luckState.PotionEndsAt - os.time()))
	local activePot = if rem > 0 then luckState.PotionMult else 1.0
	local trailLuck = BounceConfig.GetTrailTier(luckState.EquippedTrail).LuckBonus
	local enchLuck = 0
	for _, ap in ipairs(getEquippedPetInstances()) do
		local en = BounceConfig.GetPetEnchant((ap :: any).Enchant)
		if en then
			enchLuck += en.LuckBonus
		end
	end
	local friendLuck = math.min(luckState.FriendCount, BounceConfig.FRIEND_BOOST_MAX_FRIENDS) * BounceConfig.FRIEND_BOOST_LUCK_PER_FRIEND
	local totalLuck = (BounceConfig.ComputeTotalLuckMultiplier(
		luckState.HasLuckyPass,
		luckState.HasSuperLuckyPass,
		hasVIP,
		totalRebirths,
		activePot
	) + luckState.IndexLuckBonus + trailLuck + enchLuck + friendLuck) * luckState.EventLuckMult
	return totalLuck, rem
end

local function getEffectiveBedPower(): number
	local bed = getEquippedBed()
	local shoe = getEquippedShoe()
	local wing = getEquippedWing()
	local perEkstra = cardStacks.PerEkstra or 0
	local kometBonus = if kometComboUnlocked then 1.5 else 1.0
	local skillBonus = BounceConfig.GetSkillMultiplier(totalJumpSkill)
	local rebirthPower = BounceConfig.GetRebirthPowerMultiplier(totalRebirths)
	local petBonus = 0
	for _, activePet in ipairs(getEquippedPetInstances()) do
		local def = BounceConfig.GetPetDef(activePet.PetId)
		if def then
			local evMult = BounceConfig.GetPetEvolveMultiplier(activePet.Evolve)
			local en = BounceConfig.GetPetEnchant((activePet :: any).Enchant)
			local ePow = if en then en.PowerBonus else 0
			petBonus += math.max(0, def.PowerMult * evMult * (1 + ePow) - 1.0)
		end
	end
	local petPower = 1.0 + petBonus
	local trailPow = 1.0 + BounceConfig.GetTrailTier(luckState.EquippedTrail).PowerBonus
	local vipArenaPow = if luckState.InVipArena and luckState.HasVipArena then BounceConfig.VIP_ARENA_POWER_MULT else 1.0
	return bed.BasePower * shoe.PowerMult * wing.PowerMult * petPower * skillBonus * rebirthPower * trailPow * vipArenaPow * (1 + luckState.IndexPowerBonus) * luckState.EventPowerMult * (1 + 0.35 * perEkstra) * kometBonus
end

local function getBaseHeightMeters(): number
	return BounceConfig.ComputeHeightMeters(getEffectiveBedPower(), 0)
end

local function recomputeApexFromGDD(): number
	local baseApex = BounceConfig.ComputeHeightMeters(getEffectiveBedPower(), combo)
	return math.min(baseApex + rocketExtraMeters, BounceConfig.MAX_HEIGHT_METERS)
end

local function getPerfectWindowScale(): number
	local bed = getEquippedBed()
	local shoe = getEquippedShoe()
	local overclock = cardStacks.OverclockPegas or 0
	local lengket = cardStacks.SepatuLengket or 0
	-- Harder skill progression: only first 2 bounces get a mild +25% helper, then shrinks with combo!
	local onboardingBonus = if successfulBounces < 2 then 0.25 else 0
	local comboShrink = math.min(combo * 0.02, 0.38)
	return math.clamp(1.0 + onboardingBonus + bed.PerfectWindowBonus + shoe.PerfectBonus + lengket * 0.25 - overclock * 0.22 - comboShrink, 0.36, 1.8)
end

local function getSpeedMultiplier(): number
	local overclock = cardStacks.OverclockPegas or 0
	local comboSpeed = 1.0 + math.min(combo * 0.022, 0.50)
	local speed = comboSpeed * (1.4 ^ overclock)
	if jamWekerTimer > 0 then
		speed *= 0.55
	end
	return speed
end

local function getScoreMultiplier(): number
	local mult = 1.0
	if (cardStacks.BakarKasur or 0) > 0 then
		mult *= 3.0
	end
	if (cardStacks.MimpiBuruk or 0) > 0 then
		mult *= 4.0
	end
	local overclock = cardStacks.OverclockPegas or 0
	if overclock > 0 then
		mult *= (1.0 + 0.5 * overclock)
	end
	local lengket = cardStacks.SepatuLengket or 0
	if lengket > 0 then
		mult *= math.max(0.4, 1.0 - 0.10 * lengket)
	end
	return mult
end

local function getXPMultiplier(): number
	local mult = 1.0
	if (cardStacks.BakarKasur or 0) > 0 then
		mult *= 3.0
	end
	local balon = cardStacks.BalonUlangTahun or 0
	if balon > 0 then
		mult *= math.max(0.5, 1.0 - 0.20 * balon)
	end
	return mult
end

local function computeFlightDuration(apexMeters: number): number
	local baseDur = BounceConfig.GetFlightDuration(apexMeters)
	return math.max(0.55, baseDur / getSpeedMultiplier())
end

local function refreshHUDState(): ()
	ui:UpdateResources(totalCoins, runScore, shields, runLives, BounceConfig.STARTING_LIVES)
	ui:UpdateSkillSummary(
		totalJumpSkill,
		BounceConfig.GetSkillMultiplier(totalJumpSkill),
		getEquippedBed().Name,
		getEquippedShoe().Name,
		getEquippedWing().Name,
		getEffectiveBedPower(),
		equippedBedId,
		equippedShoeId,
		equippedWingId
	)
	ui:UpdateXP(runLevel, runXP, BounceConfig.GetXPRequiredForLevel(runLevel))
	ui:UpdateActiveBadges(cardStacks)
	ui:RefreshShop({
		Coins = totalCoins,
		BestHeight = bestHeightMeters,
		Rebirths = totalRebirths,
		OwnedBeds = ownedBeds,
		EquippedBed = equippedBedId,
		OwnedShoes = ownedShoes,
		EquippedShoe = equippedShoeId,
		OwnedWings = ownedWings,
		EquippedWing = equippedWingId,
		UnlockedEndings = unlockedEndings,
	})
	local todayUtc = math.floor(os.time() / 86400)
	ui:RefreshExtras({
		Coins = totalCoins,
		LoginStreak = loginStreak,
		CanClaimDailyLogin = (dailyLoginClaimedDay ~= todayUtc),
		MissionProgress = dailyMissionProgress,
		MissionClaimed = dailyMissionClaimed,
		CareerStats = {
			TotalRuns = totalRunsCount,
			TotalPerfects = totalPerfectsCount,
			JumpSkill = totalJumpSkill,
			BestHeight = bestHeightMeters,
			Rebirths = totalRebirths,
		},
		CareerClaimed = careerQuestClaimed,
		UnlockedEndings = unlockedEndings,
		PetInventory = petInventory,
		EquippedPetUids = equippedPetUids,
		HasDoubleCoins = hasDoubleCoins,
		HasVIP = hasVIP,
		HasExtraPetSlots = hasExtraPetSlots,
		HasLuckyPass = luckState.HasLuckyPass,
		HasSuperLuckyPass = luckState.HasSuperLuckyPass,
		HasTripleHatch = luckState.HasTripleHatch,
		HasAutoHatch = luckState.HasAutoHatch,
		HasVipArena = luckState.HasVipArena,
		LuckMult = (function()
			local lm = getCurrentLuckInfo()
			return lm
		end)(),
		LuckPotionRemaining = (function()
			local _, rem = getCurrentLuckInfo()
			return rem
		end)(),
	})
	local lmNow, remNow = getCurrentLuckInfo()
	ui:UpdateLuckSummary(lmNow, remNow)
end

local function applyProfileFromServer(profile: any): ()
	if type(profile) ~= "table" then
		return
	end
	if type(profile.BestHeight) == "number" then
		bestHeightMeters = math.max(bestHeightMeters, profile.BestHeight)
	end
	if type(profile.Coins) == "number" then
		totalCoins = profile.Coins
	end
	if type(profile.JumpSkill) == "number" then
		totalJumpSkill = profile.JumpSkill
	end
	if type(profile.LoginStreak) == "number" then
		loginStreak = profile.LoginStreak
	end
	if type(profile.DailyLoginClaimedDay) == "number" then
		dailyLoginClaimedDay = profile.DailyLoginClaimedDay
	end
	if type(profile.MissionProgress) == "table" then
		dailyMissionProgress = profile.MissionProgress
	end
	if type(profile.MissionClaimed) == "table" then
		dailyMissionClaimed = profile.MissionClaimed
	end
	if type(profile.TotalRuns) == "number" then
		totalRunsCount = profile.TotalRuns
	end
	if type(profile.TotalPerfects) == "number" then
		totalPerfectsCount = profile.TotalPerfects
	end
	if type(profile.CareerClaimed) == "table" then
		careerQuestClaimed = profile.CareerClaimed
	end
	if type(profile.HasDoubleCoins) == "boolean" then
		hasDoubleCoins = profile.HasDoubleCoins
	end
	if type(profile.HasVIP) == "boolean" then
		hasVIP = profile.HasVIP
	end
	if type(profile.Rebirths) == "number" then
		totalRebirths = profile.Rebirths
	end
	if type(profile.OwnedBeds) == "table" then
		ownedBeds = {}
		for id, owned in pairs(profile.OwnedBeds) do
			if type(id) == "string" and owned == true then
				ownedBeds[id] = true
			end
		end
		ownedBeds.KasurKapuk = true
	end
	if type(profile.EquippedBed) == "string" and ownedBeds[profile.EquippedBed] then
		equippedBedId = profile.EquippedBed
	end
	if type(profile.OwnedShoes) == "table" then
		ownedShoes = {}
		for id, owned in pairs(profile.OwnedShoes) do
			if type(id) == "string" and owned == true then
				ownedShoes[id] = true
			end
		end
		ownedShoes.SandalJepit = true
	end
	if type(profile.EquippedShoe) == "string" and ownedShoes[profile.EquippedShoe] then
		equippedShoeId = profile.EquippedShoe
	end
	if type(profile.OwnedWings) == "table" then
		ownedWings = {}
		for id, owned in pairs(profile.OwnedWings) do
			if type(id) == "string" and owned == true then
				ownedWings[id] = true
			end
		end
		ownedWings.TanpaSayap = true
	end
	if type(profile.EquippedWing) == "string" and ownedWings[profile.EquippedWing] then
		equippedWingId = profile.EquippedWing
	end
	if type(profile.HasExtraPetSlots) == "boolean" then
		hasExtraPetSlots = profile.HasExtraPetSlots
	end
	if type(profile.HasLuckyPass) == "boolean" then
		luckState.HasLuckyPass = profile.HasLuckyPass
	end
	if type(profile.HasSuperLuckyPass) == "boolean" then
		luckState.HasSuperLuckyPass = profile.HasSuperLuckyPass
	end
	if type(profile.HasTripleHatch) == "boolean" then
		luckState.HasTripleHatch = profile.HasTripleHatch
	end
	if type(profile.HasAutoHatch) == "boolean" then
		luckState.HasAutoHatch = profile.HasAutoHatch
	end
	if type(profile.HasVipArena) == "boolean" then
		luckState.HasVipArena = profile.HasVipArena
	end
	if type(profile.EquippedTrail) == "string" then
		luckState.EquippedTrail = profile.EquippedTrail
	end
	if type(profile.LuckPotionMult) == "number" then
		luckState.PotionMult = profile.LuckPotionMult
	end
	if type(profile.LuckPotionEndsAt) == "number" then
		luckState.PotionEndsAt = profile.LuckPotionEndsAt
	end
	-- Compute permanent Index bonuses client-side so HUD Power & Luck update immediately!
	do
		local disc = 0
		local tot = #BounceConfig.BED_TIERS + #BounceConfig.SHOE_TIERS + #BounceConfig.WING_TIERS + #BounceConfig.PETS
		for _, b in ipairs(BounceConfig.BED_TIERS) do
			if ownedBeds[b.Id] then disc += 1 end
		end
		for _, s in ipairs(BounceConfig.SHOE_TIERS) do
			if ownedShoes[s.Id] then disc += 1 end
		end
		for _, w in ipairs(BounceConfig.WING_TIERS) do
			if ownedWings[w.Id] then disc += 1 end
		end
		local dp = if type(profile.DiscoveredPets) == "table" then profile.DiscoveredPets else {}
		for _, p in ipairs(BounceConfig.PETS) do
			if dp[p.Id] then disc += 1 end
		end
		local pct = if tot > 0 then (disc / tot) * 100 else 0
		local pBon, lBon = 0, 0
		for _, ms in ipairs(BounceConfig.INDEX_MILESTONES) do
			if pct >= ms.Percent then
				pBon += ms.PowerBonus
				lBon += ms.LuckBonus
			end
		end
		luckState.IndexPowerBonus = pBon
		luckState.IndexLuckBonus = lBon
	end
	if luckState.RetentionUI then
		luckState.RetentionUI:SyncProfile(profile)
	end
	if type(profile.PetInventory) == "table" then
		petInventory = {}
		for _, entry in ipairs(profile.PetInventory) do
			if type(entry) == "table" and type(entry.Uid) == "string" and type(entry.PetId) == "string" then
				local ev = if type(entry.Evolve) == "number" then math.floor(entry.Evolve) else 0
				local en = if type(entry.Enchant) == "string" then entry.Enchant else nil
				table.insert(petInventory, { Uid = entry.Uid, PetId = entry.PetId, Evolve = ev, Enchant = en } :: any)
			end
		end
	end
	if type(profile.EquippedPetUids) == "table" then
		equippedPetUids = {}
		for _, uid in ipairs(profile.EquippedPetUids) do
			if type(uid) == "string" then
				table.insert(equippedPetUids, uid)
			end
		end
	end
	if type(profile.UnlockedEndings) == "table" then
		unlockedEndings = {}
		for id, unlocked in pairs(profile.UnlockedEndings) do
			if type(id) == "string" and unlocked == true then
				unlockedEndings[id] = true
			end
		end
	end
	applyBedVisuals(getEquippedBed())
	local wing = getEquippedWing()
	local shoe = getEquippedShoe()
	companions:SetPlayerWings(localPlayer.Character, wing.HasWings, wing.WingColor, wing.WingMaterial, wing.Id)
	companions:SetPlayerShoes(localPlayer.Character, shoe.Id, shoe.AccentColor)
	companions:SetPlayerTrail(localPlayer.Character, luckState.EquippedTrail)
	companions:SetActivePets(getEquippedPetInstances())
	ui:UpdateGachaState(
		totalCoins,
		if type(profile.GachaPity) == "number" then profile.GachaPity else 0,
		if type(profile.GachaTickets) == "number" then profile.GachaTickets else 0,
		if type(profile.FreeGachaNextTime) == "number" then profile.FreeGachaNextTime else 0
	)
	refreshHUDState()
end

-- Auto hot-swap 3D Pets / Wings / Shoes / Beds as Stage 2 background models arrive after relog/join!
;(function()
	local pendingReapply = false
	local function scheduleGearReapply(): ()
		if pendingReapply then
			return
		end
		pendingReapply = true
		task.delay(0.45, function()
			pendingReapply = false
			if not isBouncing then
				applyBedVisuals(getEquippedBed())
			end
			local char = localPlayer.Character
			if char then
				local wing = getEquippedWing()
				local shoe = getEquippedShoe()
				companions:SetPlayerWings(char, wing.HasWings, wing.WingColor, wing.WingMaterial, wing.Id)
				companions:SetPlayerShoes(char, shoe.Id, shoe.AccentColor)
				companions:SetPlayerTrail(char, luckState.EquippedTrail)
			end
			companions:SetActivePets(getEquippedPetInstances())
		end)
	end

	ReplicatedStorage:GetAttributeChangedSignal("BoingModelsReady"):Connect(function()
		if ReplicatedStorage:GetAttribute("BoingModelsReady") == true then
			scheduleGearReapply()
		end
	end)
	for _, folderName in ipairs({ "PropModels", "BedModels" }) do
		local f = ReplicatedStorage:FindFirstChild(folderName)
		if f then
			f.ChildAdded:Connect(scheduleGearReapply)
		end
	end
end)()

local function grantRunSkyCoins(rawAmount: number): number
	local magnetMult = 1.0 + (cardStacks.MagnetKoin or 0) * 0.50
	local feverCoinMult = if perfectStreak >= BounceConfig.FEVER_PERFECT_STREAK then 3.0 else 1.0
	local amount = math.max(1, math.floor(rawAmount * magnetMult * feverCoinMult + 0.5))
	runSkyCoins += amount
	return amount
end

local function submitRunToServer(endingId: string?): number
	local ok, coinsAwarded, updatedProfile = pcall(function()
		return finishRunFunc:InvokeServer(runMaxAltitude, runMaxCombo, runSkyCoins, endingId, runPerfectCount, bakarKasurSurviveSec, luckState.InVipArena)
	end)
	if ok then
		applyProfileFromServer(updatedProfile)
		if typeof(coinsAwarded) == "number" then
			return coinsAwarded
		end
	end
	return 0
end

local function grantXP(rawXP: number): ()
	local gained = math.floor(rawXP * getXPMultiplier() + 0.5)
	runXP += gained

	local required = BounceConfig.GetXPRequiredForLevel(runLevel)
	while runXP >= required do
		runXP -= required
		runLevel += 1
		pendingLevelUps += 1
		required = BounceConfig.GetXPRequiredForLevel(runLevel)
		audio:PlayLevelUp()
	end

	ui:UpdateXP(runLevel, runXP, required)
end

-- Load profile from server on startup
task.spawn(function()
	local ok, profile = pcall(function()
		return getProfileFunc:InvokeServer()
	end)
	if ok and type(profile) == "table" then
		applyProfileFromServer(profile)
		local zone = BounceConfig.GetZoneForMeters(0)
		ui:UpdateAltitude(0, bestHeightMeters, zone.Name, zone.AccentColor)
	end
end)

ui:OnBuyUpgrade(function(itemId: string, category: BounceUI.ShopCategory)
	local ok, success, message, updatedProfile = pcall(function()
		return buyOrEquipBedFunc:InvokeServer(itemId, category)
	end)
	if not ok then
		ui:SetShopFeedback("Gagal terhubung ke server.", true)
		return
	end
	applyProfileFromServer(updatedProfile)
	ui:SetShopFeedback(tostring(message or ""), not success)
	if success then
		audio:PlayShopBuy()
		if luckState.RetentionUI then
			luckState.RetentionUI:NotifyTutorialEvent("BoughtOrHatched")
		end
	else
		audio:PlayShopError()
	end
end)

ui:OnRebirth(function()
	local ok, success, message, updatedProfile = pcall(function()
		return rebirthFunc:InvokeServer()
	end)
	if not ok then
		ui:SetShopFeedback("Gagal Rebirth.", true)
		return
	end
	applyProfileFromServer(updatedProfile)
	ui:SetShopFeedback(tostring(message or ""), not success)
	if success then
		audio:PlayMilestone()
		ui:FlashScreen(Color3.fromRGB(205, 130, 255))
	else
		audio:PlayShopError()
	end
end)

-- =============================================================================
-- CHARACTER HELPERS, ROCKET PARTICLES & BURN VISUALS
-- =============================================================================
local flightDuration = BounceConfig.GetFlightDuration(currentApexMeters)
local elapsedInCycle = 0
local lastRenderedTimeToLand = 999
local startTimeClock = 0
local currentFlipTurns = 0
local currentSpinYaw = 0
local pendingGrade: JudgmentGrade? = nil
local pendingCritical = false
local pendingUltra = false
local airStuntAvailable = false
local airStuntUsedThisBounce = false

-- GDD Daily Mini-Missions (20 PERFECT, 1.000m, Selamat 30s Bakar Kasur, plus quick onboarding!)
type MiniMission = {
	Type: "Altitude" | "Perfects" | "Combo" | "FireSurvive",
	Target: number,
	Title: string,
	RewardCoins: number,
}
local MISSIONS: { MiniMission } = {
	{ Type = "Perfects", Target = 20, Title = "20 PERFECT (1 Run)", RewardCoins = 100 },
	{ Type = "Altitude", Target = 1000, Title = "Capai 1.000 m", RewardCoins = 150 },
	{ Type = "FireSurvive", Target = 30, Title = "30s Bakar Kasur", RewardCoins = 200 },
	{ Type = "Combo", Target = 10, Title = "FEVER 10 PERFECT", RewardCoins = 250 },
	{ Type = "Altitude", Target = 10000, Title = "Tetangga Alien 10.000m", RewardCoins = 500 },
}
local currentMissionIdx = 1
local runPerfectCount = 0

local function updateMissionProgress(): ()
	local m = MISSIONS[((currentMissionIdx - 1) % #MISSIONS) + 1]
	local currentVal = 0
	if m.Type == "Altitude" then
		currentVal = math.floor(runMaxAltitude)
	elseif m.Type == "Perfects" then
		currentVal = runPerfectCount
	elseif m.Type == "Combo" then
		currentVal = perfectStreak
	elseif m.Type == "FireSurvive" then
		currentVal = math.floor(bakarKasurSurviveSec)
	end

	if currentVal >= m.Target then
		grantRunSkyCoins(m.RewardCoins)
		ui:ShowMissionComplete(m.Title, m.RewardCoins)
		audio:PlayMilestone()
		currentMissionIdx += 1
		m = MISSIONS[((currentMissionIdx - 1) % #MISSIONS) + 1]
		currentVal = 0
	end

	ui:UpdateMission(m.Title, string.format("%d / %d", math.min(currentVal, m.Target), m.Target), currentVal / m.Target, m.RewardCoins)
end
updateMissionProgress()
local cameraPunch = 0
local lastSyncedBest = 0
local lastSyncedCombo = -1
local lastSyncTime = 0

local defaultClockTime = Lighting.ClockTime
local defaultBrightness = Lighting.Brightness

local antiGravForce: VectorForce? = nil
local antiGravAttachment: Attachment? = nil

local function getCharacterParts(): (Model?, Humanoid?, BasePart?)
	local char = localPlayer.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or not hrp:IsA("BasePart") or hum.Health <= 0 then
		return nil, nil, nil
	end
	return char, hum, hrp
end

local function computeRestY(hum: Humanoid, hrp: BasePart): number
	local mattressTopY = origMattressCF.Position.Y + origMattressSize.Y * 0.5
	if luckState.InVipArena then
		local lobbyW = Workspace:FindFirstChild("LobbyWorld")
		local vipW = if lobbyW then lobbyW:FindFirstChild("VipArenaWorld") else nil
		local vipPad = if vipW then vipW:FindFirstChild("VipBounceBedPad") else nil
		if vipPad and vipPad:IsA("BasePart") then
			local vSize = (vipPad:GetAttribute("OrigSize") :: Vector3?) or vipPad.Size
			local vCF = (vipPad:GetAttribute("OrigCF") :: CFrame?) or vipPad.CFrame
			mattressTopY = vCF.Position.Y + vSize.Y * 0.5
		end
	end
	return mattressTopY + hum.HipHeight + hrp.Size.Y * 0.5
end

local function computeCharacterMass(char: Model): number
	local total = 0
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") and not desc.Massless then
			total += desc:GetMass()
		end
	end
	return math.max(total, 1)
end

local function restoreCharVisuals(): ()
	for part, origColor in pairs(savedCharColors) do
		if part.Parent then
			part.Color = origColor
		end
	end
	table.clear(savedCharColors)
	if charSmoke then
		charSmoke:Destroy()
		charSmoke = nil
	end
end

local function applyCharredVisuals(): ()
	local char, _, hrp = getCharacterParts()
	if not char or not hrp then
		return
	end
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart" then
			if savedCharColors[desc] == nil then
				savedCharColors[desc] = desc.Color
			end
			desc.Color = Color3.fromRGB(28, 25, 25)
		end
	end
	if not charSmoke then
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(45, 45, 45)
		smoke.Opacity = 0.65
		smoke.RiseVelocity = 10
		smoke.Size = 3
		smoke.Parent = hrp
		charSmoke = smoke
	end
end

local function cleanupRocketEmitter(): ()
	if rocketEmitter then
		rocketEmitter:Destroy()
		rocketEmitter = nil
	end
end

local function ensureRocketEmitter(hrp: BasePart): ParticleEmitter
	if rocketEmitter and rocketEmitter.Parent == hrp then
		return rocketEmitter
	end
	cleanupRocketEmitter()
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "RocketPillowFlame"
	emitter.Enabled = false
	emitter.Rate = 55
	emitter.Lifetime = NumberRange.new(0.25, 0.45)
	emitter.Speed = NumberRange.new(12, 22)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.SpreadAngle = Vector2.new(18, 18)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 130)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 115, 195)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 75, 255)),
	})
	emitter.LightEmission = 0.9
	emitter.Parent = hrp
	rocketEmitter = emitter
	return emitter
end

local function cleanupAntiGravity(): ()
	if antiGravForce then
		antiGravForce:Destroy()
		antiGravForce = nil
	end
	if antiGravAttachment then
		antiGravAttachment:Destroy()
		antiGravAttachment = nil
	end
end

local function setupAntiGravity(char: Model, hrp: BasePart): ()
	cleanupAntiGravity()

	local attachment = Instance.new("Attachment")
	attachment.Name = "BounceAntiGravAttachment"
	attachment.Parent = hrp

	local force = Instance.new("VectorForce")
	force.Name = "BounceAntiGravForce"
	force.Attachment0 = attachment
	force.ApplyAtCenterOfMass = true
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.Force = Vector3.new(0, computeCharacterMass(char) * Workspace.Gravity, 0)
	force.Parent = hrp

	antiGravAttachment = attachment
	antiGravForce = force
end

local function syncStatsToServer(forceSync: boolean): ()
	local now = os.clock()
	if not forceSync and (now - lastSyncTime) < 0.35 then
		return
	end
	if bestHeightMeters ~= lastSyncedBest or combo ~= lastSyncedCombo then
		lastSyncedBest = bestHeightMeters
		lastSyncedCombo = combo
		lastSyncTime = now
		updateStatsRemote:FireServer(bestHeightMeters, combo)
	end
end

local function updateAtmosphere(_altitudeMeters: number): ()
	-- Handled smoothly via VisualJuice (TweenService Atmosphere & Lighting presets)
end

-- =============================================================================
-- LEVEL-UP 3-CARD ROGUELIKE DRAFT
-- =============================================================================
local function applyUpgradeCard(card: UpgradeCardDef): ()
	cardStacks[card.Id] = (cardStacks[card.Id] or 0) + 1

	if card.Id == "TumpukKasur" then
		shields += 1
	elseif card.Id == "BakarKasur" then
		setBedFireEnabled(true)
	elseif card.Id == "BantalRoket" then
		rocketFuel = 1.0
		local char, _, hrp = getCharacterParts()
		if char then
			companions:SetRocketBackpack(char, true)
		end
		if hrp then
			ensureRocketEmitter(hrp)
		end
	elseif card.Id == "MimpiBuruk" then
		ui:SetNightmareMode(true)
	end

	-- Jam Weker: 5 seconds slow-motion after every Level Up!
	if (cardStacks.JamWeker or 0) > 0 then
		jamWekerTimer = 5.0
	end

	-- Secret Combo "KOMET": Bakar Kasur + Bantal Roket!
	if not kometComboUnlocked and (cardStacks.BakarKasur or 0) > 0 and (cardStacks.BantalRoket or 0) > 0 then
		kometComboUnlocked = true
		ui:ShowMilestoneBanner("☄️ KOMBO RAHASIA: KOMET AKTIF! (+50% POWER)", 100, Color3.fromRGB(255, 145, 70))
		ui:FlashScreen(Color3.fromRGB(255, 130, 55))
		audio:PlayMilestone()
	end

	audio:PlayCardPick()
	refreshHUDState()
end

local function finishDraftSelection(card: UpgradeCardDef): ()
	if not isPausedForDraft then
		return
	end
	applyUpgradeCard(card)
	isPausedForDraft = false
	table.clear(activeDraftCards)
	ui:HideCardDraft()
end

local function openNextDraft(): ()
	if isPausedForDraft or pendingLevelUps <= 0 or isGameOver then
		return
	end
	pendingLevelUps -= 1
	isPausedForDraft = true
	isHoldingRocket = false
	if rocketEmitter then
		rocketEmitter.Enabled = false
	end

	local function presentDraft(): ()
		activeDraftCards = UpgradeCards.RollRandom(3, cardStacks)
		ui:SetTimingVisible(false)
		ui:ShowCardDraft(
			runLevel,
			activeDraftCards,
			freeRerollsLeft > 0,
			function(pickedCard: UpgradeCardDef)
				finishDraftSelection(pickedCard)
			end,
			function()
				if freeRerollsLeft > 0 then
					freeRerollsLeft -= 1
					audio:PlayUIClick()
					presentDraft()
				end
			end
		)
	end

	presentDraft()
end

-- =============================================================================
-- START / STOP / GAME OVER FLOW
-- =============================================================================
local startBounce: () -> ()
local stopBounce: (skipSubmit: boolean?) -> ()

local function triggerGameOver(endingId: string, endingTitle: string, endingFlavor: string, isBurned: boolean): ()
	if isGameOver then
		return
	end
	isGameOver = true
	isBouncing = false
	isPausedForDraft = false
	isHoldingRocket = false
	pendingLevelUps = 0
	pendingGrade = nil
	elapsedInCycle = 0

	if rocketEmitter then
		rocketEmitter.Enabled = false
	end
	ui:HideCardDraft()
	ui:SetTimingVisible(false)
	ui:UpdateRocketFuel(false, 0, false)
	ui:SetAirStuntVisible(false)
	ui:UpdateGravity(false, 1.0, "", Color3.fromRGB(95, 205, 255), "NORMAL", false, 0)
	gravState.isHoldingSlamKey = false
	gravState.isHoldingSlamBtn = false
	gravState.isHoldingGlide = false
	gravState.slamArmed = false
	gravState.slamBonusRatio = 0

	if isBurned then
		applyCharredVisuals()
	end

	-- Server-validated conversion of Altitude + Score + SkyCoins into permanent Coins
	local earnedCoins = submitRunToServer(endingId)

	audio:PlayGameOver()

	local reviveFn: (() -> ())? = nil
	local function executeRevive(msg: string?, updatedProfile: any?): ()
		if not isGameOver or usedReviveThisRun then
			return
		end
		if updatedProfile then
			applyProfileFromServer(updatedProfile)
		end
		usedReviveThisRun = true
		restoreCharVisuals()
		isGameOver = false
		runLives = 2
		runSkyCoins = 0
		isBouncing = true
		elapsedInCycle = 0
		pendingGrade = nil
		flightDuration = BounceConfig.GetFlightDuration(currentApexMeters)
		setBouncingRemote:FireServer(true)
		ui:HideGameOver()
		ui:SetBounceButtonState(true)
		ui:FlashScreen(Color3.fromRGB(255, 165, 255))
		audio:PlayLevelUp()
		ui:ShowJudgment("PERFECT", tostring(msg or "💖 REVIVE BERHASIL!"), true)
		refreshHUDState()
	end

	if not usedReviveThisRun and runMaxAltitude >= BounceConfig.MONETIZATION.ReviveMinMeters then
		reviveFn = function()
			local ok, success, msg, updatedProfile = pcall(function()
				return requestMonetizationFunc:InvokeServer("Revive")
			end)
			if ok and success then
				executeRevive(tostring(msg or "💖 REVIVE BERHASIL!"), updatedProfile)
			elseif ok and type(msg) == "string" and string.find(msg, "Membuka jendela", 1, true) then
				audio:PlayUIClick()
			else
				audio:PlayShopError()
				ui:ShowJudgment("MISS", tostring(msg or "Revive dibatalkan."), false)
			end
		end
	end

	ui:ShowGameOver({
		EndingId = endingId,
		EndingTitle = endingTitle,
		EndingFlavor = endingFlavor,
		MaxAltitudeMeters = runMaxAltitude,
		TotalScore = runScore,
		CoinsEarned = earnedCoins,
	}, function()
		-- MAIN LAGI: startBounce resets everything atomically before unblocking RenderStepped
		restoreCharVisuals()
		startBounce()
	end, function()
		-- KELUAR: already submitted run in triggerGameOver, exit synchronously!
		restoreCharVisuals()
		stopBounce(true)
	end, reviveFn)
end

local function launchNextBounce(grade: JudgmentGrade, isCritical: boolean): ()
	rocketFuel = 1.0
	rocketExtraMeters = 0
	isHoldingRocket = false
	if rocketEmitter then
		rocketEmitter.Enabled = false
	end

	local highAltShake = math.clamp(math.log10(1 + currentApexMeters / 50) * 0.18, 0, 0.45)

	if grade == "PERFECT" then
		successfulBounces += 1
		runPerfectCount += 1
		perfectStreak += 1

		-- Kasur Kembar: PERFECT = +2 combo points; Ultra Perfect adds +1 extra!
		local comboAdd = if (cardStacks.KasurKembar or 0) > 0 then 2.0 else 1.0
		if pendingUltra then
			comboAdd += 1.0
		end
		combo += comboAdd
		if combo > runMaxCombo then
			runMaxCombo = combo
		end

		local isFever = (perfectStreak >= BounceConfig.FEVER_PERFECT_STREAK)
		ui:SetFeverMode(isFever)
		-- Earned Skill Flips: no free flips on early bounces! Only on ULTRA PERFECT, CRITICAL, or PERFECT at Combo >= 5!
		if pendingUltra or isCritical then
			currentFlipTurns = 2
			currentSpinYaw = 1
		elseif isFever then
			currentFlipTurns = 2
			currentSpinYaw = 1
		elseif combo >= 5 then
			currentFlipTurns = 1
			currentSpinYaw = 0
		else
			currentFlipTurns = 0
			currentSpinYaw = 0
		end

		-- Apply Gravity Slam Bonus Power if player slammed down into a PERFECT/GOOD landing!
		local slamApplied = false
		if gravState.slamArmed and gravState.slamBonusRatio > 0 then
			slamApplied = true
			rocketExtraMeters += currentApexMeters * gravState.slamBonusRatio
			gravState.slamArmed = false
			gravState.slamBonusRatio = 0
		end

		-- Exact GDD Polynomial Height Formula!
		currentApexMeters = recomputeApexFromGDD()
		cameraPunch = if pendingUltra or isCritical or slamApplied then 1.45 else 1.0
		if ui:IsCameraShakeEnabled() then
			juice:AddShake(math.min(1.0, 0.35 + highAltShake + (if pendingUltra or isCritical or slamApplied then 0.38 else 0)))
		end
		if pendingUltra or isCritical or slamApplied then
			ui:FlashScreen(if slamApplied then Color3.fromRGB(115, 240, 255) else Color3.fromRGB(255, 232, 110))
		end
		if slamApplied then
			ui:ShowJudgment("PERFECT", "⚡ GRAVITY SLAM BOOST! ⚡", true)
		end
		juice:BurstFoot(
			if pendingUltra or isCritical then 38 else 22,
			if pendingUltra or isCritical or isFever or kometComboUnlocked or (cardStacks.HokiBintang or 0) > 0 then "Rainbow"
			elseif (cardStacks.BakarKasur or 0) > 0 then "Fire"
			else "Combo"
		)
		playBedSquash(if pendingUltra or isCritical then 1.3 else 1.0, true)

		local critMult = (if isCritical then 5 else 1) * (if pendingUltra then 1.5 else 1)
		local scoreGain = math.floor((BounceConfig.SCORE_PERFECT_BASE + combo * 25) * getScoreMultiplier() * critMult + 0.5)
		runScore += scoreGain
		grantXP(BounceConfig.XP_PERFECT_BASE)
	elseif grade == "GOOD" then
		successfulBounces += 1
		perfectStreak = 0
		ui:SetFeverMode(false)

		-- GDD: GOOD = +0.5 combo (or 0 with Kasur Kembar!)
		local comboAdd = if (cardStacks.KasurKembar or 0) > 0 then 0 else 0.5
		combo += comboAdd
		if combo > runMaxCombo then
			runMaxCombo = combo
		end
		currentFlipTurns = 0
		currentSpinYaw = 0

		local slamGoodApplied = false
		if gravState.slamArmed and gravState.slamBonusRatio > 0 then
			slamGoodApplied = true
			rocketExtraMeters += currentApexMeters * (gravState.slamBonusRatio * 0.65)
			gravState.slamArmed = false
			gravState.slamBonusRatio = 0
		end

		currentApexMeters = recomputeApexFromGDD()
		cameraPunch = if isCritical or slamGoodApplied then 0.9 else 0.45
		if slamGoodApplied then
			ui:FlashScreen(Color3.fromRGB(115, 240, 255))
			ui:ShowJudgment("GOOD", "⚡ GRAVITY SLAM! +BONUS POWER!", true)
		end
		if ui:IsCameraShakeEnabled() then
			juice:AddShake(0.16 + highAltShake * 0.7)
		end
		juice:BurstFoot(if isCritical then 28 else 12, if isCritical then "Rainbow" else "Normal")
		playBedSquash(0.6, isCritical)

		local critMult = if isCritical then 5 else 1
		local scoreGain = math.floor((BounceConfig.SCORE_GOOD_BASE + combo * 12) * getScoreMultiplier() * critMult + 0.5)
		runScore += scoreGain
		grantXP(BounceConfig.XP_GOOD_BASE)
	elseif grade == "SHIELDED" then
		gravState.slamArmed = false
		gravState.slamBonusRatio = 0
		currentFlipTurns = 0
		currentSpinYaw = 0
		cameraPunch = 0.55
		playBedSquash(0.7, false)
	else
		gravState.slamArmed = false
		gravState.slamBonusRatio = 0
		currentFlipTurns = 0
		currentSpinYaw = 0
		perfectStreak = 0
		ui:SetFeverMode(false)
		if (cardStacks.BakarKasur or 0) > 0 then
			playBedSquash(0.8, false)
			triggerGameOver(
				"AyamPanggang",
				"Ending: Ayam Panggang!",
				"Gosong gara-gara Bakar Kasur! Pakai Tumpuk Kasur biar bisa nahan 1x MISS.",
				true
			)
			return
		end

		runLives -= 1
		combo = 0
		currentApexMeters = recomputeApexFromGDD()
		cameraPunch = 0
		if ui:IsCameraShakeEnabled() then
			juice:AddShake(0.62)
		end
		ui:PlayLoseLifeAnimation(runLives, BounceConfig.STARTING_LIVES)
		playBedSquash(0.3, false)

		if runLives <= 0 then
			refreshHUDState()
			if successfulBounces == 0 then
				triggerGameOver(
					"MagerTidurLagi",
					"Ending: Mager Tidur Lagi!",
					"3x lompatan pertama meleset semua... mending tarik selimut & tidur lagi deh.",
					false
				)
			elseif runMaxAltitude >= 10000 then
				triggerGameOver(
					"TetanggaAlien",
					"Ending: Tetangga Alien!",
					"Keren sudah tembus 10.000m Luar Angkasa! Coba Rebirth 'Tidur Lagi' di Toko Kasur!",
					false
				)
			else
				triggerGameOver(
					"NabrakJadwalPenerbangan",
					"Ending: Nabrak Jadwal Penerbangan!",
					"Nyawa habis di tengah langit! Kumpulkan koin & upgrade kasurmu di Toko.",
					false
				)
			end
			return
		end
	end

	playBounceAudio(grade, math.floor(combo), isCritical)
	ui:UpdateCombo(math.floor(combo))
	refreshHUDState()
	syncStatsToServer(true)

	flightDuration = computeFlightDuration(currentApexMeters)
	elapsedInCycle = 0
	pendingGrade = nil
	pendingCritical = false
	pendingUltra = false
	airStuntAvailable = false
	airStuntUsedThisBounce = false
	ui:SetAirStuntVisible(false)
	ui:SetTimingVisible(false)
	updateMissionProgress()
end

stopBounce = function(skipSubmit: boolean?): ()
	local wasRunning = isBouncing
	local wasGameOver = isGameOver

	-- Immediately halt all bounce & game-over loops FIRST (zero race condition!)
	isBouncing = false
	isGameOver = false
	isPausedForDraft = false
	isHoldingRocket = false
	pendingLevelUps = 0
	pendingGrade = nil
	pendingCritical = false
	pendingUltra = false
	elapsedInCycle = 0
	currentHeightMeters = 0
	combo = 0
	shields = 0
	table.clear(cardStacks)
	gravState.lastZoneMin = -1
	gravState.zeroGTimer = 0
	gravState.isHoldingSlamKey = false
	gravState.isHoldingSlamBtn = false
	gravState.isHoldingGlide = false
	gravState.slamArmed = false
	gravState.slamBonusRatio = 0

	-- Convert run progress to Coins asynchronously when stopping manually
	if not skipSubmit and wasRunning and not wasGameOver and (runMaxAltitude > 0 or runScore > 0 or runSkyCoins > 0) then
		local snapAlt = runMaxAltitude
		local snapCombo = runMaxCombo
		local snapSky = runSkyCoins
		local snapPerf = runPerfectCount
		local snapFire = bakarKasurSurviveSec
		local snapVip = luckState.InVipArena
		task.spawn(function()
			local ok, coinsAwarded, updatedProfile = pcall(function()
				return finishRunFunc:InvokeServer(snapAlt, snapCombo, snapSky, nil, snapPerf, snapFire, snapVip)
			end)
			if ok then
				applyProfileFromServer(updatedProfile)
				if typeof(coinsAwarded) == "number" and coinsAwarded > 0 then
					ui:ShowMilestoneBanner("RUN SELESAI! KOIN DISIMPAN", coinsAwarded, Color3.fromRGB(255, 220, 85))
				end
			end
		end)
	end

	setBedFireEnabled(false)
	applyBedVisuals(getEquippedBed())
	restoreCharVisuals()
	cleanupRocketEmitter()
	companions:SetRocketBackpack(localPlayer.Character, false)

	ui:HideCardDraft()
	ui:HideGameOver()
	ui:SetTimingVisible(false)
	ui:SetAirStuntVisible(false)
	ui:SetGravityWarning(false)
	ui:UpdateGravity(false, 1.0, "", Color3.fromRGB(95, 205, 255), "NORMAL", false, 0)
	gravState.lastZoneMin = -1
	gravState.zeroGTimer = 0
	gravState.isHoldingSlamKey = false
	gravState.isHoldingSlamBtn = false
	gravState.isHoldingGlide = false
	gravState.slamArmed = false
	gravState.slamBonusRatio = 0
	ui:SetNightmareMode(false)
	ui:SetTimingNeedleHidden(false)
	ui:UpdateRocketFuel(false, 0, false)
	ui:UpdateWindLines(0, 0, true)
	if luckState.RetentionUI then
		luckState.RetentionUI:SetVisible(true)
	end
	ui:SetBounceButtonState(false)
	ui:UpdateCombo(0)
	refreshHUDState()
	juice:ResetToDaytime()

	local zone = BounceConfig.GetZoneForMeters(0)
	ui:UpdateAltitude(0, bestHeightMeters, zone.Name, zone.AccentColor)

	cleanupAntiGravity()
	setBouncingRemote:FireServer(false)
	syncStatsToServer(true)

	local _, hum, hrp = getCharacterParts()
	if hum and hrp then
		companions:UpdateAlarmCompanion(0, hrp, 0, false)
		hrp.Anchored = false
		hum.PlatformStand = false
		hum.AutoRotate = true
		hum.WalkSpeed = 16
		hum.JumpPower = 50
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		-- Only snap back onto the active BounceBed if exiting an actual bounce run (never hijack Lobby spawn!)
		if wasRunning or wasGameOver then
			local restY = computeRestY(hum, hrp)
			local activeArenaPos = if luckState.InVipArena then BounceConfig.VIP_ARENA_CENTER else origMattressCF.Position
			hrp.CFrame = CFrame.new(activeArenaPos.X, restY + 0.5, activeArenaPos.Z)
		end
	end

	-- Explicitly restore default Roblox follow camera to the player's Humanoid!
	localPlayer.CameraMaxZoomDistance = 24
	localPlayer.CameraMinZoomDistance = 4
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		if hum then
			camera.CameraSubject = hum
		end
	end

	Lighting.ClockTime = defaultClockTime
end

startBounce = function(): ()
	local char, hum, hrp = getCharacterParts()
	if not char or not hum or not hrp then
		return
	end

	table.clear(cardStacks)
	gravState.lastZoneMin = -1
	gravState.zeroGTimer = 0
	gravState.isHoldingSlamKey = false
	gravState.isHoldingSlamBtn = false
	gravState.isHoldingGlide = false
	gravState.slamArmed = false
	gravState.slamBonusRatio = 0
	setBedFireEnabled(false)
	applyBedVisuals(getEquippedBed())
	restoreCharVisuals()
	cleanupRocketEmitter()
	companions:SetRocketBackpack(localPlayer.Character, false)

	shields = 0
	runLives = BounceConfig.STARTING_LIVES
	runLevel = 1
	runXP = 0
	runScore = 0
	runSkyCoins = 0
	runMaxAltitude = 0
	runMaxCombo = 0
	perfectStreak = 0
	successfulBounces = 0
	runPerfectCount = 0
	freeRerollsLeft = 1
	kometComboUnlocked = false
	roofShattered = false
	jamWekerTimer = 0
	bakarKasurSurviveSec = 0
	rocketExtraMeters = 0
	pendingLevelUps = 0
	pendingUltra = false
	airStuntAvailable = false
	airStuntUsedThisBounce = false
	isPausedForDraft = false
	isGameOver = false
	rocketFuel = 1.0
	isHoldingRocket = false
	nextMilestoneIndex = 1
	trueEndingTriggered = false
	alienEndingTriggered = false
	ui:SetNightmareMode(false)
	ui:SetTimingNeedleHidden(false)

	-- Restore Breakable Roofs (Normal Bedroom Roof & VIP Palace Starlight Skylight) for the fresh "Atap Jebol!" moment
	local launchpad = Workspace:FindFirstChild("LaunchpadWorld")
	if launchpad then
		local roof = launchpad:FindFirstChild("BreakableRoof")
		if roof and roof:IsA("BasePart") then
			roof.Transparency = 0.25
		end
	end
	local lobbyW = Workspace:FindFirstChild("LobbyWorld")
	local vipW = if lobbyW then lobbyW:FindFirstChild("VipArenaWorld") else nil
	local vipRoof = if vipW then vipW:FindFirstChild("VipBreakableRoof") else nil
	if vipRoof and vipRoof:IsA("BasePart") then
		vipRoof.Transparency = 0.35
	end
	-- Sync active arena automatically from player's current proximity so VIP Arena NEVER drops back to Normal Arena!
	if (hrp.Position - BounceConfig.VIP_ARENA_CENTER).Magnitude < 75 then
		luckState.InVipArena = true
		skyWorld:SetArenaCenter(BounceConfig.VIP_ARENA_CENTER)
	elseif (hrp.Position - origMattressCF.Position).Magnitude < 75 then
		luckState.InVipArena = false
		skyWorld:SetArenaCenter(origMattressCF.Position)
	end
	juice:ResetToDaytime()
	juice:AttachToCharacter(hrp)

	isBouncing = true
	currentApexMeters = getBaseHeightMeters()
	currentHeightMeters = 0
	combo = 0
	runPerfectCount = 0
	usedReviveThisRun = false
	activeObstacleIdx = nil
	activeObstacleLabel = nil
	-- First bounce is extra floaty (1.85s) so player has plenty of time to get ready after clicking START
	flightDuration = math.max(computeFlightDuration(currentApexMeters), 1.85)
	elapsedInCycle = 0
	startTimeClock = os.clock()
	currentFlipTurns = 0
	currentSpinYaw = 0
	pendingGrade = nil
	pendingCritical = false
	cameraPunch = 0.3
	ui:SetFeverMode(false)

	skyWorld:ResetRun()

	hum.PlatformStand = true
	hum.AutoRotate = false
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	-- Anchor HRP during purely kinematic flight so gravity / lag spikes can NEVER pull or drop the player!
	hrp.Anchored = true

	setupAntiGravity(char, hrp)

	local restY = computeRestY(hum, hrp)
	local activeArenaPos = if luckState.InVipArena then BounceConfig.VIP_ARENA_CENTER else origMattressCF.Position
	hrp.CFrame = CFrame.new(activeArenaPos.X, restY, activeArenaPos.Z)

	ui:HideGameOver()
	ui:HideCardDraft()
	ui:SetBounceButtonState(true)
	ui:UpdateCombo(0)
	ui:SetTimingVisible(false)
	ui:UpdateRocketFuel(false, 1.0, false)
	refreshHUDState()

	setBouncingRemote:FireServer(true)
	playBedSquash(0.55, false)
	audio:PlayBounce("GOOD", 0, false)
	if luckState.RetentionUI then
		luckState.RetentionUI:SetVisible(false)
		luckState.RetentionUI:NotifyTutorialEvent("Bounced")
	end
end

ui:OnToggleBounce(function()
	if isGameOver then
		stopBounce(true)
	elseif isBouncing then
		stopBounce(false)
	else
		startBounce()
	end
end)

-- =============================================================================
-- 1-BUTTON INPUT HANDLER (TIMING TAP + ROCKET PILLOW HOLD + 1/2/3 DRAFT)
-- =============================================================================
local function resolveMissOrShield(missSubtitle: string): (JudgmentGrade, string)
	if shields > 0 then
		shields -= 1
		refreshHUDState()
		return "SHIELDED", "TAMENG MENAHAN MISS!"
	end
	return "MISS", missSubtitle
end

local function rollCritical(): boolean
	local hokiStacks = cardStacks.HokiBintang or 0
	if hokiStacks <= 0 then
		return false
	end
	local chance = math.min(0.95, hokiStacks * 0.15)
	return rng:NextNumber() < chance
end

local function isBounceInputType(input: InputObject): boolean
	return input.KeyCode == Enum.KeyCode.Space
		or input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function handleBouncePress(): ()
	if not isBouncing or isPausedForDraft or isGameOver then
		return
	end
	if (os.clock() - startTimeClock) < 0.35 then
		return
	end

	local u = elapsedInCycle / flightDuration
	local timeToLand = flightDuration - elapsedInCycle

	-- Interactive Mid-Air AIR STUNT tap!
	if airStuntAvailable and not airStuntUsedThisBounce then
		airStuntUsedThisBounce = true
		airStuntAvailable = false
		ui:SetAirStuntVisible(false)
		currentFlipTurns += 1
		currentSpinYaw += 1
		runScore += math.floor(180 * getScoreMultiplier())
		grantRunSkyCoins(12)
		grantXP(14)
		cameraPunch = 0.7
		juice:AddShake(0.28)
		juice:BurstFoot(24, "Rainbow")
		ui:FlashScreen(Color3.fromRGB(130, 235, 255))
		audio:PlayAirStunt()
		ui:ShowJudgment("PERFECT", "⚡ AIR STUNT! +180 SKOR & +12 C", true)
		refreshHUDState()
		updateMissionProgress()
		return
	end

	-- Interactive Sky Obstacle Bounce! Tap when passing a Balloon / Plane / Satellite / UFO!
	if activeObstacleIdx ~= nil and u > 0.14 and u < 0.80 then
		skyWorld:ConsumeObstacleBounce(activeObstacleIdx)
		local hitName = activeObstacleLabel or "RINTANGAN LANGIT"
		activeObstacleIdx = nil
		activeObstacleLabel = nil
		ui:SetAirStuntVisible(false)

		combo += 1.5
		if combo > runMaxCombo then
			runMaxCombo = combo
		end
		currentApexMeters = recomputeApexFromGDD()
		runScore += math.floor(250 * getScoreMultiplier())
		local bonusCoins = grantRunSkyCoins(45)
		cameraPunch = 0.85
		ui:FlashScreen(Color3.fromRGB(130, 240, 255))
		juice:BurstFoot(28, "Combo")
		audio:PlayAirStunt()
		ui:ShowJudgment("PERFECT", string.format("⚡ PANTUL DI %s! +1.5 COMBO & +%d C!", hitName, bonusCoins), true)
		refreshHUDState()
		return
	end

	-- If player owns Bantal Roket and presses while in mid-air before timing window: activate rocket thrust!
	if (cardStacks.BantalRoket or 0) > 0 and u > 0.04 and u < BounceConfig.TIMING_WINDOW_SHOW_START and rocketFuel > 0 then
		isHoldingRocket = true
		return
	end

	if pendingGrade ~= nil then
		return
	end

	if u < BounceConfig.TIMING_WINDOW_SHOW_START or timeToLand > BounceConfig.TIMING_ACTIVE_LEAD_SEC then
		return
	end

	local pScale = getPerfectWindowScale()
	-- WYSIWYG latency forgiveness: compare live timeToLand AND the last visually rendered needle time!
	local bestDelta = if math.abs(lastRenderedTimeToLand) < math.abs(timeToLand)
		then lastRenderedTimeToLand
		else timeToLand
	local absDelta = math.abs(bestDelta)
	local grade: JudgmentGrade
	local subtitle: string
	local isCrit = false
	local isUltra = false

	local perfWin = BounceConfig.PERFECT_WINDOW_SEC * pScale
	if absDelta <= (perfWin * 0.34) then
		grade = "PERFECT"
		isUltra = true
		isCrit = rollCritical()
		subtitle = if isCrit then "★ ULTRA CRIT!! SKOR x7.5 ★" else "★ ULTRA PERFECT! +2 COMBO ★"
	elseif absDelta <= perfWin then
		grade = "PERFECT"
		isCrit = rollCritical()
		local comboLabel = if (cardStacks.KasurKembar or 0) > 0 then "+2 COMBO" else "+1 COMBO"
		subtitle = if isCrit then string.format("SKOR x5! (%s)", comboLabel) else comboLabel
	elseif absDelta <= BounceConfig.GOOD_WINDOW_SEC then
		grade = "GOOD"
		isCrit = rollCritical()
		local goodLabel = if (cardStacks.KasurKembar or 0) > 0 then "0 COMBO (KEMBAR)" else "+0.5 COMBO"
		subtitle = if isCrit then string.format("SKOR x5! (%s)", goodLabel) else goodLabel
	else
		grade, subtitle = resolveMissOrShield("TERLALU CEPAT!")
	end

	pendingGrade = grade
	pendingCritical = isCrit
	pendingUltra = isUltra
	ui:ShowJudgment(grade, subtitle, isCrit or isUltra)

	-- Instant snappy launch on PERFECT / GOOD (zero perceived lag!)
	if grade == "PERFECT" or grade == "GOOD" or timeToLand <= 0 then
		launchNextBounce(grade, isCrit)
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if isPausedForDraft then
		if input.KeyCode == Enum.KeyCode.One and activeDraftCards[1] then
			finishDraftSelection(activeDraftCards[1])
		elseif input.KeyCode == Enum.KeyCode.Two and activeDraftCards[2] then
			finishDraftSelection(activeDraftCards[2])
		elseif input.KeyCode == Enum.KeyCode.Three and activeDraftCards[3] then
			finishDraftSelection(activeDraftCards[3])
		end
		return
	end

	if gameProcessed or ui:IsModalOpen() then
		return
	end

	-- Instant-Start with SPACE when standing near EITHER Normal BounceBed OR VIP Sultan Bed!
	if not isBouncing and not isGameOver and input.KeyCode == Enum.KeyCode.Space then
		local _, _, hrp = getCharacterParts()
		if hrp then
			local distNormal = (hrp.Position - origMattressCF.Position).Magnitude
			local distVip = (hrp.Position - BounceConfig.VIP_ARENA_CENTER).Magnitude
			if distVip <= 22 then
				luckState.InVipArena = true
				skyWorld:SetArenaCenter(BounceConfig.VIP_ARENA_CENTER)
				startBounce()
				return
			elseif distNormal <= 18 then
				luckState.InVipArena = false
				skyWorld:SetArenaCenter(origMattressCF.Position)
				startBounce()
				return
			end
		end
	end

	if input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		if isBouncing and not isGameOver then
			gravState.isHoldingSlamKey = true
		end
		return
	end

	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.W then
		if isBouncing and not isGameOver and getEquippedWing().HasWings then
			gravState.isHoldingGlide = true
		end
		return
	end

	if isBounceInputType(input) then
		handleBouncePress()
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		gravState.isHoldingSlamKey = false
	elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.W then
		gravState.isHoldingGlide = false
	end
	if isBounceInputType(input) then
		isHoldingRocket = false
	end
end)

local function bindCharacterDeath(character: Model): ()
	local hum = character:WaitForChild("Humanoid", 10)
	if hum and hum:IsA("Humanoid") then
		hum.Died:Connect(function()
			stopBounce(true)
		end)
	end
end

if localPlayer.Character then
	task.spawn(bindCharacterDeath, localPlayer.Character)
end

local function equipCharacterGearVisuals(character: Model?): ()
	if not character or not character.Parent then
		return
	end
	local wing = getEquippedWing()
	local shoe = getEquippedShoe()
	companions:SetPlayerWings(character, wing.HasWings, wing.WingColor, wing.WingMaterial, wing.Id)
	companions:SetPlayerShoes(character, shoe.Id, shoe.AccentColor)
end

localPlayer.CharacterAdded:Connect(function(character: Model)
	stopBounce(true)
	bindCharacterDeath(character)
	task.delay(0.25, function()
		equipCharacterGearVisuals(character)
	end)
	task.delay(1.1, function()
		equipCharacterGearVisuals(character)
	end)
end)

localPlayer.CharacterAppearanceLoaded:Connect(function(character: Model)
	equipCharacterGearVisuals(character)
end)

-- =============================================================================
-- 3D WALKABLE LOBBY INTERACTIONS (Toko Kasur, Toko Sepatu, Toko Sayap, Rebirth)
-- =============================================================================
task.spawn(function()
	local lobbyWorld = Workspace:WaitForChild("LobbyWorld", 15)
	if not lobbyWorld then
		return
	end
	local shopPads = lobbyWorld:WaitForChild("ShopPads", 10)
	if not shopPads then
		return
	end

	local lastPadTrigger = 0

	local function openPadTab(pad: Instance): ()
		if isBouncing or isGameOver or ui:IsModalOpen() then
			return
		end
		local now = os.clock()
		if (now - lastPadTrigger) < 1.2 then
			return
		end
		lastPadTrigger = now

		local tabAttr = pad:GetAttribute("ShopTab")
		local tab: BounceUI.ShopCategory = "Bed"
		if tabAttr == "Shoe" then
			tab = "Shoe"
		elseif tabAttr == "Wing" then
			tab = "Wing"
		elseif tabAttr == "Rebirth" then
			tab = "Rebirth"
		end
		ui:OpenShopTab(tab)
	end

	-- Optional legacy 3D Gacha Arcade wiring (only activates if stand exists in Lobby)
	task.spawn(function()
		local gachaStand = lobbyWorld:FindFirstChild("GachaSultanStand")
		if not gachaStand then
			return
		end
		local gBody = gachaStand:FindFirstChild("GachaMachineBody")
		local gPrompt = if gBody then gBody:FindFirstChild("GachaPrompt") else nil
		if gPrompt and gPrompt:IsA("ProximityPrompt") then
			gPrompt.Triggered:Connect(function()
				if not isBouncing and not isGameOver then
					ui:OpenGachaModal()
				end
			end)
		end
		local wheel = gachaStand:FindFirstChild("GachaSpinWheel")
		if wheel and wheel:IsA("BasePart") then
			local baseCF = wheel.CFrame
			local ang = 0
			RunService.Heartbeat:Connect(function(dt: number)
				if wheel.Parent then
					ang += dt * 1.4
					wheel.CFrame = baseCF * CFrame.Angles(ang, 0, 0)
				end
			end)
		end
	end)

	for _, pad in ipairs(shopPads:GetChildren()) do
		if pad:IsA("BasePart") then
			local prompt = pad:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Triggered:Connect(function()
					openPadTab(pad)
				end)
			end

			pad.Touched:Connect(function(hit: BasePart)
				local char = localPlayer.Character
				if char and hit:IsDescendantOf(char) then
					openPadTab(pad)
				end
			end)
		end
	end

	-- Wire Teleport Portals (Lobby Plaza <-> Bounce Arena!)
	local portalsFolder = lobbyWorld:FindFirstChild("TeleportPortals")
	if portalsFolder then
		local lastTeleportTime = 0
		local function usePortal(pad: BasePart): ()
			if isBouncing or isGameOver then
				return
			end
			local now = os.clock()
			if (now - lastTeleportTime) < 1.4 then
				return
			end
			local char, _, hrp = getCharacterParts()
			if not char or not hrp then
				return
			end
			local dx = pad:GetAttribute("DestX")
			local dy = pad:GetAttribute("DestY")
			local dz = pad:GetAttribute("DestZ")
			if pad:GetAttribute("RequireVipArena") == true and not luckState.HasVipArena then
				lastTeleportTime = now
				local ok, success, msg, updatedProfile = pcall(function()
					return requestMonetizationFunc:InvokeServer("VipArena")
				end)
				if ok and type(updatedProfile) == "table" then
					applyProfileFromServer(updatedProfile)
				end
				if ok and success then
					audio:PlayLevelUp()
					ui:ShowJudgment("PERFECT", tostring(msg or "💎 ARENA SULTAN VIP TERBUKA!"), true)
				else
					audio:PlayUIClick()
					ui:ShowJudgment("GOOD", tostring(msg or "💎 Butuh Pass Arena VIP (R$ 299)!"), false)
					return
				end
			end
			if typeof(dx) == "number" and typeof(dy) == "number" and typeof(dz) == "number" then
				lastTeleportTime = now
				local destPos = Vector3.new(dx, dy, dz)
				local goingVip = (destPos - BounceConfig.VIP_ARENA_CENTER).Magnitude < 90
				luckState.InVipArena = goingVip
				skyWorld:SetArenaCenter(if goingVip then BounceConfig.VIP_ARENA_CENTER else origMattressCF.Position)
				refreshHUDState()
				ui:SetShopVisible(false)
				ui:FlashScreen(if goingVip then Color3.fromRGB(255, 206, 52) else Color3.fromRGB(120, 235, 255))
				audio:PlayAirStunt()
				char:PivotTo(CFrame.new(dx, dy + 1.5, dz))
				if goingVip then
					ui:ShowJudgment("PERFECT", "💎 SELAMAT DATANG DI ARENA SULTAN VIP! (KOIN x3 • POWER x1.5)", true)
				end
			end
		end

		for _, pad in ipairs(portalsFolder:GetChildren()) do
			if pad:IsA("BasePart") then
				local prompt = pad:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					prompt.Triggered:Connect(function()
						usePortal(pad)
					end)
				end
				pad.Touched:Connect(function(hit: BasePart)
					local char = localPlayer.Character
					if char and hit:IsDescendantOf(char) then
						usePortal(pad)
					end
				end)
			end
		end
	end

	-- Animate all 3D Shop Displays in the Lobby (bouncing bed, spinning shoe, flapping wings, rotating portal!)
	local displaysFolder = lobbyWorld:FindFirstChild("ShopDisplays")
	if displaysFolder then
		type AnimDisplay = {
			Model: Model,
			BaseCF: CFrame,
			DisplayType: string,
		}
		local animList: { AnimDisplay } = {}
		for _, m in ipairs(displaysFolder:GetChildren()) do
			if m:IsA("Model") and m.PrimaryPart then
				table.insert(animList, {
					Model = m,
					BaseCF = m.PrimaryPart.CFrame,
					DisplayType = tostring(m:GetAttribute("DisplayType") or ""),
				})
			end
		end

		local vipWorldFolder = lobbyWorld:FindFirstChild("VipArenaWorld")
		local vipDiamond = if vipWorldFolder then vipWorldFolder:FindFirstChild("VipSultanDiamond") else nil
		local vipDiamondBase = if vipDiamond and vipDiamond:IsA("BasePart") then vipDiamond.Position else nil
		local vipHoloGlobe = if vipWorldFolder then vipWorldFolder:FindFirstChild("VipHoloGalaxyGlobe") else nil
		local vipHoloRing = if vipWorldFolder then vipWorldFolder:FindFirstChild("VipHoloRing") else nil
		local vipHoloBase = if vipHoloGlobe and vipHoloGlobe:IsA("BasePart") then vipHoloGlobe.Position else nil

		local animTime = 0
		RunService.RenderStepped:Connect(function(dt: number)
			if isBouncing then
				return
			end
			animTime += dt
			if vipDiamond and vipDiamond:IsA("BasePart") and vipDiamondBase then
				vipDiamond.CFrame = CFrame.new(vipDiamondBase + Vector3.new(0, math.sin(animTime * 2.4) * 0.55, 0))
					* CFrame.Angles(math.rad(45), animTime * 1.4, math.rad(45))
			end
			if vipHoloGlobe and vipHoloGlobe:IsA("BasePart") and vipHoloBase then
				local hBob = math.sin(animTime * 2.0) * 0.4
				vipHoloGlobe.CFrame = CFrame.new(vipHoloBase + Vector3.new(0, hBob, 0)) * CFrame.Angles(0, animTime * 0.8, 0)
				if vipHoloRing and vipHoloRing:IsA("BasePart") then
					vipHoloRing.CFrame = CFrame.new(vipHoloBase + Vector3.new(0, hBob, 0))
						* CFrame.Angles(math.rad(20), animTime * 1.6, math.rad(72) + math.sin(animTime * 1.3) * 0.25)
				end
			end
			for _, item in ipairs(animList) do
				if item.Model.Parent then
					if item.DisplayType == "Bed" then
						-- Bouncing & gently rotating mini springbed!
						local bounceY = math.abs(math.sin(animTime * 3.2)) * 1.15
						item.Model:PivotTo(item.BaseCF * CFrame.new(0, bounceY, 0) * CFrame.Angles(0, animTime * 0.9, 0))
					elseif item.DisplayType == "Shoe" then
						-- Hovering & spinning 360° sneaker!
						local bob = math.sin(animTime * 2.8) * 0.65
						item.Model:PivotTo(item.BaseCF * CFrame.new(0, bob, 0) * CFrame.Angles(math.rad(12), animTime * 1.6, 0))
					elseif item.DisplayType == "Wing" then
						-- Floating & gently bobbing glowing wings!
						local bob = math.sin(animTime * 3.5) * 0.75
						item.Model:PivotTo(item.BaseCF * CFrame.new(0, bob, 0) * CFrame.Angles(0, math.sin(animTime * 1.2) * 0.35, 0))
					else
						-- Spinning cosmic rebirth portal!
						item.Model:PivotTo(item.BaseCF * CFrame.Angles(animTime * 0.7, animTime * 1.4, 0))
					end
				end
			end
		end)
	end
end)

-- =============================================================================
-- MAIN FRAME LOOP (60/120 FPS KINEMATIC BOUNCE + ROCKET + XP DRAFT + CAMERA)
-- =============================================================================
RunService.RenderStepped:Connect(function(dt: number)
	-- Never advance jump physics while Roblox is paused (eliminates sudden teleport/drop back to bed!)
	if localPlayer.GameplayPaused then
		return
	end
	local safeDt = math.min(dt, 1 / 30)
	local isFeverNow = isBouncing and (perfectStreak >= BounceConfig.FEVER_PERFECT_STREAK)
	audio:SetDucked(isPausedForDraft or isGameOver or ui:IsModalOpen())

	if not isBouncing then
		audio:Update(safeDt, false, 0, false, false)
		if not isGameOver then
			local _, _, hrp = getCharacterParts()
			if hrp then
				local distVip = (hrp.Position - BounceConfig.VIP_ARENA_CENTER).Magnitude
				local distNorm = (hrp.Position - origMattressCF.Position).Magnitude
				if distVip < 65 and not luckState.InVipArena then
					luckState.InVipArena = true
					skyWorld:SetArenaCenter(BounceConfig.VIP_ARENA_CENTER)
				elseif distNorm < 65 and luckState.InVipArena then
					luckState.InVipArena = false
					skyWorld:SetArenaCenter(origMattressCF.Position)
				end
				local distToBed = if luckState.InVipArena then distVip else distNorm
				ui:SetNearBedPrompt(distToBed <= 22)
				companions:UpdateActivePet(safeDt, hrp)
			end
		end
		return
	end
	if isGameOver then
		audio:Update(safeDt, false, 0, false, false)
		return
	end

	local _, hum, hrp = getCharacterParts()
	if not hum or not hrp then
		stopBounce()
		return
	end
	companions:UpdateActivePet(safeDt, hrp)

	-- Freeze/pause mid-air cleanly during Level-Up 3-Card Draft
	if not isPausedForDraft then
		if jamWekerTimer > 0 then
			jamWekerTimer = math.max(0, jamWekerTimer - safeDt)
		end
		if gravState.zeroGTimer > 0 then
			gravState.zeroGTimer = math.max(0, gravState.zeroGTimer - safeDt)
		end
		-- AAA Arcade 70ms Hit-Stop Micro-Freeze on Roof Shatter & Sky Boss Smash!
		if luckState.HitStopTimer > 0 then
			luckState.HitStopTimer = math.max(0, luckState.HitStopTimer - safeDt)
			return
		end
		if (cardStacks.BakarKasur or 0) > 0 then
			bakarKasurSurviveSec += safeDt
		end

		-- Dynamic Altitude Gravity + Interactive Gravity Slam (S/Shift) + Anti-Grav Wing Glide (Q/W)!
		local curU = elapsedInCycle / flightDuration
		local gZone = BounceConfig.GetGravityForMeters(currentHeightMeters)
		local effG = if gravState.zeroGTimer > 0 then 0.10 else gZone.GravityG
		local stepDt = safeDt

		-- Low-gravity zones genuinely stretch graceful apex hangtime & slow high-altitude drift!
		if curU >= 0.30 and curU <= 0.78 then
			local lowGFactor = math.clamp(0.68 + 0.32 * effG, 0.70, 1.0)
			stepDt *= lowGFactor
		end

		-- Balon Ulang Tahun slows down descent (u >= 0.5) so player gets breathing room!
		local balonStacks = cardStacks.BalonUlangTahun or 0
		if balonStacks > 0 and curU >= 0.50 then
			stepDt *= (0.78 ^ balonStacks)
		end

		-- Interactive GRAVITY SLAM (2.65x Fast-Drop + Bonus Power on Landing!)
		local wantsSlam = (gravState.isHoldingSlamKey or gravState.isHoldingSlamBtn) and curU >= 0.48 and curU < 0.96 and currentApexMeters >= 18
		local wantsGlide = (not wantsSlam) and gravState.isHoldingGlide and getEquippedWing().HasWings and curU >= 0.45 and (flightDuration - elapsedInCycle) > 0.55
		if wantsSlam then
			stepDt *= BounceConfig.GRAVITY_SLAM_SPEED_MULT
			gravState.slamArmed = true
			gravState.slamBonusRatio = gZone.SlamBonus
		elseif wantsGlide then
			stepDt *= BounceConfig.ANTIGRAV_GLIDE_SPEED_MULT
		end

		elapsedInCycle += stepDt
	end

	local u = elapsedInCycle / flightDuration
	local timeToLand = flightDuration - elapsedInCycle

	-- Bantal Roket (Hold mid-air to thrust higher while burning fuel!)
	local rocketStacks = cardStacks.BantalRoket or 0
	local isThrusting = false
	if rocketStacks > 0 and not isPausedForDraft then
		if isHoldingRocket and rocketFuel > 0 and u > 0.04 and u < 0.72 then
			isThrusting = true
			local drain = BounceConfig.ROCKET_FUEL_DRAIN_PER_SEC * safeDt
			rocketFuel = math.max(0, rocketFuel - drain)
			rocketExtraMeters += currentApexMeters * BounceConfig.ROCKET_BOOST_METERS_FACTOR * safeDt
			currentApexMeters = recomputeApexFromGDD()
			elapsedInCycle = math.max(0.05 * flightDuration, elapsedInCycle - safeDt * 0.45)
			u = elapsedInCycle / flightDuration
			timeToLand = flightDuration - elapsedInCycle
		end
		local emitter = ensureRocketEmitter(hrp)
		emitter.Enabled = isThrusting
		ui:UpdateRocketFuel(true, rocketFuel, isThrusting)
	else
		if rocketEmitter then
			rocketEmitter.Enabled = false
		end
		ui:UpdateRocketFuel(false, 0, false)
	end

	-- Tighter, earned Mid-Air AIR STUNT window (only at >= 35m and short 0.14u window!)
	if not isPausedForDraft and currentApexMeters >= 35 and not airStuntUsedThisBounce and u >= 0.34 and u <= 0.46 then
		if not airStuntAvailable then
			airStuntAvailable = true
			ui:SetAirStuntVisible(true)
		end
	elseif airStuntAvailable then
		airStuntAvailable = false
		ui:SetAirStuntVisible(false)
	end

	-- Pause at apex when Level-Up draft is queued!
	if not isPausedForDraft and pendingLevelUps > 0 and u >= 0.42 and u <= 0.60 then
		openNextDraft()
	end

	if not isPausedForDraft and u >= 1.0 then
		if pendingGrade ~= nil then
			launchNextBounce(pendingGrade, pendingCritical)
			if isGameOver then
				return
			end
			u = 0
			timeToLand = flightDuration
		elseif elapsedInCycle >= (flightDuration + BounceConfig.LATE_GRACE_SEC) then
			local grade, sub = resolveMissOrShield("TERLALU TELAT!")
			ui:ShowJudgment(grade, sub, false)
			launchNextBounce(grade, false)
			if isGameOver then
				return
			end
			u = 0
			timeToLand = flightDuration
		end
	end

	local clampedU = math.clamp(u, 0, 1)
	local rawArc = math.max(0, 4 * clampedU * (1 - clampedU))
	-- Smooth natural descent curve at high altitudes so falling never "skips/teleports" onto the bed!
	local easeExp = if currentApexMeters > 40
		then math.clamp(1.0 + math.log10(currentApexMeters / 40) * 0.42, 1.0, 1.75)
		else 1.0
	local heightMeters = currentApexMeters * (rawArc ^ easeExp)
	currentHeightMeters = heightMeters

	if heightMeters > runMaxAltitude then
		runMaxAltitude = heightMeters
	end
	if heightMeters > bestHeightMeters then
		bestHeightMeters = heightMeters
	end

	-- GDD 20-40s Wow Moment: Shatter the Bedroom Roof at 18m!
	if not roofShattered and heightMeters >= 18 then
		roofShattered = true
		local launchpad = Workspace:FindFirstChild("LaunchpadWorld")
		if launchpad then
			local roof = launchpad:FindFirstChild("BreakableRoof")
			if roof and roof:IsA("BasePart") then
				TweenService:Create(roof, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			end
		end
		local lobbyW = Workspace:FindFirstChild("LobbyWorld")
		local vipW = if lobbyW then lobbyW:FindFirstChild("VipArenaWorld") else nil
		local vipRoof = if vipW then vipW:FindFirstChild("VipBreakableRoof") else nil
		if vipRoof and vipRoof:IsA("BasePart") then
			TweenService:Create(vipRoof, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		end
		if ui:IsCameraShakeEnabled() then
			juice:AddShake(0.6)
		end
		juice:BurstFoot(32, "Combo")
		ui:FlashScreen(Color3.fromRGB(255, 240, 175))
		ui:ShowMilestoneBanner("💥 ATAP KAMAR JEBOL! LANGIT TERBUKA!", 25, Color3.fromRGB(255, 220, 95))
		audio:PlayImpactDrop()
		luckState.HitStopTimer = 0.075
	end

	-- Unlock "Tetangga Alien" Ending at 10,000m!
	if not alienEndingTriggered and heightMeters >= 10000 then
		alienEndingTriggered = true
		unlockedEndings.TetanggaAlien = true
		unlockEndingRemote:FireServer("TetanggaAlien")
	end

	local nextMilestone = BounceConfig.MILESTONES[nextMilestoneIndex]
	if nextMilestone and heightMeters >= nextMilestone then
		nextMilestoneIndex += 1
		skyWorld:MarkMilestoneCleared(nextMilestone)
		local rawBonus = 20 + nextMilestoneIndex * 18
		local earned = grantRunSkyCoins(rawBonus)
		local bannerTitle = BounceConfig.MILESTONE_TITLES[nextMilestone]
			or string.format("MILESTONE %dm TERCAPAI!", nextMilestone)
		local mZone = BounceConfig.GetZoneForMeters(nextMilestone)

		if nextMilestone >= 50000 and not trueEndingTriggered then
			trueEndingTriggered = true
			unlockedEndings.TembusAlamSemesta = true
			unlockEndingRemote:FireServer("TembusAlamSemesta")
			ui:ShowTrueEndingBanner()
			juice:AddShake(0.85)
			juice:BurstFoot(40, "Rainbow")
		else
			ui:ShowMilestoneBanner(bannerTitle, earned, mZone.AccentColor)
		end

		audio:PlayMilestone()
	end

	audio:Update(safeDt, true, heightMeters, isFeverNow, isThrusting)

	-- Lock X & Z strictly to BounceBed center while doing acrobatic 360 flips on smooth compressed Y!
	local restY = computeRestY(hum, hrp)
	local worldY = restY + BounceConfig.MetersToStuds(heightMeters)

	local verticalDir = 1 - 2 * clampedU
	-- Smooth ease-in-out flip progress so character ALWAYS lands upright on feet at u = 1
	local flipAlpha = if clampedU < 0.08 or clampedU > 0.92
		then 0
		else (clampedU - 0.08) / 0.84
	local smoothFlip = flipAlpha * flipAlpha * (3 - 2 * flipAlpha)
	local flipPitch = -smoothFlip * currentFlipTurns * (math.pi * 2) + math.rad(verticalDir * 8)
	local spinYaw = smoothFlip * currentSpinYaw * (math.pi * 2)

	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	local activeArenaPos = if luckState.InVipArena then BounceConfig.VIP_ARENA_CENTER else origMattressCF.Position
	hrp.CFrame = CFrame.new(activeArenaPos.X, worldY, activeArenaPos.Z)
		* CFrame.Angles(flipPitch, spinYaw, 0)

	-- Update SkyWorld coins, Boost Rings & Interactive Sky Obstacles (Balloon / Plane / Satellite / UFO)!
	if not isPausedForDraft then
		local collectedRawCoins, boostRingHits = skyWorld:Update(safeDt, worldY, currentApexMeters)

		local bossAlt = skyWorld:CheckSkyBossHit(worldY)
		if bossAlt then
			juice:BurstFoot(42, "Rainbow")
			if ui:IsCameraShakeEnabled() then
				juice:AddShake(0.75)
			end
			ui:FlashScreen(Color3.fromRGB(255, 224, 72))
			audio:PlayImpactDrop()
			luckState.HitStopTimer = 0.075
			if luckState.RetentionUI then
				luckState.RetentionUI:NotifySkyBossHit(bossAlt)
			end
		end

		if clampedU > 0.15 and clampedU < 0.78 then
			local obsIdx, obsLbl = skyWorld:CheckObstacleOpportunity(worldY)
			if obsIdx ~= activeObstacleIdx then
				activeObstacleIdx = obsIdx
				activeObstacleLabel = obsLbl
				if obsIdx and obsLbl then
					ui:SetAirStuntVisible(true, string.format("⚡ TAP PANTUL DI %s! ⚡", obsLbl))
				else
					ui:SetAirStuntVisible(false)
				end
			end
		elseif activeObstacleIdx ~= nil then
			activeObstacleIdx = nil
			activeObstacleLabel = nil
			ui:SetAirStuntVisible(false)
		end
		if collectedRawCoins > 0 then
			local mult = if combo >= 5 then 2 else 1
			grantRunSkyCoins(collectedRawCoins * mult)
			audio:PlayCoin(combo)
		end
		if boostRingHits > 0 then
			rocketExtraMeters += currentApexMeters * 0.12
			currentApexMeters = recomputeApexFromGDD()
			gravState.zeroGTimer = BounceConfig.ZERO_G_WELL_DURATION
			runScore += math.floor(150 * getScoreMultiplier())
			grantRunSkyCoins(10 * boostRingHits)
			cameraPunch = 0.85
			if ui:IsCameraShakeEnabled() then
				juice:AddShake(0.35)
			end
			juice:BurstFoot(26, "Rainbow")
			audio:PlayAirStunt()
			ui:ShowJudgment("PERFECT", "🪐 ZERO-G RING! +12% & 0.10G!", true)
		end
	end

	-- Update Timing Bar & Ring during descent (Mimpi Buruk occasionally flickers needle!)
	if not isPausedForDraft
		and u >= BounceConfig.TIMING_WINDOW_SHOW_START
		and timeToLand <= BounceConfig.TIMING_ACTIVE_LEAD_SEC
		and pendingGrade == nil
	then
		lastRenderedTimeToLand = timeToLand
		ui:SetTimingVisible(true)
		ui:UpdateTimingIndicator(timeToLand, getPerfectWindowScale())
		if (cardStacks.MimpiBuruk or 0) > 0 then
			ui:SetTimingNeedleHidden(math.sin(os.clock() * 14) > 0.35)
		else
			ui:SetTimingNeedleHidden(false)
		end
	else
		lastRenderedTimeToLand = 999
		ui:SetTimingVisible(false)
	end

	local zone = BounceConfig.GetZoneForMeters(heightMeters)
	ui:UpdateAltitude(heightMeters, bestHeightMeters, zone.Name, zone.AccentColor)
	ui:SetGravityWarning(false)

	-- Live Gravity Zone HUD, Zero-G Surge & Gravity Slam visual feedback!
	;(function()
		local gZone = BounceConfig.GetGravityForMeters(heightMeters)
		if gZone.MinMeters > gravState.lastZoneMin and gZone.MinMeters > 0 then
			gravState.lastZoneMin = gZone.MinMeters
			ui:ShowMilestoneBanner(
				string.format("%s %s — GRAVITASI TURUN!", gZone.Icon, gZone.Label),
				0,
				gZone.AccentColor
			)
		elseif gravState.lastZoneMin < 0 then
			gravState.lastZoneMin = gZone.MinMeters
		end

		local slammingNow = (gravState.isHoldingSlamKey or gravState.isHoldingSlamBtn) and clampedU >= 0.48 and clampedU < 0.96 and currentApexMeters >= 18
		local glidingNow = (not slammingNow) and gravState.isHoldingGlide and getEquippedWing().HasWings and clampedU >= 0.45 and timeToLand > 0.55
		local showSlam = (not isPausedForDraft) and clampedU >= 0.48 and clampedU < 0.94 and currentApexMeters >= 18
		local displayG = if slammingNow then 3.00 elseif gravState.zeroGTimer > 0 then 0.10 elseif glidingNow then gZone.GravityG * 0.5 else gZone.GravityG
		local gMode = if slammingNow then "SLAM" elseif gravState.zeroGTimer > 0 then "ZEROG" elseif glidingNow then "GLIDE" else "NORMAL"
		local gText = string.format("%s %s", gZone.Icon, gZone.Label)
		ui:UpdateGravity(true, displayG, gText, gZone.AccentColor, gMode, showSlam, math.floor(gZone.SlamBonus * 100 + 0.5))

		if slammingNow then
			juice:BurstFoot(2, "Combo")
		end
	end)()
	updateAtmosphere(heightMeters)
	syncStatsToServer(false)

	-- Stage 3 VisualJuice + Moodboard Flying Alarm Clock Companion
	juice:Update(
		safeDt,
		hrp,
		heightMeters,
		verticalDir,
		combo,
		(cardStacks.BakarKasur or 0) > 0,
		(cardStacks.HokiBintang or 0) > 0
	)
	companions:UpdateAlarmCompanion(safeDt, hrp, heightMeters, isBouncing and not ui:IsModalOpen())

	-- Wind speed lines (active in 500m+ cloud/high-speed zones)
	local speedRatio = math.clamp(math.abs(verticalDir) * math.log10(1 + currentApexMeters) * 0.35, 0, 1)
	local windIntensity = if heightMeters >= 500 and not isPausedForDraft
		then math.clamp(speedRatio * 1.15, 0.2, 1.0)
		else 0
	ui:UpdateWindLines(safeDt, windIntensity, verticalDir >= 0)

	-- Smooth custom follow camera + dynamic speed FOV + damped camera shake
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable

		cameraPunch = math.max(0, cameraPunch - safeDt * 4.5)
		local targetFov = 70 + speedRatio * 20 + cameraPunch * 6 + (if isThrusting then 6 else 0)
		camera.FieldOfView += (math.min(targetFov, 96) - camera.FieldOfView) * math.min(1, safeDt * 12)

		local shakeOffset = juice:GetShakeOffset(safeDt)
		local zoomBack = 16 + math.min(math.log10(1 + heightMeters) * 4.5, 16)
		local camArenaPos = if luckState.InVipArena then BounceConfig.VIP_ARENA_CENTER else origMattressCF.Position
		local camPos = Vector3.new(
			camArenaPos.X,
			worldY + 4.5 - verticalDir * 2.5,
			camArenaPos.Z + zoomBack
		) + shakeOffset
		local lookTarget = Vector3.new(
			camArenaPos.X,
			worldY + 1.0,
			camArenaPos.Z
		) + shakeOffset * 0.35
		camera.CFrame = CFrame.lookAt(camPos, lookTarget)
	end
end)

-- =============================================================================
-- SOLO ARENA ISOLATION (Hide all other players in Bounce Arena — works for 100+ players!)
-- =============================================================================
local function setOtherCharacterHidden(character: Model, hidden: boolean): ()
	local modVal = if hidden then 1 else 0
	for _, desc in ipairs(character:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.LocalTransparencyModifier = modVal
			if hidden then
				desc.CanCollide = false
			end
		elseif desc:IsA("Decal") or desc:IsA("Texture") then
			desc.Transparency = if hidden then 1 else 0
		elseif desc:IsA("BillboardGui") or desc:IsA("SurfaceGui") then
			desc.Enabled = not hidden
		elseif desc:IsA("ParticleEmitter") or desc:IsA("Trail") or desc:IsA("Sparkles") or desc:IsA("Fire") then
			desc.Enabled = not hidden
		end
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = if hidden
			then Enum.HumanoidDisplayDistanceType.None
			else Enum.HumanoidDisplayDistanceType.Viewer
	end
end

task.spawn(function()
	while true do
		task.wait(0.25)
		local _, _, myHrp = getCharacterParts()
		local inArena = isBouncing
		if not inArena and myHrp then
			local dx = myHrp.Position.X - origMattressCF.Position.X
			local dz = myHrp.Position.Z - origMattressCF.Position.Z
			local vdx = myHrp.Position.X - BounceConfig.VIP_ARENA_CENTER.X
			local vdz = myHrp.Position.Z - BounceConfig.VIP_ARENA_CENTER.Z
			inArena = (dx * dx + dz * dz) < (140 * 140) or (vdx * vdx + vdz * vdz) < (140 * 140)
		end

		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= localPlayer and other.Character then
				local otherHrp = other.Character:FindFirstChild("HumanoidRootPart")
				local otherInArena = false
				if otherHrp and otherHrp:IsA("BasePart") then
					local odx = otherHrp.Position.X - origMattressCF.Position.X
					local odz = otherHrp.Position.Z - origMattressCF.Position.Z
					local ovdx = otherHrp.Position.X - BounceConfig.VIP_ARENA_CENTER.X
					local ovdz = otherHrp.Position.Z - BounceConfig.VIP_ARENA_CENTER.Z
					otherInArena = (odx * odx + odz * odz) < (140 * 140) or (ovdx * ovdx + ovdz * ovdz) < (140 * 140)
				end
				-- Hide other players whenever YOU are in the Bounce Arena OR whenever THEY are in the Bounce Arena!
				setOtherCharacterHidden(other.Character, inArena or otherInArena)
			end
		end
	end
end)

-- Handle live Roblox Store monetization completions (Revive, Game Passes & Robux Mythic Egg!)
-- Wire Gacha Sultan Spin RemoteFunction + Robux Purchase Callback (Isolated closure -> 0 outer locals!)
;(function()
	local gachaSpinFunc = remotesFolder:WaitForChild("GachaSpin") :: RemoteFunction
	ui:OnGachaSpin(function(pkgId: string)
		local ok, success, msg, rewardIds, updatedProfile = pcall(function()
			return gachaSpinFunc:InvokeServer(pkgId)
		end)
		if not ok then
			ui:SetGachaFeedback("Gagal menghubungi server Gacha.", true)
			return
		end
		if type(updatedProfile) == "table" then
			applyProfileFromServer(updatedProfile)
		end
		if success == true and type(rewardIds) == "table" and #rewardIds > 0 then
			ui:PlayGachaResults(rewardIds, tostring(msg or "OK"))
			audio:PlayMilestone()
		else
			ui:SetGachaFeedback(tostring(msg or "Spin gagal."), true)
		end
	end)
end)()

monetizationEvent.OnClientEvent:Connect(function(kind: unknown, updatedProfile: unknown, extraA: unknown, extraB: unknown, extraC: unknown, extraD: unknown)
	if type(updatedProfile) == "table" then
		applyProfileFromServer(updatedProfile)
	end
	if kind == "RobuxGachaGranted" and type(extraA) == "table" then
		ui:PlayGachaResults(extraA :: { string }, "💎 Pembelian Robux Berhasil!")
		audio:PlayMilestone()
	end
	if kind == "ReviveGranted" then
		if isGameOver and not usedReviveThisRun then
			usedReviveThisRun = true
			restoreCharVisuals()
			isGameOver = false
			runLives = 2
			runSkyCoins = 0
			isBouncing = true
			elapsedInCycle = 0
			pendingGrade = nil
			flightDuration = BounceConfig.GetFlightDuration(currentApexMeters)
			setBouncingRemote:FireServer(true)
			ui:HideGameOver()
			ui:SetBounceButtonState(true)
			ui:FlashScreen(Color3.fromRGB(255, 165, 255))
			audio:PlayLevelUp()
			ui:ShowJudgment("PERFECT", "💖 REVIVE BERHASIL! LANJUT LONCAT!", true)
			refreshHUDState()
		end
	elseif kind == "PassGranted" then
		audio:PlayLevelUp()
		ui:FlashScreen(Color3.fromRGB(255, 220, 95))
		ui:ShowJudgment("PERFECT", "💎 GAME PASS AKTIF!", true)
	elseif kind == "RobuxEggGranted" and type(extraA) == "string" then
		local lm = getCurrentLuckInfo()
		local rEggId = if type(extraC) == "string" then extraC else "Egg_Mythic"
		local rEv = if type(extraD) == "number" then extraD else 0
		ui:ShowEggHatchReveal(extraA, extraB == true, "💎 Telur Robux Terbuka!", rEggId, lm, rEv)
	end
end)

ui:OnClaimDailyLogin(function()
	local ok, success, msg, _rew, updatedProfile = pcall(function()
		return claimDailyLoginFunc:InvokeServer()
	end)
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success then
		audio:PlayShopBuy()
		ui:ShowJudgment("PERFECT", tostring(msg or "🎁 Hadiah Login diklaim!"), true)
		if luckState.RetentionUI then
			luckState.RetentionUI:ShowRewardPopup("📅", tostring(msg or "Hadiah Login Harian!"), "Login tiap hari biar streak makin besar!", Color3.fromRGB(255, 198, 52))
		end
	else
		audio:PlayShopError()
		ui:ShowJudgment("MISS", tostring(msg or "Sudah diklaim hari ini."), false)
	end
end)

ui:OnClaimDailyMission(function(missionId: string)
	local ok, success, msg, updatedProfile = pcall(function()
		return claimDailyMissionFunc:InvokeServer(missionId)
	end)
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success then
		audio:PlayShopBuy()
		ui:ShowJudgment("PERFECT", tostring(msg or "✅ Misi diklaim!"), true)
		if luckState.RetentionUI then
			luckState.RetentionUI:ShowRewardPopup("🎯", tostring(msg or "Misi Selesai!"), "Hadiah koin langsung masuk tasmu!", Color3.fromRGB(56, 217, 108))
		end
	else
		audio:PlayShopError()
		ui:ShowJudgment("MISS", tostring(msg or "Misi belum selesai."), false)
	end
end)

ui:OnBuyPass(function(productKey: string)
	local ok, success, msg, updatedProfile = pcall(function()
		return requestMonetizationFunc:InvokeServer(productKey)
	end)
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success then
		audio:PlayLevelUp()
		ui:ShowJudgment("PERFECT", tostring(msg or "💎 Game Pass Aktif!"), true)
	else
		audio:PlayUIClick()
		ui:ShowJudgment("GOOD", tostring(msg or "Membuka Roblox Store..."), false)
	end
end)

-- Isolated closure for Egg Hatching, Pet Handlers & AFK Training Controller (fresh 200-register frame!)
;(function()
local isHatchingEgg = false
local function requestHatchEgg(eggId: string, hatchCount: number?, autoDelOverride: boolean?): ()
	if isHatchingEgg or isBouncing then
		return
	end
	isHatchingEgg = true
	local cnt = if type(hatchCount) == "number" and hatchCount >= 3 then 3 else 1
	local autoDel = if autoDelOverride ~= nil
		then autoDelOverride
		elseif luckState.RetentionUI then luckState.RetentionUI:IsAutoDeleteCommon()
		else false
	local ok, success, msg, hatchedPetId, isDuplicate, updatedProfile, evolvedLvl = pcall(function()
		return hatchEggFunc:InvokeServer(eggId, cnt, autoDel)
	end)
	isHatchingEgg = false
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success and type(hatchedPetId) == "string" then
		local lm = getCurrentLuckInfo()
		local evNum = if type(evolvedLvl) == "number" then evolvedLvl else 0
		if cnt > 1 then
			ui:ShowJudgment("PERFECT", tostring(msg or ""), true)
		end
		ui:ShowEggHatchReveal(hatchedPetId, isDuplicate == true, tostring(msg or ""), eggId, lm, evNum)
		if luckState.RetentionUI then
			luckState.RetentionUI:NotifyTutorialEvent("BoughtOrHatched")
		end
	elseif ok and type(msg) == "string" and string.find(msg, "Membuka jendela", 1, true) then
		audio:PlayUIClick()
	else
		audio:PlayShopError()
		ui:ShowJudgment("MISS", tostring(msg or "Koin tidak cukup!"), false)
	end
end

ui:OnAdminAction(function(action: string)
	if action == "FreeMythicEgg" then
		requestHatchEgg("Egg_Mythic")
		return
	end
	local ok, success, msg, updatedProfile = pcall(function()
		return adminActionFunc:InvokeServer(action)
	end)
	if ok and success then
		if updatedProfile then
			applyProfileFromServer(updatedProfile)
		end
		if action == "AddPlaytime15m" then
			local ptRemote = remotesFolder:FindFirstChild("ClaimPlaytimeReward")
			if ptRemote and ptRemote:IsA("RemoteFunction") then
				task.spawn(function()
					local pok, _, _, el, clMap = pcall(function()
						return ptRemote:InvokeServer("__GET_STATE__")
					end)
					if pok and type(el) == "number" and type(clMap) == "table" then
						ui:UpdatePlaytimeState(el, clMap)
					end
				end)
			end
		end
		audio:PlayCoin(5)
		ui:ShowJudgment("PERFECT", "🛠️ ADMIN: " .. tostring(msg), false)
	end
end)

-- =============================================================================
-- ⏱️ PLAYTIME REWARDS CLIENT WIRING (Isolated Closure -> 0 Outer Locals!)
-- =============================================================================
;(function()
	local claimPlaytimeFunc = remotesFolder:WaitForChild("ClaimPlaytimeReward", 15)
	if not claimPlaytimeFunc or not claimPlaytimeFunc:IsA("RemoteFunction") then
		return
	end

	task.spawn(function()
		local ok, _, _, elapsedSec, claimedMap = pcall(function()
			return claimPlaytimeFunc:InvokeServer("__GET_STATE__")
		end)
		if ok and type(elapsedSec) == "number" and type(claimedMap) == "table" then
			ui:UpdatePlaytimeState(elapsedSec, claimedMap)
		end
	end)

	ui:OnClaimPlaytimeReward(function(rewardId: string)
		local ok, success, msg, elapsedSec, claimedMap, updatedProfile, hatchedPetId, isDup, hatchedEggId, evLvl = pcall(function()
			return claimPlaytimeFunc:InvokeServer(rewardId)
		end)
		if ok and type(elapsedSec) == "number" and type(claimedMap) == "table" then
			ui:UpdatePlaytimeState(elapsedSec, claimedMap)
		end
		if ok and type(updatedProfile) == "table" then
			applyProfileFromServer(updatedProfile)
		end
		if ok and success then
			audio:PlayMilestone()
			ui:FlashScreen(Color3.fromRGB(255, 224, 92))
			ui:ShowJudgment("PERFECT", tostring(msg or "🎁 Hadiah Playtime diklaim!"), true)
			if type(hatchedPetId) == "string" then
				local lm = getCurrentLuckInfo()
				ui:ShowEggHatchReveal(
					hatchedPetId,
					isDup == true,
					tostring(msg or ""),
					if type(hatchedEggId) == "string" then hatchedEggId else "Egg_Awan",
					lm,
					if type(evLvl) == "number" then evLvl else 0
				)
			elseif luckState.RetentionUI then
				local rIcon = "🎁"
				local rTitle = tostring(msg or "Hadiah Playtime!")
				local rCol = Color3.fromRGB(255, 196, 48)
				for _, rDef in ipairs(BounceConfig.PLAYTIME_REWARDS) do
					if rDef.Id == rewardId then
						rIcon = rDef.Icon
						rTitle = rDef.Title
						rCol = rDef.Color
						break
					end
				end
				luckState.RetentionUI:ShowRewardPopup(rIcon, rTitle, tostring(msg or "Hadiah Playtime berhasil masuk akun!"), rCol)
			end
		else
			audio:PlayShopError()
			ui:ShowJudgment("MISS", tostring(msg or "Belum cukup waktu!"), false)
		end
	end)
end)()

-- =============================================================================
-- 🚀 TOP 5 RETENTION CLIENT WIRING (Codes, Index, Server Events, 3D Wheel, Trade,
--    Global Leaderboard & Season Pass — Async Task -> NEVER blocks Egg/AFK wiring!)
-- =============================================================================
task.spawn(function()
	local retMod = script.Parent:WaitForChild("RetentionUI", 15)
	if not retMod then
		warn("[BounceController] RetentionUI module not found!")
		return
	end
	local RetentionUI = require(retMod)
	local retUI = RetentionUI.Create(ui.ScreenGui, remotesFolder, {
		OnProfileUpdated = function(prof: any)
			applyProfileFromServer(prof)
		end,
		OnShowEggReveal = function(petId: string, isDup: boolean, msg: string, eggId: string, evolveLvl: number)
			local lm = getCurrentLuckInfo()
			ui:ShowEggHatchReveal(petId, isDup, msg, eggId, lm, evolveLvl)
		end,
		OnToast = function(text: string, isGood: boolean)
			ui:ShowJudgment(if isGood then "PERFECT" else "MISS", text, isGood)
		end,
		OnPlaySound = function(kind: "Click" | "Win" | "Error")
			if kind == "Win" then
				audio:PlayMilestone()
			elseif kind == "Error" then
				audio:PlayShopError()
			else
				audio:PlayUIClick()
			end
		end,
		OnServerEventChanged = function(evState)
			luckState.EventLuckMult = if evState.Active then evState.LuckMult else 1.0
			luckState.EventPowerMult = if evState.Active then evState.PowerMult else 1.0
			refreshHUDState()
		end,
		OnFriendCountChanged = function(fc: number)
			luckState.FriendCount = fc
			refreshHUDState()
		end,
		OnRequestEggHatch = function(eggId: string, count: number, autoDel: boolean)
			requestHatchEgg(eggId, count, autoDel)
		end,
		OnBuyPass = function(productKey: string)
			local ok, success, msg, updatedProfile = pcall(function()
				return requestMonetizationFunc:InvokeServer(productKey)
			end)
			if ok and updatedProfile then
				applyProfileFromServer(updatedProfile)
			end
			if ok and success then
				audio:PlayLevelUp()
				ui:ShowJudgment("PERFECT", tostring(msg or "💎 Pass Aktif!"), true)
			else
				audio:PlayUIClick()
				ui:ShowJudgment("GOOD", tostring(msg or "Membuka Store..."), false)
			end
		end,
	})
	luckState.RetentionUI = retUI

	-- Near-Egg detector for Triple-Hatch / Auto-Hatch / Auto-Delete bar!
	task.spawn(function()
		local lobbyWorld = Workspace:WaitForChild("LobbyWorld", 15)
		if not lobbyWorld then return end
		while true do
			task.wait(0.25)
			local _, _, hrp = getCharacterParts()
			if not hrp or isBouncing or isGameOver then
				retUI:SetNearEgg(nil, nil)
				continue
			end
			local closestId: string? = nil
			local closestDist = 15
			for _, standName in ipairs({ "EggHatchStand", "RobuxEggStand" }) do
				local st = lobbyWorld:FindFirstChild(standName)
				if st then
					for _, ch in ipairs(st:GetChildren()) do
						if ch:IsA("BasePart") then
							local eid = ch:GetAttribute("EggId")
							if type(eid) == "string" then
								local d = (hrp.Position - ch.Position).Magnitude
								if d < closestDist then
									closestDist = d
									closestId = eid
								end
							end
						end
					end
				end
			end
			retUI:SetNearEgg(closestId, closestId)
		end
	end)

	-- Wire Physical 3D Daily Spin Wheel Booth in South-West Lobby Plaza!
	task.spawn(function()
		local lobbyWorld = Workspace:WaitForChild("LobbyWorld", 15)
		if not lobbyWorld then
			return
		end
		local wheelStand = lobbyWorld:WaitForChild("DailyWheelStand", 15)
		if not wheelStand then
			return
		end
		local rotor = wheelStand:FindFirstChild("DailyWheelRotor")
		local prompt = if rotor then rotor:FindFirstChild("DailyWheelPrompt") else nil
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function()
				if not isBouncing and not isGameOver then
					retUI:OpenWheelModal()
				end
			end)
		end
		if rotor and rotor:IsA("BasePart") then
			local baseCF = rotor.CFrame
			local ang = 0
			RunService.Heartbeat:Connect(function(dt: number)
				if rotor.Parent then
					ang += dt * 0.85
					rotor.CFrame = baseCF * CFrame.Angles(ang, 0, 0)
				end
			end)
		end
	end)
end)

-- =============================================================================
-- 🥚 EGG HATCHING, PET EQUIP & EVOLVE CLIENT HANDLERS (+ 3D Egg Stand Prompts!)
-- =============================================================================
ui:OnHatchEgg(requestHatchEgg)

ui:OnHatchAudio(
	function(progress01: number)
		audio:PlayHatchTick(progress01)
	end,
	function(rarity: string)
		audio:PlayHatchReveal(rarity)
	end
)

ui:OnEquipPet(function(petId: string)
	local ok, success, msg, updatedProfile = pcall(function()
		return equipPetFunc:InvokeServer(petId)
	end)
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success then
		audio:PlayShopBuy()
		ui:ShowJudgment("PERFECT", tostring(msg or "🐾 Pet dipasang!"), false)
	else
		audio:PlayShopError()
	end
end)

ui:OnEquipBestPets(function()
	local ok, success, msg, updatedProfile = pcall(function()
		return equipPetFunc:InvokeServer("__EQUIP_BEST__")
	end)
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success then
		audio:PlayLevelUp()
		ui:ShowJudgment("PERFECT", tostring(msg or "⚡ Pet terbaik terpasang!"), false)
	else
		audio:PlayShopError()
		ui:ShowJudgment("MISS", tostring(msg or "Gagal pasang pet terbaik."), false)
	end
end)

ui:OnDeletePets(function(uids: { string })
	local ok, success, msg, updatedProfile = pcall(function()
		return equipPetFunc:InvokeServer("__DELETE_PETS__", uids)
	end)
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success then
		audio:PlayCoin(2)
		ui:ShowJudgment("GOOD", tostring(msg or "🗑️ Pet dihapus!"), false)
	else
		audio:PlayShopError()
		ui:ShowJudgment("MISS", tostring(msg or "Gagal hapus pet."), false)
	end
end)

ui:OnEvolvePet(function(petId: string)
	local ok, success, msg, newLvl, updatedProfile = pcall(function()
		return evolvePetFunc:InvokeServer(petId)
	end)
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success then
		audio:PlayMilestone()
		ui:FlashScreen(if newLvl == 2 then Color3.fromRGB(255, 130, 255) else Color3.fromRGB(255, 215, 72))
		ui:ShowJudgment("PERFECT", tostring(msg or "⚡ EVOLVE BERHASIL!"), true)
	else
		audio:PlayShopError()
		ui:ShowJudgment("MISS", tostring(msg or "Gagal Evolve."), false)
	end
end)

task.spawn(function()
	local lobbyWorld = Workspace:WaitForChild("LobbyWorld", 15)
	if not lobbyWorld then
		return
	end

	local boundPrompts: { [ProximityPrompt]: boolean } = {}
	local function bindEggPrompt(inst: Instance): ()
		if not inst:IsA("ProximityPrompt") or boundPrompts[inst] then
			return
		end
		local eId = inst:GetAttribute("EggId")
		if type(eId) ~= "string" and inst.Parent then
			eId = inst.Parent:GetAttribute("EggId")
		end
		if type(eId) == "string" then
			boundPrompts[inst] = true
			inst.Triggered:Connect(function()
				requestHatchEgg(eId)
			end)
		end
	end

	for _, standName in ipairs({ "EggHatchStand", "RobuxEggStand" }) do
		task.spawn(function()
			local stand = lobbyWorld:WaitForChild(standName, 15)
			if not stand then
				return
			end
			for _, desc in ipairs(stand:GetDescendants()) do
				bindEggPrompt(desc)
			end
			stand.DescendantAdded:Connect(bindEggPrompt)
		end)
	end

	-- 🍀 LIVE LUCK TICKER: Updates HUD Potion Timer AND Dynamically Recalculates % on ALL 3D Egg Boards!
	task.spawn(function()
		while true do
			local lm, rem = getCurrentLuckInfo()
			ui:UpdateLuckSummary(lm, rem)
			if math.abs(lm - luckState.LastBoardLuck) > 0.005 then
				luckState.LastBoardLuck = lm
				local boosted = lm > 1.01
				for _, standName in ipairs({ "EggHatchStand", "RobuxEggStand" }) do
					local stand = lobbyWorld:FindFirstChild(standName)
					if stand then
						for _, eggDef in ipairs(BounceConfig.EGG_TIERS) do
							local bb = stand:FindFirstChild("EggPrizeDisplay_" .. eggDef.Id, true)
							if bb and bb:IsA("BillboardGui") then
								local prizes = BounceConfig.GetEggPrizeTable(eggDef.Id, lm)
								local basePrizes = BounceConfig.GetEggPrizeTable(eggDef.Id, 1.0)
								for pi, prize in ipairs(prizes) do
									local row = bb:FindFirstChild("PrizeRow_" .. tostring(pi), true)
									local pctLbl = if row then row:FindFirstChild("PctLabel") else nil
									if pctLbl and pctLbl:IsA("TextLabel") then
										local pctStr = if prize.Percent < 1
											then string.format("%.2f%%", prize.Percent)
											elseif prize.Percent < 10 then string.format("%.1f%%", prize.Percent)
											else string.format("%.0f%%", prize.Percent)
										local baseP = if basePrizes[pi] then basePrizes[pi].Percent else prize.Percent
										local wentUp = boosted and (prize.Percent > baseP * 1.04)
										pctLbl.Text = if wentUp then ("🍀" .. pctStr) else pctStr
										pctLbl.TextColor3 = if wentUp
											then Color3.fromRGB(92, 255, 148)
											elseif prize.Percent <= 0.1 then Color3.fromRGB(255, 112, 225)
											else Color3.fromRGB(255, 255, 255)
									end
								end
							end
						end
					end
				end
			end
			task.wait(1)
		end
	end)
end)

-- =============================================================================
-- 🏋️ AFK TRAINING CLIENT CONTROLLER (6 Distinct 3D Workouts: JumpRope, Trampoline, Barbell, Treadmill, PunchingBag, Meditation!)
-- =============================================================================
local currentAfkTrainerId: string? = nil
local workoutModel: Model? = nil
local workoutParts: { Part } = {}
local workoutHandleL: Part? = nil
local workoutHandleR: Part? = nil
local workoutTierId: string? = nil
local workoutActivity: BounceConfig.AfkWorkoutActivity? = nil
local workoutAnimAngle = 0
local workoutLastCycle = -1
local workoutTurboBoost = 0

local function destroyWorkoutRig(): ()
	if workoutModel then
		workoutModel:Destroy()
		workoutModel = nil
	end
	table.clear(workoutParts)
	workoutHandleL = nil
	workoutHandleR = nil
	workoutTierId = nil
	workoutActivity = nil
	workoutTurboBoost = 0
end

local function spawnAfkFloorShockwave(pos: Vector3, accentColor: Color3, bigBurst: boolean): ()
	local ring = Instance.new("Part")
	ring.Name = "AfkJumpShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.14, 2.0, 2.0)
	ring.CFrame = CFrame.new(pos.X, pos.Y - 2.6, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = accentColor
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.25
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = Workspace

	local endDiam = if bigBurst then 8.4 else 6.2
	local tw = TweenService:Create(ring, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.06, endDiam, endDiam),
		Transparency = 1,
	})
	tw:Play()
	tw.Completed:Connect(function()
		ring:Destroy()
	end)
end

local function spawnEnergyBurstOrb(startPos: Vector3, targetPos: Vector3, col: Color3, sz: number): ()
	local orb = Instance.new("Part")
	orb.Name = "WorkoutEnergyOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(sz, sz, sz)
	orb.CFrame = CFrame.new(startPos)
	orb.Color = col
	orb.Material = Enum.Material.Neon
	orb.Anchored = true
	orb.CanCollide = false
	orb.CanTouch = false
	orb.CanQuery = false
	orb.CastShadow = false
	orb.Parent = Workspace

	local tw = TweenService:Create(orb, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(targetPos),
		Size = Vector3.new(sz * 1.65, sz * 1.65, sz * 1.65),
		Transparency = 1,
	})
	tw:Play()
	tw.Completed:Connect(function()
		orb:Destroy()
	end)
end

local function spawnFloatingSkillPopup(hrp: BasePart, gained: number, streakMult: number, accentColor: Color3): ()
	local anchor = Instance.new("Part")
	anchor.Name = "FloatingSkillAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CFrame = CFrame.new(hrp.Position + Vector3.new((math.random() - 0.5) * 3.0, 4.9, (math.random() - 0.5) * 1.4))
	anchor.Parent = Workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 40)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBlack
	lbl.Text = if streakMult > 1.0
		then string.format("⚡ +%d SKILL (x%.2f🔥)", gained, streakMult)
		else string.format("⚡ +%d SKILL!", gained)
	lbl.TextColor3 = accentColor
	lbl.TextStrokeColor3 = Color3.fromRGB(20, 16, 42)
	lbl.TextStrokeTransparency = 0
	lbl.TextSize = if streakMult >= 1.5 then 20 else 17
	lbl.Parent = bb

	local tw = TweenService:Create(anchor, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = anchor.CFrame + Vector3.new(0, 3.4, 0),
	})
	TweenService:Create(lbl, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	tw:Play()
	tw.Completed:Connect(function()
		anchor:Destroy()
	end)
end

-- Interactive rhythm tap while AFK training gives a satisfying Turbo Workout Boost!
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed or not currentAfkTrainerId or isBouncing or ui:IsModalOpen() then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		workoutTurboBoost = math.min(workoutTurboBoost + 1.4, 2.5)
	end
end)

local function createWorkoutRigForTier(tier: BounceConfig.AfkTrainerTier): ()
	destroyWorkoutRig()
	local m = Instance.new("Model")
	m.Name = "AfkWorkoutProp3D"
	m.Parent = Workspace
	workoutModel = m
	workoutTierId = tier.Id
	workoutActivity = tier.Activity

	local function makeProp(name: string, sz: Vector3, col: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = name
		if shape then
			p.Shape = shape
		end
		p.Size = sz
		p.Color = col
		p.Material = mat
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = m
		return p
	end

	if tier.Activity == "JumpRope" then
		workoutHandleL = makeProp("HandleL", Vector3.new(0.28, 0.28, 0.92), Color3.fromRGB(168, 112, 62), Enum.Material.SmoothPlastic)
		workoutHandleR = makeProp("HandleR", Vector3.new(0.28, 0.28, 0.92), Color3.fromRGB(168, 112, 62), Enum.Material.SmoothPlastic)
		for i = 1, 18 do
			local seg = makeProp("RopeSeg_" .. tostring(i), Vector3.new(0.18, 0.18, 1.0), tier.AccentColor, Enum.Material.Neon)
			if i == 5 or i == 9 or i == 14 then
				local sp = Instance.new("Sparkles")
				sp.SparkleColor = tier.AccentColor
				sp.Parent = seg
			end
			table.insert(workoutParts, seg)
		end
	elseif tier.Activity == "Barbell" then
		-- 3D Golden Olympic Barbell (Bar + 4 Giant Metallic Gold Weight Plates + Neon Collars!)
		local bar = makeProp("OlympicBar", Vector3.new(7.4, 0.26, 0.26), Color3.fromRGB(235, 240, 250), Enum.Material.Metal, Enum.PartType.Cylinder)
		table.insert(workoutParts, bar)
		local plateSpecs = {
			{ OffX = -2.6, Diam = 2.15, Thick = 0.42, Col = Color3.fromRGB(255, 198, 48), Mat = Enum.Material.Metal },
			{ OffX = -3.1, Diam = 1.65, Thick = 0.36, Col = Color3.fromRGB(255, 224, 92), Mat = Enum.Material.Neon },
			{ OffX = 2.6, Diam = 2.15, Thick = 0.42, Col = Color3.fromRGB(255, 198, 48), Mat = Enum.Material.Metal },
			{ OffX = 3.1, Diam = 1.65, Thick = 0.36, Col = Color3.fromRGB(255, 224, 92), Mat = Enum.Material.Neon },
		}
		for idx, ps in ipairs(plateSpecs) do
			local pl = makeProp("Plate_" .. idx, Vector3.new(ps.Thick, ps.Diam, ps.Diam), ps.Col, ps.Mat, Enum.PartType.Cylinder)
			pl:SetAttribute("OffX", ps.OffX)
			if idx == 2 or idx == 4 then
				local sp = Instance.new("Sparkles")
				sp.SparkleColor = Color3.fromRGB(255, 224, 72)
				sp.Parent = pl
			end
			table.insert(workoutParts, pl)
		end
	elseif tier.Activity == "PunchingBag" then
		-- Glowing Cosmic Boxing Gloves orbiting the player's fists!
		workoutHandleL = makeProp("CosmicGloveL", Vector3.new(1.15, 1.15, 1.25), Color3.fromRGB(175, 85, 255), Enum.Material.Neon, Enum.PartType.Ball)
		workoutHandleR = makeProp("CosmicGloveR", Vector3.new(1.15, 1.15, 1.25), Color3.fromRGB(82, 244, 255), Enum.Material.Neon, Enum.PartType.Ball)
	elseif tier.Activity == "Meditation" then
		-- Twin Orbiting Golden-Cyan Celestial Energy Rings + Floating Lightning Crystals!
		local ringA = makeProp("MedRingA", Vector3.new(0.18, 6.4, 6.4), Color3.fromRGB(255, 218, 62), Enum.Material.Neon, Enum.PartType.Cylinder)
		ringA.Transparency = 0.25
		local ringB = makeProp("MedRingB", Vector3.new(0.16, 4.8, 4.8), Color3.fromRGB(72, 248, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
		ringB.Transparency = 0.25
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Color3.fromRGB(255, 228, 85)
		sp.Parent = ringA
		table.insert(workoutParts, ringA)
		table.insert(workoutParts, ringB)
		for oi = 1, 4 do
			local orb = makeProp("MedOrb_" .. oi, Vector3.new(0.65, 0.65, 0.65), if oi % 2 == 0 then Color3.fromRGB(72, 248, 255) else Color3.fromRGB(255, 218, 62), Enum.Material.Neon, Enum.PartType.Ball)
			table.insert(workoutParts, orb)
		end
	end
end

afkTrainRemote.OnClientEvent:Connect(function(newSkill: number, gained: number, infoText: string?, streakMult: number?, streakSec: number?)
	if type(newSkill) == "number" then
		totalJumpSkill = newSkill
		refreshHUDState()
	end
	if type(gained) == "number" and gained > 0 then
		if luckState.RetentionUI then
			luckState.RetentionUI:NotifyTutorialEvent("AfkTrained")
		end
		local mult = BounceConfig.GetSkillMultiplier(totalJumpSkill)
		local sMult = if type(streakMult) == "number" then streakMult else 1.0
		local sSec = if type(streakSec) == "number" then streakSec else 0
		audio:PlayCoin(math.floor(math.log10(1 + gained) * 4))

		local _, _, hrp = getCharacterParts()
		local tier = if currentAfkTrainerId then BounceConfig.GetAfkTrainer(currentAfkTrainerId) else nil
		local accent = if tier then tier.AccentColor else Color3.fromRGB(255, 224, 95)
		if hrp then
			spawnFloatingSkillPopup(hrp, gained, sMult, accent)
		end

		local streakTag = if sMult > 1.0 then string.format(" • 🔥 STREAK x%.2f (%ds)", sMult, sSec) else ""
		if sSec <= 1 or sSec % 5 == 0 then
			ui:ShowJudgment(
				"PERFECT",
				string.format("🏋️ +%d SKILL! (Bonus Power x%.2f)%s", gained, mult, streakTag),
				false
			)
		end
	elseif type(infoText) == "string" and infoText ~= "" then
		ui:ShowJudgment("MISS", infoText, false)
	end
end)

-- Universal Joint Finder: supports R15 Motor6D, R15 AnimationConstraint (AvatarJointUpgrade), AND R6 Motor6D!
local PART_TO_JOINT_KEY: { [string]: string } = {
	LeftUpperArm = "LeftShoulder",
	RightUpperArm = "RightShoulder",
	LeftLowerArm = "LeftElbow",
	RightLowerArm = "RightElbow",
	LeftHand = "LeftWrist",
	RightHand = "RightWrist",
	LeftUpperLeg = "LeftHip",
	RightUpperLeg = "RightHip",
	LeftLowerLeg = "LeftKnee",
	RightLowerLeg = "RightKnee",
	UpperTorso = "Waist",
	LowerTorso = "Root",
	Head = "Neck",
	["Left Arm"] = "Left Shoulder",
	["Right Arm"] = "Right Shoulder",
	["Left Leg"] = "Left Hip",
	["Right Leg"] = "Right Hip",
	Torso = "RootJoint",
}

local function getWorkoutJoints(char: Model): { [string]: Instance }
	local joints: { [string]: Instance } = {}
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Motor6D") then
			joints[desc.Name] = desc
			local p1 = desc.Part1
			if p1 then
				local mapped = PART_TO_JOINT_KEY[p1.Name]
				if mapped and not joints[mapped] then
					joints[mapped] = desc
				end
			end
		elseif desc:IsA("AnimationConstraint") then
			joints[desc.Name] = desc
			local att1 = desc.Attachment1
			local targetName = if att1 and att1.Parent then att1.Parent.Name elseif desc.Parent then desc.Parent.Name else ""
			local mapped = PART_TO_JOINT_KEY[targetName]
			if mapped and not joints[mapped] then
				joints[mapped] = desc
			end
		end
	end
	return joints
end

local function getHandWorldPos(char: Model, hrp: BasePart, isLeft: boolean, fallbackOffset: Vector3): Vector3
	local hand = char:FindFirstChild(if isLeft then "LeftHand" else "RightHand")
	if hand and hand:IsA("BasePart") then
		return hand.Position
	end
	local lowerArm = char:FindFirstChild(if isLeft then "LeftLowerArm" else "RightLowerArm")
	if lowerArm and lowerArm:IsA("BasePart") then
		return (lowerArm.CFrame * CFrame.new(0, -0.55, 0)).Position
	end
	local arm = char:FindFirstChild(if isLeft then "Left Arm" else "Right Arm")
	if arm and arm:IsA("BasePart") then
		return (arm.CFrame * CFrame.new(0, -0.85, 0)).Position
	end
	return (hrp.CFrame * CFrame.new(fallbackOffset)).Position
end

local cosmicBagBaseCF: CFrame? = nil
local cosmicBagSwing = 0
local savedWorkoutBaseC0: { [Motor6D]: CFrame } = {}
local savedWorkoutConstraints: { [AnimationConstraint]: boolean } = {}
local pausedAnimateScript: BaseScript? = nil
local lastLoggedWorkoutKey: string? = nil

local function pauseCharacterDefaultAnimate(char: Model, hum: Humanoid): ()
	local animScript = char:FindFirstChild("Animate")
	if animScript and animScript:IsA("BaseScript") and not animScript.Disabled then
		animScript.Disabled = true
		pausedAnimateScript = animScript
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			track:Stop(0)
		end
	end
end

local function restoreAllWorkoutJoints(): ()
	for m, origC0 in pairs(savedWorkoutBaseC0) do
		if m and m.Parent then
			m.C0 = origC0
			m.Transform = CFrame.identity
		end
	end
	table.clear(savedWorkoutBaseC0)
	for ac in pairs(savedWorkoutConstraints) do
		if ac and ac.Parent then
			ac.Transform = CFrame.identity
		end
	end
	table.clear(savedWorkoutConstraints)
	if pausedAnimateScript and pausedAnimateScript.Parent then
		pausedAnimateScript.Disabled = false
	end
	pausedAnimateScript = nil
	lastLoggedWorkoutKey = nil
end

localPlayer.CharacterAdded:Connect(function()
	table.clear(savedWorkoutBaseC0)
	table.clear(savedWorkoutConstraints)
	pausedAnimateScript = nil
	lastLoggedWorkoutKey = nil
end)

local function applyWorkoutBodyPose(): ()
	if not currentAfkTrainerId or isBouncing or ui:IsModalOpen() then
		if next(savedWorkoutBaseC0) ~= nil or next(savedWorkoutConstraints) ~= nil or pausedAnimateScript ~= nil then
			restoreAllWorkoutJoints()
		end
		return
	end
	local tier = BounceConfig.GetAfkTrainer(currentAfkTrainerId)
	local char, hum, hrp = getCharacterParts()
	if not tier or not char or not hum or not hrp or totalJumpSkill < tier.MinSkill then
		if next(savedWorkoutBaseC0) ~= nil or next(savedWorkoutConstraints) ~= nil or pausedAnimateScript ~= nil then
			restoreAllWorkoutJoints()
		end
		return
	end

	-- Pause Roblox's default Animate script & stop Idle/Walk tracks so our procedural workout pose has 100% control!
	pauseCharacterDefaultAnimate(char, hum)

	local j = getWorkoutJoints(char)
	local isR15 = (hum.RigType == Enum.HumanoidRigType.R15) or (j.LeftShoulder ~= nil or j.RightShoulder ~= nil)
	local ang = workoutAnimAngle

	local logKey = currentAfkTrainerId .. "_" .. tostring(char)
	if lastLoggedWorkoutKey ~= logKey then
		lastLoggedWorkoutKey = logKey
		local sampleJoint = j.LeftShoulder or j["Left Shoulder"] or j.Waist or j.RootJoint
		local jCount = 0
		for _ in pairs(j) do
			jCount += 1
		end
		print(string.format(
			"[BOING AFK] Activity=%s Rig=%s JointClass=%s JointsFound=%d",
			tier.Activity,
			if isR15 then "R15" else "R6",
			if sampleJoint then sampleJoint.ClassName else "NONE",
			jCount
		))
	end

	local function setT(name: string, cf: CFrame): ()
		local joint = j[name]
		if not joint then
			return
		end
		if joint:IsA("Motor6D") then
			if not savedWorkoutBaseC0[joint] then
				savedWorkoutBaseC0[joint] = joint.C0
			end
			joint.DesiredAngle = 0
			joint.CurrentAngle = 0
			joint.Transform = CFrame.identity
			joint.C0 = savedWorkoutBaseC0[joint] * cf
		elseif joint:IsA("AnimationConstraint") then
			savedWorkoutConstraints[joint] = true
			joint.Transform = cf
		end
	end

	if tier.Activity == "Barbell" then
		-- 🏋️ OVERHEAD BARBELL CLEAN & PRESS (Deep athletic squat at chest -> explosive full overhead lockout!)
		local press = 0.5 + 0.5 * math.sin(ang) -- 0 = chest rack, 1 = full overhead lockout
		local squat = 1.0 - press
		if isR15 then
			local shPitch = math.rad(62 + press * 112) -- 62° chest rack -> 174° straight overhead!
			local elBend = math.rad(106 * (1.0 - press * 0.95))
			setT("LeftShoulder", CFrame.Angles(shPitch, 0, math.rad(-16 + press * 10)))
			setT("RightShoulder", CFrame.Angles(shPitch, 0, math.rad(16 - press * 10)))
			setT("LeftElbow", CFrame.Angles(elBend, 0, 0))
			setT("RightElbow", CFrame.Angles(elBend, 0, 0))
			setT("Waist", CFrame.Angles(math.rad(-10 * squat + 7 * press), 0, 0))
			setT("LeftHip", CFrame.Angles(math.rad(34 * squat), 0, math.rad(-5)))
			setT("RightHip", CFrame.Angles(math.rad(34 * squat), 0, math.rad(5)))
			setT("LeftKnee", CFrame.Angles(math.rad(-54 * squat), 0, 0))
			setT("RightKnee", CFrame.Angles(math.rad(-54 * squat), 0, 0))
			setT("Root", CFrame.new(0, -0.45 * squat + 0.1 * press, 0))
		else
			local shPitch = math.rad(68 + press * 106)
			setT("Left Shoulder", CFrame.Angles(0, 0, -shPitch))
			setT("Right Shoulder", CFrame.Angles(0, 0, shPitch))
			setT("Left Hip", CFrame.Angles(0, 0, -math.rad(22 * squat)))
			setT("Right Hip", CFrame.Angles(0, 0, math.rad(22 * squat)))
			setT("RootJoint", CFrame.new(0, 0, -0.35 * squat))
		end
	elseif tier.Activity == "Treadmill" then
		-- 🏃 TURBO TREADMILL SPRINT (Big alternating leg stride + pumping bent arms + forward sprint lean!)
		local s = math.sin(ang)
		local c = math.cos(ang)
		if isR15 then
			local strideL = math.rad(s * 66)
			local strideR = math.rad(-s * 66)
			local kneeL = math.rad(-math.max(0, -s * 0.72 + c * 0.55) * 88)
			local kneeR = math.rad(-math.max(0, s * 0.72 - c * 0.55) * 88)
			setT("LeftHip", CFrame.Angles(strideL, 0, 0))
			setT("RightHip", CFrame.Angles(strideR, 0, 0))
			setT("LeftKnee", CFrame.Angles(kneeL, 0, 0))
			setT("RightKnee", CFrame.Angles(kneeR, 0, 0))
			setT("LeftShoulder", CFrame.Angles(math.rad(-s * 62 + 12), 0, math.rad(-10)))
			setT("RightShoulder", CFrame.Angles(math.rad(s * 62 + 12), 0, math.rad(10)))
			setT("LeftElbow", CFrame.Angles(math.rad(88), 0, 0))
			setT("RightElbow", CFrame.Angles(math.rad(88), 0, 0))
			setT("Waist", CFrame.Angles(math.rad(-18), math.rad(s * 14), 0))
			setT("Root", CFrame.new(0, math.abs(s) * 0.28, 0))
		else
			setT("Left Hip", CFrame.Angles(0, 0, -math.rad(s * 60)))
			setT("Right Hip", CFrame.Angles(0, 0, -math.rad(s * 60)))
			setT("Left Shoulder", CFrame.Angles(0, 0, math.rad(s * 58)))
			setT("Right Shoulder", CFrame.Angles(0, 0, math.rad(s * 58)))
			setT("RootJoint", CFrame.Angles(math.rad(-16), 0, 0))
		end
	elseif tier.Activity == "PunchingBag" then
		-- 🥊 COSMIC BOXING COMBOS (Explosive alternating Left Jab & Right Cross + Guard Stance + Boxer Waist Torque!)
		local punchWave = math.sin(ang)
		local pL = math.pow(math.max(0, punchWave), 0.55)  -- Snappy left jab
		local pR = math.pow(math.max(0, -punchWave), 0.55) -- Snappy right cross
		if isR15 then
			setT("LeftShoulder", CFrame.Angles(math.rad(62 + pL * 44), math.rad(16 - pL * 20), math.rad(-16 + pL * 12)))
			setT("RightShoulder", CFrame.Angles(math.rad(62 + pR * 44), math.rad(-16 + pR * 20), math.rad(16 - pR * 12)))
			setT("LeftElbow", CFrame.Angles(math.rad(110 * (1.0 - pL * 0.96)), 0, 0))
			setT("RightElbow", CFrame.Angles(math.rad(110 * (1.0 - pR * 0.96)), 0, 0))
			setT("Waist", CFrame.Angles(math.rad(-10), math.rad((pR - pL) * 34), 0))
			setT("LeftHip", CFrame.Angles(math.rad(20), 0, math.rad(-8)))
			setT("RightHip", CFrame.Angles(math.rad(-18), 0, math.rad(8)))
			setT("LeftKnee", CFrame.Angles(math.rad(-24), 0, 0))
			setT("RightKnee", CFrame.Angles(math.rad(-22), 0, 0))
			setT("Root", CFrame.new(0, -0.18, 0))
		else
			setT("Left Shoulder", CFrame.Angles(0, 0, -math.rad(68 + pL * 42)))
			setT("Right Shoulder", CFrame.Angles(0, 0, math.rad(68 + pR * 42)))
			setT("RootJoint", CFrame.Angles(0, 0, math.rad((pR - pL) * 28)))
		end
	elseif tier.Activity == "JumpRope" then
		-- ➰ JUMP ROPE WRIST-CIRCLE SPINNING!
		local spinX = math.cos(ang) * 24
		local spinZ = math.sin(ang) * 16
		if isR15 then
			setT("LeftShoulder", CFrame.Angles(math.rad(28 + spinX), 0, math.rad(-32 - spinZ * 0.4)))
			setT("RightShoulder", CFrame.Angles(math.rad(28 + spinX), 0, math.rad(32 + spinZ * 0.4)))
			setT("LeftElbow", CFrame.Angles(math.rad(56 + spinZ), 0, 0))
			setT("RightElbow", CFrame.Angles(math.rad(56 + spinZ), 0, 0))
		else
			setT("Left Shoulder", CFrame.Angles(math.rad(24), 0, -math.rad(34 + spinX)))
			setT("Right Shoulder", CFrame.Angles(math.rad(24), 0, math.rad(34 + spinX)))
		end
	elseif tier.Activity == "Trampoline" then
		-- 🟦 SUPER TRAMPOLINE STAR-JUMP CELEBRATION POSE IN MID-AIR!
		local airborne = math.clamp(hrp.AssemblyLinearVelocity.Y / 35, -0.5, 1.0)
		local lift = math.clamp(0.5 + airborne * 0.65, 0.15, 1.0)
		if isR15 then
			setT("LeftShoulder", CFrame.Angles(math.rad(38 + lift * 122), 0, math.rad(-26 - lift * 24)))
			setT("RightShoulder", CFrame.Angles(math.rad(38 + lift * 122), 0, math.rad(26 + lift * 24)))
			setT("LeftElbow", CFrame.Angles(math.rad(16), 0, 0))
			setT("RightElbow", CFrame.Angles(math.rad(16), 0, 0))
			setT("LeftHip", CFrame.Angles(math.rad(26 * lift), 0, math.rad(-14 * lift)))
			setT("RightHip", CFrame.Angles(math.rad(26 * lift), 0, math.rad(14 * lift)))
			setT("LeftKnee", CFrame.Angles(math.rad(-44 * lift), 0, 0))
			setT("RightKnee", CFrame.Angles(math.rad(-44 * lift), 0, 0))
		else
			setT("Left Shoulder", CFrame.Angles(0, 0, -math.rad(58 + lift * 106)))
			setT("Right Shoulder", CFrame.Angles(0, 0, math.rad(58 + lift * 106)))
		end
	elseif tier.Activity == "Meditation" then
		-- 🧘 LEVITATING LOTUS MEDITATION POSE!
		local breathe = math.sin(ang * 1.4) * 6
		if isR15 then
			setT("LeftHip", CFrame.Angles(math.rad(74), math.rad(24), math.rad(-38)))
			setT("RightHip", CFrame.Angles(math.rad(74), math.rad(-24), math.rad(38)))
			setT("LeftKnee", CFrame.Angles(math.rad(-102), 0, 0))
			setT("RightKnee", CFrame.Angles(math.rad(-102), 0, 0))
			setT("LeftShoulder", CFrame.Angles(math.rad(38 + breathe), math.rad(20), math.rad(-26)))
			setT("RightShoulder", CFrame.Angles(math.rad(38 + breathe), math.rad(-20), math.rad(26)))
			setT("LeftElbow", CFrame.Angles(math.rad(62), 0, 0))
			setT("RightElbow", CFrame.Angles(math.rad(62), 0, 0))
			setT("Waist", CFrame.Angles(math.rad(breathe * 0.6), 0, 0))
		else
			setT("Left Hip", CFrame.Angles(0, math.rad(26), -math.rad(68)))
			setT("Right Hip", CFrame.Angles(0, math.rad(-26), math.rad(68)))
			setT("Left Shoulder", CFrame.Angles(0, 0, -math.rad(46 + breathe)))
			setT("Right Shoulder", CFrame.Angles(0, 0, math.rad(46 + breathe)))
		end
	end
end

-- Apply procedural workout body pose on BOTH Stepped (after Animator, before physics) AND RenderStepped!
RunService.Stepped:Connect(applyWorkoutBodyPose)
RunService:BindToRenderStep("BoingAfkWorkoutPose", Enum.RenderPriority.Character.Value + 5, applyWorkoutBodyPose)

-- Smooth 60 FPS 3D Props & VFX for ALL 6 AFK Workout Activities!
RunService.RenderStepped:Connect(function(dt: number)
	if not currentAfkTrainerId or isBouncing or ui:IsModalOpen() then
		if workoutModel then
			destroyWorkoutRig()
		end
		return
	end

	local tier = BounceConfig.GetAfkTrainer(currentAfkTrainerId)
	local char, hum, hrp = getCharacterParts()
	if not tier or not char or totalJumpSkill < tier.MinSkill or not hum or not hrp then
		if workoutModel then
			destroyWorkoutRig()
		end
		return
	end

	if workoutTierId ~= currentAfkTrainerId then
		createWorkoutRigForTier(tier)
		workoutAnimAngle = 0
		workoutLastCycle = -1
	end

	workoutTurboBoost = math.max(0, workoutTurboBoost - dt * 2.2)
	local lobbyWorld = Workspace:FindFirstChild("LobbyWorld")
	local afkFolder = if lobbyWorld then lobbyWorld:FindFirstChild("AfkTrainingStations") else nil
	local pad = if afkFolder then afkFolder:FindFirstChild(tier.Id) else nil

	if tier.Activity == "JumpRope" then
		-- 1) 18-Segment Spinning Neon Jump Rope gripped in player's real hands + Rhythmic Hop + Floor Shockwave!
		workoutAnimAngle += dt * (6.4 + workoutTurboBoost * 2.8)
		local cycle = math.floor((workoutAnimAngle + 0.55) / (math.pi * 2))
		if cycle ~= workoutLastCycle then
			workoutLastCycle = cycle
			hum.Jump = true
			audio:PlayBounce("GOOD", 3, false)
			spawnAfkFloorShockwave(hrp.Position, tier.AccentColor, workoutTurboBoost > 0.3)
		end

		local rootCF = hrp.CFrame
		local leftHand = getHandWorldPos(char, hrp, true, Vector3.new(-1.85, -0.15, -0.35))
		local rightHand = getHandWorldPos(char, hrp, false, Vector3.new(1.85, -0.15, -0.35))
		if workoutHandleL then
			workoutHandleL.CFrame = CFrame.new(leftHand) * rootCF.Rotation
		end
		if workoutHandleR then
			workoutHandleR.CFrame = CFrame.new(rightHand) * rootCF.Rotation
		end

		local swingVec = rootCF.LookVector * math.cos(workoutAnimAngle) + rootCF.UpVector * math.sin(workoutAnimAngle)
		local segCount = #workoutParts
		local prevPt = leftHand
		for i = 1, segCount do
			local t = i / segCount
			local basePt = leftHand:Lerp(rightHand, t)
			local nextPt = basePt + swingVec * (math.sin(t * math.pi) * 4.05)
			local mid = (prevPt + nextPt) * 0.5
			local dist = math.max(0.05, (nextPt - prevPt).Magnitude)
			local seg = workoutParts[i]
			seg.Size = Vector3.new(seg.Size.X, seg.Size.Y, dist + 0.08)
			seg.CFrame = CFrame.lookAt(mid, nextPt)
			prevPt = nextPt
		end
	elseif tier.Activity == "Trampoline" then
		-- 2) Super High Rhythmic Trampoline Bouncing + Sky-Blue Wind Shockwaves!
		if pad and pad:IsA("BasePart") then
			local padTopY = pad.Position.Y + pad.Size.X * 0.5
			if hrp.Position.Y <= padTopY + 3.8 and hrp.AssemblyLinearVelocity.Y <= 2.5 then
				local v = hrp.AssemblyLinearVelocity
				local launchY = 44 + workoutTurboBoost * 6
				hrp.AssemblyLinearVelocity = Vector3.new(v.X, launchY, v.Z)
				audio:PlayBounce("PERFECT", 4, false)
				spawnAfkFloorShockwave(Vector3.new(hrp.Position.X, padTopY + 2.7, hrp.Position.Z), tier.AccentColor, true)
			end
		end
	elseif tier.Activity == "Barbell" then
		-- 3) 3D Golden Olympic Barbell gripped directly between the player's actual animated Left & Right Hands!
		workoutAnimAngle += dt * (4.2 + workoutTurboBoost * 2.2)
		local cycle = math.floor((workoutAnimAngle - math.pi * 0.5) / (math.pi * 2))
		if cycle ~= workoutLastCycle then
			workoutLastCycle = cycle
			audio:PlayAirStunt()
			spawnAfkFloorShockwave(hrp.Position, tier.AccentColor, true)
		end

		local leftH = getHandWorldPos(char, hrp, true, Vector3.new(-1.5, 1.5, -0.5))
		local rightH = getHandWorldPos(char, hrp, false, Vector3.new(1.5, 1.5, -0.5))
		local midHand = (leftH + rightH) * 0.5
		local barCF = CFrame.new(midHand) * hrp.CFrame.Rotation
		local bar = workoutParts[1]
		if bar then
			bar.CFrame = barCF
		end
		for i = 2, #workoutParts do
			local pl = workoutParts[i]
			local offX = (pl:GetAttribute("OffX") :: number?) or 0
			pl.CFrame = barCF * CFrame.new(offX, 0, 0)
		end
	elseif tier.Activity == "Treadmill" then
		-- 4) Fiery Turbo Treadmill High-Speed Sprint + Flame Foot-Sparks (NO weird jumping!)
		workoutAnimAngle += dt * (13.5 + workoutTurboBoost * 5.0)
		local stepCycle = math.floor(workoutAnimAngle / math.pi)
		if stepCycle ~= workoutLastCycle then
			workoutLastCycle = stepCycle
			local sideX = if stepCycle % 2 == 0 then -0.65 else 0.65
			local footPos = (hrp.CFrame * CFrame.new(sideX, -2.3, 0.2)).Position
			local trailEnd = (hrp.CFrame * CFrame.new(sideX, -1.8, 3.6)).Position
			spawnEnergyBurstOrb(footPos, trailEnd, if stepCycle % 2 == 0 then Color3.fromRGB(255, 92, 42) else Color3.fromRGB(255, 205, 58), 0.72)
			if stepCycle % 2 == 0 then
				audio:PlayUIClick()
			end
		end
	elseif tier.Activity == "PunchingBag" then
		-- 5) Cosmic Energy Boxing Combos with glowing gloves directly on player's animated fists + rocking Bag!
		workoutAnimAngle += dt * (10.5 + workoutTurboBoost * 4.0)
		local punchCycle = math.floor(workoutAnimAngle / math.pi)
		local bag = if afkFolder then afkFolder:FindFirstChild("Trainer5_CosmicBag") else nil
		if bag and bag:IsA("BasePart") and not cosmicBagBaseCF then
			cosmicBagBaseCF = bag.CFrame
		end
		local bagPos = if bag and bag:IsA("BasePart") then bag.Position else (hrp.CFrame * CFrame.new(0, 0.4, -3.5)).Position
		local isLeftPunch = (punchCycle % 2 == 0)

		-- Attach glowing boxing gloves right onto the player's actual punching hands!
		local leftH = getHandWorldPos(char, hrp, true, Vector3.new(-1.35, 0.35, -1.2))
		local rightH = getHandWorldPos(char, hrp, false, Vector3.new(1.35, 0.35, -1.2))
		if workoutHandleL then
			workoutHandleL.CFrame = CFrame.new(leftH)
		end
		if workoutHandleR then
			workoutHandleR.CFrame = CFrame.new(rightH)
		end

		if punchCycle ~= workoutLastCycle then
			workoutLastCycle = punchCycle
			local startHand = if isLeftPunch then leftH else rightH
			spawnEnergyBurstOrb(startHand, bagPos, if isLeftPunch then Color3.fromRGB(175, 85, 255) else Color3.fromRGB(72, 248, 255), 0.95)
			audio:PlayBounce("PERFECT", 8, false)
			cosmicBagSwing = if isLeftPunch then 0.34 else -0.34
			if bag and bag:IsA("BasePart") then
				spawnAfkFloorShockwave(bagPos + Vector3.new(0, 2.0, 0), tier.AccentColor, workoutTurboBoost > 0.3)
			end
		end

		-- Smoothly rock & damp the hanging Cosmic Punching Bag on every punch!
		cosmicBagSwing *= math.max(0, 1.0 - dt * 6.5)
		if bag and bag:IsA("BasePart") and cosmicBagBaseCF then
			bag.CFrame = cosmicBagBaseCF * CFrame.Angles(0, 0, cosmicBagSwing) * CFrame.new(0, math.abs(cosmicBagSwing) * 0.8, 0)
		end
	elseif tier.Activity == "Meditation" then
		-- 6) Endgame Levitating Thunder-God Meditation (Smooth Lotus Float + Orbiting Golden-Cyan Rings!)
		workoutAnimAngle += dt * (2.8 + workoutTurboBoost * 1.8)
		if pad and pad:IsA("BasePart") then
			local hoverY = pad.Position.Y + 4.8 + math.sin(workoutAnimAngle * 1.6) * 0.65
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, (hoverY - hrp.Position.Y) * 8.0, v.Z)
		end

		local ringA = workoutParts[1]
		local ringB = workoutParts[2]
		if ringA then
			ringA.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(math.rad(18), workoutAnimAngle * 1.3, math.rad(90) + math.sin(workoutAnimAngle) * 0.25)
		end
		if ringB then
			ringB.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(math.rad(-22), -workoutAnimAngle * 1.8, math.rad(90) + math.cos(workoutAnimAngle) * 0.25)
		end
		for oi = 3, #workoutParts do
			local orb = workoutParts[oi]
			local ang = workoutAnimAngle * 2.2 + (oi - 3) * (math.pi * 0.5)
			orb.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(ang) * 3.1, math.sin(ang * 2) * 0.85, math.sin(ang) * 3.1))
		end

		local pulseCycle = math.floor(workoutAnimAngle / (math.pi * 1.5))
		if pulseCycle ~= workoutLastCycle then
			workoutLastCycle = pulseCycle
			spawnAfkFloorShockwave(hrp.Position, Color3.fromRGB(255, 218, 62), true)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if isBouncing or ui:IsModalOpen() then
			if currentAfkTrainerId ~= nil then
				currentAfkTrainerId = nil
				afkTrainRemote:FireServer(nil)
			end
			continue
		end

		local _, hum, hrp = getCharacterParts()
		local lobbyWorld = Workspace:FindFirstChild("LobbyWorld")
		local afkFolder = if lobbyWorld then lobbyWorld:FindFirstChild("AfkTrainingStations") else nil
		if not hum or not hrp or not afkFolder then
			continue
		end

		local foundId: string? = nil
		for _, tier in ipairs(BounceConfig.AFK_TRAINERS) do
			local pad = afkFolder:FindFirstChild(tier.Id)
			if pad and pad:IsA("BasePart") then
				local distXZ = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(pad.Position.X, 0, pad.Position.Z)).Magnitude
				if distXZ <= 3.8 then
					foundId = tier.Id
					break
				end
			end
		end

		if foundId ~= currentAfkTrainerId then
			currentAfkTrainerId = foundId
			if foundId then
				afkTrainRemote:FireServer(foundId)
			else
				afkTrainRemote:FireServer(nil)
			end
		end
	end
end)
end)() -- end Egg/Pet & AFK Training closure
