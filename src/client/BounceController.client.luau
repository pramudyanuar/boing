--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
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
-- BED REFERENCES, FIRE EFFECT & SQUASH-AND-STRETCH ANIMATION
-- =============================================================================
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

local origMattressSize = mattress.Size
local origMattressCF = mattress.CFrame
local origMattressColor = mattress.Color
local origPadCF = if bouncePad then bouncePad.CFrame else nil
local origPadColor = if bouncePad then bouncePad.Color else Color3.fromRGB(100, 245, 255)

local approxRestY = origMattressCF.Position.Y + origMattressSize.Y * 0.5 + 3.0
local skyWorld = SkyWorld.Create(origMattressCF.Position, approxRestY)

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

local function applyBedVisuals(tier: BounceConfig.BedTier): ()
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

local function setBedFireEnabled(enabled: boolean): ()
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

local function playBedSquash(intensity: number, isPerfect: boolean): ()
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

-- =============================================================================
-- PERMANENT META-PROGRESSION PROFILE & GDD RUN STATE
-- =============================================================================
local ownedBeds: { [string]: boolean } = { KasurKapuk = true }
local equippedBedId = "KasurKapuk"
local ownedShoes: { [string]: boolean } = { SandalJepit = true }
local equippedShoeId = "SandalJepit"
local ownedWings: { [string]: boolean } = { TanpaSayap = true }
local equippedWingId = "TanpaSayap"
local ownedPets: { [string]: number } = {}
local petEvolves: { [string]: number } = {}
local equippedPetId = ""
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

local function getEffectiveBedPower(): number
	local bed = getEquippedBed()
	local shoe = getEquippedShoe()
	local wing = getEquippedWing()
	local perEkstra = cardStacks.PerEkstra or 0
	local kometBonus = if kometComboUnlocked then 1.5 else 1.0
	local skillBonus = BounceConfig.GetSkillMultiplier(totalJumpSkill)
	local rebirthPower = BounceConfig.GetRebirthPowerMultiplier(totalRebirths)
	local petDef = if equippedPetId ~= "" then BounceConfig.GetPetDef(equippedPetId) else nil
	local petEvMult = if petDef then BounceConfig.GetPetEvolveMultiplier(petEvolves[petDef.Id] or 0) else 1.0
	local petPower = if petDef then (petDef.PowerMult * petEvMult) else 1.0
	return bed.BasePower * shoe.PowerMult * wing.PowerMult * petPower * skillBonus * rebirthPower * (1 + 0.35 * perEkstra) * kometBonus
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
		getEffectiveBedPower()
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
		OwnedPets = ownedPets,
		PetEvolves = petEvolves,
		EquippedPet = equippedPetId,
		HasDoubleCoins = hasDoubleCoins,
		HasVIP = hasVIP,
	})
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
	if type(profile.OwnedPets) == "table" then
		ownedPets = {}
		for id, val in pairs(profile.OwnedPets) do
			if type(id) == "string" then
				if type(val) == "number" and val > 0 then
					ownedPets[id] = math.floor(val)
				elseif val == true then
					ownedPets[id] = 1
				end
			end
		end
	end
	if type(profile.PetEvolves) == "table" then
		petEvolves = {}
		for id, lvl in pairs(profile.PetEvolves) do
			if type(id) == "string" and type(lvl) == "number" then
				petEvolves[id] = math.clamp(math.floor(lvl), 0, BounceConfig.PET_MAX_EVOLVE)
			end
		end
	end
	if type(profile.EquippedPet) == "string" and (profile.EquippedPet == "" or (ownedPets[profile.EquippedPet] or 0) > 0) then
		equippedPetId = profile.EquippedPet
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
	companions:SetActivePet(equippedPetId, petEvolves[equippedPetId] or 0)
	refreshHUDState()
end

local function grantRunSkyCoins(rawAmount: number): number
	local magnetMult = 1.0 + (cardStacks.MagnetKoin or 0) * 0.50
	local feverCoinMult = if perfectStreak >= BounceConfig.FEVER_PERFECT_STREAK then 3.0 else 1.0
	local amount = math.max(1, math.floor(rawAmount * magnetMult * feverCoinMult + 0.5))
	runSkyCoins += amount
	return amount
end

