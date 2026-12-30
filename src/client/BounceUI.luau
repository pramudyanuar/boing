--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))
local UpgradeCards = require(ReplicatedStorage:WaitForChild("UpgradeCards"))

export type JudgmentGrade = "PERFECT" | "GOOD" | "MISS" | "SHIELDED"
export type UpgradeCardDef = UpgradeCards.UpgradeCardDef

export type ShopCategory = "Bed" | "Shoe" | "Wing" | "Rebirth"

export type ShopState = {
	Coins: number,
	BestHeight: number,
	Rebirths: number,
	OwnedBeds: { [string]: boolean },
	EquippedBed: string,
	OwnedShoes: { [string]: boolean },
	EquippedShoe: string,
	OwnedWings: { [string]: boolean },
	EquippedWing: string,
	UnlockedEndings: { [string]: boolean },
}

export type GameOverSummary = {
	EndingId: string?,
	EndingTitle: string,
	EndingFlavor: string,
	MaxAltitudeMeters: number,
	TotalScore: number,
	CoinsEarned: number,
}

export type PetInstance = {
	Uid: string,
	PetId: string,
	Evolve: number,
}

export type ExtrasState = {
	Coins: number?,
	LoginStreak: number,
	CanClaimDailyLogin: boolean,
	MissionProgress: { [string]: number },
	MissionClaimed: { [string]: boolean },
	CareerStats: { [string]: number }?,
	CareerClaimed: { [string]: boolean }?,
	UnlockedEndings: { [string]: boolean },
	PetInventory: { PetInstance }?,
	EquippedPetUids: { string }?,
	HasDoubleCoins: boolean,
	HasVIP: boolean,
	HasExtraPetSlots: boolean?,
	HasLuckyPass: boolean?,
	HasSuperLuckyPass: boolean?,
	HasTripleHatch: boolean?,
	HasAutoHatch: boolean?,
	HasVipArena: boolean?,
	LuckMult: number?,
	LuckPotionRemaining: number?,
}

export type BounceUIHandle = {
	ScreenGui: ScreenGui,
	UpdateAltitude: (self: BounceUIHandle, meters: number, bestMeters: number, zoneName: string, zoneColor: Color3) -> (),
	UpdateCombo: (self: BounceUIHandle, combo: number) -> (),
	UpdateXP: (self: BounceUIHandle, level: number, currentXP: number, requiredXP: number) -> (),
	UpdateResources: (self: BounceUIHandle, coins: number, score: number, shields: number, lives: number?, maxLives: number?) -> (),
	UpdateSkillSummary: (self: BounceUIHandle, jumpSkill: number, skillMult: number, bedName: string, shoeName: string, wingName: string, totalPower: number, bedId: string?, shoeId: string?, wingId: string?) -> (),
	UpdateLuckSummary: (self: BounceUIHandle, luckMult: number, potionRemainingSec: number) -> (),
	SetGravityWarning: (self: BounceUIHandle, visible: boolean, capMeters: number?) -> (),
	UpdateGravity: (self: BounceUIHandle, visible: boolean, gravG: number, label: string, accent: Color3, mode: string, showSlamBtn: boolean, slamBonusPct: number) -> (),
	OnGravitySlamHold: (self: BounceUIHandle, callback: (holding: boolean) -> ()) -> (),
	UpdateActiveBadges: (self: BounceUIHandle, stacks: { [string]: number }) -> (),
	UpdateRocketFuel: (self: BounceUIHandle, visible: boolean, fuel01: number, isThrusting: boolean) -> (),
	SetTimingVisible: (self: BounceUIHandle, visible: boolean) -> (),
	UpdateTimingIndicator: (self: BounceUIHandle, deltaTimeSec: number, perfectScale: number?) -> (),
	ShowJudgment: (self: BounceUIHandle, grade: JudgmentGrade, subtitle: string?, isCritical: boolean?) -> (),
	ShowMilestoneBanner: (self: BounceUIHandle, titleText: string, bonusCoins: number, accentColor: Color3?) -> (),
	ShowTrueEndingBanner: (self: BounceUIHandle) -> (),
	UpdateWindLines: (self: BounceUIHandle, dt: number, intensity01: number, isAscending: boolean) -> (),
	SetFeverMode: (self: BounceUIHandle, active: boolean) -> (),
	SetNightmareMode: (self: BounceUIHandle, active: boolean) -> (),
	SetTimingNeedleHidden: (self: BounceUIHandle, hidden: boolean) -> (),
	IsCameraShakeEnabled: (self: BounceUIHandle) -> boolean,
	UpdateMission: (self: BounceUIHandle, title: string, progressText: string, ratio01: number, rewardCoins: number) -> (),
	ShowMissionComplete: (self: BounceUIHandle, title: string, rewardCoins: number) -> (),
	SetAirStuntVisible: (self: BounceUIHandle, visible: boolean, customText: string?) -> (),
	FlashScreen: (self: BounceUIHandle, color: Color3?) -> (),
	PlayLoseLifeAnimation: (self: BounceUIHandle, livesLeft: number, maxLives: number) -> (),
	SetBounceButtonState: (self: BounceUIHandle, isBouncing: boolean) -> (),
	OnToggleBounce: (self: BounceUIHandle, callback: () -> ()) -> (),
	ShowCardDraft: (self: BounceUIHandle, levelReached: number, cards: { UpgradeCardDef }, canReroll: boolean, onPick: (card: UpgradeCardDef) -> (), onReroll: (() -> ())?) -> (),
	HideCardDraft: (self: BounceUIHandle) -> (),
	ShowGameOver: (self: BounceUIHandle, summary: GameOverSummary, onPlayAgain: () -> (), onExit: () -> (), onRevive: (() -> ())?) -> (),
	HideGameOver: (self: BounceUIHandle) -> (),
	IsModalOpen: (self: BounceUIHandle) -> boolean,
	SetShopVisible: (self: BounceUIHandle, visible: boolean) -> (),
	OpenShopTab: (self: BounceUIHandle, tab: ShopCategory) -> (),
	SetNearBedPrompt: (self: BounceUIHandle, isNearBed: boolean) -> (),
	RefreshShop: (self: BounceUIHandle, state: ShopState) -> (),
	RefreshExtras: (self: BounceUIHandle, state: ExtrasState) -> (),
	OnBuyUpgrade: (self: BounceUIHandle, callback: (itemId: string, category: ShopCategory) -> ()) -> (),
	OnRebirth: (self: BounceUIHandle, callback: () -> ()) -> (),
	OnAdminAction: (self: BounceUIHandle, callback: (action: string) -> ()) -> (),
	OnClaimDailyLogin: (self: BounceUIHandle, callback: () -> ()) -> (),
	OnClaimDailyMission: (self: BounceUIHandle, callback: (missionId: string) -> ()) -> (),
	OnBuyPass: (self: BounceUIHandle, callback: (productKey: string) -> ()) -> (),
	OnHatchEgg: (self: BounceUIHandle, callback: (eggId: string) -> ()) -> (),
	OnEquipPet: (self: BounceUIHandle, callback: (petId: string) -> ()) -> (),
	OnEquipBestPets: (self: BounceUIHandle, callback: () -> ()) -> (),
	OnDeletePets: (self: BounceUIHandle, callback: (uids: { string }) -> ()) -> (),
	OnEvolvePet: (self: BounceUIHandle, callback: (petId: string) -> ()) -> (),
	OnHatchAudio: (self: BounceUIHandle, tickCb: (progress01: number) -> (), revealCb: (rarity: string) -> ()) -> (),
	OpenPetsModal: (self: BounceUIHandle) -> (),
	OpenGachaModal: (self: BounceUIHandle) -> (),
	UpdateGachaState: (self: BounceUIHandle, coins: number, pity: number, tickets: number, freeNextTime: number) -> (),
	OnGachaSpin: (self: BounceUIHandle, callback: (pkgId: string) -> ()) -> (),
	PlayGachaResults: (self: BounceUIHandle, rewardIds: { string }, statusMsg: string) -> (),
	SetGachaFeedback: (self: BounceUIHandle, text: string, isError: boolean) -> (),
	ShowEggHatchReveal: (self: BounceUIHandle, petId: string, isDuplicate: boolean, msg: string, eggId: string?, luckMult: number?, evolveLevel: number?) -> (),
	UpdatePlaytimeState: (self: BounceUIHandle, elapsedSec: number, claimedMap: { [string]: boolean }) -> (),
	OnClaimPlaytimeReward: (self: BounceUIHandle, callback: (rewardId: string) -> ()) -> (),
	OnToggleMusic: (self: BounceUIHandle, callback: (enabled: boolean) -> ()) -> (),
	OnToggleSfx: (self: BounceUIHandle, callback: (enabled: boolean) -> ()) -> (),
	OnUIClick: (self: BounceUIHandle, callback: () -> ()) -> (),
	SetShopFeedback: (self: BounceUIHandle, text: string, isError: boolean) -> (),
}

local BounceUI = {}

local function formatNumber(n: number): string
	local safeN = if type(n) == "number" then n else 0
	local rounded = math.floor(safeN + 0.5)
	local formatted = tostring(rounded)
	while true do
		local nextStr, count = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextStr
		if count == 0 then
			break
		end
	end
	return formatted
end

local function addCorner(parent: Instance, radiusPx: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radiusPx)
	corner.Parent = parent
	return corner
end

local function addStroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function addGradient(parent: Instance, topColor: Color3, botColor: Color3, rotation: number?): UIGradient
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, topColor),
		ColorSequenceKeypoint.new(1, botColor),
	})
	grad.Rotation = rotation or 90
	grad.Parent = parent
	return grad
end

local function addGlossStrip(parent: Instance, heightPx: number?, zIndex: number?): Frame
	local gloss = Instance.new("Frame")
	gloss.Name = "GlossStrip"
	gloss.Position = UDim2.fromOffset(8, 4)
	gloss.Size = UDim2.new(1, -16, 0, heightPx or 10)
	gloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	gloss.BackgroundTransparency = 0.72
	gloss.BorderSizePixel = 0
	gloss.ZIndex = zIndex or 2
	gloss.Parent = parent
	addCorner(gloss, math.floor((heightPx or 10) * 0.5))
	return gloss
end

-- Crisp subtle bottom bevel bar (NEVER covers parent text in Sibling ZIndex mode!)
local function addToyShadow(parent: GuiObject, radiusPx: number, depthPx: number?): Frame
	local bevel = Instance.new("Frame")
	bevel.Name = "ToyBevel"
	bevel.AnchorPoint = Vector2.new(0.5, 1)
	bevel.Position = UDim2.new(0.5, 0, 1, -2)
	bevel.Size = UDim2.new(1, -12, 0, math.min(depthPx or 4, 4))
	bevel.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
	bevel.BackgroundTransparency = 0.78
	bevel.BorderSizePixel = 0
	bevel.ZIndex = parent.ZIndex
	bevel.Parent = parent
	addCorner(bevel, math.max(2, math.floor(radiusPx * 0.3)))
	return bevel
end

function BounceUI.Create(): BounceUIHandle
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local existing = playerGui:FindFirstChild("BounceHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BounceHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- =========================================================================
	-- 0. PLAYFUL CARTOON ARCADE TITLE HERO (Tilted logo + ribbon + idle bob!)
	-- =========================================================================
	local titleHero = Instance.new("Frame")
	titleHero.Name = "TitleHero"
	titleHero.AnchorPoint = Vector2.new(0.5, 0)
	titleHero.Position = UDim2.new(0.5, 0, 0, 22)
	titleHero.Size = UDim2.fromOffset(440, 124)
	titleHero.BackgroundTransparency = 1
	titleHero.ZIndex = 10
	titleHero.Parent = screenGui

	;(function()
		local heroShadow = Instance.new("TextLabel")
		heroShadow.BackgroundTransparency = 1
		heroShadow.AnchorPoint = Vector2.new(0.5, 0)
		heroShadow.Position = UDim2.new(0.5, 4, 0, 6)
		heroShadow.Size = UDim2.new(1, 0, 0, 74)
		heroShadow.Rotation = -3
		heroShadow.Font = Enum.Font.GothamBlack
		heroShadow.Text = "BOING!"
		heroShadow.TextColor3 = Color3.fromRGB(24, 20, 48)
		heroShadow.TextSize = 72
		heroShadow.ZIndex = 10
		heroShadow.Parent = titleHero

		local heroMain = Instance.new("TextLabel")
		heroMain.BackgroundTransparency = 1
		heroMain.AnchorPoint = Vector2.new(0.5, 0)
		heroMain.Position = UDim2.new(0.5, 0, 0, 0)
		heroMain.Size = UDim2.new(1, 0, 0, 74)
		heroMain.Rotation = -3
		heroMain.Font = Enum.Font.GothamBlack
		heroMain.Text = "BOING!"
		heroMain.TextColor3 = Color3.fromRGB(255, 255, 255)
		heroMain.TextSize = 72
		heroMain.TextStrokeColor3 = Color3.fromRGB(28, 22, 54)
		heroMain.TextStrokeTransparency = 0
		heroMain.ZIndex = 11
		heroMain.Parent = titleHero
		addGradient(heroMain, Color3.fromRGB(255, 245, 115), Color3.fromRGB(255, 152, 42), 90)

		local heroRibbon = Instance.new("Frame")
		heroRibbon.AnchorPoint = Vector2.new(0.5, 0)
		heroRibbon.Position = UDim2.new(0.5, 8, 0, 76)
		heroRibbon.Size = UDim2.fromOffset(278, 34)
		heroRibbon.Rotation = 2
		heroRibbon.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		heroRibbon.ZIndex = 11
		heroRibbon.Parent = titleHero
		addCorner(heroRibbon, 17)
		addStroke(heroRibbon, Color3.fromRGB(105, 225, 255), 3, 0)
		addToyShadow(heroRibbon, 17, 4)

		local heroSub = Instance.new("TextLabel")
		heroSub.BackgroundTransparency = 1
		heroSub.Size = UDim2.fromScale(1, 1)
		heroSub.Font = Enum.Font.GothamBlack
		heroSub.Text = "🚀 BOUNCE TO SPACE"
		heroSub.TextColor3 = Color3.fromRGB(130, 238, 255)
		heroSub.TextSize = 19
		heroSub.TextStrokeColor3 = Color3.fromRGB(14, 16, 34)
		heroSub.TextStrokeTransparency = 0.2
		heroSub.ZIndex = 12
		heroSub.Parent = heroRibbon
	end)()

	-- Gentle lively floating bob on the hero logo while in lobby
	task.spawn(function()
		local t = 0
		while titleHero.Parent do
			local dt = RunService.RenderStepped:Wait()
			if titleHero.Visible then
				t += dt * 2.4
				titleHero.Position = UDim2.new(0.5, 0, 0, 22 + math.sin(t) * 4.5)
			end
		end
	end)

	-- Nightmare Fog Overlay (Mimpi Buruk card!)
	local nightmareOverlay = Instance.new("Frame")
	nightmareOverlay.Name = "NightmareFog"
	nightmareOverlay.Size = UDim2.fromScale(1, 1)
	nightmareOverlay.BackgroundColor3 = Color3.fromRGB(16, 6, 28)
	nightmareOverlay.BackgroundTransparency = 0.52
	nightmareOverlay.Visible = false
	nightmareOverlay.ZIndex = 1
	nightmareOverlay.Parent = screenGui

	-- Compact Bottom-Right Settings Bar (Music, SFX, Camera Shake toggles!)
	local musicEnabled = true
	local sfxEnabled = true
	local shakeEnabled = true
	local musicToggleCb: ((enabled: boolean) -> ())? = nil
	local sfxToggleCb: ((enabled: boolean) -> ())? = nil
	local uiClickCb: (() -> ())? = nil

	local function playUiClick(): ()
		if uiClickCb then
			uiClickCb()
		end
	end

	-- Responsive viewport scaling helper so modals & card draft fit mobile, tablet & desktop cleanly!
	local responsiveScales: { { Scale: UIScale, RefW: number, RefH: number, MinScale: number } } = {}
	local function attachResponsiveScale(target: GuiObject, refW: number, refH: number, minScale: number?): UIScale
		local sc = Instance.new("UIScale")
		sc.Scale = 1
		sc.Parent = target
		table.insert(responsiveScales, {
			Scale = sc,
			RefW = refW,
			RefH = refH,
			MinScale = minScale or 0.56,
		})
		return sc
	end

	local function updateResponsiveScales(): ()
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		if vp.X <= 0 or vp.Y <= 0 then
			return
		end
		for _, entry in ipairs(responsiveScales) do
			local s = math.min(vp.X / entry.RefW, vp.Y / entry.RefH)
			entry.Scale.Scale = math.clamp(s, entry.MinScale, 1.06)
		end
	end

	local function bindCameraViewport(): ()
		local cam = Workspace.CurrentCamera
		if cam then
			cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScales)
			updateResponsiveScales()
		end
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCameraViewport)

	;(function()
		local settingsDock = Instance.new("Frame")
		settingsDock.Name = "SettingsDock"
		settingsDock.AnchorPoint = Vector2.new(1, 1)
		settingsDock.Position = UDim2.new(1, -20, 1, -20)
		settingsDock.Size = UDim2.fromOffset(296, 40)
		settingsDock.BackgroundTransparency = 1
		settingsDock.ZIndex = 12
		settingsDock.Parent = screenGui

		local settingsLayout = Instance.new("UIListLayout")
		settingsLayout.FillDirection = Enum.FillDirection.Horizontal
		settingsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		settingsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		settingsLayout.Padding = UDim.new(0, 8)
		settingsLayout.Parent = settingsDock

		local function makeSettingChip(name: string, label: string, width: number): TextButton
			local btn = Instance.new("TextButton")
			btn.Name = name
			btn.Size = UDim2.fromOffset(width, 40)
			btn.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
			btn.Font = Enum.Font.GothamBlack
			btn.Text = label
			btn.TextColor3 = Color3.fromRGB(30, 27, 58)
			btn.TextSize = 13
			btn.ZIndex = 13
			btn.Parent = settingsDock
			addCorner(btn, 14)
			addStroke(btn, Color3.fromRGB(30, 27, 58), 2.8, 0)
			addToyShadow(btn, 14, 4)
			return btn
		end

		local musicToggleBtn = makeSettingChip("MusicToggleBtn", "🎵 ON", 84)
		local sfxToggleBtn = makeSettingChip("SfxToggleBtn", "🔊 ON", 84)
		local shakeToggleBtn = makeSettingChip("ShakeToggleBtn", "📳 SHAKE", 108)

		musicToggleBtn.Activated:Connect(function()
			musicEnabled = not musicEnabled
			musicToggleBtn.Text = if musicEnabled then "🎵 ON" else "🎵 OFF"
			musicToggleBtn.BackgroundColor3 = if musicEnabled then Color3.fromRGB(255, 245, 228) else Color3.fromRGB(255, 212, 214)
			musicToggleBtn.TextColor3 = if musicEnabled then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(180, 42, 52)
			playUiClick()
			if musicToggleCb then
				musicToggleCb(musicEnabled)
			end
		end)

		sfxToggleBtn.Activated:Connect(function()
			sfxEnabled = not sfxEnabled
			sfxToggleBtn.Text = if sfxEnabled then "🔊 ON" else "🔇 OFF"
			sfxToggleBtn.BackgroundColor3 = if sfxEnabled then Color3.fromRGB(255, 245, 228) else Color3.fromRGB(255, 212, 214)
			sfxToggleBtn.TextColor3 = if sfxEnabled then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(180, 42, 52)
			if sfxToggleCb then
				sfxToggleCb(sfxEnabled)
			end
			if sfxEnabled then
				playUiClick()
			end
		end)

		shakeToggleBtn.Activated:Connect(function()
			shakeEnabled = not shakeEnabled
			shakeToggleBtn.Text = if shakeEnabled then "📳 SHAKE" else "📳 OFF"
			shakeToggleBtn.BackgroundColor3 = if shakeEnabled then Color3.fromRGB(255, 245, 228) else Color3.fromRGB(255, 212, 214)
			shakeToggleBtn.TextColor3 = if shakeEnabled then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(180, 42, 52)
			playUiClick()
		end)
	end)()

	-- Screen Flash overlay for ULTRA PERFECT & Critical hits
	local screenFlash = Instance.new("Frame")
	screenFlash.Name = "ScreenFlash"
	screenFlash.Size = UDim2.fromScale(1, 1)
	screenFlash.BackgroundColor3 = Color3.fromRGB(255, 235, 130)
	screenFlash.BackgroundTransparency = 1
	screenFlash.BorderSizePixel = 0
	screenFlash.ZIndex = 40
	screenFlash.Parent = screenGui

	-- Live Mini-Mission Pill (Top-Right during runs)
	local missionCard = Instance.new("Frame")
	missionCard.Name = "MissionCard"
	missionCard.AnchorPoint = Vector2.new(1, 0)
	missionCard.Position = UDim2.new(1, -18, 0, 166)
	missionCard.Size = UDim2.fromOffset(210, 56)
	missionCard.BackgroundColor3 = Color3.fromRGB(18, 24, 40)
	missionCard.BackgroundTransparency = 0.14
	missionCard.Visible = false
	missionCard.ZIndex = 10
	missionCard.Parent = screenGui
	addCorner(missionCard, 12)
	addStroke(missionCard, Color3.fromRGB(100, 235, 165), 1.8, 0.2)

	local missionTitle = Instance.new("TextLabel")
	missionTitle.BackgroundTransparency = 1
	missionTitle.Position = UDim2.fromOffset(10, 6)
	missionTitle.Size = UDim2.new(1, -20, 0, 18)
	missionTitle.Font = Enum.Font.GothamBlack
	missionTitle.Text = "🎯 MISI: Capai 50m (+100 C)"
	missionTitle.TextColor3 = Color3.fromRGB(130, 255, 175)
	missionTitle.TextSize = 11
	missionTitle.TextXAlignment = Enum.TextXAlignment.Left
	missionTitle.Parent = missionCard

	local missionTrack = Instance.new("Frame")
	missionTrack.Position = UDim2.fromOffset(10, 30)
	missionTrack.Size = UDim2.new(1, -20, 0, 16)
	missionTrack.BackgroundColor3 = Color3.fromRGB(34, 42, 64)
	missionTrack.ClipsDescendants = true
	missionTrack.Parent = missionCard
	addCorner(missionTrack, 8)

	local missionFill = Instance.new("Frame")
	missionFill.Size = UDim2.fromScale(0, 1)
	missionFill.BackgroundColor3 = Color3.fromRGB(70, 230, 135)
	missionFill.BorderSizePixel = 0
	missionFill.Parent = missionTrack
	addCorner(missionFill, 8)

	local missionProgText = Instance.new("TextLabel")
	missionProgText.BackgroundTransparency = 1
	missionProgText.Size = UDim2.fromScale(1, 1)
	missionProgText.Font = Enum.Font.GothamBold
	missionProgText.Text = "0 / 50"
	missionProgText.TextColor3 = Color3.fromRGB(255, 255, 255)
	missionProgText.TextSize = 11
	missionProgText.ZIndex = 2
	missionProgText.Parent = missionTrack

	-- Mid-Air Interactive "AIR STUNT! TAP NOW!" prompt
	local airStuntBadge = Instance.new("Frame")
	airStuntBadge.Name = "AirStuntBadge"
	airStuntBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	airStuntBadge.Position = UDim2.fromScale(0.5, 0.56)
	airStuntBadge.Size = UDim2.fromOffset(230, 56)
	airStuntBadge.BackgroundColor3 = Color3.fromRGB(255, 195, 40)
	airStuntBadge.BackgroundTransparency = 0.08
	airStuntBadge.Visible = false
	airStuntBadge.ZIndex = 16
	airStuntBadge.Parent = screenGui
	addCorner(airStuntBadge, 18)
	addStroke(airStuntBadge, Color3.fromRGB(255, 255, 255), 3, 0)

	local airStuntText = Instance.new("TextLabel")
	airStuntText.BackgroundTransparency = 1
	airStuntText.Size = UDim2.fromScale(1, 1)
	airStuntText.Font = Enum.Font.GothamBlack
	airStuntText.Text = "⚡ AIR STUNT! TAP! ⚡"
	airStuntText.TextColor3 = Color3.fromRGB(22, 16, 8)
	airStuntText.TextSize = 20
	airStuntText.ZIndex = 17
	airStuntText.Parent = airStuntBadge

	-- =========================================================================
	-- 1. TOP-CENTER ALTITUDE & XP BAR
	-- =========================================================================
	local topCard = Instance.new("Frame")
	topCard.Name = "AltitudeCard"
	topCard.AnchorPoint = Vector2.new(0.5, 0)
	topCard.Position = UDim2.new(0.5, 0, 0, 12)
	topCard.Size = UDim2.fromOffset(304, 102)
	topCard.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
	topCard.BackgroundTransparency = 0.14
	topCard.BorderSizePixel = 0
	topCard.Visible = false
	topCard.Parent = screenGui
	addCorner(topCard, 16)
	local topStroke = addStroke(topCard, Color3.fromRGB(120, 210, 255), 2, 0.22)

	local zoneLabel = Instance.new("TextLabel")
	zoneLabel.Name = "ZoneLabel"
	zoneLabel.BackgroundTransparency = 1
	zoneLabel.Position = UDim2.fromOffset(0, 6)
	zoneLabel.Size = UDim2.new(1, 0, 0, 16)
	zoneLabel.Font = Enum.Font.GothamBold
	zoneLabel.Text = "ZONA LANGIT CERAH"
	zoneLabel.TextColor3 = Color3.fromRGB(120, 210, 255)
	zoneLabel.TextSize = 12
	zoneLabel.Parent = topCard

	local altitudeLabel = Instance.new("TextLabel")
	altitudeLabel.Name = "AltitudeLabel"
	altitudeLabel.BackgroundTransparency = 1
	altitudeLabel.Position = UDim2.fromOffset(0, 20)
	altitudeLabel.Size = UDim2.new(1, 0, 0, 40)
	altitudeLabel.Font = Enum.Font.GothamBlack
	altitudeLabel.Text = "0 m"
	altitudeLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	altitudeLabel.TextSize = 35
	altitudeLabel.Parent = topCard

	local bestLabel = Instance.new("TextLabel")
	bestLabel.Name = "BestLabel"
	bestLabel.BackgroundTransparency = 1
	bestLabel.Position = UDim2.fromOffset(12, 60)
	bestLabel.Size = UDim2.new(0.46, -12, 0, 16)
	bestLabel.Font = Enum.Font.GothamBold
	bestLabel.Text = "BEST: 0 m"
	bestLabel.TextColor3 = Color3.fromRGB(255, 218, 105)
	bestLabel.TextSize = 12
	bestLabel.TextXAlignment = Enum.TextXAlignment.Left
	bestLabel.Parent = topCard

	local nextZoneLabel = Instance.new("TextLabel")
	nextZoneLabel.Name = "NextZoneLabel"
	nextZoneLabel.BackgroundTransparency = 1
	nextZoneLabel.Position = UDim2.new(0.46, 0, 0, 60)
	nextZoneLabel.Size = UDim2.new(0.54, -12, 0, 16)
	nextZoneLabel.Font = Enum.Font.GothamBold
	nextZoneLabel.Text = "Next: 500m"
	nextZoneLabel.TextColor3 = Color3.fromRGB(165, 220, 255)
	nextZoneLabel.TextSize = 11
	nextZoneLabel.TextXAlignment = Enum.TextXAlignment.Right
	nextZoneLabel.Parent = topCard

	local zoneTrack = Instance.new("Frame")
	zoneTrack.Position = UDim2.fromOffset(12, 82)
	zoneTrack.Size = UDim2.new(1, -24, 0, 10)
	zoneTrack.BackgroundColor3 = Color3.fromRGB(34, 42, 64)
	zoneTrack.ClipsDescendants = true
	zoneTrack.Parent = topCard
	addCorner(zoneTrack, 5)

	local zoneFill = Instance.new("Frame")
	zoneFill.Size = UDim2.fromScale(0, 1)
	zoneFill.BackgroundColor3 = Color3.fromRGB(105, 215, 255)
	zoneFill.BorderSizePixel = 0
	zoneFill.Parent = zoneTrack
	addCorner(zoneFill, 5)

	-- XP Bar right beneath Altitude Card
	local xpContainer = Instance.new("Frame")
	xpContainer.Name = "XPBarContainer"
	xpContainer.AnchorPoint = Vector2.new(0.5, 0)
	xpContainer.Position = UDim2.new(0.5, 0, 0, 120)
	xpContainer.Size = UDim2.fromOffset(304, 24)
	xpContainer.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
	xpContainer.BackgroundTransparency = 0.15
	xpContainer.ClipsDescendants = true
	xpContainer.Visible = false
	xpContainer.Parent = screenGui
	addCorner(xpContainer, 12)
	addStroke(xpContainer, Color3.fromRGB(130, 175, 255), 1.5, 0.25)

	local xpFill = Instance.new("Frame")
	xpFill.Name = "XPFill"
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.BackgroundColor3 = Color3.fromRGB(95, 195, 255)
	xpFill.BorderSizePixel = 0
	xpFill.Parent = xpContainer
	addCorner(xpFill, 12)

	local xpGradient = Instance.new("UIGradient")
	xpGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 175, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(175, 110, 255)),
	})
	xpGradient.Parent = xpFill

	local xpIcon = Instance.new("ImageLabel")
	xpIcon.Name = "XPIcon"
	xpIcon.BackgroundTransparency = 1
	xpIcon.AnchorPoint = Vector2.new(0, 0.5)
	xpIcon.Position = UDim2.new(0, 4, 0.5, 0)
	xpIcon.Size = UDim2.fromOffset(20, 20)
	xpIcon.Image = BounceConfig.UI_ASSETS.HudXPStar
	xpIcon.ScaleType = Enum.ScaleType.Fit
	xpIcon.ZIndex = 3
	xpIcon.Parent = xpContainer

	local xpText = Instance.new("TextLabel")
	xpText.Name = "XPText"
	xpText.BackgroundTransparency = 1
	xpText.Size = UDim2.fromScale(1, 1)
	xpText.Font = Enum.Font.GothamBlack
	xpText.Text = "LV. 1  |  XP 0 / 30"
	xpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	xpText.TextSize = 12
	xpText.TextStrokeTransparency = 0.35
	xpText.ZIndex = 2
	xpText.Parent = xpContainer

	-- =========================================================================
	-- 2. TOP-LEFT SCORE, COINS & SHIELDS PANEL
	-- =========================================================================
	local resourcePanel = Instance.new("Frame")
	resourcePanel.Name = "ResourcePanel"
	resourcePanel.Position = UDim2.fromOffset(22, 68)
	resourcePanel.Size = UDim2.fromOffset(272, 300)
	resourcePanel.BackgroundTransparency = 1
	resourcePanel.Parent = screenGui

	local livesPill = Instance.new("Frame")
	livesPill.Name = "LivesPill"
	livesPill.Size = UDim2.fromOffset(178, 32)
	livesPill.BackgroundColor3 = Color3.fromRGB(36, 18, 28)
	livesPill.BackgroundTransparency = 0.12
	livesPill.Visible = false
	livesPill.Parent = resourcePanel
	addCorner(livesPill, 11)
	addStroke(livesPill, Color3.fromRGB(255, 90, 115), 2, 0.2)

	local livesLabel = Instance.new("TextLabel")
	livesLabel.BackgroundTransparency = 1
	livesLabel.Size = UDim2.fromScale(1, 1)
	livesLabel.Font = Enum.Font.GothamBlack
	livesLabel.Text = "❤️❤️❤️"
	livesLabel.TextColor3 = Color3.fromRGB(255, 115, 130)
	livesLabel.TextSize = 16
	livesLabel.Parent = livesPill

	local scorePill = Instance.new("Frame")
	scorePill.Name = "ScorePill"
	scorePill.Position = UDim2.fromOffset(0, 40)
	scorePill.Size = UDim2.fromOffset(178, 34)
	scorePill.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
	scorePill.BackgroundTransparency = 0.15
	scorePill.Visible = false
	scorePill.Parent = resourcePanel
	addCorner(scorePill, 11)
	addStroke(scorePill, Color3.fromRGB(165, 135, 255), 2, 0.25)

	local scoreLabel = Instance.new("TextLabel")
	scoreLabel.BackgroundTransparency = 1
	scoreLabel.Size = UDim2.fromScale(1, 1)
	scoreLabel.Font = Enum.Font.GothamBlack
	scoreLabel.Text = "SKOR: 0"
	scoreLabel.TextColor3 = Color3.fromRGB(215, 195, 255)
	scoreLabel.TextSize = 15
	scoreLabel.Parent = scorePill

	local coinsPill = Instance.new("Frame")
	coinsPill.Name = "CoinsPill"
	coinsPill.Position = UDim2.fromOffset(10, 80)
	coinsPill.Size = UDim2.fromOffset(216, 48)
	coinsPill.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
	coinsPill.ZIndex = 4
	coinsPill.Parent = resourcePanel
	addCorner(coinsPill, 24)
	addStroke(coinsPill, Color3.fromRGB(30, 27, 58), 3.2, 0)
	addGradient(coinsPill, Color3.fromRGB(255, 252, 238), Color3.fromRGB(255, 228, 165), 90)
	addToyShadow(coinsPill, 24, 5)
	addGlossStrip(coinsPill, 10, 5)

	-- Oversized overhanging circular Coin Medal on left
	local coinMedal = Instance.new("Frame")
	coinMedal.AnchorPoint = Vector2.new(0.5, 0.5)
	coinMedal.Position = UDim2.new(0, 10, 0.5, 0)
	coinMedal.Size = UDim2.fromOffset(52, 52)
	coinMedal.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	coinMedal.ZIndex = 6
	coinMedal.Parent = coinsPill
	addCorner(coinMedal, 26)
	addStroke(coinMedal, Color3.fromRGB(30, 27, 58), 3.2, 0)

	local coinImg = Instance.new("ImageLabel")
	coinImg.Name = "CoinIcon"
	coinImg.BackgroundTransparency = 1
	coinImg.AnchorPoint = Vector2.new(0.5, 0.5)
	coinImg.Position = UDim2.fromScale(0.5, 0.5)
	coinImg.Size = UDim2.fromOffset(38, 38)
	coinImg.Image = BounceConfig.UI_ASSETS.HudCoin
	coinImg.ScaleType = Enum.ScaleType.Fit
	coinImg.ZIndex = 7
	coinImg.Parent = coinMedal

	local coinsLabel = Instance.new("TextLabel")
	coinsLabel.BackgroundTransparency = 1
	coinsLabel.Position = UDim2.fromOffset(44, 0)
	coinsLabel.Size = UDim2.new(1, -54, 1, 0)
	coinsLabel.Font = Enum.Font.GothamBlack
	coinsLabel.Text = "0"
	coinsLabel.TextColor3 = Color3.fromRGB(30, 27, 58)
	coinsLabel.TextSize = 24
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Left
	coinsLabel.ZIndex = 6
	coinsLabel.Parent = coinsPill

	local shieldPill = Instance.new("Frame")
	shieldPill.Name = "ShieldPill"
	shieldPill.Position = UDim2.fromOffset(0, 140)
	shieldPill.Size = UDim2.fromOffset(226, 38)
	shieldPill.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
	shieldPill.Visible = false
	shieldPill.ZIndex = 4
	shieldPill.Parent = resourcePanel
	addCorner(shieldPill, 14)
	addStroke(shieldPill, Color3.fromRGB(30, 27, 58), 2.8, 0)
	addToyShadow(shieldPill, 14, 4)

	local shieldLabel = Instance.new("TextLabel")
	shieldLabel.BackgroundTransparency = 1
	shieldLabel.Size = UDim2.fromScale(1, 1)
	shieldLabel.Font = Enum.Font.GothamBlack
	shieldLabel.Text = "🛡️ TAMENG: 0"
	shieldLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	shieldLabel.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
	shieldLabel.TextStrokeTransparency = 0.15
	shieldLabel.TextSize = 15
	shieldLabel.ZIndex = 5
	shieldLabel.Parent = shieldPill

	-- Individual Floating Toy-Cartoon Stat & Loadout Pills (Cohesive overhanging circular Medal style matching Coin Pill!)
	local skillStack = Instance.new("Frame")
	skillStack.Name = "SkillPillsStack"
	skillStack.Position = UDim2.fromOffset(10, 144)
	skillStack.Size = UDim2.fromOffset(224, 260)
	skillStack.BackgroundTransparency = 1
	skillStack.ZIndex = 4
	skillStack.Parent = resourcePanel

	local skillStackLayout = Instance.new("UIListLayout")
	skillStackLayout.FillDirection = Enum.FillDirection.Vertical
	skillStackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	skillStackLayout.Padding = UDim.new(0, 8)
	skillStackLayout.SortOrder = Enum.SortOrder.LayoutOrder
	skillStackLayout.Parent = skillStack

	local function makeStatPill(
		name: string,
		order: number,
		bgTop: Color3,
		bgBot: Color3,
		textCol: Color3,
		strokeText: boolean,
		medalCol: Color3,
		iconAsset: string,
		isGearIcon: boolean,
		initText: string
	): { Label: TextLabel, Icon: ImageLabel }
		local pill = Instance.new("Frame")
		pill.Name = name
		pill.LayoutOrder = order
		pill.Size = UDim2.fromOffset(216, 34)
		pill.BackgroundColor3 = bgTop
		pill.ZIndex = 4
		pill.Parent = skillStack
		addCorner(pill, 17)
		addStroke(pill, Color3.fromRGB(30, 27, 58), 2.8, 0)
		addToyShadow(pill, 17, 3)
		if bgTop ~= bgBot then
			addGradient(pill, bgTop, bgBot, 90)
		end

		-- Overhanging circular Medal Badge on the left (aligns directly with Coin Medal above!)
		local medal = Instance.new("Frame")
		medal.Name = "Medal"
		medal.AnchorPoint = Vector2.new(0.5, 0.5)
		medal.Position = UDim2.new(0, 10, 0.5, 0)
		medal.Size = UDim2.fromOffset(38, 38)
		medal.BackgroundColor3 = medalCol
		medal.ZIndex = 6
		medal.Parent = pill
		addCorner(medal, 19)
		addStroke(medal, Color3.fromRGB(30, 27, 58), 2.8, 0)

		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = if isGearIcon then UDim2.fromOffset(30, 30) else UDim2.fromOffset(36, 36)
		icon.Image = iconAsset
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ZIndex = 7
		icon.Parent = medal
		if isGearIcon then
			addCorner(icon, 15)
		end

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(36, 0)
		lbl.Size = UDim2.new(1, -46, 1, -1)
		lbl.Font = Enum.Font.GothamBlack
		lbl.Text = initText
		lbl.TextColor3 = textCol
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		if strokeText then
			lbl.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
			lbl.TextStrokeTransparency = 0.15
		end
		lbl.ZIndex = 6
		lbl.Parent = pill
		return { Label = lbl, Icon = icon }
	end

	local skillHeader = makeStatPill(
		"SkillPill",
		1,
		Color3.fromRGB(98, 188, 255),
		Color3.fromRGB(52, 134, 238),
		Color3.fromRGB(255, 255, 255),
		true,
		Color3.fromRGB(64, 174, 255),
		BounceConfig.UI_ASSETS.HudSkill,
		false,
		"SKILL: 0 (x1.00)"
	).Label
	local totalPowerLabel = makeStatPill(
		"PowerPill",
		2,
		Color3.fromRGB(255, 206, 68),
		Color3.fromRGB(255, 168, 36),
		Color3.fromRGB(30, 27, 58),
		false,
		Color3.fromRGB(255, 146, 36),
		BounceConfig.UI_ASSETS.HudPower,
		false,
		"POWER: x1.00"
	).Label
	local luckPillLabel = makeStatPill(
		"LuckPill",
		3,
		Color3.fromRGB(72, 232, 132),
		Color3.fromRGB(28, 178, 86),
		Color3.fromRGB(255, 255, 255),
		true,
		Color3.fromRGB(46, 208, 108),
		BounceConfig.UI_ASSETS.HudLuck,
		false,
		"LUCK: x1.00"
	).Label
	local bedPill = makeStatPill(
		"BedPill",
		4,
		Color3.fromRGB(255, 250, 238),
		Color3.fromRGB(255, 238, 206),
		Color3.fromRGB(40, 34, 72),
		false,
		Color3.fromRGB(255, 104, 104),
		BounceConfig.UI_ASSETS.ShopBedIcons.KasurKapuk or "",
		true,
		"Kasur Kostan Tipis"
	)
	local shoePill = makeStatPill(
		"ShoePill",
		5,
		Color3.fromRGB(255, 250, 238),
		Color3.fromRGB(255, 238, 206),
		Color3.fromRGB(40, 34, 72),
		false,
		Color3.fromRGB(36, 196, 102),
		BounceConfig.UI_ASSETS.ShopShoeIcons.SandalJepit or "",
		true,
		"Swallow Legend"
	)
	local wingPill = makeStatPill(
		"WingPill",
		6,
		Color3.fromRGB(255, 250, 238),
		Color3.fromRGB(255, 238, 206),
		Color3.fromRGB(40, 34, 72),
		false,
		Color3.fromRGB(165, 102, 255),
		BounceConfig.UI_ASSETS.ShopWingIcons.TanpaSayap or "",
		true,
		"Polosan (No Aura)"
	)

	-- Gravity Wall Warning (shown when player pushes past current bed's SoftCap)
	local gravityWarn = Instance.new("TextLabel")
	gravityWarn.Name = "GravityWarning"
	gravityWarn.AnchorPoint = Vector2.new(0.5, 0)
	gravityWarn.Position = UDim2.new(0.5, 0, 0, 236)
	gravityWarn.Size = UDim2.fromOffset(390, 24)
	gravityWarn.BackgroundColor3 = Color3.fromRGB(48, 18, 24)
	gravityWarn.BackgroundTransparency = 0.15
	gravityWarn.Font = Enum.Font.GothamBlack
	gravityWarn.Text = "⚠️ GRAVITASI BERAT! UPGRADE KASUR DI TOKO!"
	gravityWarn.TextColor3 = Color3.fromRGB(255, 145, 95)
	gravityWarn.TextSize = 13
	gravityWarn.Visible = false
	gravityWarn.ZIndex = 10
	gravityWarn.Parent = screenGui
	addCorner(gravityWarn, 8)
	addStroke(gravityWarn, Color3.fromRGB(255, 110, 75), 1.5, 0.2)

	-- =========================================================================
	-- 3. BOTTOM-LEFT ACTIVE UPGRADE ICON BADGES
	-- =========================================================================
	local badgesContainer = Instance.new("Frame")
	badgesContainer.Name = "ActiveUpgradesBadges"
	badgesContainer.AnchorPoint = Vector2.new(0, 1)
	badgesContainer.Position = UDim2.new(0, 18, 1, -18)
	badgesContainer.Size = UDim2.fromOffset(270, 120)
	badgesContainer.BackgroundTransparency = 1
	badgesContainer.Parent = screenGui

	local badgesGrid = Instance.new("UIGridLayout")
	badgesGrid.CellSize = UDim2.fromOffset(124, 34)
	badgesGrid.CellPadding = UDim2.fromOffset(8, 8)
	badgesGrid.VerticalAlignment = Enum.VerticalAlignment.Bottom
	badgesGrid.Parent = badgesContainer

	-- =========================================================================
	-- 4. ROCKET FUEL BAR (Shown when Bantal Roket is active)
	-- =========================================================================
	local fuelRoot = Instance.new("Frame")
	fuelRoot.Name = "RocketFuelBar"
	fuelRoot.AnchorPoint = Vector2.new(1, 0.5)
	fuelRoot.Position = UDim2.new(1, -24, 0.58, 0)
	fuelRoot.Size = UDim2.fromOffset(38, 150)
	fuelRoot.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
	fuelRoot.BackgroundTransparency = 0.15
	fuelRoot.Visible = false
	fuelRoot.Parent = screenGui
	addCorner(fuelRoot, 12)
	local fuelStroke = addStroke(fuelRoot, Color3.fromRGB(255, 130, 215), 2, 0.2)

	local fuelTrack = Instance.new("Frame")
	fuelTrack.AnchorPoint = Vector2.new(0.5, 1)
	fuelTrack.Position = UDim2.new(0.5, 0, 1, -8)
	fuelTrack.Size = UDim2.new(0, 18, 1, -36)
	fuelTrack.BackgroundColor3 = Color3.fromRGB(36, 42, 62)
	fuelTrack.ClipsDescendants = true
	fuelTrack.Parent = fuelRoot
	addCorner(fuelTrack, 8)

	local fuelFill = Instance.new("Frame")
	fuelFill.AnchorPoint = Vector2.new(0, 1)
	fuelFill.Position = UDim2.fromScale(0, 1)
	fuelFill.Size = UDim2.fromScale(1, 1)
	fuelFill.BackgroundColor3 = Color3.fromRGB(255, 125, 210)
	fuelFill.BorderSizePixel = 0
	fuelFill.Parent = fuelTrack
	addCorner(fuelFill, 8)

	local fuelIcon = Instance.new("TextLabel")
	fuelIcon.BackgroundTransparency = 1
	fuelIcon.Position = UDim2.fromOffset(0, 4)
	fuelIcon.Size = UDim2.new(1, 0, 0, 24)
	fuelIcon.Font = Enum.Font.GothamBlack
	fuelIcon.Text = "🚀"
	fuelIcon.TextSize = 18
	fuelIcon.Parent = fuelRoot

	local fuelCaption = Instance.new("TextLabel")
	fuelCaption.AnchorPoint = Vector2.new(0.5, 0)
	fuelCaption.Position = UDim2.new(0.5, 0, 1, 4)
	fuelCaption.Size = UDim2.fromOffset(80, 18)
	fuelCaption.BackgroundTransparency = 1
	fuelCaption.Font = Enum.Font.GothamBold
	fuelCaption.Text = "HOLD!"
	fuelCaption.TextColor3 = Color3.fromRGB(255, 175, 230)
	fuelCaption.TextSize = 12
	fuelCaption.TextStrokeTransparency = 0.35
	fuelCaption.Parent = fuelRoot

	-- =========================================================================
	-- 5. TOP-RIGHT SHOP BUTTON
	-- =========================================================================
	-- Top-right shortcut shop button removed! Players walk to the 3D booths in the Lobby!
	local nextBedCard = Instance.new("Frame")
	nextBedCard.Name = "NextBedGoal"
	nextBedCard.AnchorPoint = Vector2.new(1, 0)
	nextBedCard.Position = UDim2.new(1, -22, 0, 64)
	nextBedCard.Size = UDim2.fromOffset(264, 76)
	nextBedCard.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
	nextBedCard.ZIndex = 4
	nextBedCard.Parent = screenGui
	addCorner(nextBedCard, 18)
	local nextBedStroke = addStroke(nextBedCard, Color3.fromRGB(30, 27, 58), 3.2, 0)
	addToyShadow(nextBedCard, 18, 5)

	local nextBedHeader = Instance.new("Frame")
	nextBedHeader.Size = UDim2.new(1, 0, 0, 26)
	nextBedHeader.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	nextBedHeader.BorderSizePixel = 0
	nextBedHeader.ZIndex = 5
	nextBedHeader.Parent = nextBedCard
	addCorner(nextBedHeader, 16)

	local nextBedHeaderFlat = Instance.new("Frame")
	nextBedHeaderFlat.Position = UDim2.new(0, 0, 1, -10)
	nextBedHeaderFlat.Size = UDim2.new(1, 0, 0, 10)
	nextBedHeaderFlat.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	nextBedHeaderFlat.BorderSizePixel = 0
	nextBedHeaderFlat.ZIndex = 5
	nextBedHeaderFlat.Parent = nextBedHeader

	local nextBedHeaderLine = Instance.new("Frame")
	nextBedHeaderLine.Position = UDim2.new(0, 0, 1, -2)
	nextBedHeaderLine.Size = UDim2.new(1, 0, 0, 2)
	nextBedHeaderLine.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
	nextBedHeaderLine.BorderSizePixel = 0
	nextBedHeaderLine.ZIndex = 6
	nextBedHeaderLine.Parent = nextBedHeader

	local nextBedTag = Instance.new("TextLabel")
	nextBedTag.BackgroundTransparency = 1
	nextBedTag.Position = UDim2.fromOffset(12, 0)
	nextBedTag.Size = UDim2.new(1, -24, 1, -2)
	nextBedTag.Font = Enum.Font.GothamBlack
	nextBedTag.Text = "🎯 TARGET UPGRADE"
	nextBedTag.TextColor3 = Color3.fromRGB(30, 27, 58)
	nextBedTag.TextSize = 11
	nextBedTag.TextXAlignment = Enum.TextXAlignment.Left
	nextBedTag.ZIndex = 6
	nextBedTag.Parent = nextBedHeader

	local nextBedLabel = Instance.new("TextLabel")
	nextBedLabel.BackgroundTransparency = 1
	nextBedLabel.Position = UDim2.fromOffset(12, 28)
	nextBedLabel.Size = UDim2.new(1, -24, 0, 18)
	nextBedLabel.Font = Enum.Font.GothamBlack
	nextBedLabel.Text = "Next: 👟 Crocs Mode Sport"
	nextBedLabel.TextColor3 = Color3.fromRGB(30, 27, 58)
	nextBedLabel.TextSize = 13
	nextBedLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nextBedLabel.TextXAlignment = Enum.TextXAlignment.Left
	nextBedLabel.ZIndex = 5
	nextBedLabel.Parent = nextBedCard

	local nextBedTrack = Instance.new("Frame")
	nextBedTrack.Position = UDim2.fromOffset(12, 50)
	nextBedTrack.Size = UDim2.new(1, -24, 0, 16)
	nextBedTrack.BackgroundColor3 = Color3.fromRGB(36, 32, 64)
	nextBedTrack.ClipsDescendants = true
	nextBedTrack.ZIndex = 5
	nextBedTrack.Parent = nextBedCard
	addCorner(nextBedTrack, 8)
	addStroke(nextBedTrack, Color3.fromRGB(30, 27, 58), 2, 0)

	local nextBedFill = Instance.new("Frame")
	nextBedFill.Size = UDim2.fromScale(0, 1)
	nextBedFill.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
	nextBedFill.BorderSizePixel = 0
	nextBedFill.ZIndex = 6
	nextBedFill.Parent = nextBedTrack
	addCorner(nextBedFill, 8)

	-- FEVER MODE Screen Glow & Badge (Combo >= 5)
	local feverBorder = Instance.new("Frame")
	feverBorder.Name = "FeverBorder"
	feverBorder.Size = UDim2.fromScale(1, 1)
	feverBorder.BackgroundTransparency = 1
	feverBorder.Visible = false
	feverBorder.ZIndex = 2
	feverBorder.Parent = screenGui
	local feverStroke = addStroke(feverBorder, Color3.fromRGB(255, 205, 55), 8, 0.25)

	local feverBadge = Instance.new("TextLabel")
	feverBadge.Name = "FeverBadge"
	feverBadge.AnchorPoint = Vector2.new(0.5, 0)
	feverBadge.Position = UDim2.new(0.5, 0, 0, 264)
	feverBadge.Size = UDim2.fromOffset(270, 28)
	feverBadge.BackgroundColor3 = Color3.fromRGB(255, 160, 30)
	feverBadge.BackgroundTransparency = 0.12
	feverBadge.Font = Enum.Font.GothamBlack
	feverBadge.Text = "🌈 FEVER MODE! KOIN x3 🌈"
	feverBadge.TextColor3 = Color3.fromRGB(25, 14, 6)
	feverBadge.TextSize = 13
	feverBadge.Visible = false
	feverBadge.ZIndex = 11
	feverBadge.Parent = screenGui
	addCorner(feverBadge, 14)

	local startPrompt = Instance.new("TextLabel")
	startPrompt.Name = "InstantStartPrompt"
	startPrompt.AnchorPoint = Vector2.new(0.5, 1)
	startPrompt.Position = UDim2.new(0.5, 0, 1, -44)
	startPrompt.Size = UDim2.fromOffset(486, 42)
	startPrompt.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
	startPrompt.Font = Enum.Font.GothamBlack
	startPrompt.Text = "🚀 Masuk Gerbang Hijau ke Arena, atau belanja di Toko Lobby!"
	startPrompt.TextColor3 = Color3.fromRGB(30, 27, 58)
	startPrompt.TextSize = 15
	startPrompt.ZIndex = 8
	startPrompt.Parent = screenGui
	addCorner(startPrompt, 21)
	addStroke(startPrompt, Color3.fromRGB(30, 27, 58), 3, 0)
	addToyShadow(startPrompt, 21, 4)

	-- =========================================================================
	-- 6. COMBO COUNTER BADGE & MILESTONE BANNER
	-- =========================================================================
	local comboFrame = Instance.new("Frame")
	comboFrame.Name = "ComboBadge"
	comboFrame.AnchorPoint = Vector2.new(0.5, 0)
	comboFrame.Position = UDim2.new(0.5, 0, 0, 144)
	comboFrame.Size = UDim2.fromOffset(124, 36)
	comboFrame.BackgroundColor3 = Color3.fromRGB(30, 36, 54)
	comboFrame.BackgroundTransparency = 0.15
	comboFrame.Visible = false
	comboFrame.Parent = screenGui
	addCorner(comboFrame, 18)
	local comboStroke = addStroke(comboFrame, Color3.fromRGB(100, 255, 165), 2, 0.1)

	local comboLabel = Instance.new("TextLabel")
	comboLabel.BackgroundTransparency = 1
	comboLabel.Size = UDim2.fromScale(1, 1)
	comboLabel.Font = Enum.Font.GothamBlack
	comboLabel.Text = "COMBO x1"
	comboLabel.TextColor3 = Color3.fromRGB(115, 255, 170)
	comboLabel.TextSize = 17
	comboLabel.Parent = comboFrame

	local milestoneBanner = Instance.new("Frame")
	milestoneBanner.Name = "MilestoneBanner"
	milestoneBanner.AnchorPoint = Vector2.new(0.5, 0)
	milestoneBanner.Position = UDim2.new(0.5, 0, 0, 188)
	milestoneBanner.Size = UDim2.fromOffset(420, 44)
	milestoneBanner.BackgroundColor3 = Color3.fromRGB(18, 26, 46)
	milestoneBanner.BackgroundTransparency = 0.08
	milestoneBanner.Visible = false
	milestoneBanner.ZIndex = 12
	milestoneBanner.Parent = screenGui
	addCorner(milestoneBanner, 14)
	local milestoneStroke = addStroke(milestoneBanner, Color3.fromRGB(255, 215, 85), 2.2, 0.05)

	local milestoneText = Instance.new("TextLabel")
	milestoneText.BackgroundTransparency = 1
	milestoneText.Size = UDim2.new(1, -20, 1, 0)
	milestoneText.Position = UDim2.fromOffset(10, 0)
	milestoneText.Font = Enum.Font.GothamBlack
	milestoneText.Text = "MEMASUKI STRATOSFER - 2.500m!"
	milestoneText.TextColor3 = Color3.fromRGB(255, 225, 95)
	milestoneText.TextSize = 15
	milestoneText.TextScaled = false
	milestoneText.ZIndex = 13
	milestoneText.Parent = milestoneBanner

	-- =========================================================================
	-- 6B. LIGHTWEIGHT WIND SPEED LINES (500m+ Cloud & High-Speed Feel)
	-- =========================================================================
	local windLayer = Instance.new("Frame")
	windLayer.Name = "WindSpeedLines"
	windLayer.Size = UDim2.fromScale(1, 1)
	windLayer.BackgroundTransparency = 1
	windLayer.Visible = false
	windLayer.ZIndex = 1
	windLayer.Parent = screenGui

	type WindStreak = {
		Frame: Frame,
		XScale: number,
		YScale: number,
		Speed: number,
	}
	local windStreaks: { WindStreak } = {}
	local windRng = Random.new(777)
	for i = 1, 12 do
		local onLeft = (i % 2 == 0)
		local xScale = if onLeft then windRng:NextNumber(0.02, 0.16) else windRng:NextNumber(0.84, 0.98)
		local yScale = windRng:NextNumber(0, 1)
		local streak = Instance.new("Frame")
		streak.Name = "Wind_" .. tostring(i)
		streak.AnchorPoint = Vector2.new(0.5, 0.5)
		streak.Position = UDim2.fromScale(xScale, yScale)
		streak.Size = UDim2.fromOffset(3, windRng:NextInteger(55, 115))
		streak.BackgroundColor3 = Color3.fromRGB(220, 242, 255)
		streak.BackgroundTransparency = 0.68
		streak.BorderSizePixel = 0
		streak.Parent = windLayer
		addCorner(streak, 2)

		table.insert(windStreaks, {
			Frame = streak,
			XScale = xScale,
			YScale = yScale,
			Speed = windRng:NextNumber(1.6, 3.0),
		})
	end

	-- =========================================================================
	-- 6C. TRUE ENDING CELEBRATION BANNER (50,000m+ Galaxy Zone!)
	-- =========================================================================
	local trueEndingBanner = Instance.new("Frame")
	trueEndingBanner.Name = "TrueEndingBanner"
	trueEndingBanner.AnchorPoint = Vector2.new(0.5, 0)
	trueEndingBanner.Position = UDim2.new(0.5, 0, 0, 184)
	trueEndingBanner.Size = UDim2.fromOffset(500, 82)
	trueEndingBanner.BackgroundColor3 = Color3.fromRGB(26, 14, 48)
	trueEndingBanner.BackgroundTransparency = 0.06
	trueEndingBanner.Visible = false
	trueEndingBanner.ZIndex = 18
	trueEndingBanner.Parent = screenGui
	addCorner(trueEndingBanner, 18)
	local teStroke = addStroke(trueEndingBanner, Color3.fromRGB(255, 220, 85), 3, 0)

	local teTitle = Instance.new("TextLabel")
	teTitle.BackgroundTransparency = 1
	teTitle.Position = UDim2.fromOffset(12, 10)
	teTitle.Size = UDim2.new(1, -24, 0, 34)
	teTitle.Font = Enum.Font.GothamBlack
	teTitle.Text = "★ TRUE ENDING: TEMBUS ALAM SEMESTA! ★"
	teTitle.TextColor3 = Color3.fromRGB(255, 225, 95)
	teTitle.TextSize = 20
	teTitle.ZIndex = 19
	teTitle.Parent = trueEndingBanner

	local teSub = Instance.new("TextLabel")
	teSub.BackgroundTransparency = 1
	teSub.Position = UDim2.fromOffset(12, 46)
	teSub.Size = UDim2.new(1, -24, 0, 24)
	teSub.Font = Enum.Font.GothamBold
	teSub.Text = "50.000m+ ZONA GALAKSI TERCAPAI! AURA KOSMIK AKTIF!"
	teSub.TextColor3 = Color3.fromRGB(215, 175, 255)
	teSub.TextSize = 14
	teSub.ZIndex = 19
	teSub.Parent = trueEndingBanner

	-- =========================================================================
	-- 7. JUDGMENT POP-UP (Supports Rainbow Critical Bounce!)
	-- =========================================================================
	local popupContainer = Instance.new("Frame")
	popupContainer.Name = "JudgmentPopup"
	popupContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	popupContainer.Position = UDim2.fromScale(0.5, 0.42)
	popupContainer.Size = UDim2.fromOffset(420, 82)
	popupContainer.BackgroundTransparency = 1
	popupContainer.Visible = false
	popupContainer.Parent = screenGui

	local popupScale = Instance.new("UIScale")
	popupScale.Scale = 1
	popupScale.Parent = popupContainer

	local popupTitle = Instance.new("TextLabel")
	popupTitle.BackgroundTransparency = 1
	popupTitle.Size = UDim2.new(1, 0, 0, 50)
	popupTitle.Font = Enum.Font.GothamBlack
	popupTitle.Text = "PERFECT!"
	popupTitle.TextColor3 = Color3.fromRGB(85, 255, 145)
	popupTitle.TextSize = 44
	popupTitle.TextStrokeColor3 = Color3.fromRGB(10, 14, 22)
	popupTitle.TextStrokeTransparency = 0.15
	popupTitle.Parent = popupContainer

	local popupSub = Instance.new("TextLabel")
	popupSub.BackgroundTransparency = 1
	popupSub.Position = UDim2.fromOffset(0, 50)
	popupSub.Size = UDim2.new(1, 0, 0, 26)
	popupSub.Font = Enum.Font.GothamBold
	popupSub.Text = "+35% HEIGHT"
	popupSub.TextColor3 = Color3.fromRGB(235, 245, 255)
	popupSub.TextSize = 17
	popupSub.TextStrokeColor3 = Color3.fromRGB(10, 14, 22)
	popupSub.TextStrokeTransparency = 0.25
	popupSub.Parent = popupContainer

	local rainbowActive = false
	local feverRainbowActive = false
	local rainbowHue = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if (rainbowActive and popupContainer.Visible) or feverRainbowActive then
			rainbowHue = (rainbowHue + dt * 2.0) % 1
			if rainbowActive and popupContainer.Visible then
				popupTitle.TextColor3 = Color3.fromHSV(rainbowHue, 0.85, 1)
				popupSub.TextColor3 = Color3.fromHSV((rainbowHue + 0.18) % 1, 0.7, 1)
			end
			if feverRainbowActive and feverBorder.Visible then
				feverStroke.Color = Color3.fromHSV(rainbowHue, 0.85, 1)
				feverBadge.BackgroundColor3 = Color3.fromHSV((rainbowHue + 0.1) % 1, 0.75, 1)
			end
		end
	end)

	-- =========================================================================
	-- 8. TIMING BAR + SHRINKING TIMING RING VISUAL
	-- =========================================================================
	local timingRoot = Instance.new("Frame")
	timingRoot.Name = "TimingRoot"
	timingRoot.AnchorPoint = Vector2.new(0.5, 0.5)
	timingRoot.Position = UDim2.fromScale(0.5, 0.72)
	timingRoot.Size = UDim2.fromOffset(340, 128)
	timingRoot.BackgroundTransparency = 1
	timingRoot.Visible = false
	timingRoot.Parent = screenGui

	local ringAnchor = Instance.new("Frame")
	ringAnchor.AnchorPoint = Vector2.new(0.5, 0.5)
	ringAnchor.Position = UDim2.new(0.5, 0, 0, 34)
	ringAnchor.Size = UDim2.fromOffset(64, 64)
	ringAnchor.BackgroundTransparency = 1
	ringAnchor.Parent = timingRoot

	local targetRing = Instance.new("Frame")
	targetRing.AnchorPoint = Vector2.new(0.5, 0.5)
	targetRing.Position = UDim2.fromScale(0.5, 0.5)
	targetRing.Size = UDim2.fromOffset(36, 36)
	targetRing.BackgroundColor3 = Color3.fromRGB(70, 245, 140)
	targetRing.BackgroundTransparency = 0.85
	targetRing.Parent = ringAnchor
	addCorner(targetRing, 999)
	addStroke(targetRing, Color3.fromRGB(85, 255, 145), 3, 0.1)

	local approachRing = Instance.new("Frame")
	approachRing.AnchorPoint = Vector2.new(0.5, 0.5)
	approachRing.Position = UDim2.fromScale(0.5, 0.5)
	approachRing.Size = UDim2.fromOffset(96, 96)
	approachRing.BackgroundTransparency = 1
	approachRing.Parent = ringAnchor
	addCorner(approachRing, 999)
	local approachStroke = addStroke(approachRing, Color3.fromRGB(255, 95, 95), 4, 0)

	local totalSpan = BounceConfig.TIMING_ACTIVE_LEAD_SEC + BounceConfig.LATE_GRACE_SEC
	local targetNorm = BounceConfig.TIMING_ACTIVE_LEAD_SEC / totalSpan

	local barTrack = Instance.new("Frame")
	barTrack.AnchorPoint = Vector2.new(0.5, 0)
	barTrack.Position = UDim2.new(0.5, 0, 0, 82)
	barTrack.Size = UDim2.fromOffset(320, 26)
	barTrack.BackgroundColor3 = Color3.fromRGB(215, 62, 72)
	barTrack.BorderSizePixel = 0
	barTrack.ClipsDescendants = true
	barTrack.Parent = timingRoot
	addCorner(barTrack, 13)
	addStroke(barTrack, Color3.fromRGB(255, 255, 255), 2, 0.35)

	local goodZone = Instance.new("Frame")
	goodZone.BackgroundColor3 = Color3.fromRGB(245, 200, 55)
	goodZone.BorderSizePixel = 0
	goodZone.Parent = barTrack

	local perfectZone = Instance.new("Frame")
	perfectZone.BackgroundColor3 = Color3.fromRGB(58, 228, 120)
	perfectZone.BorderSizePixel = 0
	perfectZone.Parent = barTrack

	-- Dead-center GOLD sliver for ULTRA PERFECT!
	local ultraZone = Instance.new("Frame")
	ultraZone.Name = "UltraZone"
	ultraZone.BackgroundColor3 = Color3.fromRGB(255, 228, 70)
	ultraZone.BorderSizePixel = 0
	ultraZone.Parent = barTrack

	local function layoutTimingZones(perfectScale: number): ()
		local gWin = BounceConfig.GOOD_WINDOW_SEC
		local pWin = BounceConfig.PERFECT_WINDOW_SEC * perfectScale
		local uWin = pWin * 0.34
		local gStart = math.clamp((BounceConfig.TIMING_ACTIVE_LEAD_SEC - gWin) / totalSpan, 0, 1)
		local gEnd = math.clamp((BounceConfig.TIMING_ACTIVE_LEAD_SEC + gWin) / totalSpan, 0, 1)
		local pStart = math.clamp((BounceConfig.TIMING_ACTIVE_LEAD_SEC - pWin) / totalSpan, 0, 1)
		local pEnd = math.clamp((BounceConfig.TIMING_ACTIVE_LEAD_SEC + pWin) / totalSpan, 0, 1)
		local uStart = math.clamp((BounceConfig.TIMING_ACTIVE_LEAD_SEC - uWin) / totalSpan, 0, 1)
		local uEnd = math.clamp((BounceConfig.TIMING_ACTIVE_LEAD_SEC + uWin) / totalSpan, 0, 1)

		goodZone.Position = UDim2.fromScale(gStart, 0)
		goodZone.Size = UDim2.fromScale(gEnd - gStart, 1)
		perfectZone.Position = UDim2.fromScale(pStart, 0)
		perfectZone.Size = UDim2.fromScale(pEnd - pStart, 1)
		ultraZone.Position = UDim2.fromScale(uStart, 0)
		ultraZone.Size = UDim2.fromScale(math.max(uEnd - uStart, 0.025), 1)
	end
	layoutTimingZones(1.0)

	local targetLine = Instance.new("Frame")
	targetLine.AnchorPoint = Vector2.new(0.5, 0)
	targetLine.Position = UDim2.fromScale(targetNorm, 0)
	targetLine.Size = UDim2.new(0, 3, 1, 0)
	targetLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	targetLine.BackgroundTransparency = 0.25
	targetLine.BorderSizePixel = 0
	targetLine.Parent = barTrack

	local needle = Instance.new("Frame")
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Position = UDim2.new(0, 0, 0, 95)
	needle.Size = UDim2.fromOffset(8, 36)
	needle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	needle.BorderSizePixel = 0
	needle.ZIndex = 5
	needle.Parent = timingRoot
	addCorner(needle, 4)
	addStroke(needle, Color3.fromRGB(16, 20, 32), 2, 0)

	local timingPrompt = Instance.new("TextLabel")
	timingPrompt.BackgroundTransparency = 1
	timingPrompt.Position = UDim2.new(0, 0, 0, 114)
	timingPrompt.Size = UDim2.new(1, 0, 0, 18)
	timingPrompt.Font = Enum.Font.GothamBold
	timingPrompt.Text = "TAP / SPACE ON GREEN!"
	timingPrompt.TextColor3 = Color3.fromRGB(235, 245, 255)
	timingPrompt.TextSize = 12
	timingPrompt.TextStrokeTransparency = 0.4
	timingPrompt.Parent = timingRoot

	-- =========================================================================
	-- 9. START / STOP BOUNCE BUTTON + HINT (Custom Glossy PNG ImageButton!)
	-- =========================================================================
	local toggleBtn = Instance.new("ImageButton")
	toggleBtn.Name = "ToggleBounceButton"
	toggleBtn.AnchorPoint = Vector2.new(0.5, 1)
	toggleBtn.Position = UDim2.new(0.5, 0, 1, -30)
	toggleBtn.Size = UDim2.fromOffset(248, 68)
	toggleBtn.BackgroundTransparency = 1
	toggleBtn.Image = BounceConfig.UI_ASSETS.BtnGreen
	toggleBtn.ScaleType = Enum.ScaleType.Stretch
	toggleBtn.AutoButtonColor = true
	toggleBtn.Visible = false
	toggleBtn.Parent = screenGui

	local toggleBtnText = Instance.new("TextLabel")
	toggleBtnText.BackgroundTransparency = 1
	toggleBtnText.Position = UDim2.fromOffset(0, -4)
	toggleBtnText.Size = UDim2.fromScale(1, 1)
	toggleBtnText.Font = Enum.Font.GothamBlack
	toggleBtnText.Text = "START BOUNCE"
	toggleBtnText.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggleBtnText.TextSize = 22
	toggleBtnText.TextStrokeColor3 = Color3.fromRGB(20, 48, 28)
	toggleBtnText.TextStrokeTransparency = 0.15
	toggleBtnText.Parent = toggleBtn

	local hintLabel = Instance.new("TextLabel")
	hintLabel.AnchorPoint = Vector2.new(0.5, 1)
	hintLabel.Position = UDim2.new(0.5, 0, 1, -10)
	hintLabel.Size = UDim2.fromOffset(390, 20)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Font = Enum.Font.GothamSemibold
	hintLabel.Text = "Controls: SPACE  |  LEFT CLICK  |  TAP SCREEN"
	hintLabel.TextColor3 = Color3.fromRGB(220, 230, 245)
	hintLabel.TextSize = 13
	hintLabel.TextStrokeTransparency = 0.35
	hintLabel.Parent = screenGui

	-- =========================================================================
	-- 10. LEVEL-UP 3-CARD ROGUELIKE DRAFT OVERLAY
	-- =========================================================================
	local draftOverlay = Instance.new("Frame")
	draftOverlay.Name = "CardDraftOverlay"
	draftOverlay.Size = UDim2.fromScale(1, 1)
	draftOverlay.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	draftOverlay.BackgroundTransparency = 0.32
	draftOverlay.Visible = false
	draftOverlay.ZIndex = 20
	draftOverlay.Parent = screenGui

	local draftHeader = Instance.new("TextLabel")
	draftHeader.AnchorPoint = Vector2.new(0.5, 0)
	draftHeader.Position = UDim2.new(0.5, 0, 0.08, 0)
	draftHeader.Size = UDim2.fromOffset(620, 44)
	draftHeader.BackgroundTransparency = 1
	draftHeader.Font = Enum.Font.GothamBlack
	draftHeader.Text = "LEVEL UP! PILIH 1 KARTU UPGRADE"
	draftHeader.TextColor3 = Color3.fromRGB(255, 225, 95)
	draftHeader.TextSize = 28
	draftHeader.TextStrokeTransparency = 0.2
	draftHeader.ZIndex = 21
	draftHeader.Parent = draftOverlay

	local draftSub = Instance.new("TextLabel")
	draftSub.AnchorPoint = Vector2.new(0.5, 0)
	draftSub.Position = UDim2.new(0.5, 0, 0.145, 0)
	draftSub.Size = UDim2.fromOffset(420, 22)
	draftSub.BackgroundTransparency = 1
	draftSub.Font = Enum.Font.GothamSemibold
	draftSub.Text = "Klik kartu atau tekan tombol [1] [2] [3]"
	draftSub.TextColor3 = Color3.fromRGB(210, 225, 245)
	draftSub.TextSize = 15
	draftSub.ZIndex = 21
	draftSub.Parent = draftOverlay

	local cardsHolder = Instance.new("Frame")
	cardsHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	cardsHolder.Position = UDim2.fromScale(0.5, 0.50)
	cardsHolder.Size = UDim2.fromOffset(1060, 360)
	cardsHolder.BackgroundTransparency = 1
	cardsHolder.ZIndex = 21
	cardsHolder.Parent = draftOverlay
	attachResponsiveScale(cardsHolder, 1160, 620, 0.52)

	local cardsLayout = Instance.new("UIListLayout")
	cardsLayout.FillDirection = Enum.FillDirection.Horizontal
	cardsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cardsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	cardsLayout.Padding = UDim.new(0, 12)
	cardsLayout.Parent = cardsHolder

	-- 1x Free Reroll button per run (Custom Blue Glossy PNG!)
	local rerollBtn = Instance.new("ImageButton")
	rerollBtn.Name = "RerollButton"
	rerollBtn.AnchorPoint = Vector2.new(0.5, 0)
	rerollBtn.Position = UDim2.new(0.5, 0, 0.84, 0)
	rerollBtn.Size = UDim2.fromOffset(240, 58)
	rerollBtn.BackgroundTransparency = 1
	rerollBtn.Image = BounceConfig.UI_ASSETS.BtnBlue
	rerollBtn.ScaleType = Enum.ScaleType.Stretch
	rerollBtn.ZIndex = 22
	rerollBtn.Parent = draftOverlay

	local rerollLabel = Instance.new("TextLabel")
	rerollLabel.BackgroundTransparency = 1
	rerollLabel.Position = UDim2.fromOffset(0, -3)
	rerollLabel.Size = UDim2.fromScale(1, 1)
	rerollLabel.Font = Enum.Font.GothamBlack
	rerollLabel.Text = "REROLL GRATIS (1x)"
	rerollLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	rerollLabel.TextSize = 16
	rerollLabel.TextStrokeColor3 = Color3.fromRGB(18, 42, 85)
	rerollLabel.TextStrokeTransparency = 0.15
	rerollLabel.ZIndex = 23
	rerollLabel.Parent = rerollBtn

	local rerollCb: (() -> ())? = nil
	rerollBtn.Activated:Connect(function()
		if rerollCb then
			rerollCb()
		end
	end)

	-- =========================================================================
	-- 11. PRO GLOSSY CARTOON GAME OVER & RUN SUMMARY OVERLAY (Isolated closure!)
	-- =========================================================================
	local gameOverOverlay = Instance.new("Frame")
	gameOverOverlay.Name = "GameOverOverlay"
	gameOverOverlay.Size = UDim2.fromScale(1, 1)
	gameOverOverlay.BackgroundColor3 = Color3.fromRGB(14, 12, 32)
	gameOverOverlay.BackgroundTransparency = 0.22
	gameOverOverlay.Active = true
	gameOverOverlay.Visible = false
	gameOverOverlay.ZIndex = 30
	gameOverOverlay.Parent = screenGui

	local goCtl = (function()
		local gameOverPanel = Instance.new("Frame")
		gameOverPanel.AnchorPoint = Vector2.new(0.5, 0.5)
		gameOverPanel.Position = UDim2.fromScale(0.5, 0.52)
		gameOverPanel.Size = UDim2.fromOffset(540, 424)
		gameOverPanel.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
		gameOverPanel.ZIndex = 31
		gameOverPanel.Parent = gameOverOverlay
		addCorner(gameOverPanel, 26)
		addStroke(gameOverPanel, Color3.fromRGB(30, 27, 58), 4.5, 0)
		addToyShadow(gameOverPanel, 26, 7)
		attachResponsiveScale(gameOverPanel, 860, 590, 0.60)

		-- Rich Glossy Gradient Coral-Crimson Header Banner
		local goHeader = Instance.new("Frame")
		goHeader.Size = UDim2.new(1, 0, 0, 96)
		goHeader.BackgroundColor3 = Color3.fromRGB(255, 92, 92)
		goHeader.BorderSizePixel = 0
		goHeader.ZIndex = 32
		goHeader.Parent = gameOverPanel
		addCorner(goHeader, 24)
		addGradient(goHeader, Color3.fromRGB(255, 112, 98), Color3.fromRGB(224, 52, 74), 90)
		addGlossStrip(goHeader, 14, 33)

		local goHeaderFlat = Instance.new("Frame")
		goHeaderFlat.AnchorPoint = Vector2.new(0, 1)
		goHeaderFlat.Position = UDim2.fromScale(0, 1)
		goHeaderFlat.Size = UDim2.new(1, 0, 0, 22)
		goHeaderFlat.BackgroundColor3 = Color3.fromRGB(224, 52, 74)
		goHeaderFlat.BorderSizePixel = 0
		goHeaderFlat.ZIndex = 32
		goHeaderFlat.Parent = goHeader

		local goDivider = Instance.new("Frame")
		goDivider.AnchorPoint = Vector2.new(0, 1)
		goDivider.Position = UDim2.fromScale(0, 1)
		goDivider.Size = UDim2.new(1, 0, 0, 4)
		goDivider.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		goDivider.BorderSizePixel = 0
		goDivider.ZIndex = 34
		goDivider.Parent = goHeader

		-- Floating Golden Medallion Crest for Ending Icon!
		local goMedal = Instance.new("Frame")
		goMedal.AnchorPoint = Vector2.new(0.5, 0.5)
		goMedal.Position = UDim2.new(0.5, 0, 0, -2)
		goMedal.Size = UDim2.fromOffset(88, 88)
		goMedal.BackgroundColor3 = Color3.fromRGB(255, 206, 58)
		goMedal.ZIndex = 35
		goMedal.Parent = gameOverPanel
		addCorner(goMedal, 44)
		addStroke(goMedal, Color3.fromRGB(30, 27, 58), 4, 0)
		addGradient(goMedal, Color3.fromRGB(255, 232, 108), Color3.fromRGB(255, 162, 32), 90)

		local goTrophy = Instance.new("ImageLabel")
		goTrophy.BackgroundTransparency = 1
		goTrophy.AnchorPoint = Vector2.new(0.5, 0.5)
		goTrophy.Position = UDim2.fromScale(0.5, 0.5)
		goTrophy.Size = UDim2.fromOffset(66, 66)
		goTrophy.Image = BounceConfig.UI_ASSETS.HudTrophy
		goTrophy.ScaleType = Enum.ScaleType.Fit
		goTrophy.ZIndex = 36
		goTrophy.Parent = goMedal

		-- Dynamic Tilted RUN RANK Badge (S+ / S / A / B / C!)
		local goRankPill = Instance.new("Frame")
		goRankPill.AnchorPoint = Vector2.new(1, 0.5)
		goRankPill.Position = UDim2.new(1, -18, 0.5, 4)
		goRankPill.Size = UDim2.fromOffset(108, 36)
		goRankPill.Rotation = 4
		goRankPill.BackgroundColor3 = Color3.fromRGB(255, 206, 54)
		goRankPill.ZIndex = 35
		goRankPill.Parent = goHeader
		addCorner(goRankPill, 14)
		addStroke(goRankPill, Color3.fromRGB(30, 27, 58), 2.8, 0)

		local goRankLbl = Instance.new("TextLabel")
		goRankLbl.BackgroundTransparency = 1
		goRankLbl.Size = UDim2.fromScale(1, 1)
		goRankLbl.Font = Enum.Font.GothamBlack
		goRankLbl.Text = "🔥 RANK B"
		goRankLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
		goRankLbl.TextSize = 15
		goRankLbl.ZIndex = 36
		goRankLbl.Parent = goRankPill

		local goTag = Instance.new("TextLabel")
		goTag.BackgroundTransparency = 1
		goTag.Position = UDim2.fromOffset(0, 44)
		goTag.Size = UDim2.new(1, 0, 0, 38)
		goTag.Font = Enum.Font.GothamBlack
		goTag.Text = "RONDE SELESAI!"
		goTag.TextColor3 = Color3.fromRGB(255, 255, 255)
		goTag.TextSize = 28
		goTag.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		goTag.TextStrokeTransparency = 0
		goTag.ZIndex = 34
		goTag.Parent = goHeader

		-- Deep-Indigo Ending Showcase Ribbon
		local endingCard = Instance.new("Frame")
		endingCard.Position = UDim2.fromOffset(22, 110)
		endingCard.Size = UDim2.new(1, -44, 0, 74)
		endingCard.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		endingCard.ZIndex = 32
		endingCard.Parent = gameOverPanel
		addCorner(endingCard, 16)
		addStroke(endingCard, Color3.fromRGB(255, 198, 52), 2.8, 0)

		local goEndingTitle = Instance.new("TextLabel")
		goEndingTitle.BackgroundTransparency = 1
		goEndingTitle.Position = UDim2.fromOffset(14, 8)
		goEndingTitle.Size = UDim2.new(1, -28, 0, 28)
		goEndingTitle.Font = Enum.Font.GothamBlack
		goEndingTitle.Text = "Ending: Mager Tidur Lagi!"
		goEndingTitle.TextColor3 = Color3.fromRGB(255, 224, 92)
		goEndingTitle.TextSize = 19
		goEndingTitle.TextScaled = true
		goEndingTitle.ZIndex = 33
		goEndingTitle.Parent = endingCard

		local goFlavor = Instance.new("TextLabel")
		goFlavor.BackgroundTransparency = 1
		goFlavor.Position = UDim2.fromOffset(14, 38)
		goFlavor.Size = UDim2.new(1, -28, 0, 30)
		goFlavor.Font = Enum.Font.GothamBold
		goFlavor.Text = "Baru mulai udah rebahan lagi..."
		goFlavor.TextColor3 = Color3.fromRGB(205, 212, 242)
		goFlavor.TextSize = 13
		goFlavor.TextWrapped = true
		goFlavor.ZIndex = 33
		goFlavor.Parent = endingCard

		-- 3 Side-by-Side Colorful Toy-Cartoon Stat Cards (NO plain white text list!)
		local statsRow = Instance.new("Frame")
		statsRow.Position = UDim2.fromOffset(22, 196)
		statsRow.Size = UDim2.new(1, -44, 0, 118)
		statsRow.BackgroundTransparency = 1
		statsRow.ZIndex = 32
		statsRow.Parent = gameOverPanel

		local statsLayout = Instance.new("UIListLayout")
		statsLayout.FillDirection = Enum.FillDirection.Horizontal
		statsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		statsLayout.Padding = UDim.new(0, 10)
		statsLayout.Parent = statsRow

		local function makeStatTile(headerText: string, accentTop: Color3, accentBot: Color3, valColor: Color3, useCoinIcon: boolean): TextLabel
			local tile = Instance.new("Frame")
			tile.Size = UDim2.new(1 / 3, -7, 1, 0)
			tile.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			tile.ZIndex = 33
			tile.Parent = statsRow
			addCorner(tile, 16)
			addStroke(tile, Color3.fromRGB(30, 27, 58), 2.8, 0)
			addToyShadow(tile, 16, 4)

			local cap = Instance.new("Frame")
			cap.Size = UDim2.new(1, 0, 0, 34)
			cap.BackgroundColor3 = accentTop
			cap.BorderSizePixel = 0
			cap.ZIndex = 34
			cap.Parent = tile
			addCorner(cap, 14)
			addGradient(cap, accentTop, accentBot, 90)

			local capFlat = Instance.new("Frame")
			capFlat.AnchorPoint = Vector2.new(0, 1)
			capFlat.Position = UDim2.fromScale(0, 1)
			capFlat.Size = UDim2.new(1, 0, 0, 10)
			capFlat.BackgroundColor3 = accentBot
			capFlat.BorderSizePixel = 0
			capFlat.ZIndex = 34
			capFlat.Parent = cap

			local capLine = Instance.new("Frame")
			capLine.AnchorPoint = Vector2.new(0, 1)
			capLine.Position = UDim2.fromScale(0, 1)
			capLine.Size = UDim2.new(1, 0, 0, 2.5)
			capLine.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
			capLine.BorderSizePixel = 0
			capLine.ZIndex = 35
			capLine.Parent = cap

			local capLbl = Instance.new("TextLabel")
			capLbl.BackgroundTransparency = 1
			capLbl.Size = UDim2.fromScale(1, 1)
			capLbl.Font = Enum.Font.GothamBlack
			capLbl.Text = headerText
			capLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			capLbl.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
			capLbl.TextStrokeTransparency = 0.15
			capLbl.TextSize = 12
			capLbl.ZIndex = 35
			capLbl.Parent = cap

			if useCoinIcon then
				local cImg = Instance.new("ImageLabel")
				cImg.BackgroundTransparency = 1
				cImg.AnchorPoint = Vector2.new(0.5, 0)
				cImg.Position = UDim2.new(0.5, 0, 0, 40)
				cImg.Size = UDim2.fromOffset(26, 26)
				cImg.Image = BounceConfig.UI_ASSETS.HudCoin
				cImg.ScaleType = Enum.ScaleType.Fit
				cImg.ZIndex = 35
				cImg.Parent = tile
			end

			local val = Instance.new("TextLabel")
			val.BackgroundTransparency = 1
			val.Position = UDim2.fromOffset(6, if useCoinIcon then 68 else 46)
			val.Size = UDim2.new(1, -12, 0, if useCoinIcon then 38 else 56)
			val.Font = Enum.Font.GothamBlack
			val.Text = "0"
			val.TextColor3 = valColor
			val.TextSize = if useCoinIcon then 23 else 27
			val.TextScaled = true
			val.ZIndex = 35
			val.Parent = tile
			local tc = Instance.new("UITextSizeConstraint")
			tc.MaxTextSize = if useCoinIcon then 24 else 28
			tc.MinTextSize = 13
			tc.Parent = val
			return val
		end

		local goMaxAltVal = makeStatTile("🚀 TINGGI", Color3.fromRGB(98, 188, 255), Color3.fromRGB(48, 134, 238), Color3.fromRGB(32, 128, 232), false)
		local goScoreVal = makeStatTile("⭐ SKOR", Color3.fromRGB(168, 108, 255), Color3.fromRGB(122, 62, 235), Color3.fromRGB(118, 62, 232), false)
		local goCoinsVal = makeStatTile("💰 KOIN", Color3.fromRGB(255, 210, 62), Color3.fromRGB(242, 154, 22), Color3.fromRGB(224, 136, 12), true)

		-- Optional 1x Revive Button (ONLY shown after >500m runs!)
		local reviveGoBtn = Instance.new("TextButton")
		reviveGoBtn.Name = "ReviveButton"
		reviveGoBtn.AnchorPoint = Vector2.new(0.5, 0)
		reviveGoBtn.Position = UDim2.new(0.5, 0, 0, 326)
		reviveGoBtn.Size = UDim2.new(1, -44, 0, 48)
		reviveGoBtn.BackgroundColor3 = Color3.fromRGB(168, 75, 245)
		reviveGoBtn.Font = Enum.Font.GothamBlack
		reviveGoBtn.Text = string.format("💖 REVIVE & LANJUTKAN! (R$ %d)", BounceConfig.MONETIZATION.RevivePriceRobux)
		reviveGoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		reviveGoBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		reviveGoBtn.TextStrokeTransparency = 0.2
		reviveGoBtn.TextSize = 17
		reviveGoBtn.Visible = false
		reviveGoBtn.ZIndex = 33
		reviveGoBtn.Parent = gameOverPanel
		addCorner(reviveGoBtn, 15)
		addStroke(reviveGoBtn, Color3.fromRGB(255, 215, 90), 3, 0)
		addGradient(reviveGoBtn, Color3.fromRGB(215, 88, 255), Color3.fromRGB(132, 52, 228), 90)
		addGlossStrip(reviveGoBtn, 10, 34)

		-- Cleanly Spaced Bottom Action Buttons Container (14px gap — NEVER touching!)
		local goBtnRow = Instance.new("Frame")
		goBtnRow.Position = UDim2.fromOffset(22, 336)
		goBtnRow.Size = UDim2.new(1, -44, 0, 62)
		goBtnRow.BackgroundTransparency = 1
		goBtnRow.ZIndex = 33
		goBtnRow.Parent = gameOverPanel

		local playAgainBtn = Instance.new("TextButton")
		playAgainBtn.Position = UDim2.fromOffset(0, 0)
		playAgainBtn.Size = UDim2.new(0.56, -7, 1, 0)
		playAgainBtn.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
		playAgainBtn.Font = Enum.Font.GothamBlack
		playAgainBtn.Text = "🔄 MAIN LAGI!"
		playAgainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		playAgainBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		playAgainBtn.TextStrokeTransparency = 0.15
		playAgainBtn.TextSize = 21
		playAgainBtn.ZIndex = 34
		playAgainBtn.Parent = goBtnRow
		addCorner(playAgainBtn, 16)
		addStroke(playAgainBtn, Color3.fromRGB(30, 27, 58), 3.2, 0)
		addGradient(playAgainBtn, Color3.fromRGB(82, 238, 132), Color3.fromRGB(38, 182, 88), 90)
		addGlossStrip(playAgainBtn, 10, 35)
		addToyShadow(playAgainBtn, 16, 4)

		local exitGoBtn = Instance.new("TextButton")
		exitGoBtn.AnchorPoint = Vector2.new(1, 0)
		exitGoBtn.Position = UDim2.new(1, 0, 0, 0)
		exitGoBtn.Size = UDim2.new(0.44, -7, 1, 0)
		exitGoBtn.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
		exitGoBtn.Font = Enum.Font.GothamBlack
		exitGoBtn.Text = "🏠 KE LOBBY"
		exitGoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		exitGoBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		exitGoBtn.TextStrokeTransparency = 0.15
		exitGoBtn.TextSize = 19
		exitGoBtn.ZIndex = 34
		exitGoBtn.Parent = goBtnRow
		addCorner(exitGoBtn, 16)
		addStroke(exitGoBtn, Color3.fromRGB(30, 27, 58), 3.2, 0)
		addGradient(exitGoBtn, Color3.fromRGB(102, 192, 255), Color3.fromRGB(48, 132, 238), 90)
		addGlossStrip(exitGoBtn, 10, 35)
		addToyShadow(exitGoBtn, 16, 4)

		local playAgainCb: (() -> ())? = nil
		local exitGoCb: (() -> ())? = nil
		local reviveGoCb: (() -> ())? = nil
		local goAnimToken = 0

		reviveGoBtn.Activated:Connect(function()
			playUiClick()
			if reviveGoCb then
				reviveGoCb()
			end
		end)

		playAgainBtn.Activated:Connect(function()
			playUiClick()
			gameOverOverlay.Visible = false
			if playAgainCb then
				playAgainCb()
			end
		end)

		exitGoBtn.Activated:Connect(function()
			playUiClick()
			gameOverOverlay.Visible = false
			if exitGoCb then
				exitGoCb()
			end
		end)

		local function showGameOverImpl(summary: GameOverSummary, onPlayAgain: () -> (), onExit: () -> (), onRevive: (() -> ())?): ()
			goAnimToken += 1
			local myToken = goAnimToken

			local sticker = if summary.EndingId then BounceConfig.UI_ASSETS.EndingIcons[summary.EndingId] else nil
			goTrophy.Image = sticker or BounceConfig.UI_ASSETS.HudTrophy
			goEndingTitle.Text = summary.EndingTitle
			goFlavor.Text = summary.EndingFlavor
			playAgainCb = onPlayAgain
			exitGoCb = onExit
			reviveGoCb = onRevive
			toggleBtn.Visible = false

			-- Dynamic Run Rank Badge based on max altitude!
			local alt = summary.MaxAltitudeMeters
			if alt >= 10000 then
				goRankLbl.Text = "🏆 RANK S+"
				goRankPill.BackgroundColor3 = Color3.fromRGB(255, 86, 205)
				goRankLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			elseif alt >= 2500 then
				goRankLbl.Text = "🌟 RANK S"
				goRankPill.BackgroundColor3 = Color3.fromRGB(255, 208, 54)
				goRankLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
			elseif alt >= 500 then
				goRankLbl.Text = "⭐ RANK A"
				goRankPill.BackgroundColor3 = Color3.fromRGB(82, 205, 255)
				goRankLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
			elseif alt >= 100 then
				goRankLbl.Text = "🔥 RANK B"
				goRankPill.BackgroundColor3 = Color3.fromRGB(78, 232, 134)
				goRankLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
			else
				goRankLbl.Text = "👍 RANK C"
				goRankPill.BackgroundColor3 = Color3.fromRGB(255, 198, 92)
				goRankLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
			end

			local showRevive = (onRevive ~= nil and summary.MaxAltitudeMeters >= BounceConfig.MONETIZATION.ReviveMinMeters)
			local targetHeight = if showRevive then 482 else 422
			reviveGoBtn.Visible = showRevive
			goBtnRow.Position = UDim2.fromOffset(22, if showRevive then 392 else 334)

			gameOverPanel.Size = UDim2.fromOffset(440, targetHeight - 60)
			gameOverOverlay.Visible = true
			TweenService:Create(gameOverPanel, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(540, targetHeight),
			}):Play()

			-- Juicy 0.55s arcade number count-up animation!
			goMaxAltVal.Text = "0 m"
			goScoreVal.Text = "0"
			goCoinsVal.Text = "+0 C"
			task.spawn(function()
				local elapsed = 0.0
				local dur = 0.55
				while elapsed < dur and goAnimToken == myToken and gameOverOverlay.Visible do
					local dt = RunService.RenderStepped:Wait()
					elapsed = math.min(dur, elapsed + dt)
					local t = 1 - (1 - elapsed / dur) ^ 3
					goMaxAltVal.Text = string.format("%s m", formatNumber(math.floor(summary.MaxAltitudeMeters * t + 0.5)))
					goScoreVal.Text = formatNumber(math.floor(summary.TotalScore * t + 0.5))
					goCoinsVal.Text = string.format("+%s C", formatNumber(math.floor(summary.CoinsEarned * t + 0.5)))
				end
				if goAnimToken == myToken then
					goMaxAltVal.Text = string.format("%s m", formatNumber(summary.MaxAltitudeMeters))
					goScoreVal.Text = formatNumber(summary.TotalScore)
					goCoinsVal.Text = string.format("+%s C", formatNumber(summary.CoinsEarned))
				end
			end)
		end

		local function hideGameOverImpl(): ()
			goAnimToken += 1
			gameOverOverlay.Visible = false
		end

		return {
			Show = showGameOverImpl,
			Hide = hideGameOverImpl,
		}
	end)() -- end Game Over Modal closure

	-- =========================================================================
	-- 12. GLOSSY CARTOON SHOP MODAL (2-COLUMN GRID) + DEDICATED REBIRTH MODAL
	-- =========================================================================
	local shopOverlay = Instance.new("Frame")
	shopOverlay.Name = "ShopOverlay"
	shopOverlay.Size = UDim2.fromScale(1, 1)
	shopOverlay.BackgroundColor3 = Color3.fromRGB(16, 14, 34)
	shopOverlay.BackgroundTransparency = 0.32
	shopOverlay.Visible = false
	shopOverlay.ZIndex = 25
	shopOverlay.Parent = screenGui

	local shopPanel = Instance.new("Frame")
	shopPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	shopPanel.Position = UDim2.fromScale(0.5, 0.5)
	shopPanel.Size = UDim2.fromOffset(640, 500)
	shopPanel.BackgroundColor3 = Color3.fromRGB(255, 245, 228) -- Warm Cream #FFF5E4
	shopPanel.ClipsDescendants = true
	shopPanel.ZIndex = 26
	shopPanel.Parent = shopOverlay
	addCorner(shopPanel, 24)
	local shopPanelStroke = addStroke(shopPanel, Color3.fromRGB(30, 27, 58), 4, 0) -- Deep Indigo #1E1B3A
	attachResponsiveScale(shopPanel, 860, 600, 0.60)

	-- Chunky Glossy Colored Header Banner (with glossy highlight strip & crisp text outline — ZERO box border!)
	local shopHeaderBanner = Instance.new("Frame")
	shopHeaderBanner.Size = UDim2.new(1, 0, 0, 76)
	shopHeaderBanner.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	shopHeaderBanner.BorderSizePixel = 0
	shopHeaderBanner.ZIndex = 27
	shopHeaderBanner.Parent = shopPanel
	addCorner(shopHeaderBanner, 20)

	local headerFlatBot = Instance.new("Frame")
	headerFlatBot.AnchorPoint = Vector2.new(0, 1)
	headerFlatBot.Position = UDim2.fromScale(0, 1)
	headerFlatBot.Size = UDim2.new(1, 0, 0, 22)
	headerFlatBot.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	headerFlatBot.BorderSizePixel = 0
	headerFlatBot.ZIndex = 27
	headerFlatBot.Parent = shopHeaderBanner

	local headerGloss = Instance.new("Frame")
	headerGloss.Position = UDim2.fromOffset(12, 6)
	headerGloss.Size = UDim2.new(1, -24, 0, 22)
	headerGloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	headerGloss.BackgroundTransparency = 0.78
	headerGloss.BorderSizePixel = 0
	headerGloss.ZIndex = 28
	headerGloss.Parent = shopHeaderBanner
	addCorner(headerGloss, 11)

	local headerDivider = Instance.new("Frame")
	headerDivider.AnchorPoint = Vector2.new(0, 1)
	headerDivider.Position = UDim2.fromScale(0, 1)
	headerDivider.Size = UDim2.new(1, 0, 0, 4)
	headerDivider.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
	headerDivider.BorderSizePixel = 0
	headerDivider.ZIndex = 29
	headerDivider.Parent = shopHeaderBanner

	local shopTitle = Instance.new("TextLabel")
	shopTitle.BackgroundTransparency = 1
	shopTitle.Position = UDim2.fromOffset(22, 12)
	shopTitle.Size = UDim2.fromOffset(320, 48)
	shopTitle.Font = Enum.Font.GothamBlack
	shopTitle.Text = "TOKO KASUR"
	shopTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	shopTitle.TextSize = 26
	shopTitle.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
	shopTitle.TextStrokeTransparency = 0
	shopTitle.TextXAlignment = Enum.TextXAlignment.Left
	shopTitle.ZIndex = 29
	shopTitle.Parent = shopHeaderBanner

	-- Coin Pill Badge inside Header
	local coinPill = Instance.new("Frame")
	coinPill.AnchorPoint = Vector2.new(1, 0.5)
	coinPill.Position = UDim2.new(1, -70, 0.5, 0)
	coinPill.Size = UDim2.fromOffset(145, 38)
	coinPill.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
	coinPill.ZIndex = 28
	coinPill.Parent = shopHeaderBanner
	addCorner(coinPill, 19)
	addStroke(coinPill, Color3.fromRGB(255, 224, 110), 2.2, 0)

	local coinPillIcon = Instance.new("ImageLabel")
	coinPillIcon.BackgroundTransparency = 1
	coinPillIcon.Position = UDim2.fromOffset(8, 5)
	coinPillIcon.Size = UDim2.fromOffset(28, 28)
	coinPillIcon.Image = BounceConfig.UI_ASSETS.HudCoin
	coinPillIcon.ScaleType = Enum.ScaleType.Fit
	coinPillIcon.ZIndex = 29
	coinPillIcon.Parent = coinPill

	local shopCoinsHeader = Instance.new("TextLabel")
	shopCoinsHeader.BackgroundTransparency = 1
	shopCoinsHeader.Position = UDim2.fromOffset(40, 0)
	shopCoinsHeader.Size = UDim2.new(1, -48, 1, 0)
	shopCoinsHeader.Font = Enum.Font.GothamBlack
	shopCoinsHeader.Text = "0"
	shopCoinsHeader.TextColor3 = Color3.fromRGB(255, 220, 85)
	shopCoinsHeader.TextSize = 17
	shopCoinsHeader.TextXAlignment = Enum.TextXAlignment.Left
	shopCoinsHeader.ZIndex = 29
	shopCoinsHeader.Parent = coinPill

	-- Endings Counter Pill (subtle bottom-left badge)
	local shopEndingsHeader = Instance.new("TextLabel")
	shopEndingsHeader.BackgroundTransparency = 1
	shopEndingsHeader.AnchorPoint = Vector2.new(0, 1)
	shopEndingsHeader.Position = UDim2.new(0, 22, 1, -10)
	shopEndingsHeader.Size = UDim2.fromOffset(180, 22)
	shopEndingsHeader.Font = Enum.Font.GothamBlack
	shopEndingsHeader.Text = "🏆 ENDINGS: 0 / 5"
	shopEndingsHeader.TextColor3 = Color3.fromRGB(70, 62, 108)
	shopEndingsHeader.TextSize = 13
	shopEndingsHeader.TextXAlignment = Enum.TextXAlignment.Left
	shopEndingsHeader.ZIndex = 28
	shopEndingsHeader.Parent = shopPanel

	local closeShopBtn = Instance.new("TextButton")
	closeShopBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeShopBtn.Position = UDim2.new(1, -16, 0.5, 0)
	closeShopBtn.Size = UDim2.fromOffset(42, 42)
	closeShopBtn.BackgroundColor3 = Color3.fromRGB(255, 87, 87) -- Coral Red #FF5757
	closeShopBtn.Font = Enum.Font.GothamBlack
	closeShopBtn.Text = "X"
	closeShopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeShopBtn.TextSize = 20
	closeShopBtn.ZIndex = 29
	closeShopBtn.Parent = shopHeaderBanner
	addCorner(closeShopBtn, 14)
	addStroke(closeShopBtn, Color3.fromRGB(30, 27, 58), 2.8, 0)

	-- Each 3D Lobby Booth opens ONLY its own dedicated modal (Bed / Shoe / Wing / Rebirth!)
	local activeShopTab: ShopCategory = "Bed"
	local lastShopState: ShopState? = nil

	local shopList = Instance.new("ScrollingFrame")
	shopList.BackgroundTransparency = 1
	shopList.Position = UDim2.fromOffset(20, 88)
	shopList.Size = UDim2.new(1, -40, 1, -124)
	shopList.CanvasSize = UDim2.fromOffset(0, 600)
	shopList.ScrollBarThickness = 7
	shopList.ScrollBarImageColor3 = Color3.fromRGB(77, 166, 255)
	shopList.BorderSizePixel = 0
	shopList.ZIndex = 27
	shopList.Parent = shopPanel

	local shopGridPad = Instance.new("UIPadding")
	shopGridPad.PaddingTop = UDim.new(0, 6)
	shopGridPad.PaddingBottom = UDim.new(0, 10)
	shopGridPad.PaddingLeft = UDim.new(0, 4)
	shopGridPad.PaddingRight = UDim.new(0, 12)
	shopGridPad.Parent = shopList

	local shopGrid = Instance.new("UIGridLayout")
	shopGrid.CellSize = UDim2.new(0.5, -8, 0, 178)
	shopGrid.CellPadding = UDim2.fromOffset(14, 14)
	shopGrid.SortOrder = Enum.SortOrder.LayoutOrder
	shopGrid.Parent = shopList

	-- =========================================================================
	-- DEDICATED PORTAL REBIRTH VIEW (Shown ONLY at Portal Rebirth!)
	-- =========================================================================
	local rebirthView = Instance.new("Frame")
	rebirthView.Name = "RebirthDedicatedView"
	rebirthView.Position = UDim2.fromOffset(22, 92)
	rebirthView.Size = UDim2.new(1, -44, 1, -128)
	rebirthView.BackgroundColor3 = Color3.fromRGB(30, 24, 62)
	rebirthView.Visible = false
	rebirthView.ZIndex = 27
	rebirthView.Parent = shopPanel
	addCorner(rebirthView, 20)
	addStroke(rebirthView, Color3.fromRGB(165, 110, 255), 3, 0)

	local rbHero = Instance.new("TextLabel")
	rbHero.BackgroundTransparency = 1
	rbHero.Position = UDim2.fromOffset(20, 18)
	rbHero.Size = UDim2.new(1, -40, 0, 44)
	rbHero.Font = Enum.Font.GothamBlack
	rbHero.Text = "🌙 REBIRTH 'TIDUR LAGI'"
	rbHero.TextColor3 = Color3.fromRGB(255, 215, 94)
	rbHero.TextSize = 26
	rbHero.ZIndex = 28
	rbHero.Parent = rebirthView

	local rbDesc = Instance.new("TextLabel")
	rbDesc.BackgroundTransparency = 1
	rbDesc.Position = UDim2.fromOffset(28, 66)
	rbDesc.Size = UDim2.new(1, -56, 0, 54)
	rbDesc.Font = Enum.Font.GothamSemibold
	rbDesc.Text = "Reset Koin & Gear untuk mendapatkan +25% Koin & +15% Power PERMANEN per Rebirth + Dunia Mimpi baru!"
	rbDesc.TextColor3 = Color3.fromRGB(220, 228, 255)
	rbDesc.TextSize = 15
	rbDesc.TextWrapped = true
	rbDesc.ZIndex = 28
	rbDesc.Parent = rebirthView

	local rbStatsCard = Instance.new("Frame")
	rbStatsCard.Position = UDim2.fromOffset(28, 130)
	rbStatsCard.Size = UDim2.new(1, -56, 0, 86)
	rbStatsCard.BackgroundColor3 = Color3.fromRGB(46, 36, 92)
	rbStatsCard.ZIndex = 28
	rbStatsCard.Parent = rebirthView
	addCorner(rbStatsCard, 14)
	addStroke(rbStatsCard, Color3.fromRGB(124, 77, 255), 2, 0.2)

	local rbStatsText = Instance.new("TextLabel")
	rbStatsText.BackgroundTransparency = 1
	rbStatsText.Position = UDim2.fromOffset(16, 8)
	rbStatsText.Size = UDim2.new(1, -32, 0, 34)
	rbStatsText.Font = Enum.Font.GothamBlack
	rbStatsText.Text = "Rebirth Lv.0  •  Dunia: Kamar Tidur  •  Bonus: +0% Koin"
	rbStatsText.TextColor3 = Color3.fromRGB(255, 245, 228)
	rbStatsText.TextSize = 15
	rbStatsText.ZIndex = 29
	rbStatsText.Parent = rbStatsCard

	local rbBarBg = Instance.new("Frame")
	rbBarBg.Position = UDim2.fromOffset(16, 48)
	rbBarBg.Size = UDim2.new(1, -32, 0, 24)
	rbBarBg.BackgroundColor3 = Color3.fromRGB(20, 16, 42)
	rbBarBg.ClipsDescendants = true
	rbBarBg.ZIndex = 29
	rbBarBg.Parent = rbStatsCard
	addCorner(rbBarBg, 12)

	local rbBarFill = Instance.new("Frame")
	rbBarFill.Size = UDim2.fromScale(0, 1)
	rbBarFill.BackgroundColor3 = Color3.fromRGB(165, 95, 255)
	rbBarFill.BorderSizePixel = 0
	rbBarFill.ZIndex = 30
	rbBarFill.Parent = rbBarBg
	addCorner(rbBarFill, 12)

	local rbBarLabel = Instance.new("TextLabel")
	rbBarLabel.BackgroundTransparency = 1
	rbBarLabel.Size = UDim2.fromScale(1, 1)
	rbBarLabel.Font = Enum.Font.GothamBlack
	rbBarLabel.Text = "0 / 10.000m"
	rbBarLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	rbBarLabel.TextSize = 13
	rbBarLabel.ZIndex = 31
	rbBarLabel.Parent = rbBarBg

	local rebirthBtn = Instance.new("TextButton")
	rebirthBtn.Name = "RebirthButton"
	rebirthBtn.AnchorPoint = Vector2.new(0.5, 1)
	rebirthBtn.Position = UDim2.new(0.5, 0, 1, -24)
	rebirthBtn.Size = UDim2.new(1, -64, 0, 62)
	rebirthBtn.BackgroundColor3 = Color3.fromRGB(135, 75, 245)
	rebirthBtn.Font = Enum.Font.GothamBlack
	rebirthBtn.Text = "🔒 CAPAI 10.000m UNTUK REBIRTH"
	rebirthBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	rebirthBtn.TextSize = 18
	rebirthBtn.ZIndex = 29
	rebirthBtn.Parent = rebirthView
	addCorner(rebirthBtn, 16)
	addStroke(rebirthBtn, Color3.fromRGB(255, 215, 94), 3, 0)

	local rebirthCallback: (() -> ())? = nil
	rebirthBtn.Activated:Connect(function()
		if rebirthCallback then
			rebirthCallback()
		end
	end)

	local shopFeedback = Instance.new("TextLabel")
	shopFeedback.AnchorPoint = Vector2.new(1, 1)
	shopFeedback.Position = UDim2.new(1, -22, 1, -10)
	shopFeedback.Size = UDim2.new(1, -220, 0, 22)
	shopFeedback.BackgroundTransparency = 1
	shopFeedback.Font = Enum.Font.GothamBlack
	shopFeedback.Text = ""
	shopFeedback.TextColor3 = Color3.fromRGB(36, 168, 86)
	shopFeedback.TextSize = 14
	shopFeedback.TextXAlignment = Enum.TextXAlignment.Right
	shopFeedback.ZIndex = 28
	shopFeedback.Parent = shopPanel

	local buyUpgradeCallback: ((itemId: string, category: ShopCategory) -> ())? = nil

	local function rebuildShopRows(state: ShopState): ()
		for _, child in ipairs(shopList:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		if activeShopTab == "Rebirth" then
			shopTitle.Text = "PORTAL REBIRTH"
			shopHeaderBanner.BackgroundColor3 = Color3.fromRGB(124, 77, 255)
			headerFlatBot.BackgroundColor3 = Color3.fromRGB(124, 77, 255)
			shopList.Visible = false
			rebirthView.Visible = true
			return
		end

		shopList.Visible = true
		rebirthView.Visible = false

		if activeShopTab == "Bed" then
			shopTitle.Text = "TOKO KASUR"
			shopHeaderBanner.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
			headerFlatBot.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
		elseif activeShopTab == "Shoe" then
			shopTitle.Text = "TOKO SEPATU"
			shopHeaderBanner.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
			headerFlatBot.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
		else
			shopTitle.Text = "TOKO SAYAP"
			shopHeaderBanner.BackgroundColor3 = Color3.fromRGB(138, 86, 255)
			headerFlatBot.BackgroundColor3 = Color3.fromRGB(138, 86, 255)
		end

		type DisplayRow = { Id: string, Name: string, Cost: number, Desc: string, Accent: Color3, PreviewImg: string?, PreviewEmoji: string? }
		local items: { DisplayRow } = {}
		local ownedMap: { [string]: boolean } = state.OwnedBeds
		local equippedId = state.EquippedBed

		if activeShopTab == "Bed" then
			ownedMap = state.OwnedBeds
			equippedId = state.EquippedBed
			for _, t in ipairs(BounceConfig.BED_TIERS) do
				table.insert(items, { Id = t.Id, Name = t.Name, Cost = t.Cost, Desc = t.Description, Accent = t.PadColor, PreviewImg = BounceConfig.UI_ASSETS.ShopBedIcons[t.Id] or t.TopTexture })
			end
		elseif activeShopTab == "Shoe" then
			ownedMap = state.OwnedShoes
			equippedId = state.EquippedShoe
			for _, t in ipairs(BounceConfig.SHOE_TIERS) do
				table.insert(items, { Id = t.Id, Name = t.Name, Cost = t.Cost, Desc = t.Description, Accent = t.AccentColor, PreviewImg = BounceConfig.UI_ASSETS.ShopShoeIcons[t.Id], PreviewEmoji = "👟" })
			end
		else
			ownedMap = state.OwnedWings
			equippedId = state.EquippedWing
			for _, t in ipairs(BounceConfig.WING_TIERS) do
				table.insert(items, { Id = t.Id, Name = t.Name, Cost = t.Cost, Desc = t.Description, Accent = t.WingColor, PreviewImg = BounceConfig.UI_ASSETS.ShopWingIcons[t.Id], PreviewEmoji = "✨" })
			end
		end

		local rowCount = math.ceil(#items / 2)
		shopList.CanvasSize = UDim2.fromOffset(0, rowCount * 194 + 16)

		for idx, item in ipairs(items) do
			local isEquipped = (equippedId == item.Id)
			local isOwned = (ownedMap[item.Id] == true)
			local prevItem = if idx > 1 then items[idx - 1] else nil
			local isLockedOrder = (not isOwned) and (prevItem ~= nil) and (ownedMap[prevItem.Id] ~= true)

			local card = Instance.new("Frame")
			card.LayoutOrder = idx
			card.BackgroundColor3 = if isEquipped
				then Color3.fromRGB(255, 250, 224)
				elseif isLockedOrder then Color3.fromRGB(238, 236, 248)
				else Color3.fromRGB(255, 255, 255)
			card.ZIndex = 27
			card.Parent = shopList
			addCorner(card, 18)
			addStroke(
				card,
				if isEquipped then Color3.fromRGB(255, 184, 48) elseif isLockedOrder then Color3.fromRGB(130, 128, 162) else Color3.fromRGB(30, 27, 58),
				if isEquipped then 3.5 else 2.5,
				0
			)

			-- Glossy Icon Showcase Frame (top-left)
			local previewBox = Instance.new("Frame")
			previewBox.Position = UDim2.fromOffset(12, 12)
			previewBox.Size = UDim2.fromOffset(82, 82)
			previewBox.BackgroundColor3 = Color3.fromRGB(28, 32, 58)
			previewBox.ClipsDescendants = true
			previewBox.ZIndex = 28
			previewBox.Parent = card
			addCorner(previewBox, 16)
			addStroke(previewBox, item.Accent, 2.5, 0)

			if item.PreviewImg then
				local img = Instance.new("ImageLabel")
				img.BackgroundTransparency = 1
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Position = UDim2.fromScale(0.5, 0.5)
				img.Size = UDim2.fromScale(0.90, 0.90)
				img.Image = item.PreviewImg
				img.ScaleType = Enum.ScaleType.Fit
				img.ZIndex = 29
				img.Parent = previewBox
			else
				local em = Instance.new("TextLabel")
				em.BackgroundTransparency = 1
				em.Size = UDim2.fromScale(1, 1)
				em.Font = Enum.Font.GothamBlack
				em.Text = item.PreviewEmoji or "⭐"
				em.TextSize = 36
				em.ZIndex = 29
				em.Parent = previewBox
			end

			local title = Instance.new("TextLabel")
			title.BackgroundTransparency = 1
			title.Position = UDim2.fromOffset(104, 12)
			title.Size = UDim2.new(1, -114, 0, 26)
			title.Font = Enum.Font.GothamBlack
			title.Text = item.Name
			title.TextColor3 = Color3.fromRGB(30, 27, 58)
			title.TextSize = 16
			title.TextTruncate = Enum.TextTruncate.AtEnd
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.ZIndex = 28
			title.Parent = card

			local descLabel = Instance.new("TextLabel")
			descLabel.BackgroundTransparency = 1
			descLabel.Position = UDim2.fromOffset(104, 38)
			descLabel.Size = UDim2.new(1, -114, 0, 56)
			descLabel.Font = Enum.Font.GothamBold
			descLabel.Text = item.Desc
			descLabel.TextColor3 = Color3.fromRGB(84, 88, 120)
			descLabel.TextSize = 12
			descLabel.TextWrapped = true
			descLabel.TextXAlignment = Enum.TextXAlignment.Left
			descLabel.TextYAlignment = Enum.TextYAlignment.Top
			descLabel.ZIndex = 28
			descLabel.Parent = card

			-- Chunky Glossy 3D-Bevel Action Button along bottom of card (with real HudCoin PNG — ZERO broken emoji!)
			local buyBtn = Instance.new("TextButton")
			buyBtn.AnchorPoint = Vector2.new(0.5, 1)
			buyBtn.Position = UDim2.new(0.5, 0, 1, -12)
			buyBtn.Size = UDim2.new(1, -24, 0, 44)
			buyBtn.Font = Enum.Font.GothamBlack
			buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			buyBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
			buyBtn.TextStrokeTransparency = 0.25
			buyBtn.TextSize = 15
			buyBtn.ZIndex = 28
			buyBtn.Parent = card
			addCorner(buyBtn, 13)
			addStroke(buyBtn, Color3.fromRGB(30, 27, 58), 2.5, 0)

			-- Soft top gloss highlight on button
			local btnGloss = Instance.new("Frame")
			btnGloss.Position = UDim2.fromOffset(6, 4)
			btnGloss.Size = UDim2.new(1, -12, 0, 14)
			btnGloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			btnGloss.BackgroundTransparency = 0.78
			btnGloss.BorderSizePixel = 0
			btnGloss.ZIndex = 29
			btnGloss.Parent = buyBtn
			addCorner(btnGloss, 7)

			buyBtn.MouseEnter:Connect(function()
				TweenService:Create(buyBtn, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.new(1, -18, 0, 47),
				}):Play()
			end)
			buyBtn.MouseLeave:Connect(function()
				TweenService:Create(buyBtn, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.new(1, -24, 0, 44),
				}):Play()
			end)

			if isEquipped then
				buyBtn.Text = "SEDANG DIPAKAI"
				buyBtn.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
				buyBtn.TextColor3 = Color3.fromRGB(30, 27, 58)
				buyBtn.TextStrokeTransparency = 1
			elseif isOwned then
				buyBtn.Text = "PAKAI SEKARANG"
				buyBtn.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
			elseif isLockedOrder and prevItem then
				buyBtn.Text = string.format("🔒 BELI %s DULU", string.upper(prevItem.Name))
				buyBtn.TextSize = 11
				buyBtn.BackgroundColor3 = Color3.fromRGB(115, 114, 146)
			else
				buyBtn.Text = string.format("    BELI %s COINS", formatNumber(item.Cost))
				buyBtn.BackgroundColor3 = if state.Coins >= item.Cost
					then Color3.fromRGB(56, 217, 108) -- Bounce Green #38D96C
					else Color3.fromRGB(112, 120, 152) -- Clean Slate Blue-Grey when locked

				local btnCoin = Instance.new("ImageLabel")
				btnCoin.BackgroundTransparency = 1
				btnCoin.AnchorPoint = Vector2.new(0, 0.5)
				btnCoin.Position = UDim2.new(0, 16, 0.5, 0)
				btnCoin.Size = UDim2.fromOffset(24, 24)
				btnCoin.Image = BounceConfig.UI_ASSETS.HudCoin
				btnCoin.ScaleType = Enum.ScaleType.Fit
				btnCoin.ZIndex = 30
				btnCoin.Parent = buyBtn
			end

			local capturedCat = activeShopTab
			buyBtn.Activated:Connect(function()
				if buyUpgradeCallback then
					buyUpgradeCallback(item.Id, capturedCat)
				end
			end)
		end
	end

	-- =========================================================================
	-- HANDLE METHODS
	-- =========================================================================
	local popupToken = 0
	local milestoneToken = 0
	local toggleCallback: (() -> ())? = nil
	local lastPerfectScale = 1.0

	toggleBtn.Activated:Connect(function()
		if toggleCallback then
			toggleCallback()
		end
	end)

	closeShopBtn.Activated:Connect(function()
		playUiClick()
		shopOverlay.Visible = false
	end)

	local handle = {} :: BounceUIHandle
	handle.ScreenGui = screenGui
	local quickDock: Frame? = nil
	local extrasOverlay: Frame? = nil
	local gachaOverlay: Frame? = nil

	function handle:UpdateAltitude(meters: number, bestMeters: number, zoneName: string, zoneColor: Color3)
		altitudeLabel.Text = string.format("%s m", formatNumber(meters))
		bestLabel.Text = string.format("BEST: %s m", formatNumber(bestMeters))
		zoneLabel.Text = zoneName
		zoneLabel.TextColor3 = zoneColor
		topStroke.Color = zoneColor

		local curZone = BounceConfig.GetZoneForMeters(meters)
		local nextZone = BounceConfig.GetNextZoneForMeters(meters)
		if nextZone then
			local span = math.max(nextZone.MinMeters - curZone.MinMeters, 1)
			local ratio = math.clamp((meters - curZone.MinMeters) / span, 0, 1)
			zoneFill.Size = UDim2.fromScale(ratio, 1)
			zoneFill.BackgroundColor3 = nextZone.AccentColor
			nextZoneLabel.Text = string.format("Next: %sm", formatNumber(nextZone.MinMeters))
			nextZoneLabel.TextColor3 = nextZone.AccentColor
		else
			zoneFill.Size = UDim2.fromScale(1, 1)
			zoneFill.BackgroundColor3 = Color3.fromRGB(255, 215, 85)
			nextZoneLabel.Text = "MAX GALAXY!"
			nextZoneLabel.TextColor3 = Color3.fromRGB(255, 225, 95)
		end
	end

	function handle:UpdateCombo(combo: number)
		if combo <= 0 then
			comboFrame.Visible = false
			return
		end

		comboFrame.Visible = true
		comboLabel.Text = string.format("COMBO x%d", combo)

		if combo >= 10 then
			comboLabel.TextColor3 = Color3.fromRGB(255, 210, 75)
			comboStroke.Color = Color3.fromRGB(255, 210, 75)
		elseif combo >= 5 then
			comboLabel.TextColor3 = Color3.fromRGB(100, 235, 255)
			comboStroke.Color = Color3.fromRGB(100, 235, 255)
		else
			comboLabel.TextColor3 = Color3.fromRGB(115, 255, 170)
			comboStroke.Color = Color3.fromRGB(115, 255, 170)
		end

		comboFrame.Size = UDim2.fromOffset(142, 42)
		TweenService:Create(
			comboFrame,
			TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(124, 36) }
		):Play()
	end

	function handle:UpdateXP(level: number, currentXP: number, requiredXP: number)
		local ratio = math.clamp(currentXP / math.max(requiredXP, 1), 0, 1)
		TweenService:Create(
			xpFill,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(ratio, 1) }
		):Play()
		xpText.Text = string.format("LV. %d  |  XP %d / %d", level, math.floor(currentXP), math.floor(requiredXP))
	end

	function handle:UpdateResources(coins: number, score: number, shields: number, lives: number?, maxLives: number?)
		scoreLabel.Text = string.format("SKOR: %s", formatNumber(score))
		coinsLabel.Text = formatNumber(coins)
		if shields > 0 then
			shieldPill.Visible = true
			shieldLabel.Text = string.format("🛡️ TAMENG: %d", shields)
		else
			shieldPill.Visible = false
		end

		local curLives = if lives ~= nil then lives else BounceConfig.STARTING_LIVES
		local totalLives = maxLives or BounceConfig.STARTING_LIVES
		local hearts = string.rep("❤️", math.max(0, curLives)) .. string.rep("🖤", math.max(0, totalLives - curLives))
		livesLabel.Text = hearts
	end

	-- Isolated Gravity HUD Controller (Live G-Meter Pill + Interactive Gravity Slam Button!)
	local gravCtl = (function()
		local slamCb: ((holding: boolean) -> ())? = nil
		local isBtnHeld = false

		local gravPill = Instance.new("Frame")
		gravPill.Name = "GravityMeterPill"
		gravPill.AnchorPoint = Vector2.new(0.5, 0)
		gravPill.Position = UDim2.new(0.5, 0, 0, 114)
		gravPill.Size = UDim2.fromOffset(248, 26)
		gravPill.BackgroundColor3 = Color3.fromRGB(18, 22, 42)
		gravPill.BackgroundTransparency = 0.08
		gravPill.Visible = false
		gravPill.ZIndex = 11
		gravPill.Parent = screenGui
		addCorner(gravPill, 13)
		local gStroke = addStroke(gravPill, Color3.fromRGB(95, 205, 255), 2.2, 0.05)

		local gLabel = Instance.new("TextLabel")
		gLabel.BackgroundTransparency = 1
		gLabel.Size = UDim2.new(1, -14, 1, 0)
		gLabel.Position = UDim2.fromOffset(7, 0)
		gLabel.Font = Enum.Font.GothamBlack
		gLabel.Text = "🌍 BUMI • 1.00G"
		gLabel.TextColor3 = Color3.fromRGB(145, 228, 255)
		gLabel.TextSize = 12
		gLabel.ZIndex = 12
		gLabel.Parent = gravPill

		-- Interactive On-Screen GRAVITY SLAM Hold Button (for both Mouse/Touch & PC [S/SHIFT] hint!)
		local slamBtn = Instance.new("TextButton")
		slamBtn.Name = "GravitySlamBtn"
		slamBtn.AnchorPoint = Vector2.new(1, 0.5)
		slamBtn.Position = UDim2.new(1, -24, 0.72, 0)
		slamBtn.Size = UDim2.fromOffset(162, 52)
		slamBtn.BackgroundColor3 = Color3.fromRGB(124, 58, 237)
		slamBtn.AutoButtonColor = false
		slamBtn.Font = Enum.Font.GothamBlack
		slamBtn.Text = "⬇️ GRAVITY SLAM\n[TAHAN S / SHIFT]"
		slamBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		slamBtn.TextSize = 12
		slamBtn.Visible = false
		slamBtn.ZIndex = 14
		slamBtn.Parent = screenGui
		addCorner(slamBtn, 16)
		local slamStroke = addStroke(slamBtn, Color3.fromRGB(95, 240, 255), 2.5, 0)
		addToyShadow(slamBtn, 16, 4)

		local function setHeld(down: boolean): ()
			if isBtnHeld == down then
				return
			end
			isBtnHeld = down
			slamBtn.BackgroundColor3 = if down then Color3.fromRGB(255, 92, 42) else Color3.fromRGB(124, 58, 237)
			slamStroke.Color = if down then Color3.fromRGB(255, 235, 95) else Color3.fromRGB(95, 240, 255)
			if slamCb then
				slamCb(down)
			end
		end

		slamBtn.MouseButton1Down:Connect(function()
			setHeld(true)
		end)
		slamBtn.MouseButton1Up:Connect(function()
			setHeld(false)
		end)
		slamBtn.MouseLeave:Connect(function()
			setHeld(false)
		end)

		local lastMode = ""
		return {
			Update = function(visible: boolean, gravG: number, label: string, accent: Color3, mode: string, showSlamBtn: boolean, slamBonusPct: number)
				gravPill.Visible = visible
				if not visible then
					slamBtn.Visible = false
					if isBtnHeld then
						setHeld(false)
					end
					return
				end

				if mode == "SLAM" then
					gLabel.Text = string.format("⚡ HYPER-SLAM • %.2fG (+%d%% PWR)", gravG, slamBonusPct)
					gLabel.TextColor3 = Color3.fromRGB(255, 235, 110)
					gStroke.Color = Color3.fromRGB(255, 108, 42)
					gravPill.BackgroundColor3 = Color3.fromRGB(64, 22, 16)
				elseif mode == "GLIDE" then
					gLabel.Text = string.format("✨ ANTI-GRAV GLIDE • %.2fG", gravG)
					gLabel.TextColor3 = Color3.fromRGB(130, 255, 235)
					gStroke.Color = Color3.fromRGB(72, 245, 220)
					gravPill.BackgroundColor3 = Color3.fromRGB(16, 44, 56)
				elseif mode == "ZEROG" then
					gLabel.Text = string.format("🪐 ZERO-G SURGE! • %.2fG", gravG)
					gLabel.TextColor3 = Color3.fromRGB(235, 170, 255)
					gStroke.Color = Color3.fromRGB(190, 95, 255)
					gravPill.BackgroundColor3 = Color3.fromRGB(44, 16, 68)
				else
					gLabel.Text = label
					gLabel.TextColor3 = accent
					gStroke.Color = accent
					gravPill.BackgroundColor3 = Color3.fromRGB(18, 22, 42)
				end

				if mode ~= lastMode then
					lastMode = mode
					gravPill.Size = UDim2.fromOffset(264, 30)
					TweenService:Create(
						gravPill,
						TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Size = UDim2.fromOffset(248, 26) }
					):Play()
				end

				slamBtn.Visible = showSlamBtn
				if showSlamBtn then
					slamBtn.Text = string.format("⬇️ GRAVITY SLAM (+%d%%)\n[TAHAN S / SHIFT]", slamBonusPct)
				elseif isBtnHeld then
					setHeld(false)
				end
			end,
			SetSlamCallback = function(cb: (holding: boolean) -> ())
				slamCb = cb
			end,
		}
	end)()

	function handle:SetGravityWarning(visible: boolean, capMeters: number?)
		gravityWarn.Visible = visible
		if visible and capMeters then
			gravityWarn.Text = string.format("⚠️ GRAVITASI BERAT (>%sm)! UPGRADE KASUR!", formatNumber(capMeters))
		end
	end

	function handle:UpdateGravity(visible: boolean, gravG: number, label: string, accent: Color3, mode: string, showSlamBtn: boolean, slamBonusPct: number)
		gravCtl.Update(visible, gravG, label, accent, mode, showSlamBtn, slamBonusPct)
	end

	function handle:OnGravitySlamHold(callback: (holding: boolean) -> ())
		gravCtl.SetSlamCallback(callback)
	end

	function handle:UpdateActiveBadges(stacks: { [string]: number })
		for _, child in ipairs(badgesContainer:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end

		for _, card in ipairs(UpgradeCards.List) do
			local count = stacks[card.Id] or 0
			if count > 0 then
				local badge = Instance.new("Frame")
				badge.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
				badge.BackgroundTransparency = 0.12
				badge.Parent = badgesContainer
				addCorner(badge, 10)
				addStroke(badge, card.AccentColor, 1.8, 0.15)

				local lbl = Instance.new("TextLabel")
				lbl.BackgroundTransparency = 1
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.Font = Enum.Font.GothamBold
				lbl.Text = string.format("%s %s x%d", card.Icon, card.ShortName, count)
				lbl.TextColor3 = Color3.fromRGB(245, 250, 255)
				lbl.TextSize = 13
				lbl.Parent = badge
			end
		end
	end

	function handle:UpdateRocketFuel(visible: boolean, fuel01: number, isThrusting: boolean)
		fuelRoot.Visible = visible
		if not visible then
			return
		end
		fuelFill.Size = UDim2.fromScale(1, math.clamp(fuel01, 0, 1))
		if isThrusting then
			fuelFill.BackgroundColor3 = Color3.fromRGB(255, 210, 80)
			fuelStroke.Color = Color3.fromRGB(255, 210, 80)
		else
			fuelFill.BackgroundColor3 = Color3.fromRGB(255, 125, 210)
			fuelStroke.Color = Color3.fromRGB(255, 130, 215)
		end
	end

	function handle:SetTimingVisible(visible: boolean)
		timingRoot.Visible = visible
	end

	function handle:UpdateTimingIndicator(deltaTimeSec: number, perfectScale: number?)
		local pScale = perfectScale or 1.0
		if math.abs(pScale - lastPerfectScale) > 0.01 then
			lastPerfectScale = pScale
			layoutTimingZones(pScale)
		end

		local progress = math.clamp((BounceConfig.TIMING_ACTIVE_LEAD_SEC - deltaTimeSec) / totalSpan, 0, 1)
		needle.Position = UDim2.new(0, 10 + progress * 320, 0, 95)

		local ringRatio = math.clamp(deltaTimeSec / BounceConfig.TIMING_ACTIVE_LEAD_SEC, 0, 1)
		local ringSize = 36 + ringRatio * 66
		approachRing.Size = UDim2.fromOffset(ringSize, ringSize)

		local absDelta = math.abs(deltaTimeSec)
		if absDelta <= (BounceConfig.PERFECT_WINDOW_SEC * pScale) then
			approachStroke.Color = Color3.fromRGB(70, 255, 140)
			needle.BackgroundColor3 = Color3.fromRGB(120, 255, 165)
		elseif absDelta <= BounceConfig.GOOD_WINDOW_SEC then
			approachStroke.Color = Color3.fromRGB(255, 215, 70)
			needle.BackgroundColor3 = Color3.fromRGB(255, 230, 110)
		else
			approachStroke.Color = Color3.fromRGB(255, 95, 95)
			needle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		end
	end

	function handle:ShowJudgment(grade: JudgmentGrade, subtitle: string?, isCritical: boolean?)
		popupToken += 1
		local myToken = popupToken

		rainbowActive = (isCritical == true)
		popupContainer.Visible = true
		popupContainer.Position = UDim2.fromScale(0.5, 0.45)
		popupScale.Scale = if isCritical then 0.45 else 0.55
		popupTitle.TextTransparency = 0
		popupSub.TextTransparency = 0
		popupSub.TextColor3 = Color3.fromRGB(235, 245, 255)

		if isCritical then
			popupTitle.Text = "★ CRITICAL BOUNCE! ★"
			popupTitle.TextSize = 38
			popupSub.Text = subtitle or "SKOR x5!!"
		elseif grade == "PERFECT" then
			popupTitle.Text = "PERFECT!"
			popupTitle.TextSize = 44
			popupTitle.TextColor3 = Color3.fromRGB(80, 255, 145)
			popupSub.Text = subtitle or "+35% HEIGHT"
		elseif grade == "GOOD" then
			popupTitle.Text = "GOOD!"
			popupTitle.TextSize = 44
			popupTitle.TextColor3 = Color3.fromRGB(255, 218, 70)
			popupSub.Text = subtitle or "+15% HEIGHT"
		elseif grade == "SHIELDED" then
			popupTitle.Text = "TAMENG AKTIF!"
			popupTitle.TextSize = 38
			popupTitle.TextColor3 = Color3.fromRGB(115, 210, 255)
			popupSub.Text = subtitle or "MISS DITAHAN!"
		else
			popupTitle.Text = "MISS!"
			popupTitle.TextSize = 44
			popupTitle.TextColor3 = Color3.fromRGB(255, 88, 96)
			popupSub.Text = subtitle or "COMBO RESET"
		end

		TweenService:Create(
			popupScale,
			TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = if isCritical then 1.18 else 1.08 }
		):Play()

		TweenService:Create(
			popupContainer,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.fromScale(0.5, 0.36) }
		):Play()

		task.delay(if isCritical then 0.55 else 0.38, function()
			if popupToken ~= myToken then
				return
			end
			TweenService:Create(popupTitle, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
			TweenService:Create(popupSub, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		end)

		task.delay(if isCritical then 0.85 else 0.65, function()
			if popupToken ~= myToken then
				return
			end
			rainbowActive = false
			popupContainer.Visible = false
		end)
	end

	function handle:ShowMilestoneBanner(titleText: string, bonusCoins: number, accentColor: Color3?)
		milestoneToken += 1
		local myToken = milestoneToken
		local accent = accentColor or Color3.fromRGB(255, 225, 95)
		milestoneText.Text = string.format("★ %s (+%d C) ★", titleText, bonusCoins)
		milestoneText.TextColor3 = accent
		milestoneStroke.Color = accent
		milestoneBanner.Visible = true
		milestoneBanner.Position = UDim2.new(0.5, 0, 0, 162)
		TweenService:Create(
			milestoneBanner,
			TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 0, 188) }
		):Play()

		task.delay(2.8, function()
			if milestoneToken == myToken then
				milestoneBanner.Visible = false
			end
		end)
	end

	function handle:ShowTrueEndingBanner()
		trueEndingBanner.Visible = true
		trueEndingBanner.Position = UDim2.new(0.5, 0, 0, 145)
		TweenService:Create(
			trueEndingBanner,
			TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 0, 186) }
		):Play()

		task.spawn(function()
			local t = 0
			while t < 5.0 and trueEndingBanner.Visible do
				local dt = RunService.RenderStepped:Wait()
				t += dt
				local hue = (t * 0.7) % 1
				teStroke.Color = Color3.fromHSV(hue, 0.85, 1)
				teTitle.TextColor3 = Color3.fromHSV((hue + 0.12) % 1, 0.7, 1)
			end
			trueEndingBanner.Visible = false
		end)
	end

	function handle:UpdateWindLines(dt: number, intensity01: number, isAscending: boolean)
		if intensity01 <= 0.04 then
			windLayer.Visible = false
			return
		end
		windLayer.Visible = true
		local dir = if isAscending then 1 else -1
		local alphaTransp = 0.92 - intensity01 * 0.42
		for _, streak in ipairs(windStreaks) do
			streak.YScale = (streak.YScale + dir * streak.Speed * (0.6 + intensity01 * 1.4) * dt) % 1
			streak.Frame.Position = UDim2.fromScale(streak.XScale, streak.YScale)
			streak.Frame.BackgroundTransparency = alphaTransp
		end
	end

	function handle:SetFeverMode(active: boolean)
		feverRainbowActive = active
		feverBorder.Visible = active
		feverBadge.Visible = active
	end

	function handle:SetNightmareMode(active: boolean)
		nightmareOverlay.Visible = active
	end

	function handle:SetTimingNeedleHidden(hidden: boolean)
		needle.Visible = not hidden
	end

	function handle:IsCameraShakeEnabled(): boolean
		return shakeEnabled
	end

	function handle:UpdateMission(title: string, progressText: string, ratio01: number, rewardCoins: number)
		missionTitle.Text = string.format("🎯 %s (+%d C)", title, rewardCoins)
		missionProgText.Text = progressText
		TweenService:Create(
			missionFill,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(math.clamp(ratio01, 0, 1), 1) }
		):Play()
	end

	function handle:ShowMissionComplete(title: string, rewardCoins: number)
		self:ShowMilestoneBanner("MISI SELESAI: " .. title, rewardCoins, Color3.fromRGB(95, 255, 165))
	end

	function handle:SetAirStuntVisible(visible: boolean, customText: string?)
		airStuntBadge.Visible = visible
		if visible then
			local lbl = airStuntBadge:FindFirstChildOfClass("TextLabel")
			if lbl then
				lbl.Text = customText or "⚡ AIR STUNT! TAP SEKARANG! ⚡"
			end
			airStuntBadge.Size = UDim2.fromOffset(275, 62)
			TweenService:Create(
				airStuntBadge,
				TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = UDim2.fromOffset(252, 56) }
			):Play()
		end
	end

	function handle:FlashScreen(color: Color3?)
		screenFlash.BackgroundColor3 = color or Color3.fromRGB(255, 235, 130)
		screenFlash.BackgroundTransparency = 0.62
		TweenService:Create(
			screenFlash,
			TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 1 }
		):Play()
	end

	function handle:SetNearBedPrompt(isNearBed: boolean)
		if topCard.Visible or self:IsModalOpen() then
			toggleBtn.Visible = false
			return
		end
		toggleBtn.Visible = isNearBed
		if isNearBed then
			startPrompt.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
			startPrompt.Text = "⚡ Tekan [SPACE] atau klik START BOUNCE! ⚡"
			startPrompt.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			startPrompt.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
			startPrompt.Text = "🚀 Masuk Gerbang Hijau ke Arena, atau belanja di Toko Lobby!"
			startPrompt.TextColor3 = Color3.fromRGB(30, 27, 58)
		end
	end

	function handle:SetBounceButtonState(isBouncing: boolean)
		titleHero.Visible = not isBouncing
		if quickDock then
			quickDock.Visible = not isBouncing
		end
		topCard.Visible = isBouncing
		xpContainer.Visible = isBouncing
		livesPill.Visible = isBouncing
		scorePill.Visible = isBouncing
		missionCard.Visible = isBouncing
		if isBouncing then
			toggleBtn.Visible = true
			toggleBtnText.Text = "STOP BOUNCE"
			toggleBtn.Image = BounceConfig.UI_ASSETS.BtnRed
			shopOverlay.Visible = false
			if extrasOverlay then
				extrasOverlay.Visible = false
			end
			startPrompt.Visible = false
		else
			toggleBtn.Visible = false
			toggleBtnText.Text = "START BOUNCE"
			toggleBtn.Image = BounceConfig.UI_ASSETS.BtnGreen
			startPrompt.Visible = true
			feverBorder.Visible = false
			feverBadge.Visible = false
			airStuntBadge.Visible = false
		end
	end

	function handle:OnToggleBounce(callback: () -> ())
		toggleCallback = callback
	end

	function handle:ShowCardDraft(
		levelReached: number,
		cards: { UpgradeCardDef },
		canReroll: boolean,
		onPick: (card: UpgradeCardDef) -> (),
		onReroll: (() -> ())?
	)
		draftHeader.Text = string.format("LEVEL %d! PILIH 1 KARTU UPGRADE", levelReached)
		rerollBtn.Visible = canReroll
		rerollCb = onReroll

		for _, child in ipairs(cardsHolder:GetChildren()) do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end

		for index, card in ipairs(cards) do
			-- Use our custom 1024x1024 Transparent PNG Card Frames!
			local frameAsset = BounceConfig.UI_ASSETS.CardFramePurple
			if card.Rarity == "CURSED" then
				frameAsset = BounceConfig.UI_ASSETS.CardFrameRed
			elseif card.Rarity == "COMMON" then
				frameAsset = BounceConfig.UI_ASSETS.CardFrameGreen
			end

			local btn = Instance.new("ImageButton")
			btn.Name = "Card_" .. tostring(index)
			-- Exact 1:1 square matching the 1024x1024 PNG so scale coordinates align pixel-perfectly!
			btn.Size = UDim2.fromOffset(340, 340)
			btn.BackgroundTransparency = 1
			btn.Image = frameAsset
			btn.ScaleType = Enum.ScaleType.Stretch
			btn.AutoButtonColor = true
			btn.ZIndex = 22
			btn.Parent = cardsHolder

			-- Key shortcut badge [1] [2] [3]
			local keyTag = Instance.new("TextLabel")
			keyTag.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
			keyTag.Position = UDim2.fromScale(0.22, 0.16)
			keyTag.Size = UDim2.fromOffset(30, 28)
			keyTag.Font = Enum.Font.GothamBlack
			keyTag.Text = tostring(index)
			keyTag.TextColor3 = Color3.fromRGB(32, 22, 10)
			keyTag.TextSize = 15
			keyTag.ZIndex = 24
			keyTag.Parent = btn
			addCorner(keyTag, 8)
			addStroke(keyTag, Color3.fromRGB(30, 34, 51), 2.5, 0)

			-- Rarity pill badge (top-right inside card)
			local rarityColor = if card.Rarity == "CURSED"
				then Color3.fromRGB(235, 62, 68)
				elseif card.Rarity == "EPIC" then Color3.fromRGB(165, 85, 255)
				elseif card.Rarity == "RARE" then Color3.fromRGB(68, 165, 255)
				else Color3.fromRGB(56, 205, 110)
			local rarityTag = Instance.new("TextLabel")
			rarityTag.AnchorPoint = Vector2.new(1, 0)
			rarityTag.Position = UDim2.fromScale(0.78, 0.16)
			rarityTag.Size = UDim2.fromOffset(78, 24)
			rarityTag.BackgroundColor3 = rarityColor
			rarityTag.Font = Enum.Font.GothamBlack
			rarityTag.Text = card.Rarity
			rarityTag.TextColor3 = Color3.fromRGB(255, 255, 255)
			rarityTag.TextSize = 11
			rarityTag.ZIndex = 24
			rarityTag.Parent = btn
			addCorner(rarityTag, 8)
			addStroke(rarityTag, Color3.fromRGB(30, 34, 51), 2.2, 0)

			-- Smooth hover pop on draft card
			btn.MouseEnter:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(358, 358),
				}):Play()
			end)
			btn.MouseLeave:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(340, 340),
				}):Play()
			end)

			-- Custom PNG Card Icon (if available) or crisp Emoji fallback
			local iconAsset = BounceConfig.UI_ASSETS.CardIcons[card.Id]
			if iconAsset then
				local iconImg = Instance.new("ImageLabel")
				iconImg.BackgroundTransparency = 1
				iconImg.AnchorPoint = Vector2.new(0.5, 0.5)
				iconImg.Position = UDim2.fromScale(0.5, 0.335)
				iconImg.Size = UDim2.fromOffset(104, 104)
				iconImg.Image = iconAsset
				iconImg.ScaleType = Enum.ScaleType.Fit
				iconImg.ZIndex = 24
				iconImg.Parent = btn
			else
				local iconLabel = Instance.new("TextLabel")
				iconLabel.BackgroundTransparency = 1
				iconLabel.AnchorPoint = Vector2.new(0.5, 0.5)
				iconLabel.Position = UDim2.fromScale(0.5, 0.335)
				iconLabel.Size = UDim2.fromOffset(104, 90)
				iconLabel.Font = Enum.Font.GothamBlack
				iconLabel.Text = card.Icon
				iconLabel.TextSize = 56
				iconLabel.ZIndex = 24
				iconLabel.Parent = btn
			end

			-- Title & Description strictly inside Warm Cream box (SVG y = 0.57 .. 0.85)
			local title = Instance.new("TextLabel")
			title.BackgroundTransparency = 1
			title.AnchorPoint = Vector2.new(0.5, 0)
			title.Position = UDim2.fromScale(0.5, 0.585)
			title.Size = UDim2.fromScale(0.55, 0.075)
			title.Font = Enum.Font.GothamBlack
			title.Text = card.Title
			title.TextColor3 = Color3.fromRGB(36, 28, 42)
			title.TextScaled = true
			title.ZIndex = 24
			title.Parent = btn

			local desc = Instance.new("TextLabel")
			desc.BackgroundTransparency = 1
			desc.AnchorPoint = Vector2.new(0.5, 0)
			desc.Position = UDim2.fromScale(0.5, 0.67)
			desc.Size = UDim2.fromScale(0.54, 0.165)
			desc.Font = Enum.Font.GothamBold
			desc.Text = card.Description
			desc.TextColor3 = Color3.fromRGB(78, 66, 84)
			desc.TextScaled = true
			desc.TextWrapped = true
			desc.TextYAlignment = Enum.TextYAlignment.Top
			desc.ZIndex = 24
			desc.Parent = btn

			local descConstraint = Instance.new("UITextSizeConstraint")
			descConstraint.MaxTextSize = 14
			descConstraint.MinTextSize = 9
			descConstraint.Parent = desc

			btn.Activated:Connect(function()
				onPick(card)
			end)
		end

		draftOverlay.Visible = true
	end

	function handle:HideCardDraft()
		draftOverlay.Visible = false
	end

	function handle:ShowGameOver(summary: GameOverSummary, onPlayAgain: () -> (), onExit: () -> (), onRevive: (() -> ())?)
		goCtl.Show(summary, onPlayAgain, onExit, onRevive)
	end

	function handle:HideGameOver()
		goCtl.Hide()
	end

	function handle:IsModalOpen(): boolean
		return draftOverlay.Visible or shopOverlay.Visible or gameOverOverlay.Visible or (extrasOverlay ~= nil and extrasOverlay.Visible) or (gachaOverlay ~= nil and gachaOverlay.Visible)
	end

	function handle:SetShopVisible(visible: boolean)
		shopOverlay.Visible = visible
	end

	function handle:OpenShopTab(tab: ShopCategory)
		if draftOverlay.Visible or gameOverOverlay.Visible then
			return
		end
		playUiClick()
		activeShopTab = tab
		local stateToRender: ShopState = lastShopState or {
			Coins = 0,
			BestHeight = 0,
			Rebirths = 0,
			OwnedBeds = { KasurKapuk = true },
			EquippedBed = "KasurKapuk",
			OwnedShoes = { SandalJepit = true },
			EquippedShoe = "SandalJepit",
			OwnedWings = { TanpaSayap = true },
			EquippedWing = "TanpaSayap",
			UnlockedEndings = {},
		}
		rebuildShopRows(stateToRender)
		shopFeedback.Text = ""
		shopOverlay.Visible = true
		-- Elastic pop-in animation when opening a 3D shop!
		shopPanel.Size = UDim2.fromOffset(540, 420)
		TweenService:Create(shopPanel, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(640, 500),
		}):Play()
	end

	function handle:RefreshShop(state: ShopState)
		shopCoinsHeader.Text = formatNumber(state.Coins)

		local unlockedCount = 0
		local totalEndings = 0
		for id in pairs(BounceConfig.ENDINGS) do
			totalEndings += 1
			if state.UnlockedEndings[id] then
				unlockedCount += 1
			end
		end
		shopEndingsHeader.Text = string.format("🏆 ENDINGS: %d / %d", unlockedCount, totalEndings)

		-- Update Dedicated Portal Rebirth view
		local dreamName = BounceConfig.GetDreamWorldName(state.Rebirths)
		local rbRatio = math.clamp(state.BestHeight / BounceConfig.REBIRTH_MIN_HEIGHT, 0, 1)
		rbStatsText.Text = string.format(
			"Rebirth Lv.%d • %s • +%d%% Koin & +%d%% Power",
			state.Rebirths,
			dreamName,
			state.Rebirths * 25,
			state.Rebirths * 15
		)
		rbBarFill.Size = UDim2.fromScale(rbRatio, 1)
		rbBarLabel.Text = string.format("%s m / %s m", formatNumber(state.BestHeight), formatNumber(BounceConfig.REBIRTH_MIN_HEIGHT))

		if state.BestHeight >= BounceConfig.REBIRTH_MIN_HEIGHT then
			rebirthBtn.Text = string.format(
				"✨ REBIRTH! (+%d%% Koin & +%d%% Power)",
				(state.Rebirths + 1) * 25,
				(state.Rebirths + 1) * 15
			)
			rebirthBtn.BackgroundColor3 = Color3.fromRGB(155, 75, 245)
		else
			rebirthBtn.Text = string.format("🔒 CAPAI %s m UNTUK REBIRTH", formatNumber(BounceConfig.REBIRTH_MIN_HEIGHT))
			rebirthBtn.BackgroundColor3 = Color3.fromRGB(76, 66, 108)
		end

		-- Smart Next Upgrade Goal: picks the cheapest unowned Bed / Shoe / Wing!
		local nextGoal: { Name: string, Cost: number, Icon: string }? = nil
		local function considerGoal(name: string, cost: number, icon: string): ()
			if not nextGoal or cost < nextGoal.Cost then
				nextGoal = { Name = name, Cost = cost, Icon = icon }
			end
		end
		for _, tier in ipairs(BounceConfig.BED_TIERS) do
			if not state.OwnedBeds[tier.Id] then
				considerGoal(tier.Name, tier.Cost, "🛏️")
				break
			end
		end
		for _, tier in ipairs(BounceConfig.SHOE_TIERS) do
			if not state.OwnedShoes[tier.Id] then
				considerGoal(tier.Name, tier.Cost, "👟")
				break
			end
		end
		for _, tier in ipairs(BounceConfig.WING_TIERS) do
			if not state.OwnedWings[tier.Id] then
				considerGoal(tier.Name, tier.Cost, "✨")
				break
			end
		end

		if nextGoal then
			nextBedCard.Visible = true
			local ratio = math.clamp(state.Coins / math.max(nextGoal.Cost, 1), 0, 1)
			nextBedFill.Size = UDim2.fromScale(ratio, 1)
			if state.Coins >= nextGoal.Cost then
				nextBedLabel.Text = string.format("✨ SIAP BELI %s %s!", nextGoal.Icon, string.upper(nextGoal.Name))
				nextBedLabel.TextColor3 = Color3.fromRGB(26, 148, 72)
				nextBedFill.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
				nextBedStroke.Color = Color3.fromRGB(56, 217, 108)
			else
				nextBedLabel.Text = string.format("%s %s (%s/%s)", nextGoal.Icon, nextGoal.Name, formatNumber(state.Coins), formatNumber(nextGoal.Cost))
				nextBedLabel.TextColor3 = Color3.fromRGB(30, 27, 58)
				nextBedFill.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
				nextBedStroke.Color = Color3.fromRGB(30, 27, 58)
			end
		else
			nextBedCard.Visible = false
		end

		lastShopState = state
		rebuildShopRows(state)
	end

	function handle:OnBuyUpgrade(callback: (itemId: string, category: ShopCategory) -> ())
		buyUpgradeCallback = callback
	end

	function handle:OnRebirth(callback: () -> ())
		rebirthCallback = callback
	end

	;(function()
	local adminCallback: ((action: string) -> ())? = nil
	local ADMIN_USER_IDS: { [number]: boolean } = { [8790981449] = true }
	local lp = Players.LocalPlayer
	local isAdminUser = game:GetService("RunService"):IsStudio()
		or (lp ~= nil and (ADMIN_USER_IDS[lp.UserId] == true or (game.CreatorId > 0 and lp.UserId == game.CreatorId)))
	if isAdminUser then
		local adminToggle = Instance.new("TextButton")
		adminToggle.Name = "AdminToggleBtn"
		adminToggle.AnchorPoint = Vector2.new(0, 1)
		adminToggle.Position = UDim2.new(0, 22, 1, -22)
		adminToggle.Size = UDim2.fromOffset(148, 42)
		adminToggle.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		adminToggle.Font = Enum.Font.GothamBlack
		adminToggle.Text = "ADMIN PANEL"
		adminToggle.TextColor3 = Color3.fromRGB(255, 215, 90)
		adminToggle.TextSize = 14
		adminToggle.ZIndex = 20
		adminToggle.Parent = screenGui
		addCorner(adminToggle, 12)
		addStroke(adminToggle, Color3.fromRGB(255, 184, 48), 2.4, 0)

		local adminPanel = Instance.new("ScrollingFrame")
		adminPanel.Name = "AdminPanel"
		adminPanel.AnchorPoint = Vector2.new(0, 1)
		adminPanel.Position = UDim2.new(0, 22, 1, -74)
		adminPanel.Size = UDim2.fromOffset(244, 412)
		adminPanel.BackgroundColor3 = Color3.fromRGB(24, 22, 46)
		adminPanel.ScrollBarThickness = 6
		adminPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
		adminPanel.CanvasSize = UDim2.fromOffset(0, 0)
		adminPanel.Visible = false
		adminPanel.ZIndex = 30
		adminPanel.Parent = screenGui
		addCorner(adminPanel, 16)
		addStroke(adminPanel, Color3.fromRGB(255, 184, 48), 2.5, 0)

		local aLayout = Instance.new("UIListLayout")
		aLayout.Padding = UDim.new(0, 6)
		aLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		aLayout.Parent = adminPanel
		local aPad = Instance.new("UIPadding")
		aPad.PaddingTop = UDim.new(0, 10)
		aPad.PaddingBottom = UDim.new(0, 10)
		aPad.Parent = adminPanel

		local adminActions = {
			{ Id = "AddCoins10k", Label = "+10.000 Coins", Color = Color3.fromRGB(240, 170, 35) },
			{ Id = "AddCoins500k", Label = "💰 +500.000 Coins", Color = Color3.fromRGB(255, 145, 30) },
			{ Id = "MegaLuckBoost", Label = "🍀 +Mega Luck x10 (5m)", Color = Color3.fromRGB(36, 204, 108) },
			{ Id = "AddPlaytime15m", Label = "⏱️ +15 Menit Playtime", Color = Color3.fromRGB(255, 168, 42) },
			{ Id = "TriggerServerEvent", Label = "⚡ Trigger Event Server!", Color = Color3.fromRGB(255, 108, 48) },
			{ Id = "SpawnMerchant", Label = "🔮 Spawn Pedagang Misterius!", Color = Color3.fromRGB(148, 58, 225) },
			{ Id = "StartTournament", Label = "🏁 Mulai Turnamen 60d!", Color = Color3.fromRGB(255, 184, 38) },
			{ Id = "AddSeasonXP", Label = "🎫 +1.500 Season XP", Color = Color3.fromRGB(152, 78, 245) },
			{ Id = "TestGlobalFlex", Label = "📢 Test Global Flex!", Color = Color3.fromRGB(255, 78, 195) },
			{ Id = "AddSkill500", Label = "⚡ +500 Skill", Color = Color3.fromRGB(56, 185, 245) },
			{ Id = "AddSkill5k", Label = "🔥 +5.000 Skill", Color = Color3.fromRGB(135, 85, 245) },
			{ Id = "SetHeight10k", Label = "🌙 Unlock Rebirth (10k m)", Color = Color3.fromRGB(165, 75, 235) },
			{ Id = "GivePetCopies", Label = "🐾 +3x Semua Pet (Evolve)", Color = Color3.fromRGB(255, 118, 68) },
			{ Id = "FreeMythicEgg", Label = "💎 Test Telur Mythic (Gratis)", Color = Color3.fromRGB(215, 78, 245) },
			{ Id = "UnlockAll", Label = "🔓 Unlock Semua Gear & Pet", Color = Color3.fromRGB(46, 200, 110) },
			{ Id = "ResetAll", Label = "🗑️ Reset Data ke 0", Color = Color3.fromRGB(225, 72, 78) },
		}
		for _, act in ipairs(adminActions) do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -18, 0, 34)
			btn.BackgroundColor3 = act.Color
			btn.Font = Enum.Font.GothamBlack
			btn.Text = act.Label
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.TextSize = 13
			btn.ZIndex = 31
			btn.Parent = adminPanel
			addCorner(btn, 10)
			btn.Activated:Connect(function()
				if adminCallback then
					adminCallback(act.Id)
				end
			end)
		end

		adminToggle.Activated:Connect(function()
			adminPanel.Visible = not adminPanel.Visible
		end)
	end

	function handle:UpdateSkillSummary(jumpSkill: number, skillMult: number, bedName: string, shoeName: string, wingName: string, totalPower: number, bedId: string?, shoeId: string?, wingId: string?)
		skillHeader.Text = string.format("SKILL: %s (x%.2f)", formatNumber(jumpSkill), skillMult)
		totalPowerLabel.Text = string.format("POWER: x%.2f", totalPower)
		bedPill.Label.Text = bedName
		shoePill.Label.Text = shoeName
		wingPill.Label.Text = wingName
		if bedId and BounceConfig.UI_ASSETS.ShopBedIcons[bedId] then
			bedPill.Icon.Image = BounceConfig.UI_ASSETS.ShopBedIcons[bedId]
		end
		if shoeId and BounceConfig.UI_ASSETS.ShopShoeIcons[shoeId] then
			shoePill.Icon.Image = BounceConfig.UI_ASSETS.ShopShoeIcons[shoeId]
		end
		if wingId and BounceConfig.UI_ASSETS.ShopWingIcons[wingId] then
			wingPill.Icon.Image = BounceConfig.UI_ASSETS.ShopWingIcons[wingId]
		end
		skillStack.Position = if shieldPill.Visible then UDim2.fromOffset(10, 190) else UDim2.fromOffset(10, 144)
	end

	function handle:UpdateLuckSummary(luckMult: number, potionRemainingSec: number)
		local lm = if type(luckMult) == "number" then math.max(1.0, luckMult) else 1.0
		local rem = if type(potionRemainingSec) == "number" then math.max(0, math.floor(potionRemainingSec)) else 0
		if rem > 0 then
			luckPillLabel.Text = string.format("LUCK: x%.2f (%d:%02d)", lm, math.floor(rem / 60), rem % 60)
		else
			luckPillLabel.Text = string.format("LUCK: x%.2f", lm)
		end
	end

	function handle:OnAdminAction(callback: (action: string) -> ())
		adminCallback = callback
	end
	end)() -- end Admin Panel closure

	-- =========================================================================
	-- 13. LOBBY QUICK MENU (MISI & LOGIN, KOLEKSI ENDING, PASS & VIP) — isolated closure for fresh 200-register frame!
	-- =========================================================================
	;(function()
	local claimLoginCb: (() -> ())? = nil
	local claimMissionCb: ((missionId: string) -> ())? = nil
	local buyPassCb: ((productKey: string) -> ())? = nil
	local hatchEggCb: ((eggId: string) -> ())? = nil
	local equipPetCb: ((petId: string) -> ())? = nil
	local equipBestPetsCb: (() -> ())? = nil
	local deletePetsCb: ((uids: { string }) -> ())? = nil
	local evolvePetCb: ((petId: string) -> ())? = nil
	local hatchTickAudioCb: ((progress01: number) -> ())? = nil
	local hatchRevealAudioCb: ((rarity: string) -> ())? = nil
	local petDeleteMode = false
	local selectedDeleteUids: { [string]: boolean } = {}
	local lastExtrasState: ExtrasState? = nil

	local quickDockInst = Instance.new("Frame")
	quickDock = quickDockInst
	quickDockInst.Name = "LobbyQuickDock"
	quickDockInst.AnchorPoint = Vector2.new(1, 0.5)
	quickDockInst.Position = UDim2.new(1, -22, 0.55, 0)
	quickDockInst.Size = UDim2.fromOffset(208, 278)
	quickDockInst.BackgroundTransparency = 1
	quickDockInst.ZIndex = 18
	quickDockInst.Parent = screenGui

	local qdLayout = Instance.new("UIListLayout")
	qdLayout.Padding = UDim.new(0, 14)
	qdLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	qdLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	qdLayout.Parent = quickDockInst

	local function makeQuickBtn(icon: string, text: string, topCol: Color3, botCol: Color3): (TextButton, Frame)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(186, 54)
		b.BackgroundColor3 = topCol
		b.Font = Enum.Font.GothamBlack
		b.Text = ""
		b.ZIndex = 19
		b.Parent = quickDockInst
		addCorner(b, 18)
		addStroke(b, Color3.fromRGB(30, 27, 58), 3.2, 0)
		addGradient(b, topCol, botCol, 90)
		addToyShadow(b, 18, 5)
		addGlossStrip(b, 11, 20)

		-- Overhanging glossy icon medal on the left
		local medal = Instance.new("Frame")
		medal.AnchorPoint = Vector2.new(0.5, 0.5)
		medal.Position = UDim2.new(0, 14, 0.5, 0)
		medal.Size = UDim2.fromOffset(48, 48)
		medal.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
		medal.ZIndex = 21
		medal.Parent = b
		addCorner(medal, 16)
		addStroke(medal, Color3.fromRGB(30, 27, 58), 3, 0)

		local medalIcon = Instance.new("TextLabel")
		medalIcon.BackgroundTransparency = 1
		medalIcon.Size = UDim2.fromScale(1, 1)
		medalIcon.Font = Enum.Font.GothamBlack
		medalIcon.Text = icon
		medalIcon.TextSize = 24
		medalIcon.ZIndex = 22
		medalIcon.Parent = medal

		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(44, 0)
		label.Size = UDim2.new(1, -50, 1, 0)
		label.Font = Enum.Font.GothamBlack
		label.Text = text
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextSize = 15
		label.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		label.TextStrokeTransparency = 0.1
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.ZIndex = 21
		label.Parent = b

		b.MouseEnter:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(198, 58),
			}):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(186, 54),
			}):Play()
		end)

		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(1, 0)
		dot.Position = UDim2.new(1, 4, 0, -5)
		dot.Size = UDim2.fromOffset(18, 18)
		dot.BackgroundColor3 = Color3.fromRGB(255, 65, 75)
		dot.Visible = false
		dot.ZIndex = 22
		dot.Parent = b
		addCorner(dot, 9)
		addStroke(dot, Color3.fromRGB(255, 255, 255), 2.5, 0)
		return b, dot
	end

	local btnPets, _ = makeQuickBtn("🐾", "PET & TELUR", Color3.fromRGB(255, 142, 68), Color3.fromRGB(235, 76, 82))
	local btnMissions, missionsDot = makeQuickBtn("🎁", "MISI & LOGIN", Color3.fromRGB(78, 232, 128), Color3.fromRGB(36, 178, 86))
	local btnEndings, _ = makeQuickBtn("🏆", "ENDING", Color3.fromRGB(102, 192, 255), Color3.fromRGB(48, 128, 235))
	local btnPasses, _ = makeQuickBtn("💎", "PASS & VIP", Color3.fromRGB(178, 108, 255), Color3.fromRGB(118, 56, 224))

	-- Glossy Warm-Cream Multi-Purpose Extras Modal (Missions / Endings / Passes)
	local extrasOverlayInst = Instance.new("Frame")
	extrasOverlay = extrasOverlayInst
	extrasOverlayInst.Name = "ExtrasOverlay"
	extrasOverlayInst.Size = UDim2.fromScale(1, 1)
	extrasOverlayInst.BackgroundColor3 = Color3.fromRGB(16, 14, 34)
	extrasOverlayInst.BackgroundTransparency = 0.32
	extrasOverlayInst.Visible = false
	extrasOverlayInst.ZIndex = 26
	extrasOverlayInst.Parent = screenGui

	local extrasPanel = Instance.new("Frame")
	extrasPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	extrasPanel.Position = UDim2.fromScale(0.5, 0.5)
	extrasPanel.Size = UDim2.fromOffset(620, 524)
	extrasPanel.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
	extrasPanel.ClipsDescendants = true
	extrasPanel.ZIndex = 27
	extrasPanel.Parent = extrasOverlayInst
	addCorner(extrasPanel, 24)
	addStroke(extrasPanel, Color3.fromRGB(30, 27, 58), 4, 0)
	attachResponsiveScale(extrasPanel, 860, 620, 0.58)

	local extrasHeader = Instance.new("Frame")
	extrasHeader.Size = UDim2.new(1, 0, 0, 72)
	extrasHeader.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
	extrasHeader.BorderSizePixel = 0
	extrasHeader.ZIndex = 28
	extrasHeader.Parent = extrasPanel
	addCorner(extrasHeader, 22)

	-- Flatten bottom corners of extrasHeader so top stays smoothly rounded inside extrasPanel
	local extrasHeaderFlatBot = Instance.new("Frame")
	extrasHeaderFlatBot.Position = UDim2.new(0, 0, 1, -22)
	extrasHeaderFlatBot.Size = UDim2.new(1, 0, 0, 22)
	extrasHeaderFlatBot.BackgroundColor3 = extrasHeader.BackgroundColor3
	extrasHeaderFlatBot.BorderSizePixel = 0
	extrasHeaderFlatBot.ZIndex = 28
	extrasHeaderFlatBot.Parent = extrasHeader
	extrasHeader:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		extrasHeaderFlatBot.BackgroundColor3 = extrasHeader.BackgroundColor3
	end)

	local extrasHeaderGloss = Instance.new("Frame")
	extrasHeaderGloss.Position = UDim2.fromOffset(18, 6)
	extrasHeaderGloss.Size = UDim2.new(1, -36, 0, 12)
	extrasHeaderGloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	extrasHeaderGloss.BackgroundTransparency = 0.72
	extrasHeaderGloss.BorderSizePixel = 0
	extrasHeaderGloss.ZIndex = 29
	extrasHeaderGloss.Parent = extrasHeader
	addCorner(extrasHeaderGloss, 6)

	local extrasHeaderLine = Instance.new("Frame")
	extrasHeaderLine.Position = UDim2.new(0, 0, 1, -3)
	extrasHeaderLine.Size = UDim2.new(1, 0, 0, 3)
	extrasHeaderLine.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
	extrasHeaderLine.BorderSizePixel = 0
	extrasHeaderLine.ZIndex = 29
	extrasHeaderLine.Parent = extrasHeader

	local extrasTitle = Instance.new("TextLabel")
	extrasTitle.BackgroundTransparency = 1
	extrasTitle.Position = UDim2.fromOffset(22, 12)
	extrasTitle.Size = UDim2.new(1, -90, 0, 46)
	extrasTitle.Font = Enum.Font.GothamBlack
	extrasTitle.Text = "MISI & HADIAH LOGIN"
	extrasTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	extrasTitle.TextSize = 24
	extrasTitle.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
	extrasTitle.TextStrokeTransparency = 0
	extrasTitle.TextXAlignment = Enum.TextXAlignment.Left
	extrasTitle.ZIndex = 29
	extrasTitle.Parent = extrasHeader

	local closeExtrasBtn = Instance.new("TextButton")
	closeExtrasBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeExtrasBtn.Position = UDim2.new(1, -16, 0.5, 0)
	closeExtrasBtn.Size = UDim2.fromOffset(40, 40)
	closeExtrasBtn.BackgroundColor3 = Color3.fromRGB(255, 87, 87)
	closeExtrasBtn.Font = Enum.Font.GothamBlack
	closeExtrasBtn.Text = "X"
	closeExtrasBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeExtrasBtn.TextSize = 18
	closeExtrasBtn.ZIndex = 29
	closeExtrasBtn.Parent = extrasHeader
	addCorner(closeExtrasBtn, 12)
	addStroke(closeExtrasBtn, Color3.fromRGB(30, 27, 58), 2.5, 0)
	closeExtrasBtn.Activated:Connect(function()
		playUiClick()
		petDeleteMode = false
		table.clear(selectedDeleteUids)
		extrasOverlay.Visible = false
	end)

	local extrasScroll = Instance.new("ScrollingFrame")
	extrasScroll.BackgroundTransparency = 1
	extrasScroll.Position = UDim2.fromOffset(16, 80)
	extrasScroll.Size = UDim2.new(1, -32, 1, -92)
	extrasScroll.CanvasSize = UDim2.fromOffset(0, 0)
	extrasScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	extrasScroll.ScrollBarThickness = 6
	extrasScroll.ScrollBarImageColor3 = Color3.fromRGB(77, 166, 255)
	extrasScroll.BorderSizePixel = 0
	extrasScroll.ZIndex = 28
	extrasScroll.Parent = extrasPanel

	local extrasPad = Instance.new("UIPadding")
	extrasPad.PaddingTop = UDim.new(0, 6)
	extrasPad.PaddingBottom = UDim.new(0, 12)
	extrasPad.PaddingLeft = UDim.new(0, 6)
	extrasPad.PaddingRight = UDim.new(0, 10)
	extrasPad.Parent = extrasScroll

	local extrasListLayout = Instance.new("UIListLayout")
	extrasListLayout.Padding = UDim.new(0, 12)
	extrasListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	extrasListLayout.Parent = extrasScroll

	local activeExtrasMode = "Missions"

	local function rebuildExtrasContent(): ()
		for _, ch in ipairs(extrasScroll:GetChildren()) do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		local st: ExtrasState = lastExtrasState or {
			LoginStreak = 0,
			CanClaimDailyLogin = true,
			MissionProgress = {},
			MissionClaimed = {},
			CareerStats = {},
			CareerClaimed = {},
			UnlockedEndings = {},
			HasDoubleCoins = false,
			HasVIP = false,
		}

		if activeExtrasMode == "Missions" then
			extrasHeader.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
			extrasTitle.Text = "📋 MISI HARIAN & HADIAH LOGIN"

			-- 14-Day Daily Login Streak Card (Visual Streak Pills + Vibrant Gradient CTA!)
			local loginCard = Instance.new("Frame")
			loginCard.LayoutOrder = 1
			loginCard.Size = UDim2.new(1, -10, 0, 166)
			loginCard.BackgroundColor3 = Color3.fromRGB(255, 250, 224)
			loginCard.ZIndex = 29
			loginCard.Parent = extrasScroll
			addCorner(loginCard, 18)
			addStroke(loginCard, Color3.fromRGB(255, 184, 48), 3.2, 0)
			addGradient(loginCard, Color3.fromRGB(255, 253, 236), Color3.fromRGB(255, 238, 186), 90)

			local lt = Instance.new("TextLabel")
			lt.BackgroundTransparency = 1
			lt.Position = UDim2.fromOffset(16, 10)
			lt.Size = UDim2.new(1, -32, 0, 26)
			lt.Font = Enum.Font.GothamBlack
			lt.Text = string.format("🎁 HADIAH LOGIN HARIAN  •  STREAK %d / %d", st.LoginStreak, #BounceConfig.DAILY_LOGIN_REWARDS)
			lt.TextColor3 = Color3.fromRGB(30, 27, 58)
			lt.TextSize = 15
			lt.TextXAlignment = Enum.TextXAlignment.Left
			lt.ZIndex = 30
			lt.Parent = loginCard

			-- 7-day visual streak mini-cards row (shows current week of 14-day cycle!)
			local nextDayIdx = (st.LoginStreak % #BounceConfig.DAILY_LOGIN_REWARDS) + 1
			local weekStart = if nextDayIdx > 7 then 8 else 1
			local pillsRow = Instance.new("Frame")
			pillsRow.BackgroundTransparency = 1
			pillsRow.Position = UDim2.fromOffset(14, 42)
			pillsRow.Size = UDim2.new(1, -28, 0, 56)
			pillsRow.ZIndex = 30
			pillsRow.Parent = loginCard

			local pillsLayout = Instance.new("UIListLayout")
			pillsLayout.FillDirection = Enum.FillDirection.Horizontal
			pillsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			pillsLayout.Padding = UDim.new(0, 6)
			pillsLayout.Parent = pillsRow

			for offset = 0, 6 do
				local dayNum = weekStart + offset
				local dayRew = BounceConfig.DAILY_LOGIN_REWARDS[dayNum] or 100
				local isClaimedDay = (dayNum <= st.LoginStreak)
				local isToday = (dayNum == nextDayIdx and st.CanClaimDailyLogin)

				local dp = Instance.new("Frame")
				dp.Size = UDim2.new(1 / 7, -6, 1, 0)
				dp.BackgroundColor3 = if isToday
					then Color3.fromRGB(255, 205, 58)
					elseif isClaimedDay then Color3.fromRGB(215, 248, 224)
					else Color3.fromRGB(255, 255, 255)
				dp.ZIndex = 31
				dp.Parent = pillsRow
				addCorner(dp, 12)
				addStroke(
					dp,
					if isToday then Color3.fromRGB(255, 112, 48)
					elseif isClaimedDay then Color3.fromRGB(56, 205, 110)
					else Color3.fromRGB(190, 184, 212),
					if isToday then 2.8 else 1.8,
					0
				)

				local dLbl = Instance.new("TextLabel")
				dLbl.BackgroundTransparency = 1
				dLbl.Position = UDim2.fromOffset(0, 4)
				dLbl.Size = UDim2.new(1, 0, 0, 18)
				dLbl.Font = Enum.Font.GothamBlack
				dLbl.Text = if isClaimedDay then "✔ H" .. tostring(dayNum) else "H" .. tostring(dayNum)
				dLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
				dLbl.TextSize = 11
				dLbl.ZIndex = 32
				dLbl.Parent = dp

				local rLbl = Instance.new("TextLabel")
				rLbl.BackgroundTransparency = 1
				rLbl.Position = UDim2.fromOffset(0, 24)
				rLbl.Size = UDim2.new(1, 0, 0, 24)
				rLbl.Font = Enum.Font.GothamBlack
				rLbl.Text = if dayRew >= 1000 then string.format("%.1fk", dayRew / 1000) else tostring(dayRew)
				rLbl.TextColor3 = if isToday then Color3.fromRGB(165, 42, 12) else Color3.fromRGB(215, 138, 14)
				rLbl.TextSize = 13
				rLbl.ZIndex = 32
				rLbl.Parent = dp
			end

			local nextRew = BounceConfig.DAILY_LOGIN_REWARDS[nextDayIdx] or 100
			local claimLoginBtn = Instance.new("TextButton")
			claimLoginBtn.Position = UDim2.fromOffset(14, 108)
			claimLoginBtn.Size = UDim2.new(1, -28, 0, 46)
			claimLoginBtn.BackgroundColor3 = if st.CanClaimDailyLogin then Color3.fromRGB(56, 217, 108) else Color3.fromRGB(145, 152, 175)
			claimLoginBtn.Font = Enum.Font.GothamBlack
			claimLoginBtn.Text = if st.CanClaimDailyLogin
				then string.format("✨ KLAIM HADIAH HARI KE-%d (+%s COINS)!", nextDayIdx, formatNumber(nextRew))
				else "✔ SUDAH DIKLAIM HARI INI — BALIK BESOK YA!"
			claimLoginBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			claimLoginBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
			claimLoginBtn.TextStrokeTransparency = 0.2
			claimLoginBtn.TextSize = 15
			claimLoginBtn.ZIndex = 30
			claimLoginBtn.Parent = loginCard
			addCorner(claimLoginBtn, 14)
			addStroke(claimLoginBtn, Color3.fromRGB(30, 27, 58), 2.8, 0)
			if st.CanClaimDailyLogin then
				addGradient(claimLoginBtn, Color3.fromRGB(82, 238, 132), Color3.fromRGB(38, 182, 88), 90)
				addGlossStrip(claimLoginBtn, 10, 31)
			end
			claimLoginBtn.Activated:Connect(function()
				if st.CanClaimDailyLogin and claimLoginCb then
					claimLoginCb()
				end
			end)

			-- Section Header: Daily Missions (10 Missions)
			local dailySec = Instance.new("Frame")
			dailySec.LayoutOrder = 2
			dailySec.Size = UDim2.new(1, -10, 0, 30)
			dailySec.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
			dailySec.ZIndex = 29
			dailySec.Parent = extrasScroll
			addCorner(dailySec, 10)
			local dailySecLbl = Instance.new("TextLabel")
			dailySecLbl.BackgroundTransparency = 1
			dailySecLbl.Position = UDim2.fromOffset(12, 0)
			dailySecLbl.Size = UDim2.new(1, -24, 1, 0)
			dailySecLbl.Font = Enum.Font.GothamBlack
			dailySecLbl.Text = string.format("📅 MISI HARIAN (%d Misi — Reset Tiap Hari)", #BounceConfig.DAILY_MISSIONS)
			dailySecLbl.TextColor3 = Color3.fromRGB(115, 255, 165)
			dailySecLbl.TextSize = 13
			dailySecLbl.TextXAlignment = Enum.TextXAlignment.Left
			dailySecLbl.ZIndex = 30
			dailySecLbl.Parent = dailySec

			for idx, m in ipairs(BounceConfig.DAILY_MISSIONS) do
				local prog = math.min(st.MissionProgress[m.Id] or 0, m.Target)
				local claimed = st.MissionClaimed[m.Id] == true
				local ready = (prog >= m.Target) and not claimed
				local ratio = math.clamp(prog / math.max(m.Target, 1), 0, 1)

				local mCard = Instance.new("Frame")
				mCard.LayoutOrder = idx + 2
				mCard.Size = UDim2.new(1, -10, 0, 88)
				mCard.BackgroundColor3 = if ready then Color3.fromRGB(235, 255, 242) else Color3.fromRGB(255, 255, 255)
				mCard.ZIndex = 29
				mCard.Parent = extrasScroll
				addCorner(mCard, 18)
				addStroke(mCard, if ready then Color3.fromRGB(56, 217, 108) else Color3.fromRGB(30, 27, 58), if ready then 3 else 2.4, 0)

				-- Chunky Icon Badge on left
				local iconBox = Instance.new("Frame")
				iconBox.Position = UDim2.fromOffset(12, 14)
				iconBox.Size = UDim2.fromOffset(58, 58)
				iconBox.BackgroundColor3 = if ready then Color3.fromRGB(56, 217, 108) else Color3.fromRGB(235, 242, 255)
				iconBox.ZIndex = 30
				iconBox.Parent = mCard
				addCorner(iconBox, 15)
				addStroke(iconBox, Color3.fromRGB(30, 27, 58), 2.4, 0)

				local iLbl = Instance.new("TextLabel")
				iLbl.BackgroundTransparency = 1
				iLbl.Size = UDim2.fromScale(1, 1)
				iLbl.Font = Enum.Font.GothamBlack
				iLbl.Text = m.Icon
				iLbl.TextSize = 28
				iLbl.ZIndex = 31
				iLbl.Parent = iconBox

				local mTitle = Instance.new("TextLabel")
				mTitle.BackgroundTransparency = 1
				mTitle.Position = UDim2.fromOffset(82, 10)
				mTitle.Size = UDim2.new(1, -234, 0, 22)
				mTitle.Font = Enum.Font.GothamBlack
				mTitle.Text = m.Title
				mTitle.TextColor3 = Color3.fromRGB(30, 27, 58)
				mTitle.TextSize = 15
				mTitle.TextTruncate = Enum.TextTruncate.AtEnd
				mTitle.TextXAlignment = Enum.TextXAlignment.Left
				mTitle.ZIndex = 30
				mTitle.Parent = mCard

				-- Visual Progress Bar!
				local pTrack = Instance.new("Frame")
				pTrack.Position = UDim2.fromOffset(82, 36)
				pTrack.Size = UDim2.new(1, -234, 0, 18)
				pTrack.BackgroundColor3 = Color3.fromRGB(36, 32, 64)
				pTrack.ClipsDescendants = true
				pTrack.ZIndex = 30
				pTrack.Parent = mCard
				addCorner(pTrack, 9)
				addStroke(pTrack, Color3.fromRGB(30, 27, 58), 1.8, 0)

				local pFill = Instance.new("Frame")
				pFill.Size = UDim2.fromScale(ratio, 1)
				pFill.BackgroundColor3 = if ready then Color3.fromRGB(56, 217, 108) else Color3.fromRGB(77, 166, 255)
				pFill.BorderSizePixel = 0
				pFill.ZIndex = 31
				pFill.Parent = pTrack
				addCorner(pFill, 9)

				local pText = Instance.new("TextLabel")
				pText.BackgroundTransparency = 1
				pText.Size = UDim2.fromScale(1, 1)
				pText.Font = Enum.Font.GothamBlack
				pText.Text = string.format("%s / %s", formatNumber(prog), formatNumber(m.Target))
				pText.TextColor3 = Color3.fromRGB(255, 255, 255)
				pText.TextSize = 11
				pText.ZIndex = 32
				pText.Parent = pTrack

				-- Golden Reward Tag beneath progress bar
				local rewLbl = Instance.new("TextLabel")
				rewLbl.BackgroundTransparency = 1
				rewLbl.Position = UDim2.fromOffset(82, 58)
				rewLbl.Size = UDim2.new(1, -234, 0, 18)
				rewLbl.Font = Enum.Font.GothamBlack
				rewLbl.Text = string.format("💰 Hadiah: +%s Coins", formatNumber(m.RewardCoins))
				rewLbl.TextColor3 = Color3.fromRGB(218, 138, 12)
				rewLbl.TextSize = 12
				rewLbl.TextXAlignment = Enum.TextXAlignment.Left
				rewLbl.ZIndex = 30
				rewLbl.Parent = mCard

				local cBtn = Instance.new("TextButton")
				cBtn.AnchorPoint = Vector2.new(1, 0.5)
				cBtn.Position = UDim2.new(1, -14, 0.5, 0)
				cBtn.Size = UDim2.fromOffset(126, 48)
				cBtn.Font = Enum.Font.GothamBlack
				cBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				cBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
				cBtn.TextStrokeTransparency = 0.2
				cBtn.TextSize = 14
				cBtn.ZIndex = 30
				cBtn.Parent = mCard
				addCorner(cBtn, 14)
				addStroke(cBtn, Color3.fromRGB(30, 27, 58), 2.5, 0)

				if claimed then
					cBtn.Text = "✔ SELESAI"
					cBtn.BackgroundColor3 = Color3.fromRGB(145, 152, 175)
				elseif ready then
					cBtn.Text = "✨ KLAIM!"
					cBtn.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
					addGradient(cBtn, Color3.fromRGB(82, 238, 132), Color3.fromRGB(38, 182, 88), 90)
					addGlossStrip(cBtn, 10, 31)
				else
					cBtn.Text = string.format("%d%%", math.floor(ratio * 100))
					cBtn.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
					addGradient(cBtn, Color3.fromRGB(102, 192, 255), Color3.fromRGB(52, 134, 235), 90)
				end
				cBtn.Activated:Connect(function()
					if ready and claimMissionCb then
						claimMissionCb(m.Id)
					end
				end)
			end

			-- Section Header: Permanent Career Quests (10 Long-Term Grind Milestones!)
			local careerSec = Instance.new("Frame")
			careerSec.LayoutOrder = #BounceConfig.DAILY_MISSIONS + 10
			careerSec.Size = UDim2.new(1, -10, 0, 30)
			careerSec.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
			careerSec.ZIndex = 29
			careerSec.Parent = extrasScroll
			addCorner(careerSec, 10)
			local careerSecLbl = Instance.new("TextLabel")
			careerSecLbl.BackgroundTransparency = 1
			careerSecLbl.Position = UDim2.fromOffset(12, 0)
			careerSecLbl.Size = UDim2.new(1, -24, 1, 0)
			careerSecLbl.Font = Enum.Font.GothamBlack
			careerSecLbl.Text = string.format("🏅 PENCAPAIAN KARIER (%d Misi Permanen — Hadiah Jumbo!)", #BounceConfig.CAREER_QUESTS)
			careerSecLbl.TextColor3 = Color3.fromRGB(255, 215, 85)
			careerSecLbl.TextSize = 13
			careerSecLbl.TextXAlignment = Enum.TextXAlignment.Left
			careerSecLbl.ZIndex = 30
			careerSecLbl.Parent = careerSec

			local cStats = st.CareerStats or {}
			local cClaimed = st.CareerClaimed or {}
			for idx, cq in ipairs(BounceConfig.CAREER_QUESTS) do
				local prog = math.min(cStats[cq.StatKey] or 0, cq.Target)
				local claimed = cClaimed[cq.Id] == true
				local ready = (prog >= cq.Target) and not claimed

				local cCard = Instance.new("Frame")
				cCard.LayoutOrder = #BounceConfig.DAILY_MISSIONS + 10 + idx
				cCard.Size = UDim2.new(1, -10, 0, 82)
				cCard.BackgroundColor3 = Color3.fromRGB(255, 252, 238)
				cCard.ZIndex = 29
				cCard.Parent = extrasScroll
				addCorner(cCard, 16)
				addStroke(cCard, if ready then Color3.fromRGB(56, 217, 108) else Color3.fromRGB(255, 184, 48), 2.5, 0)

				local cTitle = Instance.new("TextLabel")
				cTitle.BackgroundTransparency = 1
				cTitle.Position = UDim2.fromOffset(16, 10)
				cTitle.Size = UDim2.new(1, -170, 0, 24)
				cTitle.Font = Enum.Font.GothamBlack
				cTitle.Text = string.format("%s %s", cq.Icon, cq.Title)
				cTitle.TextColor3 = Color3.fromRGB(30, 27, 58)
				cTitle.TextSize = 15
				cTitle.TextXAlignment = Enum.TextXAlignment.Left
				cTitle.ZIndex = 30
				cTitle.Parent = cCard

				local cProg = Instance.new("TextLabel")
				cProg.BackgroundTransparency = 1
				cProg.Position = UDim2.fromOffset(16, 38)
				cProg.Size = UDim2.new(1, -170, 0, 22)
				cProg.Font = Enum.Font.GothamBold
				cProg.Text = string.format("Progres: %s / %s  •  Hadiah: +%s Coins", formatNumber(prog), formatNumber(cq.Target), formatNumber(cq.RewardCoins))
				cProg.TextColor3 = Color3.fromRGB(96, 84, 120)
				cProg.TextSize = 13
				cProg.TextXAlignment = Enum.TextXAlignment.Left
				cProg.ZIndex = 30
				cProg.Parent = cCard

				local cqBtn = Instance.new("TextButton")
				cqBtn.AnchorPoint = Vector2.new(1, 0.5)
				cqBtn.Position = UDim2.new(1, -14, 0.5, 0)
				cqBtn.Size = UDim2.fromOffset(132, 44)
				cqBtn.Font = Enum.Font.GothamBlack
				cqBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				cqBtn.TextSize = 13
				cqBtn.ZIndex = 30
				cqBtn.Parent = cCard
				addCorner(cqBtn, 12)
				addStroke(cqBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)

				if claimed then
					cqBtn.Text = "✔ SELESAI"
					cqBtn.BackgroundColor3 = Color3.fromRGB(145, 152, 175)
				elseif ready then
					cqBtn.Text = string.format("KLAIM +%s", formatNumber(cq.RewardCoins))
					cqBtn.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
				else
					cqBtn.Text = string.format("%d%%", math.floor((prog / cq.Target) * 100))
					cqBtn.BackgroundColor3 = Color3.fromRGB(235, 165, 38)
				end
				cqBtn.Activated:Connect(function()
					if ready and claimMissionCb then
						claimMissionCb(cq.Id)
					end
				end)
			end
			extrasScroll.CanvasSize = UDim2.fromOffset(0, 0)
		elseif activeExtrasMode == "Endings" then
			extrasHeader.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
			extrasTitle.Text = "🏆 KOLEKSI ENDING & BADGE"

			local order = { "MagerTidurLagi", "AyamPanggang", "NabrakJadwalPenerbangan", "TetanggaAlien", "TembusAlamSemesta" }
			for idx, eId in ipairs(order) do
				local detail = BounceConfig.ENDING_DETAILS[eId]
				local fallbackTitle = BounceConfig.ENDINGS[eId]
				if not detail and not fallbackTitle then
					continue
				end
				local unlocked = st.UnlockedEndings[eId] == true
				local titleStr = if detail then detail.Title else tostring(fallbackTitle)
				local flavorStr = if detail then detail.Flavor else "Ending berhasil dibuka!"
				local hintStr = if detail then detail.Hint else "Temukan di dalam permainan!"

				local eCard = Instance.new("Frame")
				eCard.LayoutOrder = idx
				eCard.Size = UDim2.new(1, -10, 0, 86)
				eCard.BackgroundColor3 = if unlocked then Color3.fromRGB(255, 250, 224) else Color3.fromRGB(238, 236, 245)
				eCard.ZIndex = 29
				eCard.Parent = extrasScroll
				addCorner(eCard, 16)
				addStroke(eCard, if unlocked then Color3.fromRGB(255, 184, 48) else Color3.fromRGB(140, 142, 168), 2.5, 0)

				local iconBox = Instance.new("Frame")
				iconBox.Position = UDim2.fromOffset(12, 11)
				iconBox.Size = UDim2.fromOffset(64, 64)
				iconBox.BackgroundColor3 = Color3.fromRGB(28, 32, 58)
				iconBox.ZIndex = 30
				iconBox.Parent = eCard
				addCorner(iconBox, 14)

				local img = Instance.new("ImageLabel")
				img.BackgroundTransparency = 1
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Position = UDim2.fromScale(0.5, 0.5)
				img.Size = UDim2.fromScale(0.88, 0.88)
				img.Image = BounceConfig.UI_ASSETS.EndingIcons[eId] or BounceConfig.UI_ASSETS.HudTrophy
				img.ImageColor3 = if unlocked then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(45, 45, 65)
				img.ScaleType = Enum.ScaleType.Fit
				img.ZIndex = 31
				img.Parent = iconBox

				local eName = Instance.new("TextLabel")
				eName.BackgroundTransparency = 1
				eName.Position = UDim2.fromOffset(88, 12)
				eName.Size = UDim2.new(1, -104, 0, 26)
				eName.Font = Enum.Font.GothamBlack
				eName.Text = if unlocked then "✅ " .. titleStr else "🔒 ??? (Belum Terbuka)"
				eName.TextColor3 = Color3.fromRGB(30, 27, 58)
				eName.TextSize = 16
				eName.TextXAlignment = Enum.TextXAlignment.Left
				eName.ZIndex = 30
				eName.Parent = eCard

				local eHint = Instance.new("TextLabel")
				eHint.BackgroundTransparency = 1
				eHint.Position = UDim2.fromOffset(88, 40)
				eHint.Size = UDim2.new(1, -104, 0, 34)
				eHint.Font = Enum.Font.GothamBold
				eHint.Text = if unlocked then flavorStr else hintStr
				eHint.TextColor3 = Color3.fromRGB(84, 88, 120)
				eHint.TextSize = 13
				eHint.TextWrapped = true
				eHint.TextXAlignment = Enum.TextXAlignment.Left
				eHint.ZIndex = 30
				eHint.Parent = eCard
			end
			extrasScroll.CanvasSize = UDim2.fromOffset(0, #order * 98 + 16)
		elseif activeExtrasMode == "Pets" then
			extrasHeader.BackgroundColor3 = Color3.fromRGB(255, 118, 68)
			extrasTitle.Text = "🐾 TAS & SLOT PET"

			local petInv = st.PetInventory or {}
			local equippedUids = st.EquippedPetUids or {}
			local hasExtraSlots = st.HasExtraPetSlots == true
			local maxSlots = BounceConfig.BASE_PET_SLOTS + (if hasExtraSlots then BounceConfig.EXTRA_PET_SLOTS_BONUS else 0)
			local totalDisplaySlots = BounceConfig.BASE_PET_SLOTS + BounceConfig.EXTRA_PET_SLOTS_BONUS

			local equippedMap: { [string]: boolean } = {}
			for _, uid in ipairs(equippedUids) do
				equippedMap[uid] = true
			end

			local petByUid: { [string]: PetInstance } = {}
			local groupCounts: { [string]: number } = {}
			for _, inst in ipairs(petInv) do
				petByUid[inst.Uid] = inst
				local gk = inst.PetId .. ":" .. tostring(inst.Evolve)
				groupCounts[gk] = (groupCounts[gk] or 0) + 1
			end

			-- Drop stale UIDs from delete selection if inventory changed
			for uid in pairs(selectedDeleteUids) do
				if not petByUid[uid] then
					selectedDeleteUids[uid] = nil
				end
			end
			local selectedCount = 0
			for _ in pairs(selectedDeleteUids) do
				selectedCount += 1
			end

			-- =================================================================
			-- SECTION 1: VISUAL EQUIPPED PET SLOTS BAR (5 Square Slot Boxes!)
			-- =================================================================
			local slotsSection = Instance.new("Frame")
			slotsSection.LayoutOrder = 1
			slotsSection.Size = UDim2.new(1, -10, 0, 116)
			slotsSection.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
			slotsSection.ZIndex = 29
			slotsSection.Parent = extrasScroll
			addCorner(slotsSection, 16)
			addStroke(slotsSection, Color3.fromRGB(255, 184, 48), 2.6, 0)

			local slotTopLbl = Instance.new("TextLabel")
			slotTopLbl.BackgroundTransparency = 1
			slotTopLbl.Position = UDim2.fromOffset(14, 6)
			slotTopLbl.Size = UDim2.new(0.62, 0, 0, 20)
			slotTopLbl.Font = Enum.Font.GothamBlack
			slotTopLbl.Text = string.format("🐾 SLOT AKTIF: %d / %d", #equippedUids, maxSlots)
			slotTopLbl.TextColor3 = Color3.fromRGB(255, 224, 95)
			slotTopLbl.TextSize = 13
			slotTopLbl.TextXAlignment = Enum.TextXAlignment.Left
			slotTopLbl.ZIndex = 30
			slotTopLbl.Parent = slotsSection

			local bagCountLbl = Instance.new("TextLabel")
			bagCountLbl.BackgroundTransparency = 1
			bagCountLbl.Position = UDim2.new(0.62, 0, 0, 6)
			bagCountLbl.Size = UDim2.new(0.38, -14, 0, 20)
			bagCountLbl.Font = Enum.Font.GothamBold
			bagCountLbl.Text = string.format("TAS: %d PET • Klik slot = lepas", #petInv)
			bagCountLbl.TextColor3 = Color3.fromRGB(190, 202, 238)
			bagCountLbl.TextSize = 11
			bagCountLbl.TextXAlignment = Enum.TextXAlignment.Right
			bagCountLbl.ZIndex = 30
			bagCountLbl.Parent = slotsSection

			local slotsRow = Instance.new("Frame")
			slotsRow.Position = UDim2.fromOffset(10, 30)
			slotsRow.Size = UDim2.new(1, -20, 0, 78)
			slotsRow.BackgroundTransparency = 1
			slotsRow.ZIndex = 30
			slotsRow.Parent = slotsSection

			local slotsRowLayout = Instance.new("UIListLayout")
			slotsRowLayout.FillDirection = Enum.FillDirection.Horizontal
			slotsRowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			slotsRowLayout.Padding = UDim.new(0, 8)
			slotsRowLayout.Parent = slotsRow

			local repStorageRef = game:GetService("ReplicatedStorage")
			local function mountPet3DThumb(parentBox: GuiObject, petId: string, evolveLvl: number): boolean
				local propFolder = repStorageRef:FindFirstChild("PropModels")
				local tpl = if propFolder then propFolder:FindFirstChild("Pet_" .. petId) else nil
				if not tpl or not tpl:IsA("Model") then
					return false
				end
				local vp = Instance.new("ViewportFrame")
				vp.Size = UDim2.fromScale(1, 1)
				vp.BackgroundTransparency = 1
				vp.Ambient = Color3.fromRGB(195, 205, 230)
				vp.LightColor = Color3.fromRGB(255, 250, 236)
				vp.LightDirection = Vector3.new(-0.45, -0.68, -0.82)
				vp.ZIndex = parentBox.ZIndex + 1
				vp.Parent = parentBox

				local wm = Instance.new("WorldModel")
				wm.Parent = vp

				local cl = tpl:Clone()
				for _, d in ipairs(cl:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
						d.CastShadow = false
						if evolveLvl == 1 then
							local sm = d:FindFirstChildOfClass("SpecialMesh")
							if sm then
								sm.VertexColor = Vector3.new(1.55, 1.24, 0.42)
							elseif d:IsA("MeshPart") then
								d.Color = Color3.fromRGB(255, 212, 85)
							end
							d.Material = Enum.Material.SmoothPlastic
						elseif evolveLvl >= 2 then
							local sm = d:FindFirstChildOfClass("SpecialMesh")
							if sm then
								sm.VertexColor = Vector3.new(1.45, 0.65, 1.55)
							elseif d:IsA("MeshPart") then
								d.Color = Color3.fromRGB(245, 140, 255)
							end
							d.Material = Enum.Material.SmoothPlastic
						end
					end
				end
				cl.Parent = wm

				local bbCF, bbSize = cl:GetBoundingBox()
				local maxDim = math.max(bbSize.X, bbSize.Y, bbSize.Z, 0.1)
				cl.WorldPivot = CFrame.new(bbCF.Position)
				cl:PivotTo(CFrame.Angles(0, math.rad(28), 0))

				local cam = Instance.new("Camera")
				cam.FieldOfView = 36
				cam.CFrame = CFrame.lookAt(Vector3.new(0, maxDim * 0.22, maxDim * 1.85), Vector3.new(0, 0, 0))
				cam.Parent = vp
				vp.CurrentCamera = cam
				return true
			end

			for sIdx = 1, totalDisplaySlots do
				local isLocked = sIdx > maxSlots
				local eqUid = if not isLocked then equippedUids[sIdx] else nil
				local eqInst = if eqUid then petByUid[eqUid] else nil
				local eqDef = if eqInst then BounceConfig.GetPetDef(eqInst.PetId) else nil

				local slotBtn = Instance.new("TextButton")
				slotBtn.Size = UDim2.new(1 / totalDisplaySlots, -7, 1, 0)
				slotBtn.Text = ""
				slotBtn.AutoButtonColor = true
				slotBtn.ZIndex = 31
				slotBtn.Parent = slotsRow
				addCorner(slotBtn, 12)

				if isLocked then
					slotBtn.BackgroundColor3 = Color3.fromRGB(64, 42, 114)
					addStroke(slotBtn, Color3.fromRGB(185, 115, 255), 2, 0)
					local lkIcon = Instance.new("TextLabel")
					lkIcon.BackgroundTransparency = 1
					lkIcon.Position = UDim2.fromOffset(0, 8)
					lkIcon.Size = UDim2.new(1, 0, 0, 28)
					lkIcon.Font = Enum.Font.GothamBlack
					lkIcon.Text = "🔒"
					lkIcon.TextSize = 22
					lkIcon.ZIndex = 32
					lkIcon.Parent = slotBtn

					local lkTxt = Instance.new("TextLabel")
					lkTxt.BackgroundTransparency = 1
					lkTxt.Position = UDim2.fromOffset(4, 38)
					lkTxt.Size = UDim2.new(1, -8, 0, 34)
					lkTxt.Font = Enum.Font.GothamBlack
					lkTxt.Text = string.format("+2 SLOT\n💎 R$ %d", BounceConfig.MONETIZATION.ExtraPetSlotsPriceRobux)
					lkTxt.TextColor3 = Color3.fromRGB(255, 218, 92)
					lkTxt.TextSize = 10
					lkTxt.ZIndex = 32
					lkTxt.Parent = slotBtn

					slotBtn.Activated:Connect(function()
						playUiClick()
						if buyPassCb then
							buyPassCb("ExtraPetSlots")
						end
					end)
				elseif eqInst and eqDef then
					local evMult = BounceConfig.GetPetEvolveMultiplier(eqInst.Evolve)
					slotBtn.BackgroundColor3 = Color3.fromRGB(255, 249, 224)
					addStroke(slotBtn, Color3.fromRGB(255, 184, 48), 2.6, 0)

					local sThumbHost = Instance.new("Frame")
					sThumbHost.AnchorPoint = Vector2.new(0.5, 0)
					sThumbHost.Position = UDim2.new(0.5, 0, 0, 3)
					sThumbHost.Size = UDim2.fromOffset(38, 36)
					sThumbHost.BackgroundColor3 = if eqInst.Evolve == 1 then Color3.fromRGB(255, 224, 118) elseif eqInst.Evolve >= 2 then Color3.fromRGB(82, 28, 118) else Color3.fromRGB(36, 32, 68)
					sThumbHost.ZIndex = 32
					sThumbHost.Parent = slotBtn
					addCorner(sThumbHost, 10)
					if not mountPet3DThumb(sThumbHost, eqDef.Id, eqInst.Evolve) then
						local sIcon = Instance.new("TextLabel")
						sIcon.BackgroundTransparency = 1
						sIcon.Size = UDim2.fromScale(1, 1)
						sIcon.Font = Enum.Font.GothamBlack
						sIcon.Text = eqDef.Icon
						sIcon.TextSize = 24
						sIcon.ZIndex = 33
						sIcon.Parent = sThumbHost
					end

					local sName = Instance.new("TextLabel")
					sName.BackgroundTransparency = 1
					sName.Position = UDim2.fromOffset(4, 41)
					sName.Size = UDim2.new(1, -8, 0, 15)
					sName.Font = Enum.Font.GothamBlack
					sName.Text = eqDef.Name
					sName.TextColor3 = Color3.fromRGB(30, 27, 58)
					sName.TextSize = 10
					sName.TextTruncate = Enum.TextTruncate.AtEnd
					sName.ZIndex = 32
					sName.Parent = slotBtn

					local sPow = Instance.new("TextLabel")
					sPow.BackgroundTransparency = 1
					sPow.Position = UDim2.fromOffset(4, 54)
					sPow.Size = UDim2.new(1, -8, 0, 16)
					sPow.Font = Enum.Font.GothamBlack
					sPow.Text = string.format("⚡x%.2f", eqDef.PowerMult * evMult)
					sPow.TextColor3 = Color3.fromRGB(214, 112, 12)
					sPow.TextSize = 11
					sPow.ZIndex = 32
					sPow.Parent = slotBtn

					slotBtn.Activated:Connect(function()
						playUiClick()
						if equipPetCb then
							equipPetCb(eqInst.Uid)
						end
					end)
				else
					slotBtn.BackgroundColor3 = Color3.fromRGB(46, 42, 82)
					addStroke(slotBtn, Color3.fromRGB(98, 94, 142), 1.8, 0.25)
					local emLbl = Instance.new("TextLabel")
					emLbl.BackgroundTransparency = 1
					emLbl.Size = UDim2.fromScale(1, 1)
					emLbl.Font = Enum.Font.GothamBold
					emLbl.Text = string.format("SLOT %d\n+ Kosong", sIdx)
					emLbl.TextColor3 = Color3.fromRGB(150, 152, 192)
					emLbl.TextSize = 11
					emLbl.ZIndex = 32
					emLbl.Parent = slotBtn
				end
			end

			-- =================================================================
			-- SECTION 2: ACTION TOOLBAR (Equip Terbaik + Select to Delete!)
			-- =================================================================
			local actionBar = Instance.new("Frame")
			actionBar.LayoutOrder = 2
			actionBar.Size = UDim2.new(1, -10, 0, 44)
			actionBar.BackgroundColor3 = if petDeleteMode then Color3.fromRGB(255, 224, 226) else Color3.fromRGB(255, 255, 255)
			actionBar.ZIndex = 29
			actionBar.Parent = extrasScroll
			addCorner(actionBar, 13)
			addStroke(actionBar, if petDeleteMode then Color3.fromRGB(235, 68, 78) else Color3.fromRGB(30, 27, 58), 2.4, 0)

			if not petDeleteMode then
				local bestBtn = Instance.new("TextButton")
				bestBtn.AnchorPoint = Vector2.new(0, 0.5)
				bestBtn.Position = UDim2.new(0, 8, 0.5, 0)
				bestBtn.Size = UDim2.fromOffset(172, 32)
				bestBtn.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
				bestBtn.Font = Enum.Font.GothamBlack
				bestBtn.Text = "⚡ EQUIP TERBAIK"
				bestBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				bestBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
				bestBtn.TextStrokeTransparency = 0.2
				bestBtn.TextSize = 12
				bestBtn.ZIndex = 30
				bestBtn.Parent = actionBar
				addCorner(bestBtn, 10)
				addStroke(bestBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)
				addGradient(bestBtn, Color3.fromRGB(82, 238, 132), Color3.fromRGB(38, 182, 88), 90)
				bestBtn.Activated:Connect(function()
					playUiClick()
					if equipBestPetsCb then
						equipBestPetsCb()
					end
				end)

				local delModeBtn = Instance.new("TextButton")
				delModeBtn.AnchorPoint = Vector2.new(0, 0.5)
				delModeBtn.Position = UDim2.new(0, 188, 0.5, 0)
				delModeBtn.Size = UDim2.fromOffset(144, 32)
				delModeBtn.BackgroundColor3 = Color3.fromRGB(255, 92, 92)
				delModeBtn.Font = Enum.Font.GothamBlack
				delModeBtn.Text = "🗑️ PILIH HAPUS"
				delModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				delModeBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
				delModeBtn.TextStrokeTransparency = 0.2
				delModeBtn.TextSize = 12
				delModeBtn.ZIndex = 30
				delModeBtn.Parent = actionBar
				addCorner(delModeBtn, 10)
				addStroke(delModeBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)
				delModeBtn.Activated:Connect(function()
					playUiClick()
					petDeleteMode = true
					table.clear(selectedDeleteUids)
					rebuildExtrasContent()
				end)

				local standHint = Instance.new("TextLabel")
				standHint.BackgroundTransparency = 1
				standHint.AnchorPoint = Vector2.new(1, 0.5)
				standHint.Position = UDim2.new(1, -10, 0.5, 0)
				standHint.Size = UDim2.new(1, -348, 1, 0)
				standHint.Font = Enum.Font.GothamBold
				standHint.Text = "🥚 Beli telur di Kandang Lobby!"
				standHint.TextColor3 = Color3.fromRGB(92, 86, 128)
				standHint.TextSize = 11
				standHint.TextXAlignment = Enum.TextXAlignment.Right
				standHint.ZIndex = 30
				standHint.Parent = actionBar
			else
				local delInfo = Instance.new("TextLabel")
				delInfo.BackgroundTransparency = 1
				delInfo.Position = UDim2.fromOffset(12, 0)
				delInfo.Size = UDim2.new(1, -264, 1, 0)
				delInfo.Font = Enum.Font.GothamBlack
				delInfo.Text = string.format("🗑️ MODE HAPUS: %d pet dipilih", selectedCount)
				delInfo.TextColor3 = Color3.fromRGB(190, 32, 46)
				delInfo.TextSize = 13
				delInfo.TextXAlignment = Enum.TextXAlignment.Left
				delInfo.ZIndex = 30
				delInfo.Parent = actionBar

				local confirmDelBtn = Instance.new("TextButton")
				confirmDelBtn.AnchorPoint = Vector2.new(1, 0.5)
				confirmDelBtn.Position = UDim2.new(1, -96, 0.5, 0)
				confirmDelBtn.Size = UDim2.fromOffset(142, 32)
				confirmDelBtn.BackgroundColor3 = if selectedCount > 0 then Color3.fromRGB(235, 58, 68) else Color3.fromRGB(165, 162, 178)
				confirmDelBtn.Font = Enum.Font.GothamBlack
				confirmDelBtn.Text = string.format("HAPUS (%d)", selectedCount)
				confirmDelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				confirmDelBtn.TextSize = 12
				confirmDelBtn.ZIndex = 30
				confirmDelBtn.Parent = actionBar
				addCorner(confirmDelBtn, 10)
				addStroke(confirmDelBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)
				confirmDelBtn.Activated:Connect(function()
					if selectedCount <= 0 then
						return
					end
					playUiClick()
					local uidList: { string } = {}
					for uid in pairs(selectedDeleteUids) do
						table.insert(uidList, uid)
					end
					petDeleteMode = false
					table.clear(selectedDeleteUids)
					if deletePetsCb then
						deletePetsCb(uidList)
					end
				end)

				local cancelDelBtn = Instance.new("TextButton")
				cancelDelBtn.AnchorPoint = Vector2.new(1, 0.5)
				cancelDelBtn.Position = UDim2.new(1, -8, 0.5, 0)
				cancelDelBtn.Size = UDim2.fromOffset(80, 32)
				cancelDelBtn.BackgroundColor3 = Color3.fromRGB(245, 244, 252)
				cancelDelBtn.Font = Enum.Font.GothamBlack
				cancelDelBtn.Text = "BATAL"
				cancelDelBtn.TextColor3 = Color3.fromRGB(48, 44, 82)
				cancelDelBtn.TextSize = 12
				cancelDelBtn.ZIndex = 30
				cancelDelBtn.Parent = actionBar
				addCorner(cancelDelBtn, 10)
				addStroke(cancelDelBtn, Color3.fromRGB(30, 27, 58), 2, 0)
				cancelDelBtn.Activated:Connect(function()
					playUiClick()
					petDeleteMode = false
					table.clear(selectedDeleteUids)
					rebuildExtrasContent()
				end)
			end

			-- =================================================================
			-- SECTION 3: 4-COLUMN SQUARE COLLECTIBLE PET GRID (NO VERTICAL LIST!)
			-- =================================================================
			if #petInv == 0 then
				local emptyCard = Instance.new("Frame")
				emptyCard.LayoutOrder = 3
				emptyCard.Size = UDim2.new(1, -10, 0, 124)
				emptyCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				emptyCard.ZIndex = 29
				emptyCard.Parent = extrasScroll
				addCorner(emptyCard, 18)
				addStroke(emptyCard, Color3.fromRGB(185, 182, 210), 2.2, 0)

				local empLbl = Instance.new("TextLabel")
				empLbl.BackgroundTransparency = 1
				empLbl.Size = UDim2.new(1, -28, 1, 0)
				empLbl.Position = UDim2.fromOffset(14, 0)
				empLbl.Font = Enum.Font.GothamBold
				empLbl.Text = "🥚 Tas Pet masih kosong!\nJalan ke Kandang Telur 3D di Lobby lalu tekan [E] untuk menetaskan Pet pertamamu!"
				empLbl.TextColor3 = Color3.fromRGB(82, 78, 118)
				empLbl.TextSize = 14
				empLbl.TextWrapped = true
				empLbl.ZIndex = 30
				empLbl.Parent = emptyCard
			else
				local sortedPets: { PetInstance } = table.clone(petInv)
				table.sort(sortedPets, function(a, b)
					local aEq = equippedMap[a.Uid] == true
					local bEq = equippedMap[b.Uid] == true
					if aEq ~= bEq then
						return aEq
					end
					local aDef = BounceConfig.GetPetDef(a.PetId)
					local bDef = BounceConfig.GetPetDef(b.PetId)
					local aPow = (if aDef then aDef.PowerMult else 1) * BounceConfig.GetPetEvolveMultiplier(a.Evolve)
					local bPow = (if bDef then bDef.PowerMult else 1) * BounceConfig.GetPetEvolveMultiplier(b.Evolve)
					if math.abs(aPow - bPow) > 0.001 then
						return aPow > bPow
					end
					return a.Uid < b.Uid
				end)

				local gridContainer = Instance.new("Frame")
				gridContainer.Name = "PetSquareGrid"
				gridContainer.LayoutOrder = 3
				gridContainer.Size = UDim2.new(1, -10, 0, 0)
				gridContainer.AutomaticSize = Enum.AutomaticSize.Y
				gridContainer.BackgroundTransparency = 1
				gridContainer.ZIndex = 29
				gridContainer.Parent = extrasScroll

				local gridLayout = Instance.new("UIGridLayout")
				gridLayout.CellSize = UDim2.fromOffset(131, 148)
				gridLayout.CellPadding = UDim2.fromOffset(8, 8)
				gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
				gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
				gridLayout.Parent = gridContainer

				for idx, inst in ipairs(sortedPets) do
					local pet = BounceConfig.GetPetDef(inst.PetId)
					if not pet then
						continue
					end
					local evLvl = inst.Evolve or 0
					local evMult = BounceConfig.GetPetEvolveMultiplier(evLvl)
					local sameCount = groupCounts[inst.PetId .. ":" .. tostring(evLvl)] or 1
					local canEvolve = (sameCount >= BounceConfig.PET_EVOLVE_REQUIRED) and (evLvl < BounceConfig.PET_MAX_EVOLVE)
					local isEquipped = equippedMap[inst.Uid] == true
					local isSelectedDel = selectedDeleteUids[inst.Uid] == true

					local rarCol = if pet.Rarity == "MYTHIC"
						then Color3.fromRGB(255, 68, 188)
						elseif pet.Rarity == "LEGENDARY" then Color3.fromRGB(255, 195, 42)
						elseif pet.Rarity == "EPIC" then Color3.fromRGB(165, 85, 255)
						elseif pet.Rarity == "RARE" then Color3.fromRGB(68, 165, 255)
						else Color3.fromRGB(82, 205, 128)

					local tile = Instance.new("TextButton")
					tile.LayoutOrder = idx
					tile.Text = ""
					tile.AutoButtonColor = true
					tile.BackgroundColor3 = if isSelectedDel
						then Color3.fromRGB(255, 214, 218)
						elseif isEquipped then Color3.fromRGB(255, 249, 220)
						else Color3.fromRGB(255, 255, 255)
					tile.ZIndex = 30
					tile.Parent = gridContainer
					addCorner(tile, 16)
					addStroke(
						tile,
						if isSelectedDel then Color3.fromRGB(235, 48, 62) elseif isEquipped then Color3.fromRGB(255, 184, 48) else rarCol,
						if isSelectedDel or isEquipped then 3.2 else 2.2,
						0
					)

					-- Top-left Rarity / Evolve micro-pill
					local tagText = if evLvl >= 2
						then "🌈 RBW"
						elseif evLvl == 1 then "✨ GOLD"
						elseif pet.Rarity == "LEGENDARY" then "LEGEND"
						elseif pet.Rarity == "COMMON" then "COMMON"
						else pet.Rarity
					local tagPill = Instance.new("TextLabel")
					tagPill.Position = UDim2.fromOffset(6, 6)
					tagPill.Size = UDim2.fromOffset(62, 18)
					tagPill.BackgroundColor3 = if evLvl >= 2
						then Color3.fromRGB(220, 72, 255)
						elseif evLvl == 1 then Color3.fromRGB(245, 178, 28)
						else rarCol
					tagPill.Font = Enum.Font.GothamBlack
					tagPill.Text = tagText
					tagPill.TextColor3 = Color3.fromRGB(255, 255, 255)
					tagPill.TextSize = 9
					tagPill.ZIndex = 31
					tagPill.Parent = tile
					addCorner(tagPill, 7)

					-- Top-right Status badge (Equipped ✅ or Delete Selection 🗑️)
					if petDeleteMode then
						local selBadge = Instance.new("TextLabel")
						selBadge.AnchorPoint = Vector2.new(1, 0)
						selBadge.Position = UDim2.new(1, -6, 0, 6)
						selBadge.Size = UDim2.fromOffset(22, 22)
						selBadge.BackgroundColor3 = if isSelectedDel then Color3.fromRGB(235, 48, 62) else Color3.fromRGB(232, 232, 242)
						selBadge.Font = Enum.Font.GothamBlack
						selBadge.Text = if isSelectedDel then "✔" else ""
						selBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
						selBadge.TextSize = 13
						selBadge.ZIndex = 32
						selBadge.Parent = tile
						addCorner(selBadge, 11)
						addStroke(selBadge, Color3.fromRGB(190, 48, 62), 1.8, 0)
					elseif isEquipped then
						local eqBadge = Instance.new("TextLabel")
						eqBadge.AnchorPoint = Vector2.new(1, 0)
						eqBadge.Position = UDim2.new(1, -6, 0, 6)
						eqBadge.Size = UDim2.fromOffset(22, 22)
						eqBadge.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
						eqBadge.Font = Enum.Font.GothamBlack
						eqBadge.Text = "✔"
						eqBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
						eqBadge.TextSize = 13
						eqBadge.ZIndex = 32
						eqBadge.Parent = tile
						addCorner(eqBadge, 11)
						addStroke(eqBadge, Color3.fromRGB(30, 27, 58), 1.8, 0)
					end

					-- Center REAL 3D Pet Portrait (matches exact 3D model + Golden/Rainbow shader!)
					local pIconBox = Instance.new("Frame")
					pIconBox.AnchorPoint = Vector2.new(0.5, 0)
					pIconBox.Position = UDim2.new(0.5, 0, 0, 26)
					pIconBox.Size = UDim2.fromOffset(58, 56)
					pIconBox.BackgroundColor3 = if evLvl >= 2
						then Color3.fromRGB(62, 22, 98)
						elseif evLvl == 1 then Color3.fromRGB(92, 64, 18)
						else Color3.fromRGB(32, 28, 62)
					pIconBox.ZIndex = 31
					pIconBox.Parent = tile
					addCorner(pIconBox, 16)
					addStroke(pIconBox, if evLvl == 1 then Color3.fromRGB(255, 206, 52) elseif evLvl >= 2 then Color3.fromRGB(255, 92, 225) else rarCol, 2.4, 0)

					if not mountPet3DThumb(pIconBox, pet.Id, evLvl) then
						local pIconLbl = Instance.new("TextLabel")
						pIconLbl.BackgroundTransparency = 1
						pIconLbl.Size = UDim2.fromScale(1, 1)
						pIconLbl.Font = Enum.Font.GothamBlack
						pIconLbl.Text = pet.Icon
						pIconLbl.TextSize = 28
						pIconLbl.ZIndex = 32
						pIconLbl.Parent = pIconBox
					end

					local pName = Instance.new("TextLabel")
					pName.BackgroundTransparency = 1
					pName.Position = UDim2.fromOffset(6, 86)
					pName.Size = UDim2.new(1, -12, 0, 18)
					pName.Font = Enum.Font.GothamBlack
					pName.Text = pet.Name
					pName.TextColor3 = Color3.fromRGB(30, 27, 58)
					pName.TextSize = 12
					pName.TextTruncate = Enum.TextTruncate.AtEnd
					pName.ZIndex = 31
					pName.Parent = tile

					local pStats = Instance.new("TextLabel")
					pStats.BackgroundTransparency = 1
					pStats.Position = UDim2.fromOffset(4, 104)
					pStats.Size = UDim2.new(1, -8, 0, 16)
					pStats.Font = Enum.Font.GothamBold
					pStats.Text = string.format("⚡x%.2f  💰x%.2f", pet.PowerMult * evMult, pet.CoinMult * evMult)
					pStats.TextColor3 = Color3.fromRGB(84, 80, 118)
					pStats.TextSize = 10
					pStats.ZIndex = 31
					pStats.Parent = tile

					if canEvolve and not petDeleteMode then
						local evBtn = Instance.new("TextButton")
						evBtn.AnchorPoint = Vector2.new(0.5, 1)
						evBtn.Position = UDim2.new(0.5, 0, 1, -6)
						evBtn.Size = UDim2.new(1, -14, 0, 22)
						evBtn.BackgroundColor3 = Color3.fromRGB(255, 162, 38)
						evBtn.Font = Enum.Font.GothamBlack
						evBtn.Text = "⚡ EVOLVE (3→1)"
						evBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
						evBtn.TextSize = 10
						evBtn.ZIndex = 33
						evBtn.Parent = tile
						addCorner(evBtn, 8)
						addStroke(evBtn, Color3.fromRGB(30, 27, 58), 1.8, 0)
						evBtn.Activated:Connect(function()
							playUiClick()
							if evolvePetCb then
								evolvePetCb(inst.Uid)
							end
						end)
					else
						local footerLbl = Instance.new("TextLabel")
						footerLbl.AnchorPoint = Vector2.new(0.5, 1)
						footerLbl.Position = UDim2.new(0.5, 0, 1, -6)
						footerLbl.Size = UDim2.new(1, -14, 0, 18)
						footerLbl.BackgroundColor3 = if isSelectedDel
							then Color3.fromRGB(235, 58, 68)
							elseif isEquipped then Color3.fromRGB(255, 184, 48)
							else Color3.fromRGB(238, 240, 252)
						footerLbl.Font = Enum.Font.GothamBlack
						footerLbl.Text = if isSelectedDel
							then "🗑️ TERPILIH"
							elseif petDeleteMode then "Tap untuk pilih"
							elseif isEquipped then "DIPAKAI"
							else "TAP PAKAI"
						footerLbl.TextColor3 = if isSelectedDel
							then Color3.fromRGB(255, 255, 255)
							elseif isEquipped then Color3.fromRGB(30, 27, 58)
							else Color3.fromRGB(92, 92, 128)
						footerLbl.TextSize = 10
						footerLbl.ZIndex = 31
						footerLbl.Parent = tile
						addCorner(footerLbl, 7)
					end

					tile.Activated:Connect(function()
						playUiClick()
						if petDeleteMode then
							if selectedDeleteUids[inst.Uid] then
								selectedDeleteUids[inst.Uid] = nil
							else
								selectedDeleteUids[inst.Uid] = true
							end
							rebuildExtrasContent()
						else
							if equipPetCb then
								equipPetCb(inst.Uid)
							end
						end
					end)
				end
			end
			extrasScroll.CanvasSize = UDim2.fromOffset(0, 0)
		else
			extrasHeader.BackgroundColor3 = Color3.fromRGB(145, 78, 245)
			local curLuck = if type(st.LuckMult) == "number" then st.LuckMult else 1.0
			local remPot = if type(st.LuckPotionRemaining) == "number" then math.max(0, math.floor(st.LuckPotionRemaining)) else 0
			local potTag = if remPot > 0 then string.format(" • 🍀 %d:%02d", math.floor(remPot / 60), remPot % 60) else ""
			extrasTitle.Text = string.format("💎 PASS & LUCK (🍀 x%.2f%s)", curLuck, potTag)

			local passes = {
				{
					Key = "LuckyPass",
					Title = "🍀 LUCKY PASS (x2 LUCK PERMANEN)",
					Desc = "Gandakan peluang dapet Pet EPIC, LEGENDARY & 0.01% MYTHIC di semua Telur SELAMANYA! Stack sama Ramuan!",
					Price = BounceConfig.MONETIZATION.LuckyPriceRobux,
					CoinPrice = 0,
					Owned = st.HasLuckyPass == true,
					Color = Color3.fromRGB(46, 212, 114),
				},
				{
					Key = "SuperLuckyPass",
					Title = "🌟 SUPER LUCKY PASS (x4 LUCK!)",
					Desc = "Boost x4 LUCK PERMANEN! Kalau digabung Lucky Pass langsung jadi x8 LUCK + peluang Mythic meroket!",
					Price = BounceConfig.MONETIZATION.SuperLuckyPriceRobux,
					CoinPrice = 0,
					Owned = st.HasSuperLuckyPass == true,
					Color = Color3.fromRGB(255, 196, 42),
				},
				{
					Key = "LuckPotionCoin",
					Title = "🍀 RAMUAN LUCK x2 (10 MENIT)",
					Desc = "Beli pakai Koin! Tambah x2 LUCK selama 10 menit (bisa dibeli berkali-kali buat perpanjang durasi!).",
					Price = 0,
					CoinPrice = BounceConfig.MONETIZATION.CoinLuckPotionCost,
					Owned = false,
					Color = Color3.fromRGB(56, 212, 178),
				},
				{
					Key = "MegaLuckPotion",
					Title = "🍀 RAMUAN MEGA LUCK x5 (10 MENIT)",
					Desc = "Ramuan Sultan! Langsung x5 LUCK selama 10 menit — stack sama Lucky Pass buat buru Pet Rainbow 0.01%!",
					Price = BounceConfig.MONETIZATION.MegaLuckPotionPriceRobux,
					CoinPrice = 0,
					Owned = false,
					Color = Color3.fromRGB(255, 78, 188),
				},
				{
					Key = "DoubleCoins",
					Title = "2x KOIN PERMANEN",
					Desc = "Semua koin dari Run, Misi Harian & Hadiah Login dikali 2x SELAMANYA! Tidak ikut reset saat Rebirth.",
					Price = BounceConfig.MONETIZATION.DoubleCoinsPriceRobux,
					CoinPrice = 0,
					Owned = st.HasDoubleCoins,
					Color = Color3.fromRGB(255, 184, 48),
				},
				{
					Key = "VIP",
					Title = "👑 VIP AURA & BONUS (+50% LUCK!)",
					Desc = "Aura Sparkles Emas eksklusif + Bonus +50% LUCK Gacha, +20% Koin & +15% Skill AFK!",
					Price = BounceConfig.MONETIZATION.VipPriceRobux,
					CoinPrice = 0,
					Owned = st.HasVIP,
					Color = Color3.fromRGB(165, 85, 255),
				},
				{
					Key = "ExtraPetSlots",
					Title = "🐾 +2 SLOT PET (MAKS 5 PET)",
					Desc = "Pasang sampai 5 Pet sekaligus menemanimu terbang & semua bonus Power + Koin ikut menumpuk!",
					Price = BounceConfig.MONETIZATION.ExtraPetSlotsPriceRobux,
					CoinPrice = 0,
					Owned = st.HasExtraPetSlots == true,
					Color = Color3.fromRGB(255, 118, 68),
				},
				{
					Key = "TripleHatch",
					Title = "🔥 TRIPLE-HATCH (BUKA 3x TELUR!)",
					Desc = "Tetaskan 3 Telur sekaligus dalam 1 klik! Wajib buat pemburu Pet 0.01% Rainbow!",
					Price = BounceConfig.MONETIZATION.TripleHatchPriceRobux,
					CoinPrice = 0,
					Owned = st.HasTripleHatch == true,
					Color = Color3.fromRGB(255, 138, 42),
				},
				{
					Key = "AutoHatch",
					Title = "🤖 AUTO-HATCH PERMANEN",
					Desc = "Buka telur otomatis tanpa capek klik! Bisa digabung Triple-Hatch & Auto-Hapus Common!",
					Price = BounceConfig.MONETIZATION.AutoHatchPriceRobux,
					CoinPrice = 0,
					Owned = st.HasAutoHatch == true,
					Color = Color3.fromRGB(72, 206, 255),
				},
				{
					Key = "VipArena",
					Title = "💎 ARENA SULTAN VIP (KOIN x3!)",
					Desc = "Buka Arena Luar Angkasa Eksklusif di Portal Emas Lobby! Koin x3, Power Loncat x1.5 & Season XP x2 SELAMANYA!",
					Price = BounceConfig.MONETIZATION.VipArenaPriceRobux,
					CoinPrice = 0,
					Owned = st.HasVipArena == true,
					Color = Color3.fromRGB(255, 198, 48),
				},
			}
			for idx, p in ipairs(passes) do
				local pCard = Instance.new("Frame")
				pCard.LayoutOrder = idx
				pCard.Size = UDim2.new(1, -10, 0, 112)
				pCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				pCard.ZIndex = 29
				pCard.Parent = extrasScroll
				addCorner(pCard, 18)
				addStroke(pCard, p.Color, 3, 0)

				local pt = Instance.new("TextLabel")
				pt.BackgroundTransparency = 1
				pt.Position = UDim2.fromOffset(18, 10)
				pt.Size = UDim2.new(1, -184, 0, 26)
				pt.Font = Enum.Font.GothamBlack
				pt.Text = p.Title
				pt.TextColor3 = Color3.fromRGB(30, 27, 58)
				pt.TextSize = 17
				pt.TextXAlignment = Enum.TextXAlignment.Left
				pt.ZIndex = 30
				pt.Parent = pCard

				local pd = Instance.new("TextLabel")
				pd.BackgroundTransparency = 1
				pd.Position = UDim2.fromOffset(18, 38)
				pd.Size = UDim2.new(1, -184, 0, 62)
				pd.Font = Enum.Font.GothamBold
				pd.Text = p.Desc
				pd.TextColor3 = Color3.fromRGB(84, 88, 120)
				pd.TextSize = 13
				pd.TextWrapped = true
				pd.TextXAlignment = Enum.TextXAlignment.Left
				pd.TextYAlignment = Enum.TextYAlignment.Top
				pd.ZIndex = 30
				pd.Parent = pCard

				local isCoinItem = (p.CoinPrice ~= nil and p.CoinPrice > 0)
				local pBtn = Instance.new("TextButton")
				pBtn.AnchorPoint = Vector2.new(1, 0.5)
				pBtn.Position = UDim2.new(1, -16, 0.5, 0)
				pBtn.Size = UDim2.fromOffset(152, 50)
				pBtn.BackgroundColor3 = if p.Owned
					then Color3.fromRGB(255, 184, 48)
					elseif isCoinItem then Color3.fromRGB(56, 178, 255)
					else Color3.fromRGB(56, 217, 108)
				pBtn.Font = Enum.Font.GothamBlack
				pBtn.Text = if p.Owned
					then "✔ DIMILIKI"
					elseif isCoinItem then string.format("💰 %s C", formatNumber(p.CoinPrice))
					else string.format("💎 R$ %d", p.Price)
				pBtn.TextColor3 = if p.Owned then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(255, 255, 255)
				pBtn.TextSize = 15
				pBtn.ZIndex = 30
				pBtn.Parent = pCard
				addCorner(pBtn, 14)
				addStroke(pBtn, Color3.fromRGB(30, 27, 58), 2.5, 0)
				pBtn.Activated:Connect(function()
					if not p.Owned and buyPassCb then
						buyPassCb(p.Key)
					end
				end)
			end
			extrasScroll.CanvasSize = UDim2.fromOffset(0, #passes * 124 + 28)
		end
	end

	local function openExtras(mode: string): ()
		playUiClick()
		petDeleteMode = false
		table.clear(selectedDeleteUids)
		activeExtrasMode = mode
		shopOverlay.Visible = false
		rebuildExtrasContent()
		extrasPanel.Size = UDim2.fromOffset(540, 450)
		extrasOverlay.Visible = true
		TweenService:Create(extrasPanel, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(620, 524),
		}):Play()
	end

	-- Allow pressing ESC to close Shop / Extras modals cleanly
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			if shopOverlay.Visible then
				shopOverlay.Visible = false
				playUiClick()
			elseif extrasOverlay.Visible then
				extrasOverlay.Visible = false
				playUiClick()
			end
		end
	end)

	-- Initialize responsive UIScales once all panels are created
	bindCameraViewport()

	-- =========================================================================
	-- 📱 MOBILE-FRIENDLY HUD: shrink always-on HUD widgets on phones/small screens,
	--    and hide keyboard-only hints on touch devices. (Isolated closure!)
	-- =========================================================================
	;(function()
		local HUD_NAMES: { string } = {
			"TitleHero", "SettingsDock", "MissionCard", "AltitudeCard", "XPBarContainer",
			"ResourcePanel", "ActiveUpgradesBadges", "RocketFuelBar", "NextBedGoal",
			"InstantStartPrompt", "ToggleBounceButton", "AdminToggleBtn", "AdminPanel", "LobbyQuickDock",
			"ServerEventBanner", "TournamentBanner", "GlobalFlexBanner", "FriendBoostPill", "RetentionQuickBar",
			"EggHatchControlBar", "OnboardingTutorialCard",
		}
		local hudSet: { [string]: boolean } = {}
		for _, n in ipairs(HUD_NAMES) do
			hudSet[n] = true
		end

		local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local hudScales: { { Scale: UIScale, Mult: number } } = {}

		-- Phones report a compact viewport (~360-420px tall); scale smoothly & tighten right/left edges!
		local function computeHudScale(): number
			local cam = Workspace.CurrentCamera
			local h = if cam then cam.ViewportSize.Y else 720
			if isPhone then
				return math.clamp(h / 660, 0.48, 0.72)
			end
			return math.clamp(h / 720, 0.72, 1)
		end

		local PHONE_SCALE_MULT: { [string]: number } = {
			TitleHero = 0.76,
			GlobalFlexBanner = 0.85,
			RetentionQuickBar = 0.96,
			NextBedGoal = 0.92,
			LobbyQuickDock = 0.92,
			SettingsDock = 0.90,
		}

		local PHONE_HIDDEN: { [string]: boolean } = {
			FriendBoostPill = true,
			BedPill = true,
			ShoePill = true,
			WingPill = true,
			InstantStartPrompt = true,
		}

		local function boostText(inst: Instance): ()
			if not isPhone then
				return
			end
			if inst:IsA("TextLabel") or inst:IsA("TextButton") then
				if not inst.TextScaled then
					local minSize = math.ceil(11 / computeHudScale())
					if inst.TextSize < minSize then
						inst.TextSize = minSize
					end
				end
			end
		end

		local function hideOnPhone(inst: Instance): ()
			if isPhone and PHONE_HIDDEN[inst.Name] and inst:IsA("GuiObject") then
				inst.Visible = false
				inst:GetPropertyChangedSignal("Visible"):Connect(function()
					if inst.Visible then
						inst.Visible = false
					end
				end)
			end
		end

		local function refreshHudScales(): ()
			local s = computeHudScale()
			for _, entry in ipairs(hudScales) do
				entry.Scale.Scale = s * entry.Mult
			end
		end

		local function applyPhoneLayout(child: GuiObject): ()
			if not isPhone then
				return
			end
			local name = child.Name
			if name == "ResourcePanel" then
				child.Position = UDim2.fromOffset(8, 52)
			elseif name == "TitleHero" then
				child.AnchorPoint = Vector2.new(0.5, 0)
				child.Position = UDim2.new(0.36, 0, 0, 4)
			elseif name == "ServerEventBanner" then
				child.Position = UDim2.new(0.5, 0, 0, 74)
			elseif name == "TournamentBanner" then
				child.Position = UDim2.new(0.5, 0, 0, 98)
			elseif name == "RetentionQuickBar" then
				child.AnchorPoint = Vector2.new(1, 0)
				child.Position = UDim2.new(1, -6, 0, 6)
			elseif name == "NextBedGoal" then
				child.AnchorPoint = Vector2.new(1, 0)
				child.Position = UDim2.new(1, -6, 0, 38)
			elseif name == "LobbyQuickDock" then
				-- Convert tall 1-column stack into compact 2-column top-right grid!
				-- Uses the right screen space AND stays well above the bottom-right Roblox Jump button!
				child.AnchorPoint = Vector2.new(1, 0)
				child.Position = UDim2.new(1, -6, 0, 92)
				child.Size = UDim2.fromOffset(396, 200)
				local oldList = child:FindFirstChildOfClass("UIListLayout")
				if oldList then
					oldList:Destroy()
				end
				if not child:FindFirstChildOfClass("UIGridLayout") then
					local grid = Instance.new("UIGridLayout")
					grid.CellSize = UDim2.fromOffset(186, 54)
					grid.CellPadding = UDim2.fromOffset(18, 12)
					grid.FillDirection = Enum.FillDirection.Horizontal
					grid.FillDirectionMaxCells = 2
					grid.HorizontalAlignment = Enum.HorizontalAlignment.Right
					grid.VerticalAlignment = Enum.VerticalAlignment.Top
					grid.SortOrder = Enum.SortOrder.LayoutOrder
					grid.Parent = child
				end
			elseif name == "SettingsDock" then
				child.AnchorPoint = Vector2.new(0.5, 1)
				child.Position = UDim2.new(0.5, 0, 1, -8)
			elseif name == "AdminToggleBtn" then
				-- Keep Admin Panel accessible for the owner on phones, cleanly spaced below LUCK pill & above thumbstick!
				child.AnchorPoint = Vector2.new(0, 0)
				child.Position = UDim2.fromOffset(8, 228)
			elseif name == "AdminPanel" then
				child.AnchorPoint = Vector2.new(0.5, 0.5)
				child.Position = UDim2.fromScale(0.5, 0.5)
				child.Size = UDim2.fromOffset(260, 320)
			end
		end

		local function tryAttach(child: Instance): ()
			if not child:IsA("GuiObject") or not hudSet[child.Name] then
				return
			end
			if child:FindFirstChild("MobileHudScale") or child:FindFirstChildOfClass("UIScale") then
				return
			end
			local mult = if isPhone then (PHONE_SCALE_MULT[child.Name] or 1.0) else 1.0
			local sc = Instance.new("UIScale")
			sc.Name = "MobileHudScale"
			sc.Scale = computeHudScale() * mult
			sc.Parent = child
			table.insert(hudScales, { Scale = sc, Mult = mult })
			if isPhone then
				applyPhoneLayout(child)
				hideOnPhone(child)
				for _, d in ipairs(child:GetDescendants()) do
					hideOnPhone(d)
					boostText(d)
				end
				child.DescendantAdded:Connect(function(d: Instance)
					hideOnPhone(d)
					boostText(d)
				end)
			end
		end

		for _, child in ipairs(screenGui:GetChildren()) do
			tryAttach(child)
		end
		screenGui.ChildAdded:Connect(tryAttach)

		if isPhone then
			local hint = screenGui:FindFirstChild("ControlsHint")
			for _, child in ipairs(screenGui:GetChildren()) do
				if child:IsA("TextLabel") and string.find(child.Text, "Controls:", 1, true) then
					hint = child
				end
			end
			if hint and hint:IsA("GuiObject") then
				hint.Visible = false
			end
		end

		local function bindViewport(): ()
			local cam = Workspace.CurrentCamera
			if cam then
				cam:GetPropertyChangedSignal("ViewportSize"):Connect(refreshHudScales)
				refreshHudScales()
			end
		end
		Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)
		bindViewport()
	end)()

	btnPets.Activated:Connect(function()
		openExtras("Pets")
	end)
	btnMissions.Activated:Connect(function()
		openExtras("Missions")
	end)
	btnEndings.Activated:Connect(function()
		openExtras("Endings")
	end)
	btnPasses.Activated:Connect(function()
		openExtras("Passes")
	end)

	-- =========================================================================
	-- 🥚 CINEMATIC FULL-STAGE 3D EGG HATCHING & HERO 3D PET REVEAL! (Isolated Closure!)
	-- =========================================================================
	;(function()
		local ReplicatedStorageRef = game:GetService("ReplicatedStorage")

		local hatchOverlay = Instance.new("Frame")
		hatchOverlay.Name = "EggHatchRevealOverlay"
		hatchOverlay.Size = UDim2.fromScale(1, 1)
		hatchOverlay.BackgroundColor3 = Color3.fromRGB(6, 5, 18)
		hatchOverlay.BackgroundTransparency = 0.08
		hatchOverlay.Active = true
		hatchOverlay.Visible = false
		hatchOverlay.ZIndex = 44
		hatchOverlay.Parent = screenGui

		-- Deep radial vignette gradient for dramatic cinema atmosphere!
		local bgGrad = Instance.new("UIGradient")
		bgGrad.Rotation = 90
		bgGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 10, 42)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(28, 18, 64)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 6, 22)),
		})
		bgGrad.Parent = hatchOverlay

		-- 8-Ray Spinning Cosmic God-Rays Layer behind the 3D Stage!
		local raysContainer = Instance.new("Frame")
		raysContainer.Name = "CosmicGodRays"
		raysContainer.AnchorPoint = Vector2.new(0.5, 0.5)
		raysContainer.Position = UDim2.fromScale(0.5, 0.46)
		raysContainer.Size = UDim2.fromOffset(760, 760)
		raysContainer.BackgroundTransparency = 1
		raysContainer.ZIndex = 45
		raysContainer.Parent = hatchOverlay

		local raysScale = Instance.new("UIScale")
		raysScale.Scale = 1
		raysScale.Parent = raysContainer

		local rayBeams: { Frame } = {}
		for ri = 1, 8 do
			local beam = Instance.new("Frame")
			beam.AnchorPoint = Vector2.new(0.5, 0.5)
			beam.Position = UDim2.fromScale(0.5, 0.5)
			beam.Size = UDim2.fromOffset(66, 760)
			beam.Rotation = (ri - 1) * 22.5
			beam.BackgroundColor3 = Color3.fromRGB(255, 208, 72)
			beam.BackgroundTransparency = 0.80
			beam.BorderSizePixel = 0
			beam.ZIndex = 45
			beam.Parent = raysContainer
			local rGrad = Instance.new("UIGradient")
			rGrad.Rotation = 90
			rGrad.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0.0, 1.0),
				NumberSequenceKeypoint.new(0.32, 0.35),
				NumberSequenceKeypoint.new(0.5, 0.0),
				NumberSequenceKeypoint.new(0.68, 0.35),
				NumberSequenceKeypoint.new(1.0, 1.0),
			})
			rGrad.Parent = beam
			table.insert(rayBeams, beam)
		end

		-- Glowing Central Halo Glow behind the 3D Egg / Pet!
		local centerHalo = Instance.new("Frame")
		centerHalo.AnchorPoint = Vector2.new(0.5, 0.5)
		centerHalo.Position = UDim2.fromScale(0.5, 0.46)
		centerHalo.Size = UDim2.fromOffset(360, 360)
		centerHalo.BackgroundColor3 = Color3.fromRGB(255, 208, 72)
		centerHalo.BackgroundTransparency = 0.72
		centerHalo.ZIndex = 46
		centerHalo.Parent = hatchOverlay
		addCorner(centerHalo, 180)
		local haloStroke = addStroke(centerHalo, Color3.fromRGB(255, 240, 160), 4, 0.35)

		-- Expanding Shockwave Ring on BOOM!
		local shockRing = Instance.new("Frame")
		shockRing.AnchorPoint = Vector2.new(0.5, 0.5)
		shockRing.Position = UDim2.fromScale(0.5, 0.46)
		shockRing.Size = UDim2.fromOffset(80, 80)
		shockRing.BackgroundTransparency = 1
		shockRing.Visible = false
		shockRing.ZIndex = 53
		shockRing.Parent = hatchOverlay
		addCorner(shockRing, 999)
		local shockStroke = addStroke(shockRing, Color3.fromRGB(255, 255, 255), 14, 0)

		-- Particle Confetti / Energy Shard Layer!
		local burstLayer = Instance.new("Frame")
		burstLayer.Size = UDim2.fromScale(1, 1)
		burstLayer.BackgroundTransparency = 1
		burstLayer.ZIndex = 52
		burstLayer.Parent = hatchOverlay

		local function spawnBurstParticles(accentCol: Color3, count: number, isRainbow: boolean): ()
			local palette = {
				accentCol,
				Color3.fromRGB(255, 244, 150),
				Color3.fromRGB(255, 255, 255),
				if isRainbow then Color3.fromRGB(72, 245, 255) else accentCol,
				if isRainbow then Color3.fromRGB(255, 82, 215) else Color3.fromRGB(255, 198, 52),
			}
			for i = 1, count do
				local p = Instance.new("Frame")
				local sz = math.random(10, 22)
				p.AnchorPoint = Vector2.new(0.5, 0.5)
				p.Position = UDim2.fromScale(0.5, 0.46)
				p.Size = UDim2.fromOffset(sz, sz)
				p.Rotation = math.random(0, 360)
				p.BackgroundColor3 = palette[((i - 1) % #palette) + 1]
				p.BorderSizePixel = 0
				p.ZIndex = 52
				p.Parent = burstLayer
				addCorner(p, if i % 2 == 0 then sz else 4)

				local ang = (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.35
				local dist = math.random(170, 440)
				local destPos = UDim2.new(0.5, math.cos(ang) * dist, 0.46, math.sin(ang) * dist)
				local dur = 0.55 + math.random() * 0.45
				local tw = TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
					Position = destPos,
					Size = UDim2.fromOffset(2, 2),
					Rotation = p.Rotation + math.random(-240, 240),
					BackgroundTransparency = 1,
				})
				tw:Play()
				tw.Completed:Connect(function()
					if p.Parent then
						p:Destroy()
					end
				end)
			end
		end

		-- MASSIVE FULL-STAGE 3D VIEWPORTFRAME (Renders REAL 3D Sculpted Egg & REAL 3D Sculpted Pet!)
		local stageVP = Instance.new("ViewportFrame")
		stageVP.Name = "Hatch3DStage"
		stageVP.AnchorPoint = Vector2.new(0.5, 0.5)
		stageVP.Position = UDim2.fromScale(0.5, 0.46)
		stageVP.Size = UDim2.fromOffset(640, 500)
		stageVP.BackgroundTransparency = 1
		stageVP.Ambient = Color3.fromRGB(190, 200, 228)
		stageVP.LightColor = Color3.fromRGB(255, 250, 236)
		stageVP.LightDirection = Vector3.new(-0.45, -0.65, -0.85)
		stageVP.ZIndex = 48
		stageVP.Parent = hatchOverlay
		attachResponsiveScale(stageVP, 760, 560, 0.68)

		local stageWorld = Instance.new("WorldModel")
		stageWorld.Parent = stageVP

		local stageCam = Instance.new("Camera")
		stageCam.FieldOfView = 36
		stageCam.CFrame = CFrame.lookAt(Vector3.new(0, 1.4, 11.0), Vector3.new(0, 0.1, 0))
		stageCam.Parent = stageVP
		stageVP.CurrentCamera = stageCam

		-- 3D Translucent Hologram Ring inside the ViewportFrame (subtle glow, never blocks the Pet!)
		local stageRing = Instance.new("Part")
		stageRing.Name = "StageEnergyRing"
		stageRing.Shape = Enum.PartType.Cylinder
		stageRing.Size = Vector3.new(0.12, 5.0, 5.0)
		stageRing.Color = Color3.fromRGB(255, 208, 72)
		stageRing.Material = Enum.Material.Neon
		stageRing.Transparency = 0.72
		stageRing.Anchored = true
		stageRing.CanCollide = false
		stageRing.Parent = stageWorld

		-- Invisible Full-Stage Tap Catcher for Egg Cracking!
		local tapCatcher = Instance.new("TextButton")
		tapCatcher.Name = "EggTapCatcher"
		tapCatcher.Size = UDim2.fromScale(1, 1)
		tapCatcher.BackgroundTransparency = 1
		tapCatcher.Text = ""
		tapCatcher.ZIndex = 51
		tapCatcher.Parent = hatchOverlay

		-- TOP DRAMATIC BANNER + RARITY PILL (Floats cleanly ABOVE the 3D Stage!)
		local topHud = Instance.new("Frame")
		topHud.AnchorPoint = Vector2.new(0.5, 0)
		topHud.Position = UDim2.new(0.5, 0, 0, 22)
		topHud.Size = UDim2.fromOffset(620, 108)
		topHud.BackgroundTransparency = 1
		topHud.ZIndex = 54
		topHud.Parent = hatchOverlay
		attachResponsiveScale(topHud, 760, 560, 0.72)

		local stageStatusLbl = Instance.new("TextLabel")
		stageStatusLbl.BackgroundTransparency = 1
		stageStatusLbl.Position = UDim2.fromOffset(0, 0)
		stageStatusLbl.Size = UDim2.new(1, 0, 0, 44)
		stageStatusLbl.Font = Enum.Font.GothamBlack
		stageStatusLbl.Text = "🥚 TELUR BERGETAR..."
		stageStatusLbl.TextColor3 = Color3.fromRGB(255, 232, 120)
		stageStatusLbl.TextStrokeColor3 = Color3.fromRGB(16, 12, 36)
		stageStatusLbl.TextStrokeTransparency = 0
		stageStatusLbl.TextSize = 30
		stageStatusLbl.ZIndex = 55
		stageStatusLbl.Parent = topHud

		local rarityPill = Instance.new("TextLabel")
		rarityPill.AnchorPoint = Vector2.new(0.5, 0)
		rarityPill.Position = UDim2.new(0.5, 0, 0, 50)
		rarityPill.Size = UDim2.fromOffset(230, 36)
		rarityPill.BackgroundColor3 = Color3.fromRGB(255, 195, 42)
		rarityPill.Font = Enum.Font.GothamBlack
		rarityPill.Text = "🌟 LEGENDARY"
		rarityPill.TextColor3 = Color3.fromRGB(255, 255, 255)
		rarityPill.TextStrokeColor3 = Color3.fromRGB(20, 16, 44)
		rarityPill.TextStrokeTransparency = 0.1
		rarityPill.TextSize = 18
		rarityPill.Visible = false
		rarityPill.ZIndex = 55
		rarityPill.Parent = topHud
		addCorner(rarityPill, 18)
		addStroke(rarityPill, Color3.fromRGB(255, 255, 255), 2.8, 0)

		-- BOTTOM STAGE 1: Cracking Tension Bar + Tap Prompt
		local crackHud = Instance.new("Frame")
		crackHud.AnchorPoint = Vector2.new(0.5, 1)
		crackHud.Position = UDim2.new(0.5, 0, 1, -28)
		crackHud.Size = UDim2.fromOffset(440, 82)
		crackHud.BackgroundTransparency = 1
		crackHud.ZIndex = 54
		crackHud.Parent = hatchOverlay
		attachResponsiveScale(crackHud, 760, 560, 0.72)

		local tensionTrack = Instance.new("Frame")
		tensionTrack.AnchorPoint = Vector2.new(0.5, 0)
		tensionTrack.Position = UDim2.new(0.5, 0, 0, 4)
		tensionTrack.Size = UDim2.fromOffset(350, 24)
		tensionTrack.BackgroundColor3 = Color3.fromRGB(22, 18, 46)
		tensionTrack.ClipsDescendants = true
		tensionTrack.ZIndex = 55
		tensionTrack.Parent = crackHud
		addCorner(tensionTrack, 12)
		addStroke(tensionTrack, Color3.fromRGB(255, 215, 85), 2.6, 0)

		local tensionFill = Instance.new("Frame")
		tensionFill.Size = UDim2.fromScale(0, 1)
		tensionFill.BackgroundColor3 = Color3.fromRGB(255, 198, 52)
		tensionFill.BorderSizePixel = 0
		tensionFill.ZIndex = 56
		tensionFill.Parent = tensionTrack
		addCorner(tensionFill, 12)

		local tapPromptLbl = Instance.new("TextLabel")
		tapPromptLbl.BackgroundTransparency = 1
		tapPromptLbl.Position = UDim2.fromOffset(0, 38)
		tapPromptLbl.Size = UDim2.new(1, 0, 0, 30)
		tapPromptLbl.Font = Enum.Font.GothamBlack
		tapPromptLbl.Text = "👆 KLIK / TEKAN [SPACE] UNTUK PECAHKAN TELUR!"
		tapPromptLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		tapPromptLbl.TextStrokeColor3 = Color3.fromRGB(16, 12, 36)
		tapPromptLbl.TextStrokeTransparency = 0.1
		tapPromptLbl.TextSize = 16
		tapPromptLbl.ZIndex = 55
		tapPromptLbl.Parent = crackHud

		-- BOTTOM STAGE 2: Sleek Hero 3D Pet Info + Save Button (ZERO clunky box covering the 3D Pet!)
		local revealHud = Instance.new("Frame")
		revealHud.AnchorPoint = Vector2.new(0.5, 1)
		revealHud.Position = UDim2.new(0.5, 0, 1, -22)
		revealHud.Size = UDim2.fromOffset(520, 174)
		revealHud.BackgroundTransparency = 1
		revealHud.Visible = false
		revealHud.ZIndex = 54
		revealHud.Parent = hatchOverlay
		attachResponsiveScale(revealHud, 760, 560, 0.72)

		local hatchName = Instance.new("TextLabel")
		hatchName.BackgroundTransparency = 1
		hatchName.Position = UDim2.fromOffset(0, 0)
		hatchName.Size = UDim2.new(1, 0, 0, 42)
		hatchName.Font = Enum.Font.GothamBlack
		hatchName.Text = "Raja Galaksi"
		hatchName.TextColor3 = Color3.fromRGB(255, 255, 255)
		hatchName.TextStrokeColor3 = Color3.fromRGB(18, 14, 42)
		hatchName.TextStrokeTransparency = 0
		hatchName.TextSize = 34
		hatchName.ZIndex = 55
		hatchName.Parent = revealHud

		local statPillBar = Instance.new("Frame")
		statPillBar.AnchorPoint = Vector2.new(0.5, 0)
		statPillBar.Position = UDim2.new(0.5, 0, 0, 46)
		statPillBar.Size = UDim2.fromOffset(450, 36)
		statPillBar.BackgroundColor3 = Color3.fromRGB(20, 16, 44)
		statPillBar.BackgroundTransparency = 0.14
		statPillBar.ZIndex = 55
		statPillBar.Parent = revealHud
		addCorner(statPillBar, 18)
		local statPillStroke = addStroke(statPillBar, Color3.fromRGB(255, 198, 52), 2.4, 0)

		local hatchStats = Instance.new("TextLabel")
		hatchStats.BackgroundTransparency = 1
		hatchStats.Size = UDim2.fromScale(1, 1)
		hatchStats.Font = Enum.Font.GothamBlack
		hatchStats.Text = "⚡ Power x5.00  •  💰 Koin x2.50"
		hatchStats.TextColor3 = Color3.fromRGB(255, 244, 178)
		hatchStats.TextSize = 16
		hatchStats.ZIndex = 56
		hatchStats.Parent = statPillBar

		local hatchNote = Instance.new("TextLabel")
		hatchNote.BackgroundTransparency = 1
		hatchNote.Position = UDim2.fromOffset(0, 86)
		hatchNote.Size = UDim2.new(1, 0, 0, 22)
		hatchNote.Font = Enum.Font.GothamBold
		hatchNote.Text = "✨ Langsung masuk Tas & Slot Pet!"
		hatchNote.TextColor3 = Color3.fromRGB(215, 224, 255)
		hatchNote.TextStrokeColor3 = Color3.fromRGB(16, 12, 36)
		hatchNote.TextStrokeTransparency = 0.2
		hatchNote.TextSize = 14
		hatchNote.ZIndex = 55
		hatchNote.Parent = revealHud

		local hatchOkBtn = Instance.new("TextButton")
		hatchOkBtn.AnchorPoint = Vector2.new(0.5, 1)
		hatchOkBtn.Position = UDim2.new(0.5, 0, 1, 0)
		hatchOkBtn.Size = UDim2.fromOffset(330, 54)
		hatchOkBtn.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
		hatchOkBtn.Font = Enum.Font.GothamBlack
		hatchOkBtn.Text = "✨ MANTAP! SIMPAN PET"
		hatchOkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		hatchOkBtn.TextStrokeColor3 = Color3.fromRGB(20, 16, 44)
		hatchOkBtn.TextStrokeTransparency = 0.1
		hatchOkBtn.TextSize = 19
		hatchOkBtn.ZIndex = 56
		hatchOkBtn.Parent = revealHud
		addCorner(hatchOkBtn, 18)
		addStroke(hatchOkBtn, Color3.fromRGB(255, 255, 255), 3, 0)
		addGradient(hatchOkBtn, Color3.fromRGB(82, 238, 132), Color3.fromRGB(32, 178, 86), 90)

		-- Helper: Clone & normalize any 3D Blender Egg or Pet Model into stageWorld!
		local activeStageModel: Model? = nil
		local activeStageParts: { BasePart } = {}

		local function clearStageModel(): ()
			if activeStageModel then
				activeStageModel:Destroy()
				activeStageModel = nil
			end
			table.clear(activeStageParts)
		end

		local function mountNormalized3DModel(modelName: string?, targetSize: number, fallbackCol: Color3, isEggFallback: boolean): Model
			clearStageModel()
			local propModels = ReplicatedStorageRef:FindFirstChild("PropModels")
			local tpl = if propModels and modelName then propModels:FindFirstChild(modelName) else nil
			local model: Model

			if tpl and tpl:IsA("Model") then
				model = tpl:Clone()
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
						d.CastShadow = false
						table.insert(activeStageParts, d)
					end
				end
				model.Parent = stageWorld
				local bbCF, bbSize = model:GetBoundingBox()
				local maxDim = math.max(bbSize.X, bbSize.Y, bbSize.Z, 0.1)
				local sc = targetSize / maxDim
				pcall(function()
					model:ScaleTo(sc)
				end)
				local bbCF2, _ = model:GetBoundingBox()
				local curPivot = model:GetPivot()
				local centerOffset = curPivot.Position - bbCF2.Position
				model.WorldPivot = CFrame.new(bbCF2.Position)
				model:PivotTo(CFrame.new(centerOffset * 0))
			else
				model = Instance.new("Model")
				model.Name = "Fallback3D"
				local p = Instance.new("Part")
				p.Shape = Enum.PartType.Ball
				p.Size = if isEggFallback then Vector3.new(3.6, 4.6, 3.6) else Vector3.new(3.6, 3.6, 3.6)
				p.Color = fallbackCol
				p.Material = Enum.Material.SmoothPlastic
				p.Anchored = true
				p.CanCollide = false
				p.Parent = model
				table.insert(activeStageParts, p)
				model.PrimaryPart = p
				model.WorldPivot = CFrame.new(0, 0, 0)
				model.Parent = stageWorld
			end

			activeStageModel = model
			return model
		end

		local function styleEgg3D(eggId: string?): ()
			if eggId == "Egg_Godly_Robux" then
				for _, p in ipairs(activeStageParts) do
					local sm = p:FindFirstChildOfClass("SpecialMesh")
					if sm then
						sm.VertexColor = Vector3.new(1.55, 0.62, 1.38)
					elseif p:IsA("MeshPart") then
						p.Color = Color3.fromRGB(255, 145, 245)
					end
					p.Material = Enum.Material.SmoothPlastic
				end
			elseif eggId == "Egg_VIP_Robux" then
				for _, p in ipairs(activeStageParts) do
					local sm = p:FindFirstChildOfClass("SpecialMesh")
					if sm then
						sm.VertexColor = Vector3.new(0.45, 1.32, 1.68)
					elseif p:IsA("MeshPart") then
						p.Color = Color3.fromRGB(130, 228, 255)
					end
					p.Material = Enum.Material.SmoothPlastic
				end
			end
		end

		local function setThemeColor(col: Color3): ()
			for _, b in ipairs(rayBeams) do
				b.BackgroundColor3 = col
			end
			centerHalo.BackgroundColor3 = col
			haloStroke.Color = col
			stageRing.Color = col
		end

		local hatchSessionId = 0
		local hatchTapTriggered = false
		local canDismissReveal = false

		local function closeHatchOverlay(): ()
			hatchSessionId += 1
			hatchOverlay.Visible = false
			canDismissReveal = false
			clearStageModel()
		end

		hatchOkBtn.Activated:Connect(function()
			playUiClick()
			closeHatchOverlay()
		end)
		tapCatcher.Activated:Connect(function()
			if crackHud.Visible then
				hatchTapTriggered = true
			elseif canDismissReveal then
				playUiClick()
				closeHatchOverlay()
			end
		end)
		UserInputService.InputBegan:Connect(function(input: InputObject)
			if not hatchOverlay.Visible then
				return
			end
			if crackHud.Visible then
				if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					hatchTapTriggered = true
				end
			elseif canDismissReveal and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.Escape) then
				playUiClick()
				closeHatchOverlay()
			end
		end)

		function handle:OpenPetsModal()
			openExtras("Pets")
		end

		function handle:ShowEggHatchReveal(petId: string, isDuplicate: boolean, _msg: string, eggId: string?, luckMult: number?, evolveLevel: number?)
			local def = BounceConfig.GetPetDef(petId)
			if not def then
				return
			end
			local eggDef = if eggId then BounceConfig.GetEggDef(eggId) else BounceConfig.GetEggDef(def.EggId)
			local evLvl = if type(evolveLevel) == "number" then math.floor(evolveLevel) else 0
			local isRainbow = evLvl >= 2
			local isGolden = evLvl == 1
			local rarCol = if isRainbow
				then Color3.fromRGB(255, 82, 225)
				elseif isGolden then Color3.fromRGB(255, 212, 54)
				elseif def.Rarity == "MYTHIC" then Color3.fromRGB(255, 62, 188)
				elseif def.Rarity == "LEGENDARY" then Color3.fromRGB(255, 195, 42)
				elseif def.Rarity == "EPIC" then Color3.fromRGB(165, 85, 255)
				elseif def.Rarity == "RARE" then Color3.fromRGB(68, 165, 255)
				else Color3.fromRGB(82, 205, 128)
			local isHighRarity = (isRainbow or isGolden or def.Rarity == "MYTHIC" or def.Rarity == "LEGENDARY" or def.Rarity == "EPIC")

			hatchSessionId += 1
			local mySession = hatchSessionId
			canDismissReveal = false
			hatchTapTriggered = false

			-- Reset UI for Phase 1 (3D Egg Cracking!)
			hatchOverlay.Visible = true
			crackHud.Visible = true
			revealHud.Visible = false
			rarityPill.Visible = false
			shockRing.Visible = false
			tensionFill.Size = UDim2.fromScale(0, 1)
			raysScale.Scale = 0.85

			local startAccent = if eggDef then eggDef.AccentColor else Color3.fromRGB(255, 208, 72)
			setThemeColor(startAccent)
			tensionFill.BackgroundColor3 = startAccent

			local activeLuck = if type(luckMult) == "number" and luckMult > 1.01 then luckMult else 1.0
			stageStatusLbl.Text = if activeLuck > 1.01
				then string.format("🍀 LUCK x%.2f AKTIF! TELUR BERGETAR...", activeLuck)
				else "🥚 TELUR BERGETAR..."
			stageStatusLbl.TextColor3 = Color3.fromRGB(255, 232, 120)

			-- Mount REAL 3D Sculpted Egg in the center ViewportFrame!
			local eggModelName = if eggDef then eggDef.ModelName else "Egg_T1_Awan"
			local eggModel = mountNormalized3DModel(eggModelName, 4.7, if eggDef then eggDef.ShellColor else Color3.fromRGB(255, 245, 228), true)
			styleEgg3D(eggId)
			stageRing.Size = Vector3.new(0.24, 5.6, 5.6)

			local rouletteColors = {
				Color3.fromRGB(82, 205, 128),
				Color3.fromRGB(68, 165, 255),
				Color3.fromRGB(165, 85, 255),
				Color3.fromRGB(255, 195, 42),
				Color3.fromRGB(255, 62, 188),
			}

			task.spawn(function()
				-- Entrance Drop-In Bounce (0.28s): 3D Egg falls dramatically from above!
				local dropT = 0
				while dropT < 0.28 and hatchSessionId == mySession and hatchOverlay.Visible do
					local dt = RunService.RenderStepped:Wait()
					dropT += dt
					local a = math.clamp(dropT / 0.28, 0, 1)
					local yPos = (1 - a) * (1 - a) * 8.5 + math.sin(a * math.pi) * 0.6
					eggModel:PivotTo(CFrame.new(0, yPos, 0) * CFrame.Angles(0, a * math.pi * 2, 0))
					stageRing.CFrame = CFrame.new(0, -1.8, 0) * CFrame.Angles(0, 0, math.rad(90))
					raysContainer.Rotation = (raysContainer.Rotation + dt * 55) % 360
				end

				-- Phase 1: Dramatic Interactive 3D Wobble, Slam, Camera Shake & Energy Charge!
				local progress = 0.0
				local beat = 0
				local autoTimer = 0.0
				local tiltTarget = 0.0
				local tiltCur = 0.0
				local hopVel = 0.0
				local hopY = 0.0
				local camShake = 0.0
				local spinYaw = 0.0
				local elapsed = 0.0

				while progress < 1.0 and hatchSessionId == mySession and hatchOverlay.Visible do
					local dt = RunService.RenderStepped:Wait()
					elapsed += dt
					autoTimer += dt
					local autoBeatInterval = math.max(0.15, 0.36 - progress * 0.20)
					local didPulse = false
					if hatchTapTriggered then
						hatchTapTriggered = false
						progress = math.min(1.0, progress + 0.18)
						autoTimer = 0
						didPulse = true
					elseif autoTimer >= autoBeatInterval then
						autoTimer = 0
						progress = math.min(1.0, progress + 0.125)
						didPulse = true
					end

					if didPulse then
						beat += 1
						if hatchTickAudioCb then
							hatchTickAudioCb(progress)
						end
						local dir = if beat % 2 == 0 then 1 else -1
						tiltTarget = dir * math.rad(16 + progress * 24)
						hopVel = 4.2 + progress * 4.5
						camShake = 0.24 + progress * 0.42
						TweenService:Create(tensionFill, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							Size = UDim2.fromScale(progress, 1),
						}):Play()
						spawnBurstParticles(startAccent, 5, false)

						if progress >= 0.35 and progress < 0.70 then
							stageStatusLbl.Text = "💥 RETAK-RETAK!!"
						elseif progress >= 0.70 then
							stageStatusLbl.Text = "🔥 ENERGI MEMUNCAK!!"
							local rc = rouletteColors[(beat % #rouletteColors) + 1]
							setThemeColor(rc)
							tensionFill.BackgroundColor3 = rc
						end
					end

					-- Smooth spring physics for the 3D Egg!
					tiltCur += (tiltTarget - tiltCur) * math.min(1, dt * 18)
					tiltTarget *= math.max(0, 1 - dt * 5.5)
					hopY = math.max(0, hopY + hopVel * dt)
					hopVel -= 26 * dt
					if hopY <= 0 and hopVel < 0 then
						hopY = 0
						hopVel = 0
					end
					camShake = math.max(0, camShake - dt * 2.2)
					spinYaw += dt * (0.9 + progress * 5.2)

					eggModel:PivotTo(
						CFrame.new(0, hopY, 0)
							* CFrame.Angles(math.sin(elapsed * 14) * progress * 0.12, spinYaw, tiltCur)
					)
					stageRing.CFrame = CFrame.new(0, hopY * 0.4, 0)
						* CFrame.Angles(math.rad(68) + math.sin(elapsed * 6) * 0.35, elapsed * (2.5 + progress * 6), math.rad(90))
					local zoomZ = 11.0 - progress * 2.0
					local sx = (math.random() - 0.5) * camShake
					local sy = (math.random() - 0.5) * camShake
					stageCam.CFrame = CFrame.lookAt(Vector3.new(sx, 1.3 + sy, zoomZ), Vector3.new(0, 0.2, 0))
					raysContainer.Rotation = (raysContainer.Rotation + dt * (40 + progress * 150)) % 360
					raysScale.Scale = 0.85 + progress * 0.42
				end

				if hatchSessionId ~= mySession or not hatchOverlay.Visible then
					return
				end

				-- CLIMAX SUSPENSE BUILDUP (0.48s): Levitate + Hyper-Spin + Camera Zoom-In + Rarity Aura Tease!
				crackHud.Visible = false
				setThemeColor(rarCol)
				if isHighRarity then
					stageStatusLbl.Text = if isRainbow
						then "🌈 ANOMALI RAINBOW TERDETEKSI!!"
						elseif isGolden then "✨ AURA GOLDEN TERDETEKSI!!"
						elseif def.Rarity == "MYTHIC" then "🔥 AURA MYTHIC TERDETEKSI!!"
						else "⚡ AURA LANGKA TERDETEKSI!!"
					stageStatusLbl.TextColor3 = rarCol
					self:FlashScreen(rarCol)
				else
					stageStatusLbl.Text = "💥 PECAH!!"
				end

				local climaxDur = if isHighRarity then 0.56 else 0.28
				local cT = 0
				while cT < climaxDur and hatchSessionId == mySession and hatchOverlay.Visible do
					local dt = RunService.RenderStepped:Wait()
					cT += dt
					local a = math.clamp(cT / climaxDur, 0, 1)
					spinYaw += dt * (10 + a * 26)
					local levY = a * 1.1
					local vib = (math.random() - 0.5) * (0.28 + a * 0.35)
					eggModel:PivotTo(CFrame.new(vib, levY, 0) * CFrame.Angles(0, spinYaw, vib * 0.6))
					stageRing.CFrame = CFrame.new(0, levY, 0) * CFrame.Angles(a * math.pi * 2, spinYaw * 1.5, math.rad(90))
					stageCam.CFrame = CFrame.lookAt(Vector3.new(vib, 1.1 + levY * 0.4, 9.0 - a * 2.4), Vector3.new(0, levY, 0))
					raysContainer.Rotation = (raysContainer.Rotation + dt * 260) % 360
					raysScale.Scale = 1.25 + a * 0.55
				end

				if hatchSessionId ~= mySession or not hatchOverlay.Visible then
					return
				end

				-- =============================================================
				-- PHASE 2: 💥 MASSIVE EXPLOSION & REAL 3D PET HERO SHOWCASE!!
				-- =============================================================
				self:FlashScreen(rarCol)
				if hatchRevealAudioCb then
					hatchRevealAudioCb(def.Rarity)
				end
				spawnBurstParticles(rarCol, if isHighRarity then 34 else 20, isRainbow)

				-- Expanding neon shockwave ring!
				shockRing.Visible = true
				shockRing.Size = UDim2.fromOffset(70, 70)
				shockStroke.Color = rarCol
				shockStroke.Transparency = 0
				TweenService:Create(shockRing, TweenInfo.new(0.46, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(820, 820),
				}):Play()
				TweenService:Create(shockStroke, TweenInfo.new(0.46, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1,
				}):Play()

				-- Mount REAL 3D Sculpted Pet Model in the ViewportFrame!
				-- Keep TextureId intact and tint via VertexColor so eyes, crown & patterns ALWAYS stay crisp!
				local petModel = mountNormalized3DModel("Pet_" .. def.Id, 4.9, def.BodyColor, false)
				if isGolden then
					for _, p in ipairs(activeStageParts) do
						local sm = p:FindFirstChildOfClass("SpecialMesh")
						if sm then
							sm.VertexColor = Vector3.new(1.55, 1.24, 0.42)
						elseif p:IsA("MeshPart") then
							p.Color = Color3.fromRGB(255, 212, 85)
						end
						p.Material = Enum.Material.SmoothPlastic
					end
				elseif isRainbow then
					for _, p in ipairs(activeStageParts) do
						local sm = p:FindFirstChildOfClass("SpecialMesh")
						if sm then
							sm.VertexColor = Vector3.new(1.45, 0.65, 1.55)
						elseif p:IsA("MeshPart") then
							p.Color = Color3.fromRGB(245, 140, 255)
						end
						p.Material = Enum.Material.SmoothPlastic
					end
				end

				-- Update Hero Top & Bottom Text Overlays
				local evTag = BounceConfig.GetPetEvolveLabel(evLvl)
				local evMult = BounceConfig.GetPetEvolveMultiplier(evLvl)
				local fullPetName = if evTag ~= "" then (evTag .. " " .. def.Name) else def.Name

				stageStatusLbl.Text = if isRainbow
					then "🌈 JACKPOT RAINBOW GODLY!! 🌈"
					elseif isGolden then "✨ JACKPOT GOLDEN PET!! ✨"
					elseif def.Rarity == "MYTHIC" then "🔥 JACKPOT MYTHIC!! 🔥"
					elseif def.Rarity == "LEGENDARY" then "🌟 JACKPOT LEGENDARY!! 🌟"
					elseif def.Rarity == "EPIC" then "⚡ EPIC PET!!"
					elseif not isDuplicate then "✨ PET BARU TERBUKA!"
					else "🎉 BERHASIL MENETAS!"
				stageStatusLbl.TextColor3 = if isHighRarity then rarCol else Color3.fromRGB(255, 240, 140)

				rarityPill.Visible = true
				rarityPill.BackgroundColor3 = rarCol
				rarityPill.Text = if evTag ~= "" then (evTag .. " • " .. def.Rarity) else def.Rarity

				hatchName.Text = fullPetName
				hatchName.TextColor3 = if isGolden then Color3.fromRGB(255, 224, 92) else Color3.fromRGB(255, 255, 255)
				statPillStroke.Color = rarCol
				local luckText = if activeLuck > 1.01 then string.format("  •  🍀 Luck x%.2f", activeLuck) else ""
				hatchStats.Text = string.format(
					"⚡ Power x%.2f  •  💰 Koin x%.2f%s",
					def.PowerMult * evMult,
					def.CoinMult * evMult,
					luckText
				)
				hatchNote.Text = if isDuplicate
					then "Masuk tas! Kumpulkan 3x untuk EVOLVE ke ✨ GOLDEN / 🌈 RAINBOW!"
					else "✨ Langsung masuk Tas & Slot Pet!"

				revealHud.Visible = true
				stageRing.Size = Vector3.new(0.26, 6.0, 6.0)

				-- Live 3D Hero Showcase Loop: Celebratory Pop-In Spin -> Smooth Turntable + Floating Bob!
				local showT = 0.0
				while hatchSessionId == mySession and hatchOverlay.Visible do
					local dt = RunService.RenderStepped:Wait()
					showT += dt
					if showT >= 0.45 then
						canDismissReveal = true
					end
					-- Celebratory fast entry spin that smoothly settles into heroic 360° turntable!
					local popAlpha = math.clamp(showT / 0.36, 0, 1)
					local easeBack = 1 + 2.2 * ((popAlpha - 1) ^ 3) + 1.2 * ((popAlpha - 1) ^ 2)
					local popY = (1 - popAlpha) * -2.2 + math.sin(showT * 3.0) * 0.32
					local heroYaw = showT * 1.45 + (1 - popAlpha) * math.pi * 2.0
					local camZ = 10.6 - (1 - popAlpha) * 2.4

					petModel:PivotTo(CFrame.new(0, popY + (easeBack - 1) * 0.6, 0) * CFrame.Angles(0, heroYaw, math.sin(showT * 2.4) * 0.06))
					stageRing.CFrame = CFrame.new(0, -2.05, 0) * CFrame.Angles(0, showT * 1.2, math.rad(90))
					stageCam.CFrame = CFrame.lookAt(Vector3.new(0, 1.35, camZ), Vector3.new(0, 0.1, 0))
					raysContainer.Rotation = (raysContainer.Rotation + dt * 36) % 360
					raysScale.Scale = 1.15 + math.sin(showT * 3.5) * 0.08

					if isRainbow then
						local rCol = Color3.fromHSV((showT * 0.42) % 1, 0.85, 1.0)
						for _, p in ipairs(activeStageParts) do
							local sm = p:FindFirstChildOfClass("SpecialMesh")
							if sm then
								sm.VertexColor = Vector3.new(0.55 + rCol.R * 0.95, 0.55 + rCol.G * 0.95, 0.55 + rCol.B * 0.95)
							else
								p.Color = rCol
							end
						end
						setThemeColor(rCol)
						rarityPill.BackgroundColor3 = rCol
						statPillStroke.Color = rCol
					end
				end
			end)
		end
	end)()

	function handle:OnHatchEgg(callback: (eggId: string) -> ())
		hatchEggCb = callback
	end

	function handle:OnEquipPet(callback: (petId: string) -> ())
		equipPetCb = callback
	end

	function handle:OnEquipBestPets(callback: () -> ())
		equipBestPetsCb = callback
	end

	function handle:OnDeletePets(callback: (uids: { string }) -> ())
		deletePetsCb = callback
	end

	function handle:OnEvolvePet(callback: (petId: string) -> ())
		evolvePetCb = callback
	end

	function handle:OnHatchAudio(tickCb: (progress01: number) -> (), revealCb: (rarity: string) -> ())
		hatchTickAudioCb = tickCb
		hatchRevealAudioCb = revealCb
	end

	function handle:RefreshExtras(state: ExtrasState)
		lastExtrasState = state
		-- Show pulsing red dot on MISI button if daily login, any daily mission, or any career quest is claimable!
		local hasClaimable = state.CanClaimDailyLogin
		if not hasClaimable then
			for _, m in ipairs(BounceConfig.DAILY_MISSIONS) do
				if not state.MissionClaimed[m.Id] and (state.MissionProgress[m.Id] or 0) >= m.Target then
					hasClaimable = true
					break
				end
			end
		end
		if not hasClaimable and state.CareerStats and state.CareerClaimed then
			for _, cq in ipairs(BounceConfig.CAREER_QUESTS) do
				if not state.CareerClaimed[cq.Id] and (state.CareerStats[cq.StatKey] or 0) >= cq.Target then
					hasClaimable = true
					break
				end
			end
		end
		missionsDot.Visible = hasClaimable
		if extrasOverlay.Visible then
			rebuildExtrasContent()
		end
	end

	function handle:OnClaimDailyLogin(callback: () -> ())
		claimLoginCb = callback
	end

	function handle:OnClaimDailyMission(callback: (missionId: string) -> ())
		claimMissionCb = callback
	end

	function handle:OnBuyPass(callback: (productKey: string) -> ())
		buyPassCb = callback
	end
	end)() -- end Lobby Quick Menu & Egg Hatch closure

	-- =========================================================================
	-- 14. 🎰 GACHA SULTAN & ROBUX LUCKY ROULETTE MODAL (Isolated Closure!)
	-- =========================================================================
	;(function()
		local gachaSpinCb: ((pkgId: string) -> ())? = nil
		local isSpinning = false
		local gachaCoins = 0
		local gachaPity = 0
		local gachaTickets = 1
		local gachaFreeNext = 0

		-- Right-side GACHA R$ button intentionally removed (3D Robux Eggs live directly in the Lobby!)
		local gachaDot: Frame? = nil

		local overlay = Instance.new("Frame")
		gachaOverlay = overlay
		overlay.Name = "GachaSultanOverlay"
		overlay.Size = UDim2.fromScale(1, 1)
		overlay.BackgroundColor3 = Color3.fromRGB(12, 8, 28)
		overlay.BackgroundTransparency = 0.25
		overlay.Visible = false
		overlay.ZIndex = 36
		overlay.Parent = screenGui

		local panel = Instance.new("Frame")
		panel.Name = "GachaPanel"
		panel.AnchorPoint = Vector2.new(0.5, 0.5)
		panel.Position = UDim2.fromScale(0.5, 0.5)
		panel.Size = UDim2.fromOffset(690, 560)
		panel.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
		panel.ClipsDescendants = true
		panel.ZIndex = 37
		panel.Parent = overlay
		addCorner(panel, 26)
		addStroke(panel, Color3.fromRGB(30, 27, 58), 4.5, 0)
		attachResponsiveScale(panel, 820, 650, 0.54)

		-- Vibrant Magenta-Gold Arcade Header!
		local hdr = Instance.new("Frame")
		hdr.Size = UDim2.new(1, 0, 0, 74)
		hdr.BackgroundColor3 = Color3.fromRGB(142, 42, 226)
		hdr.BorderSizePixel = 0
		hdr.ZIndex = 38
		hdr.Parent = panel
		addGradient(hdr, Color3.fromRGB(255, 86, 175), Color3.fromRGB(112, 42, 226), 15)

		local hdrDiv = Instance.new("Frame")
		hdrDiv.AnchorPoint = Vector2.new(0, 1)
		hdrDiv.Position = UDim2.fromScale(0, 1)
		hdrDiv.Size = UDim2.new(1, 0, 0, 4)
		hdrDiv.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		hdrDiv.BorderSizePixel = 0
		hdrDiv.ZIndex = 39
		hdrDiv.Parent = hdr

		local titleLbl = Instance.new("TextLabel")
		titleLbl.BackgroundTransparency = 1
		titleLbl.Position = UDim2.fromOffset(22, 10)
		titleLbl.Size = UDim2.new(0.62, 0, 0, 32)
		titleLbl.Font = Enum.Font.GothamBlack
		titleLbl.Text = "🎰 GACHA SULTAN & ROBUX SPIN"
		titleLbl.TextColor3 = Color3.fromRGB(255, 242, 145)
		titleLbl.TextSize = 21
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		titleLbl.TextStrokeTransparency = 0
		titleLbl.ZIndex = 39
		titleLbl.Parent = hdr

		local subLbl = Instance.new("TextLabel")
		subLbl.BackgroundTransparency = 1
		subLbl.Position = UDim2.fromOffset(22, 42)
		subLbl.Size = UDim2.new(0.68, 0, 0, 22)
		subLbl.Font = Enum.Font.GothamBold
		subLbl.Text = "Menangkan 🌈 RAINBOW Dewa Kasur (x20 Power!) & +35.000 Coins!"
		subLbl.TextColor3 = Color3.fromRGB(248, 242, 255)
		subLbl.TextSize = 12
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.ZIndex = 39
		subLbl.Parent = hdr

		local closeBtn = Instance.new("TextButton")
		closeBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeBtn.Position = UDim2.new(1, -16, 0.5, 0)
		closeBtn.Size = UDim2.fromOffset(44, 44)
		closeBtn.BackgroundColor3 = Color3.fromRGB(255, 76, 86)
		closeBtn.Font = Enum.Font.GothamBlack
		closeBtn.Text = "X"
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		closeBtn.TextSize = 20
		closeBtn.ZIndex = 40
		closeBtn.Parent = hdr
		addCorner(closeBtn, 14)
		addStroke(closeBtn, Color3.fromRGB(30, 27, 58), 3, 0)
		closeBtn.Activated:Connect(function()
			if not isSpinning then
				playUiClick()
				overlay.Visible = false
			end
		end)

		-- Pity Bar + Live Ticket / Coin Counter Row!
		local infoRow = Instance.new("Frame")
		infoRow.Position = UDim2.fromOffset(22, 84)
		infoRow.Size = UDim2.new(1, -44, 0, 34)
		infoRow.BackgroundTransparency = 1
		infoRow.ZIndex = 38
		infoRow.Parent = panel

		local pityBg = Instance.new("Frame")
		pityBg.Size = UDim2.new(0.64, -8, 1, 0)
		pityBg.BackgroundColor3 = Color3.fromRGB(26, 22, 52)
		pityBg.ClipsDescendants = true
		pityBg.ZIndex = 38
		pityBg.Parent = infoRow
		addCorner(pityBg, 12)
		addStroke(pityBg, Color3.fromRGB(255, 196, 52), 2.5, 0)

		local pityFill = Instance.new("Frame")
		pityFill.Size = UDim2.fromScale(0, 1)
		pityFill.BackgroundColor3 = Color3.fromRGB(255, 168, 42)
		pityFill.BorderSizePixel = 0
		pityFill.ZIndex = 39
		pityFill.Parent = pityBg
		addGradient(pityFill, Color3.fromRGB(255, 218, 62), Color3.fromRGB(255, 92, 52), 0)

		local pityLbl = Instance.new("TextLabel")
		pityLbl.BackgroundTransparency = 1
		pityLbl.Size = UDim2.fromScale(1, 1)
		pityLbl.Font = Enum.Font.GothamBlack
		pityLbl.Text = "🔥 PITY: 0 / 10 — DIJAMIN LEGENDARY / MYTHIC!"
		pityLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		pityLbl.TextSize = 12
		pityLbl.TextStrokeColor3 = Color3.fromRGB(20, 14, 42)
		pityLbl.TextStrokeTransparency = 0.2
		pityLbl.ZIndex = 40
		pityLbl.Parent = pityBg

		local ticketPill = Instance.new("TextLabel")
		ticketPill.Position = UDim2.new(0.64, 4, 0, 0)
		ticketPill.Size = UDim2.new(0.36, -4, 1, 0)
		ticketPill.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		ticketPill.Font = Enum.Font.GothamBlack
		ticketPill.Text = "🎟️ Tiket: 1  |  💰 0"
		ticketPill.TextColor3 = Color3.fromRGB(255, 224, 92)
		ticketPill.TextSize = 12
		ticketPill.ZIndex = 39
		ticketPill.Parent = infoRow
		addCorner(ticketPill, 12)
		addStroke(ticketPill, Color3.fromRGB(95, 235, 255), 2.2, 0)

		-- HORIZONTAL CSGO-STYLE ROULETTE REEL VIEWPORT!
		local reelViewport = Instance.new("Frame")
		reelViewport.Position = UDim2.fromOffset(22, 128)
		reelViewport.Size = UDim2.new(1, -44, 0, 134)
		reelViewport.BackgroundColor3 = Color3.fromRGB(20, 16, 42)
		reelViewport.ClipsDescendants = true
		reelViewport.ZIndex = 38
		reelViewport.Parent = panel
		addCorner(reelViewport, 18)
		addStroke(reelViewport, Color3.fromRGB(255, 198, 52), 3.5, 0)

		local reelStrip = Instance.new("Frame")
		reelStrip.Name = "ReelStrip"
		reelStrip.Position = UDim2.fromOffset(0, 10)
		reelStrip.Size = UDim2.new(0, 5000, 1, -20)
		reelStrip.BackgroundTransparency = 1
		reelStrip.ZIndex = 39
		reelStrip.Parent = reelViewport

		-- Golden Center Pointer Needle!
		local needle = Instance.new("Frame")
		needle.AnchorPoint = Vector2.new(0.5, 0)
		needle.Position = UDim2.new(0.5, 0, 0, 0)
		needle.Size = UDim2.new(0, 5, 1, 0)
		needle.BackgroundColor3 = Color3.fromRGB(255, 224, 62)
		needle.BorderSizePixel = 0
		needle.ZIndex = 44
		needle.Parent = reelViewport

		local topArrow = Instance.new("TextLabel")
		topArrow.AnchorPoint = Vector2.new(0.5, 0)
		topArrow.Position = UDim2.new(0.5, 0, 0, -2)
		topArrow.Size = UDim2.fromOffset(28, 22)
		topArrow.BackgroundTransparency = 1
		topArrow.Font = Enum.Font.GothamBlack
		topArrow.Text = "▼"
		topArrow.TextColor3 = Color3.fromRGB(255, 224, 62)
		topArrow.TextSize = 20
		topArrow.TextStrokeColor3 = Color3.fromRGB(20, 14, 38)
		topArrow.TextStrokeTransparency = 0
		topArrow.ZIndex = 45
		topArrow.Parent = reelViewport

		-- Result / Feedback Banner right under the roulette reel!
		local resultBanner = Instance.new("TextLabel")
		resultBanner.Position = UDim2.fromOffset(22, 270)
		resultBanner.Size = UDim2.new(1, -44, 0, 34)
		resultBanner.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		resultBanner.Font = Enum.Font.GothamBlack
		resultBanner.Text = "✨ Pilih paket spin di bawah — Robux Spin punya 2x–5x LUCK BOOST!"
		resultBanner.TextColor3 = Color3.fromRGB(255, 230, 115)
		resultBanner.TextSize = 13
		resultBanner.TextScaled = true
		resultBanner.ZIndex = 39
		resultBanner.Parent = panel
		addCorner(resultBanner, 12)
		addStroke(resultBanner, Color3.fromRGB(165, 102, 255), 2, 0)

		-- SPIN BUTTONS GRID: Row 1 (F2P Free & Coins) + Row 2 (3 ROBUX PACKAGES!)
		local freeBtn: TextButton
		local freeSubLbl: TextLabel
		local function makeSpinBtn(parent: Instance, pos: UDim2, size: UDim2, cTop: Color3, cBot: Color3, title: string, sub: string, pkgId: string): (TextButton, TextLabel)
			local b = Instance.new("TextButton")
			b.Position = pos
			b.Size = size
			b.BackgroundColor3 = cTop
			b.AutoButtonColor = false
			b.Text = ""
			b.ZIndex = 39
			b.Parent = parent
			addCorner(b, 16)
			addStroke(b, Color3.fromRGB(30, 27, 58), 3, 0)
			addGradient(b, cTop, cBot, 90)
			addToyShadow(b, 16, 4)

			local tl = Instance.new("TextLabel")
			tl.BackgroundTransparency = 1
			tl.Position = UDim2.fromOffset(6, 7)
			tl.Size = UDim2.new(1, -12, 0, 22)
			tl.Font = Enum.Font.GothamBlack
			tl.Text = title
			tl.TextColor3 = Color3.fromRGB(255, 255, 255)
			tl.TextSize = 15
			tl.TextScaled = true
			tl.TextStrokeColor3 = Color3.fromRGB(25, 18, 46)
			tl.TextStrokeTransparency = 0.1
			tl.ZIndex = 40
			tl.Parent = b

			local sl = Instance.new("TextLabel")
			sl.BackgroundTransparency = 1
			sl.Position = UDim2.fromOffset(6, 31)
			sl.Size = UDim2.new(1, -12, 0, 18)
			sl.Font = Enum.Font.GothamBold
			sl.Text = sub
			sl.TextColor3 = Color3.fromRGB(255, 248, 210)
			sl.TextSize = 11
			sl.TextScaled = true
			sl.ZIndex = 40
			sl.Parent = b

			b.Activated:Connect(function()
				if isSpinning then
					return
				end
				playUiClick()
				if gachaSpinCb then
					gachaSpinCb(pkgId)
				end
			end)
			return b, sl
		end

		local row1 = Instance.new("Frame")
		row1.Position = UDim2.fromOffset(22, 314)
		row1.Size = UDim2.new(1, -44, 0, 56)
		row1.BackgroundTransparency = 1
		row1.ZIndex = 38
		row1.Parent = panel

		freeBtn, freeSubLbl = makeSpinBtn(row1, UDim2.fromScale(0, 0), UDim2.new(0.5, -6, 1, 0), Color3.fromRGB(72, 228, 128), Color3.fromRGB(34, 174, 86), "🎟️ SPIN GRATIS!", "1x Tiap 5 Menit", "Free")
		makeSpinBtn(row1, UDim2.new(0.5, 6, 0, 0), UDim2.new(0.5, -6, 1, 0), Color3.fromRGB(82, 184, 255), Color3.fromRGB(42, 118, 232), "💰 1x SPIN KOIN", "1.500 Coins", "Coins1x")

		local row2 = Instance.new("Frame")
		row2.Position = UDim2.fromOffset(22, 380)
		row2.Size = UDim2.new(1, -44, 0, 62)
		row2.BackgroundTransparency = 1
		row2.ZIndex = 38
		row2.Parent = panel

		makeSpinBtn(row2, UDim2.fromScale(0, 0), UDim2.new(0.32, -4, 1, 0), Color3.fromRGB(165, 92, 255), Color3.fromRGB(108, 42, 218), "💎 1x ROBUX", "R$ 29 • 2x LUCK", "Robux1x")
		makeSpinBtn(row2, UDim2.new(0.32, 4, 0, 0), UDim2.new(0.32, -4, 1, 0), Color3.fromRGB(255, 112, 68), Color3.fromRGB(224, 48, 86), "🔥 3x ROBUX", "R$ 79 • 3x LUCK", "Robux3x")
		makeSpinBtn(row2, UDim2.new(0.64, 8, 0, 0), UDim2.new(0.36, -8, 1, 0), Color3.fromRGB(255, 206, 52), Color3.fromRGB(245, 120, 24), "👑 10x SULTAN!", "R$ 249 • DIJAMIN LEGEND+!", "Robux10x")

		-- Bottom Drop-Rate Preview Strip (All 8 Rewards!)
		local oddsTitle = Instance.new("TextLabel")
		oddsTitle.BackgroundTransparency = 1
		oddsTitle.Position = UDim2.fromOffset(22, 450)
		oddsTitle.Size = UDim2.new(1, -44, 0, 18)
		oddsTitle.Font = Enum.Font.GothamBlack
		oddsTitle.Text = "📋 DAFTAR HADIAH & DROP RATE:"
		oddsTitle.TextColor3 = Color3.fromRGB(48, 42, 82)
		oddsTitle.TextSize = 11
		oddsTitle.TextXAlignment = Enum.TextXAlignment.Left
		oddsTitle.ZIndex = 38
		oddsTitle.Parent = panel

		local oddsRow = Instance.new("Frame")
		oddsRow.Position = UDim2.fromOffset(22, 470)
		oddsRow.Size = UDim2.new(1, -44, 0, 74)
		oddsRow.BackgroundTransparency = 1
		oddsRow.ZIndex = 38
		oddsRow.Parent = panel

		local oLayout = Instance.new("UIListLayout")
		oLayout.FillDirection = Enum.FillDirection.Horizontal
		oLayout.Padding = UDim.new(0, 6)
		oLayout.Parent = oddsRow

		local totalW = 0
		for _, rw in ipairs(BounceConfig.GACHA_REWARDS) do
			totalW += rw.Weight
		end
		for _, rw in ipairs(BounceConfig.GACHA_REWARDS) do
			local card = Instance.new("Frame")
			card.Size = UDim2.new(1 / #BounceConfig.GACHA_REWARDS, -5, 1, 0)
			card.BackgroundColor3 = Color3.fromRGB(28, 24, 54)
			card.ZIndex = 39
			card.Parent = oddsRow
			addCorner(card, 12)
			addStroke(card, rw.Color, 2.2, 0)

			local ic = Instance.new("TextLabel")
			ic.BackgroundTransparency = 1
			ic.Position = UDim2.fromOffset(0, 4)
			ic.Size = UDim2.new(1, 0, 0, 26)
			ic.Font = Enum.Font.GothamBlack
			ic.Text = rw.Icon
			ic.TextSize = 20
			ic.ZIndex = 40
			ic.Parent = card

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(3, 30)
			nm.Size = UDim2.new(1, -6, 0, 24)
			nm.Font = Enum.Font.GothamBold
			nm.Text = rw.Name
			nm.TextColor3 = Color3.fromRGB(245, 245, 255)
			nm.TextSize = 9
			nm.TextWrapped = true
			nm.ZIndex = 40
			nm.Parent = card

			local pct = Instance.new("TextLabel")
			pct.BackgroundTransparency = 1
			pct.Position = UDim2.fromOffset(2, 54)
			pct.Size = UDim2.new(1, -4, 0, 16)
			pct.Font = Enum.Font.GothamBlack
			local rawPct = (rw.Weight / math.max(totalW, 1)) * 100
			pct.Text = if rawPct < 1
				then string.format("%.2f%%", rawPct)
				elseif rawPct < 10 then string.format("%.1f%%", rawPct)
				else string.format("%.0f%%", rawPct)
			pct.TextColor3 = rw.Color
			pct.TextSize = 10
			pct.ZIndex = 40
			pct.Parent = card
		end

		local function getRewardById(id: string): BounceConfig.GachaRewardDef
			for _, rw in ipairs(BounceConfig.GACHA_REWARDS) do
				if rw.Id == id then
					return rw
				end
			end
			return BounceConfig.GACHA_REWARDS[1]
		end

		local CARD_W = 106
		local CARD_GAP = 8
		local STEP_W = CARD_W + CARD_GAP

		local function populateReel(winnerId: string?): number
			for _, c in ipairs(reelStrip:GetChildren()) do
				c:Destroy()
			end
			local winIdx = 30
			local totalCards = 36
			local rws = BounceConfig.GACHA_REWARDS
			for i = 1, totalCards do
				local rw = if winnerId and i == winIdx then getRewardById(winnerId) else rws[((i * 3 + math.random(1, #rws)) % #rws) + 1]
				-- Tease a Mythic/Secret card right next to the winner for max suspense!
				if winnerId and (i == winIdx - 1 or i == winIdx + 1) and math.random() < 0.55 then
					rw = rws[if math.random() < 0.5 then #rws else (#rws - 1)]
				end

				local tile = Instance.new("Frame")
				tile.Position = UDim2.fromOffset((i - 1) * STEP_W, 0)
				tile.Size = UDim2.new(0, CARD_W, 1, 0)
				tile.BackgroundColor3 = Color3.fromRGB(34, 28, 66)
				tile.ZIndex = 40
				tile.Parent = reelStrip
				addCorner(tile, 14)
				addStroke(tile, rw.Color, 2.8, 0)

				local topBar = Instance.new("Frame")
				topBar.Size = UDim2.new(1, 0, 0, 20)
				topBar.BackgroundColor3 = rw.Color
				topBar.BorderSizePixel = 0
				topBar.ZIndex = 41
				topBar.Parent = tile
				addCorner(topBar, 12)

				local rarLbl = Instance.new("TextLabel")
				rarLbl.BackgroundTransparency = 1
				rarLbl.Size = UDim2.fromScale(1, 1)
				rarLbl.Font = Enum.Font.GothamBlack
				rarLbl.Text = rw.Rarity
				rarLbl.TextColor3 = Color3.fromRGB(20, 16, 40)
				rarLbl.TextSize = 10
				rarLbl.ZIndex = 42
				rarLbl.Parent = topBar

				local ic = Instance.new("TextLabel")
				ic.BackgroundTransparency = 1
				ic.Position = UDim2.fromOffset(0, 24)
				ic.Size = UDim2.new(1, 0, 0, 42)
				ic.Font = Enum.Font.GothamBlack
				ic.Text = rw.Icon
				ic.TextSize = 34
				ic.ZIndex = 41
				ic.Parent = tile

				local nm = Instance.new("TextLabel")
				nm.BackgroundTransparency = 1
				nm.Position = UDim2.fromOffset(4, 68)
				nm.Size = UDim2.new(1, -8, 0, 40)
				nm.Font = Enum.Font.GothamBlack
				nm.Text = rw.Name
				nm.TextColor3 = Color3.fromRGB(255, 255, 255)
				nm.TextSize = 11
				nm.TextWrapped = true
				nm.ZIndex = 41
				nm.Parent = tile
			end
			reelStrip.Position = UDim2.fromOffset(0, 10)
			return winIdx
		end

		populateReel(nil)

		local function refreshFreeBtnTimer(): ()
			local now = os.time()
			local isReady = (gachaTickets > 0) or (now >= gachaFreeNext)
			if gachaDot then
				gachaDot.Visible = isReady
			end
			if gachaTickets > 0 then
				freeSubLbl.Text = string.format("Pakai Tiket Gratis (%dx)", gachaTickets)
				freeBtn.BackgroundTransparency = 0
			elseif now >= gachaFreeNext then
				freeSubLbl.Text = "SIAP DIPUTAR SEKARANG!"
				freeBtn.BackgroundTransparency = 0
			else
				local rem = math.max(1, gachaFreeNext - now)
				freeSubLbl.Text = string.format("Cooldown %dm %02ds • Atau R$29!", math.floor(rem / 60), rem % 60)
				freeBtn.BackgroundTransparency = 0.25
			end
			local pMax = BounceConfig.GACHA_PITY_MAX
			pityFill.Size = UDim2.fromScale(math.clamp(gachaPity / pMax, 0, 1), 1)
			pityLbl.Text = if gachaPity >= pMax - 1
				then string.format("🔥 PITY PENUH (%d/%d) — SPIN BERIKUTNYA DIJAMIN LEGEND+!", gachaPity, pMax)
				else string.format("🔥 PITY: %d / %d — DIJAMIN LEGENDARY / MYTHIC!", gachaPity, pMax)
			ticketPill.Text = string.format("🎟️ Tiket: %d  |  💰 %s", gachaTickets, formatNumber(gachaCoins))
		end

		task.spawn(function()
			while screenGui.Parent ~= nil do
				task.wait(1)
				refreshFreeBtnTimer()
			end
		end)

		function handle:OpenGachaModal()
			if draftOverlay.Visible or gameOverOverlay.Visible then
				return
			end
			playUiClick()
			shopOverlay.Visible = false
			if extrasOverlay then
				extrasOverlay.Visible = false
			end
			refreshFreeBtnTimer()
			panel.Size = UDim2.fromOffset(600, 480)
			overlay.Visible = true
			TweenService:Create(panel, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(690, 560),
			}):Play()
		end

		function handle:UpdateGachaState(coins: number, pity: number, tickets: number, freeNextTime: number)
			gachaCoins = if type(coins) == "number" then coins else 0
			gachaPity = if type(pity) == "number" then pity else 0
			gachaTickets = if type(tickets) == "number" then tickets else 0
			gachaFreeNext = if type(freeNextTime) == "number" then freeNextTime else 0
			refreshFreeBtnTimer()
		end

		function handle:OnGachaSpin(callback: (pkgId: string) -> ())
			gachaSpinCb = callback
		end

		function handle:SetGachaFeedback(text: string, isError: boolean)
			resultBanner.Text = text
			resultBanner.TextColor3 = if isError then Color3.fromRGB(255, 115, 120) else Color3.fromRGB(130, 255, 175)
		end

		function handle:PlayGachaResults(rewardIds: { string }, statusMsg: string)
			if #rewardIds == 0 then
				return
			end
			if not overlay.Visible then
				handle:OpenGachaModal()
			end
			isSpinning = true

			-- Pick the BEST rarity reward from multi-spin (3x / 10x) as the hero roulette stop!
			local rankMap: { [string]: number } = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHIC = 5, SECRET = 6 }
			local heroId = rewardIds[1]
			local bestRank = 0
			for _, rid in ipairs(rewardIds) do
				local rDef = getRewardById(rid)
				local rk = rankMap[rDef.Rarity] or 1
				if rk >= bestRank then
					bestRank = rk
					heroId = rid
				end
			end
			local heroDef = getRewardById(heroId)
			local winIdx = populateReel(heroId)

			resultBanner.Text = "🎰 MEMUTAR ROULETTE GACHA..."
			resultBanner.TextColor3 = Color3.fromRGB(255, 224, 92)

			local viewW = math.max(reelViewport.AbsoluteSize.X, 646)
			local jitter = math.random(-22, 22)
			local targetX = -((winIdx - 1) * STEP_W + CARD_W * 0.5) + (viewW * 0.5) + jitter

			-- Smooth CSGO/Anime Quintic-Out deceleration with live rising tick sound!
			task.spawn(function()
				local dur = 3.1
				local elapsed = 0
				local lastPassedCard = 0
				while elapsed < dur do
					local dt = RunService.RenderStepped:Wait()
					elapsed = math.min(dur, elapsed + dt)
					local t = elapsed / dur
					local ease = 1 - ((1 - t) ^ 4)
					local curX = targetX * ease
					reelStrip.Position = UDim2.fromOffset(math.floor(curX), 10)

					local passed = math.floor(math.abs(curX) / STEP_W)
					if passed > lastPassedCard then
						lastPassedCard = passed
						playUiClick()
					end
				end

				reelStrip.Position = UDim2.fromOffset(math.floor(targetX), 10)
				if bestRank >= 4 then
					handle:FlashScreen(heroDef.Color)
				end
				if #rewardIds > 1 then
					local icons: { string } = {}
					for _, rid in ipairs(rewardIds) do
						table.insert(icons, getRewardById(rid).Icon)
					end
					resultBanner.Text = string.format("🎉 %dx HASIL: %s | TERBAIK: %s %s (%s)!", #rewardIds, table.concat(icons, ""), heroDef.Icon, heroDef.Name, heroDef.Rarity)
				else
					resultBanner.Text = string.format("🎉 JACKPOT! Dapat %s %s (%s)! (%s)", heroDef.Icon, heroDef.Name, heroDef.Rarity, statusMsg)
				end
				resultBanner.TextColor3 = heroDef.Color
				isSpinning = false
				refreshFreeBtnTimer()
			end)
		end
	end)() -- end Gacha Sultan closure

	-- =========================================================================
	-- 15. ⏱️ PLAYTIME REWARDS (LIVE COUNTDOWN DOCK BUTTON + 3x3 GIFT GRID MODAL!)
	-- =========================================================================
	;(function()
		local claimPlaytimeCb: ((rewardId: string) -> ())? = nil
		local ptElapsedBase = 0
		local ptSyncedClock = os.clock()
		local ptClaimed: { [string]: boolean } = {}

		local function getLiveElapsed(): number
			return ptElapsedBase + math.max(0, os.clock() - ptSyncedClock)
		end

		local function fmtClock(sec: number): string
			local s = math.max(0, math.ceil(sec))
			return string.format("%02d:%02d", math.floor(s / 60), s % 60)
		end

		-- Vibrant Golden-Amber Right-Side Dock Button with Live Countdown & Red Badge!
		local ptBtn = Instance.new("TextButton")
		ptBtn.Name = "BtnPlaytimeRewards"
		ptBtn.Size = UDim2.fromOffset(186, 54)
		ptBtn.BackgroundColor3 = Color3.fromRGB(255, 174, 42)
		ptBtn.AutoButtonColor = false
		ptBtn.Text = ""
		ptBtn.LayoutOrder = -1
		ptBtn.ZIndex = 20
		if quickDock then
			ptBtn.Parent = quickDock
		end
		addCorner(ptBtn, 18)
		addStroke(ptBtn, Color3.fromRGB(30, 27, 58), 3.5, 0)
		local ptBtnGrad = addGradient(ptBtn, Color3.fromRGB(255, 206, 68), Color3.fromRGB(245, 128, 36), 90)
		addToyShadow(ptBtn, 18, 4)

		local ptBadge = Instance.new("Frame")
		ptBadge.AnchorPoint = Vector2.new(0, 0.5)
		ptBadge.Position = UDim2.new(0, 8, 0.5, 0)
		ptBadge.Size = UDim2.fromOffset(38, 38)
		ptBadge.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
		ptBadge.ZIndex = 21
		ptBadge.Parent = ptBtn
		addCorner(ptBadge, 12)
		addStroke(ptBadge, Color3.fromRGB(30, 27, 58), 2.5, 0)

		local ptIconLbl = Instance.new("TextLabel")
		ptIconLbl.BackgroundTransparency = 1
		ptIconLbl.Size = UDim2.fromScale(1, 1)
		ptIconLbl.Font = Enum.Font.GothamBlack
		ptIconLbl.Text = "⏱️"
		ptIconLbl.TextSize = 22
		ptIconLbl.ZIndex = 22
		ptIconLbl.Parent = ptBadge

		local ptDockLbl = Instance.new("TextLabel")
		ptDockLbl.BackgroundTransparency = 1
		ptDockLbl.Position = UDim2.fromOffset(52, 0)
		ptDockLbl.Size = UDim2.new(1, -58, 1, 0)
		ptDockLbl.Font = Enum.Font.GothamBlack
		ptDockLbl.Text = "HADIAH 01:00"
		ptDockLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		ptDockLbl.TextSize = 14
		ptDockLbl.TextXAlignment = Enum.TextXAlignment.Left
		ptDockLbl.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		ptDockLbl.TextStrokeTransparency = 0
		ptDockLbl.ZIndex = 21
		ptDockLbl.Parent = ptBtn

		local ptDot = Instance.new("Frame")
		ptDot.AnchorPoint = Vector2.new(1, 0)
		ptDot.Position = UDim2.new(1, 4, 0, -5)
		ptDot.Size = UDim2.fromOffset(20, 20)
		ptDot.BackgroundColor3 = Color3.fromRGB(255, 52, 72)
		ptDot.Visible = false
		ptDot.ZIndex = 22
		ptDot.Parent = ptBtn
		addCorner(ptDot, 10)
		addStroke(ptDot, Color3.fromRGB(255, 255, 255), 2.5, 0)

		ptBtn.MouseEnter:Connect(function()
			TweenService:Create(ptBtn, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(198, 58) }):Play()
		end)
		ptBtn.MouseLeave:Connect(function()
			TweenService:Create(ptBtn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(186, 54) }):Play()
		end)

		-- 3x3 Playtime Gift Grid Modal!
		local ptOverlay = Instance.new("Frame")
		ptOverlay.Name = "PlaytimeRewardsOverlay"
		ptOverlay.Size = UDim2.fromScale(1, 1)
		ptOverlay.BackgroundColor3 = Color3.fromRGB(12, 10, 28)
		ptOverlay.BackgroundTransparency = 0.28
		ptOverlay.Visible = false
		ptOverlay.Active = true
		ptOverlay.ZIndex = 34
		ptOverlay.Parent = screenGui

		local ptPanel = Instance.new("Frame")
		ptPanel.AnchorPoint = Vector2.new(0.5, 0.5)
		ptPanel.Position = UDim2.fromScale(0.5, 0.5)
		ptPanel.Size = UDim2.fromOffset(650, 560)
		ptPanel.BackgroundColor3 = Color3.fromRGB(255, 246, 230)
		ptPanel.ZIndex = 35
		ptPanel.Parent = ptOverlay
		addCorner(ptPanel, 28)
		addStroke(ptPanel, Color3.fromRGB(30, 27, 58), 4.5, 0)
		attachResponsiveScale(ptPanel, 760, 620, 0.65)

		local ptHeader = Instance.new("Frame")
		ptHeader.Size = UDim2.new(1, 0, 0, 68)
		ptHeader.BackgroundColor3 = Color3.fromRGB(255, 168, 38)
		ptHeader.BorderSizePixel = 0
		ptHeader.ZIndex = 36
		ptHeader.Parent = ptPanel
		addCorner(ptHeader, 24)
		addGradient(ptHeader, Color3.fromRGB(255, 204, 62), Color3.fromRGB(245, 128, 36), 90)

		local ptHeaderTitle = Instance.new("TextLabel")
		ptHeaderTitle.BackgroundTransparency = 1
		ptHeaderTitle.Position = UDim2.fromOffset(22, 6)
		ptHeaderTitle.Size = UDim2.new(1, -96, 0, 34)
		ptHeaderTitle.Font = Enum.Font.GothamBlack
		ptHeaderTitle.Text = "⏱️ HADIAH PLAYTIME!"
		ptHeaderTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
		ptHeaderTitle.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		ptHeaderTitle.TextStrokeTransparency = 0
		ptHeaderTitle.TextSize = 24
		ptHeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
		ptHeaderTitle.ZIndex = 37
		ptHeaderTitle.Parent = ptHeader

		local ptHeaderSub = Instance.new("TextLabel")
		ptHeaderSub.BackgroundTransparency = 1
		ptHeaderSub.Position = UDim2.fromOffset(22, 38)
		ptHeaderSub.Size = UDim2.new(1, -96, 0, 22)
		ptHeaderSub.Font = Enum.Font.GothamBold
		ptHeaderSub.Text = "Main terus tanpa keluar — 60 Menit dapat TELUR MYTHIC GRATIS!"
		ptHeaderSub.TextColor3 = Color3.fromRGB(48, 30, 12)
		ptHeaderSub.TextSize = 13
		ptHeaderSub.TextXAlignment = Enum.TextXAlignment.Left
		ptHeaderSub.ZIndex = 37
		ptHeaderSub.Parent = ptHeader

		local ptClose = Instance.new("TextButton")
		ptClose.AnchorPoint = Vector2.new(1, 0.5)
		ptClose.Position = UDim2.new(1, -16, 0.5, 0)
		ptClose.Size = UDim2.fromOffset(44, 44)
		ptClose.BackgroundColor3 = Color3.fromRGB(255, 82, 86)
		ptClose.Font = Enum.Font.GothamBlack
		ptClose.Text = "X"
		ptClose.TextColor3 = Color3.fromRGB(255, 255, 255)
		ptClose.TextSize = 20
		ptClose.ZIndex = 38
		ptClose.Parent = ptHeader
		addCorner(ptClose, 14)
		addStroke(ptClose, Color3.fromRGB(30, 27, 58), 3, 0)
		ptClose.Activated:Connect(function()
			playUiClick()
			ptOverlay.Visible = false
		end)

		local ptGridHost = Instance.new("Frame")
		ptGridHost.BackgroundTransparency = 1
		ptGridHost.Position = UDim2.fromOffset(20, 82)
		ptGridHost.Size = UDim2.new(1, -40, 1, -150)
		ptGridHost.ZIndex = 36
		ptGridHost.Parent = ptPanel

		local ptGrid = Instance.new("UIGridLayout")
		ptGrid.CellSize = UDim2.fromOffset(192, 126)
		ptGrid.CellPadding = UDim2.fromOffset(14, 12)
		ptGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
		ptGrid.SortOrder = Enum.SortOrder.LayoutOrder
		ptGrid.Parent = ptGridHost

		type TileRefs = {
			Def: BounceConfig.PlaytimeRewardDef,
			Card: Frame,
			Stroke: UIStroke,
			StatusBtn: TextButton,
		}
		local ptTiles: { TileRefs } = {}

		for _, rDef in ipairs(BounceConfig.PLAYTIME_REWARDS) do
			local card = Instance.new("Frame")
			card.LayoutOrder = rDef.Order
			card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			card.ZIndex = 37
			card.Parent = ptGridHost
			addCorner(card, 18)
			local cStroke = addStroke(card, rDef.Color, 3, 0)

			local timeTag = Instance.new("TextLabel")
			timeTag.AnchorPoint = Vector2.new(1, 0)
			timeTag.Position = UDim2.new(1, -8, 0, 6)
			timeTag.Size = UDim2.fromOffset(66, 20)
			timeTag.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
			timeTag.Font = Enum.Font.GothamBlack
			timeTag.Text = rDef.TimeLabel
			timeTag.TextColor3 = Color3.fromRGB(255, 232, 120)
			timeTag.TextSize = 10
			timeTag.ZIndex = 38
			timeTag.Parent = card
			addCorner(timeTag, 8)

			local ico = Instance.new("TextLabel")
			ico.BackgroundTransparency = 1
			ico.Position = UDim2.fromOffset(10, 6)
			ico.Size = UDim2.fromOffset(48, 48)
			ico.Font = Enum.Font.GothamBlack
			ico.Text = rDef.Icon
			ico.TextSize = 34
			ico.ZIndex = 38
			ico.Parent = card

			local ttl = Instance.new("TextLabel")
			ttl.BackgroundTransparency = 1
			ttl.Position = UDim2.fromOffset(10, 52)
			ttl.Size = UDim2.new(1, -20, 0, 24)
			ttl.Font = Enum.Font.GothamBlack
			ttl.Text = rDef.Title
			ttl.TextColor3 = Color3.fromRGB(30, 27, 58)
			ttl.TextSize = 14
			ttl.TextScaled = true
			ttl.ZIndex = 38
			ttl.Parent = card

			local sBtn = Instance.new("TextButton")
			sBtn.AnchorPoint = Vector2.new(0.5, 1)
			sBtn.Position = UDim2.new(0.5, 0, 1, -8)
			sBtn.Size = UDim2.new(1, -18, 0, 34)
			sBtn.BackgroundColor3 = Color3.fromRGB(165, 170, 192)
			sBtn.Font = Enum.Font.GothamBlack
			sBtn.Text = "⏱️ " .. fmtClock(rDef.RequiredSeconds)
			sBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			sBtn.TextSize = 13
			sBtn.ZIndex = 39
			sBtn.Parent = card
			addCorner(sBtn, 11)
			addStroke(sBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)

			sBtn.Activated:Connect(function()
				if not ptClaimed[rDef.Id] and getLiveElapsed() >= rDef.RequiredSeconds and claimPlaytimeCb then
					playUiClick()
					claimPlaytimeCb(rDef.Id)
				end
			end)

			table.insert(ptTiles, { Def = rDef, Card = card, Stroke = cStroke, StatusBtn = sBtn })
		end

		local ptFooter = Instance.new("TextLabel")
		ptFooter.BackgroundTransparency = 1
		ptFooter.AnchorPoint = Vector2.new(0.5, 1)
		ptFooter.Position = UDim2.new(0.5, 0, 1, -16)
		ptFooter.Size = UDim2.new(1, -40, 0, 34)
		ptFooter.Font = Enum.Font.GothamBlack
		ptFooter.Text = "⏱️ Waktu Bermain Sesi Ini: 00:00"
		ptFooter.TextColor3 = Color3.fromRGB(48, 42, 86)
		ptFooter.TextSize = 16
		ptFooter.ZIndex = 37
		ptFooter.Parent = ptPanel

		local function refreshPlaytimeVisuals(): ()
			local elapsed = getLiveElapsed()
			local readyCount = 0
			local nextRem: number? = nil

			for _, t in ipairs(ptTiles) do
				local claimed = ptClaimed[t.Def.Id] == true
				local rem = t.Def.RequiredSeconds - elapsed
				if claimed then
					t.StatusBtn.Text = "✔ DIKLAIM"
					t.StatusBtn.BackgroundColor3 = Color3.fromRGB(255, 198, 52)
					t.StatusBtn.TextColor3 = Color3.fromRGB(30, 27, 58)
					t.Card.BackgroundColor3 = Color3.fromRGB(255, 250, 232)
				elseif rem <= 0 then
					readyCount += 1
					t.StatusBtn.Text = "🎁 KLAIM!"
					t.StatusBtn.BackgroundColor3 = Color3.fromRGB(46, 212, 108)
					t.StatusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
					t.Card.BackgroundColor3 = Color3.fromRGB(238, 255, 244)
				else
					if nextRem == nil or rem < nextRem then
						nextRem = rem
					end
					t.StatusBtn.Text = "⏱️ " .. fmtClock(rem)
					t.StatusBtn.BackgroundColor3 = Color3.fromRGB(115, 122, 152)
					t.StatusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
					t.Card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				end
			end

			ptFooter.Text = string.format("⏱️ Waktu Bermain Sesi Ini: %s", fmtClock(elapsed))
			ptDot.Visible = readyCount > 0
			if readyCount > 0 then
				ptIconLbl.Text = "🎁"
				ptDockLbl.Text = string.format("KLAIM! (%d)", readyCount)
				ptBtnGrad.Color = ColorSequence.new(Color3.fromRGB(72, 238, 128), Color3.fromRGB(28, 178, 86))
			elseif nextRem ~= nil then
				ptIconLbl.Text = "⏱️"
				ptDockLbl.Text = "HADIAH " .. fmtClock(nextRem)
				ptBtnGrad.Color = ColorSequence.new(Color3.fromRGB(255, 206, 68), Color3.fromRGB(245, 128, 36))
			else
				ptIconLbl.Text = "👑"
				ptDockLbl.Text = "SEMUA ✔"
				ptBtnGrad.Color = ColorSequence.new(Color3.fromRGB(182, 118, 255), Color3.fromRGB(122, 62, 224))
			end
		end

		ptBtn.Activated:Connect(function()
			if draftOverlay.Visible or gameOverOverlay.Visible then
				return
			end
			playUiClick()
			shopOverlay.Visible = false
			if extrasOverlay then
				extrasOverlay.Visible = false
			end
			refreshPlaytimeVisuals()
			ptPanel.Size = UDim2.fromOffset(560, 480)
			ptOverlay.Visible = true
			TweenService:Create(ptPanel, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(650, 560),
			}):Play()
		end)

		UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
			if not gp and input.KeyCode == Enum.KeyCode.Escape and ptOverlay.Visible then
				ptOverlay.Visible = false
				playUiClick()
			end
		end)

		task.spawn(function()
			while screenGui.Parent ~= nil do
				refreshPlaytimeVisuals()
				task.wait(1)
			end
		end)

		function handle:UpdatePlaytimeState(elapsedSec: number, claimedMap: { [string]: boolean })
			ptElapsedBase = math.max(0, elapsedSec)
			ptSyncedClock = os.clock()
			ptClaimed = if type(claimedMap) == "table" then claimedMap else {}
			refreshPlaytimeVisuals()
		end

		function handle:OnClaimPlaytimeReward(callback: (rewardId: string) -> ())
			claimPlaytimeCb = callback
		end
	end)() -- end Playtime Rewards closure

	function handle:OnToggleMusic(callback: (enabled: boolean) -> ())
		musicToggleCb = callback
	end

	function handle:OnToggleSfx(callback: (enabled: boolean) -> ())
		sfxToggleCb = callback
	end

	function handle:OnUIClick(callback: () -> ())
		uiClickCb = callback
	end

	function handle:SetShopFeedback(text: string, isError: boolean)
		shopFeedback.Text = text
		shopFeedback.TextColor3 = if isError
			then Color3.fromRGB(255, 105, 110)
			else Color3.fromRGB(115, 255, 165)
	end

	-- 💔 DRAMATIC LOSE-LIFE HEART BREAK ANIMATION (Isolated Closure -> 0 Outer Locals!)
	;(function()
		local loseSerial = 0

		-- Red Edge Vignette Flash on Damage
		local dmgFlash = Instance.new("Frame")
		dmgFlash.Name = "LoseLifeRedFlash"
		dmgFlash.Size = UDim2.fromScale(1, 1)
		dmgFlash.BackgroundColor3 = Color3.fromRGB(255, 28, 48)
		dmgFlash.BackgroundTransparency = 1
		dmgFlash.ZIndex = 40
		dmgFlash.Parent = screenGui

		-- Giant Dramatic Breaking Heart Center Popup!
		local brokenHolder = Instance.new("Frame")
		brokenHolder.Name = "BrokenHeartPopup"
		brokenHolder.AnchorPoint = Vector2.new(0.5, 0.5)
		brokenHolder.Position = UDim2.fromScale(0.5, 0.42)
		brokenHolder.Size = UDim2.fromOffset(260, 150)
		brokenHolder.BackgroundTransparency = 1
		brokenHolder.Visible = false
		brokenHolder.ZIndex = 41
		brokenHolder.Parent = screenGui

		local heartEmoji = Instance.new("TextLabel")
		heartEmoji.BackgroundTransparency = 1
		heartEmoji.AnchorPoint = Vector2.new(0.5, 0.5)
		heartEmoji.Position = UDim2.fromScale(0.5, 0.36)
		heartEmoji.Size = UDim2.fromOffset(110, 110)
		heartEmoji.Font = Enum.Font.GothamBlack
		heartEmoji.Text = "💔"
		heartEmoji.TextSize = 86
		heartEmoji.ZIndex = 42
		heartEmoji.Parent = brokenHolder

		local heartSub = Instance.new("TextLabel")
		heartSub.BackgroundTransparency = 1
		heartSub.AnchorPoint = Vector2.new(0.5, 0)
		heartSub.Position = UDim2.new(0.5, 0, 0.72, 0)
		heartSub.Size = UDim2.new(1, 0, 0, 34)
		heartSub.Font = Enum.Font.GothamBlack
		heartSub.Text = "-1 NYAWA! (Sisa 2/3)"
		heartSub.TextColor3 = Color3.fromRGB(255, 92, 112)
		heartSub.TextStrokeColor3 = Color3.fromRGB(28, 12, 22)
		heartSub.TextStrokeTransparency = 0
		heartSub.TextSize = 22
		heartSub.ZIndex = 42
		heartSub.Parent = brokenHolder

		function handle:PlayLoseLifeAnimation(livesLeft: number, maxLives: number)
			loseSerial += 1
			local mine = loseSerial
			local rem = math.max(0, math.floor(livesLeft))
			local tot = math.max(1, math.floor(maxLives))

			-- 1) Red screen damage pulse
			dmgFlash.BackgroundTransparency = 0.52
			TweenService:Create(dmgFlash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			}):Play()

			-- 2) Shake & flash the top-left LivesPill + spawn a falling mini 💔 right off it!
			local origPos = livesPill.Position
			livesPill.BackgroundColor3 = Color3.fromRGB(220, 28, 48)
			TweenService:Create(livesPill, TweenInfo.new(0.45), {
				BackgroundColor3 = Color3.fromRGB(36, 18, 28),
			}):Play()
			task.spawn(function()
				for i = 1, 6 do
					local dx = (if i % 2 == 0 then 1 else -1) * (10 - i)
					livesPill.Position = origPos + UDim2.fromOffset(dx, 0)
					task.wait(0.035)
				end
				livesPill.Position = origPos
			end)

			local miniDrop = Instance.new("TextLabel")
			miniDrop.BackgroundTransparency = 1
			miniDrop.Position = UDim2.fromOffset(115, 0)
			miniDrop.Size = UDim2.fromOffset(38, 38)
			miniDrop.Font = Enum.Font.GothamBlack
			miniDrop.Text = "💔"
			miniDrop.TextSize = 28
			miniDrop.ZIndex = 43
			miniDrop.Parent = livesPill
			local dropTw = TweenService:Create(miniDrop, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromOffset(142, 68),
				Rotation = 35,
				TextTransparency = 1,
			})
			dropTw:Play()
			dropTw.Completed:Connect(function()
				if miniDrop.Parent then miniDrop:Destroy() end
			end)

			-- 3) Giant Center 💔 Crack, Tilt & Fall Animation!
			brokenHolder.Visible = true
			brokenHolder.Position = UDim2.fromScale(0.5, 0.40)
			heartEmoji.Text = "❤️"
			heartEmoji.TextSize = 54
			heartEmoji.Rotation = 0
			heartEmoji.TextTransparency = 0
			heartSub.TextTransparency = 0
			heartSub.Text = if rem > 0
				then string.format("💔 -1 NYAWA!  (Sisa %d / %d)", rem, tot)
				else "💔 NYAWA HABIS!!"

			-- Beat 1: Heart swells & snaps into 💔!
			TweenService:Create(heartEmoji, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				TextSize = 96,
				Rotation = -18,
			}):Play()
			task.delay(0.15, function()
				if loseSerial ~= mine then return end
				heartEmoji.Text = "💔"
				TweenService:Create(heartEmoji, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Rotation = 22,
					TextSize = 88,
				}):Play()
			end)
			-- Beat 2: Broken heart drops downward & fades out!
			task.delay(0.45, function()
				if loseSerial ~= mine then return end
				TweenService:Create(brokenHolder, TweenInfo.new(0.52, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromScale(0.5, 0.56),
				}):Play()
				TweenService:Create(heartEmoji, TweenInfo.new(0.52), { TextTransparency = 1, Rotation = 42 }):Play()
				local fadeTw = TweenService:Create(heartSub, TweenInfo.new(0.52), { TextTransparency = 1, TextStrokeTransparency = 1 })
				fadeTw:Play()
				fadeTw.Completed:Connect(function()
					if loseSerial == mine then
						brokenHolder.Visible = false
					end
				end)
			end)
		end
	end)()

	return handle
end

return BounceUI