local function submitRunToServer(endingId: string?): number
	local ok, coinsAwarded, updatedProfile = pcall(function()
		return finishRunFunc:InvokeServer(runMaxAltitude, runMaxCombo, runSkyCoins, endingId, runPerfectCount, bakarKasurSurviveSec)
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

		-- Exact GDD Polynomial Height Formula!
		currentApexMeters = recomputeApexFromGDD()
		cameraPunch = if pendingUltra or isCritical then 1.45 else 1.0
		if ui:IsCameraShakeEnabled() then
			juice:AddShake(math.min(1.0, 0.35 + highAltShake + (if pendingUltra or isCritical then 0.35 else 0)))
		end
		if pendingUltra or isCritical then
			ui:FlashScreen(Color3.fromRGB(255, 232, 110))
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

		currentApexMeters = recomputeApexFromGDD()
		cameraPunch = if isCritical then 0.9 else 0.45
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
		currentFlipTurns = 0
		currentSpinYaw = 0
		cameraPunch = 0.55
		playBedSquash(0.7, false)
	else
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
			juice:AddShake(0.45)
		end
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

	-- Convert run progress to Coins asynchronously when stopping manually
	if not skipSubmit and wasRunning and not wasGameOver and (runMaxAltitude > 0 or runScore > 0 or runSkyCoins > 0) then
		local snapAlt = runMaxAltitude
		local snapCombo = runMaxCombo
		local snapSky = runSkyCoins
		local snapPerf = runPerfectCount
		local snapFire = bakarKasurSurviveSec
		task.spawn(function()
			local ok, coinsAwarded, updatedProfile = pcall(function()
				return finishRunFunc:InvokeServer(snapAlt, snapCombo, snapSky, nil, snapPerf, snapFire)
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
	ui:SetNightmareMode(false)
	ui:SetTimingNeedleHidden(false)
	ui:UpdateRocketFuel(false, 0, false)
	ui:UpdateWindLines(0, 0, true)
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
		hum.PlatformStand = false
		hum.AutoRotate = true
		hum.WalkSpeed = 16
		hum.JumpPower = 50
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		-- Only snap back onto the BounceBed if exiting an actual bounce run (never hijack Lobby spawn!)
		if wasRunning or wasGameOver then
			local restY = computeRestY(hum, hrp)
			hrp.CFrame = CFrame.new(origMattressCF.Position.X, restY + 0.5, origMattressCF.Position.Z)
		end
	end

	-- Explicitly restore default Roblox follow camera to the player's Humanoid!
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

	-- Restore Breakable Bedroom Roof for the fresh 20-40s "Atap Jebol!" moment
	local launchpad = Workspace:FindFirstChild("LaunchpadWorld")
	if launchpad then
		local roof = launchpad:FindFirstChild("BreakableRoof")
		if roof and roof:IsA("BasePart") then
			roof.Transparency = 0.25
		end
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

	setupAntiGravity(char, hrp)

	local restY = computeRestY(hum, hrp)
	hrp.CFrame = CFrame.new(origMattressCF.Position.X, restY, origMattressCF.Position.Z)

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

	-- Instant-Start with SPACE only when standing near the BounceBed (so you can jump freely while exploring the 3D Lobby!)
	if not isBouncing and not isGameOver and input.KeyCode == Enum.KeyCode.Space then
		local _, _, hrp = getCharacterParts()
		if hrp and (hrp.Position - origMattressCF.Position).Magnitude <= 16 then
			startBounce()
			return
		end
	end

	if isBounceInputType(input) then
		handleBouncePress()
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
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

localPlayer.CharacterAdded:Connect(function(character: Model)
	stopBounce(true)
	bindCharacterDeath(character)
	task.delay(0.25, function()
		if character.Parent then
			local wing = getEquippedWing()
			local shoe = getEquippedShoe()
			companions:SetPlayerWings(character, wing.HasWings, wing.WingColor, wing.WingMaterial, wing.Id)
			companions:SetPlayerShoes(character, shoe.Id, shoe.AccentColor)
		end
	end)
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
			if typeof(dx) == "number" and typeof(dy) == "number" and typeof(dz) == "number" then
				lastTeleportTime = now
				ui:SetShopVisible(false)
				ui:FlashScreen(Color3.fromRGB(120, 235, 255))
				audio:PlayAirStunt()
				char:PivotTo(CFrame.new(dx, dy + 1.5, dz))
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

		local animTime = 0
		RunService.RenderStepped:Connect(function(dt: number)
			if isBouncing then
				return
			end
			animTime += dt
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
	local safeDt = math.min(dt, 0.05)
	local isFeverNow = isBouncing and (perfectStreak >= BounceConfig.FEVER_PERFECT_STREAK)
	audio:SetDucked(isPausedForDraft or isGameOver or ui:IsModalOpen())

	if not isBouncing then
		audio:Update(safeDt, false, 0, false, false)
		if not isGameOver then
			local _, _, hrp = getCharacterParts()
			if hrp then
				local distToBed = (hrp.Position - origMattressCF.Position).Magnitude
				ui:SetNearBedPrompt(distToBed <= 16)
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
		if (cardStacks.BakarKasur or 0) > 0 then
			bakarKasurSurviveSec += safeDt
		end

		-- Balon Ulang Tahun slows down descent (u >= 0.5) so player gets breathing room!
		local balonStacks = cardStacks.BalonUlangTahun or 0
		local stepDt = safeDt
		if balonStacks > 0 and (elapsedInCycle / flightDuration) >= 0.50 then
			stepDt *= (0.78 ^ balonStacks)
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
		if ui:IsCameraShakeEnabled() then
			juice:AddShake(0.6)
		end
		juice:BurstFoot(32, "Combo")
		ui:FlashScreen(Color3.fromRGB(255, 240, 175))
		ui:ShowMilestoneBanner("💥 ATAP KAMAR JEBOL! LANGIT TERBUKA!", 25, Color3.fromRGB(255, 220, 95))
		audio:PlayMilestone()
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

	-- Lock X & Z strictly to BounceBed center while doing acrobatic 360 flips on Y!
	local restY = computeRestY(hum, hrp)
	local worldY = restY + heightMeters * BounceConfig.STUDS_PER_METER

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
	hrp.CFrame = CFrame.new(origMattressCF.Position.X, worldY, origMattressCF.Position.Z)
		* CFrame.Angles(flipPitch, spinYaw, 0)

	-- Update SkyWorld coins, Boost Rings & Interactive Sky Obstacles (Balloon / Plane / Satellite / UFO)!
	if not isPausedForDraft then
		local collectedRawCoins, boostRingHits = skyWorld:Update(safeDt, worldY, currentApexMeters)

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
			runScore += math.floor(150 * getScoreMultiplier())
			grantRunSkyCoins(10 * boostRingHits)
			cameraPunch = 0.85
			if ui:IsCameraShakeEnabled() then
				juice:AddShake(0.35)
			end
			juice:BurstFoot(26, "Rainbow")
			audio:PlayAirStunt()
			ui:ShowJudgment("PERFECT", "⚡ BOOST RING! +12% & +10 C", true)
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
		local camPos = Vector3.new(
			origMattressCF.Position.X,
			worldY + 4.5 - verticalDir * 2.5,
			origMattressCF.Position.Z + zoomBack
		) + shakeOffset
		local lookTarget = Vector3.new(
			origMattressCF.Position.X,
			worldY + 1.0,
			origMattressCF.Position.Z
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
			inArena = (dx * dx + dz * dz) < (140 * 140)
		end

		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= localPlayer and other.Character then
				local otherHrp = other.Character:FindFirstChild("HumanoidRootPart")
				local otherInArena = false
				if otherHrp and otherHrp:IsA("BasePart") then
					local odx = otherHrp.Position.X - origMattressCF.Position.X
					local odz = otherHrp.Position.Z - origMattressCF.Position.Z
					otherInArena = (odx * odx + odz * odz) < (140 * 140)
				end
				-- Hide other players whenever YOU are in the Bounce Arena OR whenever THEY are in the Bounce Arena!
				setOtherCharacterHidden(other.Character, inArena or otherInArena)
			end
		end
	end
end)

-- Handle live Roblox Store monetization completions (Revive, Game Passes & Robux Mythic Egg!)
monetizationEvent.OnClientEvent:Connect(function(kind: unknown, updatedProfile: unknown, extraA: unknown, extraB: unknown)
	if type(updatedProfile) == "table" then
		applyProfileFromServer(updatedProfile)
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
		audio:PlayLevelUp()
		ui:ShowEggHatchReveal(extraA, extraB == true, "💎 Telur Mythic Robux Terbuka!")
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

local isHatchingEgg = false
local function requestHatchEgg(eggId: string): ()
	if isHatchingEgg or isBouncing then
		return
	end
	isHatchingEgg = true
	local ok, success, msg, hatchedPetId, isDuplicate, updatedProfile = pcall(function()
		return hatchEggFunc:InvokeServer(eggId)
	end)
	isHatchingEgg = false
	if ok and updatedProfile then
		applyProfileFromServer(updatedProfile)
	end
	if ok and success and type(hatchedPetId) == "string" then
		audio:PlayLevelUp()
		ui:ShowEggHatchReveal(hatchedPetId, isDuplicate == true, tostring(msg or ""))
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
		audio:PlayCoin(5)
		ui:ShowJudgment("PERFECT", "🛠️ ADMIN: " .. tostring(msg), false)
	end
end)

-- =============================================================================
-- 🥚 EGG HATCHING, PET EQUIP & EVOLVE CLIENT HANDLERS (+ 3D Egg Stand Prompts!)
-- =============================================================================
ui:OnHatchEgg(requestHatchEgg)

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
	local eggStand = lobbyWorld:WaitForChild("EggHatchStand", 10)
	if not eggStand then
		return
	end
	for _, desc in ipairs(eggStand:GetDescendants()) do
		if desc:IsA("ProximityPrompt") then
			local eId = desc:GetAttribute("EggId")
			if type(eId) == "string" then
				desc.Triggered:Connect(function()
					requestHatchEgg(eId)
				end)
			end
		end
	end
end)

-- =============================================================================
-- 🏋️ AFK TRAINING CLIENT CONTROLLER (3D Spinning Jump Rope per Tier + Auto-Jump!)
-- =============================================================================
local currentAfkTrainerId: string? = nil
local ropeModel: Model? = nil
local ropeSegments: { Part } = {}
local ropeHandleL: Part? = nil
local ropeHandleR: Part? = nil
local ropeTierId: string? = nil
local ropeSpinAngle = 0
local ropeLastJumpCycle = -1

local function destroyJumpRope(): ()
	if ropeModel then
		ropeModel:Destroy()
		ropeModel = nil
	end
	table.clear(ropeSegments)
	ropeHandleL = nil
	ropeHandleR = nil
	ropeTierId = nil
end

local function createJumpRopeForTier(tierId: string): ()
	destroyJumpRope()
	local m = Instance.new("Model")
	m.Name = "AfkJumpRope3D"
	m.Parent = Workspace
	ropeModel = m
	ropeTierId = tierId

	-- Unique rope style per Tier!
	local ropeColor = Color3.fromRGB(56, 217, 108)
	local ropeMat = Enum.Material.SmoothPlastic
	local ropeThick = 0.16
	local handleCol = Color3.fromRGB(168, 112, 62)
	local addFire = false
	local addSparkles = false

	if tierId == "Trainer2_MiniTramp" then
		-- Tier 2: Glowing Speed Neon Blue Rope!
		ropeColor = Color3.fromRGB(77, 195, 255)
		ropeMat = Enum.Material.Neon
		ropeThick = 0.18
		handleCol = Color3.fromRGB(40, 110, 220)
		addSparkles = true
	elseif tierId == "Trainer3_GymPegas" then
		-- Tier 3: Heavy Golden Chain Rope!
		ropeColor = Color3.fromRGB(255, 195, 45)
		ropeMat = Enum.Material.Metal
		ropeThick = 0.24
		handleCol = Color3.fromRGB(48, 42, 68)
		addSparkles = true
	elseif tierId == "Trainer4_Gravitasi" then
		-- Tier 4: Blazing Fire Rope!
		ropeColor = Color3.fromRGB(255, 80, 45)
		ropeMat = Enum.Material.Neon
		ropeThick = 0.22
		handleCol = Color3.fromRGB(35, 22, 26)
		addFire = true
	elseif tierId == "Trainer5_Kosmik" then
		-- Tier 5: Cosmic Rainbow Galaxy Rope!
		ropeColor = Color3.fromRGB(175, 95, 255)
		ropeMat = Enum.Material.Neon
		ropeThick = 0.26
		handleCol = Color3.fromRGB(255, 215, 90)
		addSparkles = true
	end

	local function makeRopePart(name: string, sz: Vector3, col: Color3, mat: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = name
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

	ropeHandleL = makeRopePart("HandleL", Vector3.new(0.24, 0.24, 0.85), handleCol, Enum.Material.SmoothPlastic)
	ropeHandleR = makeRopePart("HandleR", Vector3.new(0.24, 0.24, 0.85), handleCol, Enum.Material.SmoothPlastic)

	local segCount = 10
	for i = 1, segCount do
		local seg = makeRopePart("RopeSeg_" .. tostring(i), Vector3.new(ropeThick, ropeThick, 1.0), ropeColor, ropeMat)
		if addFire and (i == 5 or i == 6) then
			local f = Instance.new("Fire")
			f.Size = 2.6
			f.Heat = 6
			f.Color = Color3.fromRGB(255, 130, 35)
			f.SecondaryColor = Color3.fromRGB(255, 45, 20)
			f.Parent = seg
		end
		if addSparkles and (i == 3 or i == 5 or i == 8) then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = ropeColor
			sp.Parent = seg
		end
		table.insert(ropeSegments, seg)
	end
end

afkTrainRemote.OnClientEvent:Connect(function(newSkill: number, gained: number, infoText: string?)
	if type(newSkill) == "number" then
		totalJumpSkill = newSkill
		refreshHUDState()
	end
	if type(gained) == "number" and gained > 0 then
		local mult = BounceConfig.GetSkillMultiplier(totalJumpSkill)
		audio:PlayCoin(math.floor(math.log10(1 + gained) * 4))
		ui:ShowJudgment(
			"PERFECT",
			string.format("⚡ +%d SKILL! (Total: %d • Bonus x%.2f)", gained, totalJumpSkill, mult),
			false
		)
	elseif type(infoText) == "string" and infoText ~= "" then
		ui:ShowJudgment("MISS", infoText, false)
	end
end)

-- Smooth 60 FPS 3D Spinning Jump Rope animation synced to rhythmic jumps!
RunService.RenderStepped:Connect(function(dt: number)
	if not currentAfkTrainerId or isBouncing or ui:IsModalOpen() then
		if ropeModel then
			destroyJumpRope()
		end
		return
	end

	local tier = BounceConfig.GetAfkTrainer(currentAfkTrainerId)
	local _, hum, hrp = getCharacterParts()
	if not tier or totalJumpSkill < tier.MinSkill or not hum or not hrp then
		if ropeModel then
			destroyJumpRope()
		end
		return
	end

	if ropeTierId ~= currentAfkTrainerId then
		createJumpRopeForTier(currentAfkTrainerId)
		ropeSpinAngle = 0
		ropeLastJumpCycle = -1
	end

	-- Faster spin speed on higher tiers!
	local spinSpeed = 5.8 + (if tier.SkillPerSec >= 60 then 2.4 elseif tier.SkillPerSec >= 15 then 1.4 else 0.4)
	ropeSpinAngle += dt * spinSpeed

	-- Trigger character jump right as the rope swings down toward their feet!
	local cycle = math.floor((ropeSpinAngle + 0.55) / (math.pi * 2))
	if cycle ~= ropeLastJumpCycle then
		ropeLastJumpCycle = cycle
		hum.Jump = true
		audio:PlayBounce("GOOD", 3, false)
	end

	local rootCF = hrp.CFrame
	local leftHand = (rootCF * CFrame.new(-1.85, -0.15, -0.35)).Position
	local rightHand = (rootCF * CFrame.new(1.85, -0.15, -0.35)).Position
	if ropeHandleL then
		ropeHandleL.CFrame = CFrame.new(leftHand) * rootCF.Rotation
	end
	if ropeHandleR then
		ropeHandleR.CFrame = CFrame.new(rightHand) * rootCF.Rotation
	end

	-- Compute parabolic 3D rope arc swinging 360 degrees around the player!
	local arcRadius = 3.85
	local dirUp = rootCF.UpVector
	local dirFwd = rootCF.LookVector
	local swingVec = dirFwd * math.cos(ropeSpinAngle) + dirUp * math.sin(ropeSpinAngle)

	local segCount = #ropeSegments
	local isRainbow = (currentAfkTrainerId == "Trainer5_Kosmik")
	local prevPt = leftHand
	for i = 1, segCount do
		local t = i / segCount
		local basePt = leftHand:Lerp(rightHand, t)
		local arch = math.sin(t * math.pi)
		local nextPt = basePt + swingVec * (arch * arcRadius)
		local mid = (prevPt + nextPt) * 0.5
		local dist = math.max(0.05, (nextPt - prevPt).Magnitude)
		local seg = ropeSegments[i]
		seg.Size = Vector3.new(seg.Size.X, seg.Size.Y, dist + 0.08)
		seg.CFrame = CFrame.lookAt(mid, nextPt)
		if isRainbow then
			seg.Color = Color3.fromHSV((os.clock() * 0.65 + t * 0.6) % 1, 0.85, 1.0)
		end
		prevPt = nextPt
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
