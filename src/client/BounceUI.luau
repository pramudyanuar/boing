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

export type ExtrasState = {
	Coins: number?,
	LoginStreak: number,
	CanClaimDailyLogin: boolean,
	MissionProgress: { [string]: number },
	MissionClaimed: { [string]: boolean },
	CareerStats: { [string]: number }?,
	CareerClaimed: { [string]: boolean }?,
	UnlockedEndings: { [string]: boolean },
	OwnedPets: { [string]: number }?,
	PetEvolves: { [string]: number }?,
	EquippedPet: string?,
	HasDoubleCoins: boolean,
	HasVIP: boolean,
}

export type BounceUIHandle = {
	ScreenGui: ScreenGui,
	UpdateAltitude: (self: BounceUIHandle, meters: number, bestMeters: number, zoneName: string, zoneColor: Color3) -> (),
	UpdateCombo: (self: BounceUIHandle, combo: number) -> (),
	UpdateXP: (self: BounceUIHandle, level: number, currentXP: number, requiredXP: number) -> (),
	UpdateResources: (self: BounceUIHandle, coins: number, score: number, shields: number, lives: number?, maxLives: number?) -> (),
	UpdateSkillSummary: (self: BounceUIHandle, jumpSkill: number, skillMult: number, bedName: string, shoeName: string, wingName: string, totalPower: number) -> (),
	SetGravityWarning: (self: BounceUIHandle, visible: boolean, capMeters: number?) -> (),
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
	OnEvolvePet: (self: BounceUIHandle, callback: (petId: string) -> ()) -> (),
	OpenPetsModal: (self: BounceUIHandle) -> (),
	ShowEggHatchReveal: (self: BounceUIHandle, petId: string, isDuplicate: boolean, msg: string) -> (),
	OnToggleMusic: (self: BounceUIHandle, callback: (enabled: boolean) -> ()) -> (),
	OnToggleSfx: (self: BounceUIHandle, callback: (enabled: boolean) -> ()) -> (),
	OnUIClick: (self: BounceUIHandle, callback: () -> ()) -> (),
	SetShopFeedback: (self: BounceUIHandle, text: string, isError: boolean) -> (),
}

local BounceUI = {}

local function formatNumber(n: number): string
	local rounded = math.floor(n + 0.5)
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

	-- Cartoon Toy Loadout & Skill Card (Warm Cream + Sky-Blue Header + Warm-Gold Footer!)
	local skillCard = Instance.new("Frame")
	skillCard.Name = "SkillSummaryCard"
	skillCard.Position = UDim2.fromOffset(0, 144)
	skillCard.Size = UDim2.fromOffset(262, 152)
	skillCard.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
	skillCard.ZIndex = 4
	skillCard.Parent = resourcePanel
	addCorner(skillCard, 18)
	addStroke(skillCard, Color3.fromRGB(30, 27, 58), 3.2, 0)
	addToyShadow(skillCard, 18, 5)

	local skillBanner = Instance.new("Frame")
	skillBanner.Size = UDim2.new(1, 0, 0, 36)
	skillBanner.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
	skillBanner.BorderSizePixel = 0
	skillBanner.ZIndex = 5
	skillBanner.Parent = skillCard
	addCorner(skillBanner, 16)
	addGradient(skillBanner, Color3.fromRGB(98, 188, 255), Color3.fromRGB(52, 134, 238), 90)

	local skillBannerFlat = Instance.new("Frame")
	skillBannerFlat.Position = UDim2.new(0, 0, 1, -12)
	skillBannerFlat.Size = UDim2.new(1, 0, 0, 12)
	skillBannerFlat.BackgroundColor3 = Color3.fromRGB(52, 134, 238)
	skillBannerFlat.BorderSizePixel = 0
	skillBannerFlat.ZIndex = 5
	skillBannerFlat.Parent = skillBanner

	local skillBannerLine = Instance.new("Frame")
	skillBannerLine.Position = UDim2.new(0, 0, 1, -3)
	skillBannerLine.Size = UDim2.new(1, 0, 0, 3)
	skillBannerLine.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
	skillBannerLine.BorderSizePixel = 0
	skillBannerLine.ZIndex = 6
	skillBannerLine.Parent = skillBanner

	local skillHeader = Instance.new("TextLabel")
	skillHeader.BackgroundTransparency = 1
	skillHeader.Position = UDim2.fromOffset(12, 0)
	skillHeader.Size = UDim2.new(1, -24, 1, -2)
	skillHeader.Font = Enum.Font.GothamBlack
	skillHeader.Text = "⚡ SKILL: 0 (x1.00)"
	skillHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
	skillHeader.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
	skillHeader.TextStrokeTransparency = 0.15
	skillHeader.TextSize = 15
	skillHeader.TextXAlignment = Enum.TextXAlignment.Left
	skillHeader.ZIndex = 6
	skillHeader.Parent = skillBanner

	local gearLines = Instance.new("TextLabel")
	gearLines.BackgroundTransparency = 1
	gearLines.Position = UDim2.fromOffset(14, 42)
	gearLines.Size = UDim2.new(1, -28, 0, 68)
	gearLines.Font = Enum.Font.GothamBold
	gearLines.Text = "🛏️ Kasur Kapuk\n👟 Sandal Jepit\n🪽 Tanpa Sayap"
	gearLines.TextColor3 = Color3.fromRGB(48, 42, 82)
	gearLines.TextSize = 13
	gearLines.LineHeight = 1.28
	gearLines.TextXAlignment = Enum.TextXAlignment.Left
	gearLines.TextYAlignment = Enum.TextYAlignment.Top
	gearLines.ZIndex = 5
	gearLines.Parent = skillCard

	local powerBadge = Instance.new("Frame")
	powerBadge.AnchorPoint = Vector2.new(0.5, 1)
	powerBadge.Position = UDim2.new(0.5, 0, 1, -9)
	powerBadge.Size = UDim2.new(1, -20, 0, 28)
	powerBadge.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	powerBadge.ZIndex = 5
	powerBadge.Parent = skillCard
	addCorner(powerBadge, 10)
	addStroke(powerBadge, Color3.fromRGB(30, 27, 58), 2.2, 0)

	local totalPowerLabel = Instance.new("TextLabel")
	totalPowerLabel.BackgroundTransparency = 1
	totalPowerLabel.Size = UDim2.fromScale(1, 1)
	totalPowerLabel.Font = Enum.Font.GothamBlack
	totalPowerLabel.Text = "🔥 TOTAL POWER: x1.00"
	totalPowerLabel.TextColor3 = Color3.fromRGB(30, 27, 58)
	totalPowerLabel.TextSize = 13
	totalPowerLabel.ZIndex = 6
	totalPowerLabel.Parent = powerBadge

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
	nextBedLabel.Text = "Next: 👟 Sepatu Olahraga"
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
	-- 11. GLOSSY CARTOON GAME OVER & FUNNY ENDING SUMMARY OVERLAY
	-- =========================================================================
	local gameOverOverlay = Instance.new("Frame")
	gameOverOverlay.Name = "GameOverOverlay"
	gameOverOverlay.Size = UDim2.fromScale(1, 1)
	gameOverOverlay.BackgroundColor3 = Color3.fromRGB(16, 14, 34)
	gameOverOverlay.BackgroundTransparency = 0.28
	gameOverOverlay.Visible = false
	gameOverOverlay.ZIndex = 30
	gameOverOverlay.Parent = screenGui

	local gameOverPanel = Instance.new("Frame")
	gameOverPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	gameOverPanel.Position = UDim2.fromScale(0.5, 0.52)
	gameOverPanel.Size = UDim2.fromOffset(480, 410)
	gameOverPanel.BackgroundColor3 = Color3.fromRGB(255, 245, 228) -- Warm Cream #FFF5E4
	gameOverPanel.ZIndex = 31
	gameOverPanel.Parent = gameOverOverlay
	addCorner(gameOverPanel, 24)
	addStroke(gameOverPanel, Color3.fromRGB(30, 27, 58), 4, 0) -- Deep Indigo #1E1B3A
	attachResponsiveScale(gameOverPanel, 820, 560, 0.62)

	-- Glossy Coral Red Header Banner
	local goHeader = Instance.new("Frame")
	goHeader.Size = UDim2.new(1, 0, 0, 88)
	goHeader.BackgroundColor3 = Color3.fromRGB(255, 87, 87)
	goHeader.BorderSizePixel = 0
	goHeader.ZIndex = 32
	goHeader.Parent = gameOverPanel
	addCorner(goHeader, 22)

	local goHeaderFlat = Instance.new("Frame")
	goHeaderFlat.AnchorPoint = Vector2.new(0, 1)
	goHeaderFlat.Position = UDim2.fromScale(0, 1)
	goHeaderFlat.Size = UDim2.new(1, 0, 0, 22)
	goHeaderFlat.BackgroundColor3 = Color3.fromRGB(255, 87, 87)
	goHeaderFlat.BorderSizePixel = 0
	goHeaderFlat.ZIndex = 32
	goHeaderFlat.Parent = goHeader

	local goDivider = Instance.new("Frame")
	goDivider.AnchorPoint = Vector2.new(0, 1)
	goDivider.Position = UDim2.fromScale(0, 1)
	goDivider.Size = UDim2.new(1, 0, 0, 4)
	goDivider.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
	goDivider.BorderSizePixel = 0
	goDivider.ZIndex = 33
	goDivider.Parent = goHeader

	local goTrophy = Instance.new("ImageLabel")
	goTrophy.BackgroundTransparency = 1
	goTrophy.AnchorPoint = Vector2.new(0.5, 0.5)
	goTrophy.Position = UDim2.new(0.5, 0, 0, -4)
	goTrophy.Size = UDim2.fromOffset(82, 82)
	goTrophy.Image = BounceConfig.UI_ASSETS.HudTrophy
	goTrophy.ScaleType = Enum.ScaleType.Fit
	goTrophy.ZIndex = 35
	goTrophy.Parent = gameOverPanel

	local goTag = Instance.new("TextLabel")
	goTag.BackgroundTransparency = 1
	goTag.Position = UDim2.fromOffset(0, 38)
	goTag.Size = UDim2.new(1, 0, 0, 38)
	goTag.Font = Enum.Font.GothamBlack
	goTag.Text = "GAME OVER"
	goTag.TextColor3 = Color3.fromRGB(255, 255, 255)
	goTag.TextSize = 26
	goTag.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
	goTag.TextStrokeTransparency = 0
	goTag.ZIndex = 34
	goTag.Parent = goHeader

	local goEndingTitle = Instance.new("TextLabel")
	goEndingTitle.BackgroundTransparency = 1
	goEndingTitle.Position = UDim2.fromOffset(20, 96)
	goEndingTitle.Size = UDim2.new(1, -40, 0, 36)
	goEndingTitle.Font = Enum.Font.GothamBlack
	goEndingTitle.Text = "Ending: Mager Tidur Lagi!"
	goEndingTitle.TextColor3 = Color3.fromRGB(30, 27, 58)
	goEndingTitle.TextSize = 21
	goEndingTitle.TextScaled = true
	goEndingTitle.ZIndex = 32
	goEndingTitle.Parent = gameOverPanel

	local goFlavor = Instance.new("TextLabel")
	goFlavor.BackgroundTransparency = 1
	goFlavor.Position = UDim2.fromOffset(26, 134)
	goFlavor.Size = UDim2.new(1, -52, 0, 34)
	goFlavor.Font = Enum.Font.GothamBold
	goFlavor.Text = "Baru mulai udah rebahan lagi..."
	goFlavor.TextColor3 = Color3.fromRGB(92, 86, 122)
	goFlavor.TextSize = 14
	goFlavor.TextWrapped = true
	goFlavor.ZIndex = 32
	goFlavor.Parent = gameOverPanel

	local statsBox = Instance.new("Frame")
	statsBox.Position = UDim2.fromOffset(24, 176)
	statsBox.Size = UDim2.new(1, -48, 0, 140)
	statsBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	statsBox.ZIndex = 32
	statsBox.Parent = gameOverPanel
	addCorner(statsBox, 16)
	addStroke(statsBox, Color3.fromRGB(30, 27, 58), 2.5, 0)

	local function makeStatRow(yPos: number, labelText: string, valueColor: Color3): TextLabel
		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(18, yPos)
		lbl.Size = UDim2.new(0.55, -18, 0, 36)
		lbl.Font = Enum.Font.GothamBlack
		lbl.Text = labelText
		lbl.TextColor3 = Color3.fromRGB(58, 54, 92)
		lbl.TextSize = 15
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = 33
		lbl.Parent = statsBox

		local val = Instance.new("TextLabel")
		val.BackgroundTransparency = 1
		val.Position = UDim2.new(0.55, 0, 0, yPos)
		val.Size = UDim2.new(0.45, -18, 0, 36)
		val.Font = Enum.Font.GothamBlack
		val.Text = "0"
		val.TextColor3 = valueColor
		val.TextSize = 20
		val.TextXAlignment = Enum.TextXAlignment.Right
		val.ZIndex = 33
		val.Parent = statsBox
		return val
	end

	local goMaxAltVal = makeStatRow(10, "Ketinggian Tertinggi", Color3.fromRGB(35, 138, 235))
	local goScoreVal = makeStatRow(52, "Total Skor", Color3.fromRGB(124, 77, 255))
	local goCoinsVal = makeStatRow(94, "Koin Didapat", Color3.fromRGB(230, 152, 18))

	-- Optional 1x Revive Button (ONLY shown after >500m runs per GDD!)
	local reviveGoBtn = Instance.new("TextButton")
	reviveGoBtn.Name = "ReviveButton"
	reviveGoBtn.AnchorPoint = Vector2.new(0.5, 0)
	reviveGoBtn.Position = UDim2.new(0.5, 0, 0, 326)
	reviveGoBtn.Size = UDim2.new(1, -48, 0, 48)
	reviveGoBtn.BackgroundColor3 = Color3.fromRGB(155, 75, 245)
	reviveGoBtn.Font = Enum.Font.GothamBlack
	reviveGoBtn.Text = string.format("💖 REVIVE & LANJUTKAN! (%d Robux)", BounceConfig.MONETIZATION.RevivePriceRobux)
	reviveGoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	reviveGoBtn.TextSize = 17
	reviveGoBtn.Visible = false
	reviveGoBtn.ZIndex = 33
	reviveGoBtn.Parent = gameOverPanel
	addCorner(reviveGoBtn, 14)
	addStroke(reviveGoBtn, Color3.fromRGB(255, 215, 90), 3, 0)

	-- Cleanly Spaced Chunky Glossy Buttons (ZERO overlap!)
	local playAgainBtn = Instance.new("TextButton")
	playAgainBtn.Position = UDim2.fromOffset(24, 334)
	playAgainBtn.Size = UDim2.new(0.58, -18, 0, 56)
	playAgainBtn.BackgroundColor3 = Color3.fromRGB(56, 217, 108) -- Bounce Green #38D96C
	playAgainBtn.Font = Enum.Font.GothamBlack
	playAgainBtn.Text = "🔄 MAIN LAGI!"
	playAgainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	playAgainBtn.TextSize = 20
	playAgainBtn.ZIndex = 33
	playAgainBtn.Parent = gameOverPanel
	addCorner(playAgainBtn, 15)
	addStroke(playAgainBtn, Color3.fromRGB(30, 27, 58), 3, 0)

	local exitGoBtn = Instance.new("TextButton")
	exitGoBtn.AnchorPoint = Vector2.new(1, 0)
	exitGoBtn.Position = UDim2.new(1, -24, 0, 334)
	exitGoBtn.Size = UDim2.new(0.42, -24, 0, 56)
	exitGoBtn.BackgroundColor3 = Color3.fromRGB(77, 166, 255) -- Sky Blue #4DA6FF
	exitGoBtn.Font = Enum.Font.GothamBlack
	exitGoBtn.Text = "🏠 KELUAR"
	exitGoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	exitGoBtn.TextSize = 18
	exitGoBtn.ZIndex = 33
	exitGoBtn.Parent = gameOverPanel
	addCorner(exitGoBtn, 15)
	addStroke(exitGoBtn, Color3.fromRGB(30, 27, 58), 3, 0)

	local playAgainCb: (() -> ())? = nil
	local exitGoCb: (() -> ())? = nil
	local reviveGoCb: (() -> ())? = nil

	reviveGoBtn.Activated:Connect(function()
		if reviveGoCb then
			reviveGoCb()
		end
	end)

	playAgainBtn.Activated:Connect(function()
		gameOverOverlay.Visible = false
		if playAgainCb then
			playAgainCb()
		end
	end)

	exitGoBtn.Activated:Connect(function()
		gameOverOverlay.Visible = false
		if exitGoCb then
			exitGoCb()
		end
	end)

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
				table.insert(items, { Id = t.Id, Name = t.Name, Cost = t.Cost, Desc = t.Description, Accent = t.WingColor, PreviewImg = BounceConfig.UI_ASSETS.ShopWingIcons[t.Id], PreviewEmoji = "🪽" })
			end
		end

		local rowCount = math.ceil(#items / 2)
		shopList.CanvasSize = UDim2.fromOffset(0, rowCount * 194 + 16)

		for idx, item in ipairs(items) do
			local isEquipped = (equippedId == item.Id)
			local isOwned = (ownedMap[item.Id] == true)

			local card = Instance.new("Frame")
			card.LayoutOrder = idx
			card.BackgroundColor3 = if isEquipped then Color3.fromRGB(255, 250, 224) else Color3.fromRGB(255, 255, 255)
			card.ZIndex = 27
			card.Parent = shopList
			addCorner(card, 18)
			addStroke(card, if isEquipped then Color3.fromRGB(255, 184, 48) else Color3.fromRGB(30, 27, 58), if isEquipped then 3.5 else 2.5, 0)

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

	function handle:SetGravityWarning(visible: boolean, capMeters: number?)
		gravityWarn.Visible = visible
		if visible and capMeters then
			gravityWarn.Text = string.format("⚠️ GRAVITASI BERAT (>%sm)! UPGRADE KASUR!", formatNumber(capMeters))
		end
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
		local sticker = if summary.EndingId then BounceConfig.UI_ASSETS.EndingIcons[summary.EndingId] else nil
		goTrophy.Image = sticker or BounceConfig.UI_ASSETS.HudTrophy
		goEndingTitle.Text = summary.EndingTitle
		goFlavor.Text = summary.EndingFlavor
		goMaxAltVal.Text = string.format("%s m", formatNumber(summary.MaxAltitudeMeters))
		goScoreVal.Text = formatNumber(summary.TotalScore)
		goCoinsVal.Text = string.format("+%s C", formatNumber(summary.CoinsEarned))
		playAgainCb = onPlayAgain
		exitGoCb = onExit
		reviveGoCb = onRevive
		toggleBtn.Visible = false

		local targetHeight = if onRevive and summary.MaxAltitudeMeters >= BounceConfig.MONETIZATION.ReviveMinMeters
			then 466
			else 410

		if targetHeight == 466 then
			reviveGoBtn.Visible = true
			playAgainBtn.Position = UDim2.fromOffset(24, 388)
			exitGoBtn.Position = UDim2.new(1, -24, 0, 388)
		else
			reviveGoBtn.Visible = false
			playAgainBtn.Position = UDim2.fromOffset(24, 334)
			exitGoBtn.Position = UDim2.new(1, -24, 0, 334)
		end

		gameOverPanel.Size = UDim2.fromOffset(420, targetHeight - 50)
		gameOverOverlay.Visible = true
		TweenService:Create(gameOverPanel, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(480, targetHeight),
		}):Play()
	end

	function handle:HideGameOver()
		gameOverOverlay.Visible = false
	end

	function handle:IsModalOpen(): boolean
		return draftOverlay.Visible or shopOverlay.Visible or gameOverOverlay.Visible or (extrasOverlay ~= nil and extrasOverlay.Visible)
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
				considerGoal(tier.Name, tier.Cost, "🪽")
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

		local adminPanel = Instance.new("Frame")
		adminPanel.Name = "AdminPanel"
		adminPanel.AnchorPoint = Vector2.new(0, 1)
		adminPanel.Position = UDim2.new(0, 22, 1, -74)
		adminPanel.Size = UDim2.fromOffset(236, 388)
		adminPanel.BackgroundColor3 = Color3.fromRGB(24, 22, 46)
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

	function handle:UpdateSkillSummary(jumpSkill: number, skillMult: number, bedName: string, shoeName: string, wingName: string, totalPower: number)
		skillHeader.Text = string.format("⚡ SKILL: %s (x%.2f)", formatNumber(jumpSkill), skillMult)
		gearLines.Text = string.format("🛏️ %s\n👟 %s\n🪽 %s", bedName, shoeName, wingName)
		totalPowerLabel.Text = string.format("🔥 TOTAL POWER: x%.2f", totalPower)
		skillCard.Position = if shieldPill.Visible then UDim2.fromOffset(0, 192) else UDim2.fromOffset(0, 144)
	end

	function handle:OnAdminAction(callback: (action: string) -> ())
		adminCallback = callback
	end

	-- =========================================================================
	-- 13. LOBBY QUICK MENU (MISI & LOGIN, KOLEKSI ENDING, PASS & VIP)
	-- =========================================================================
	local claimLoginCb: (() -> ())? = nil
	local claimMissionCb: ((missionId: string) -> ())? = nil
	local buyPassCb: ((productKey: string) -> ())? = nil
	local hatchEggCb: ((eggId: string) -> ())? = nil
	local equipPetCb: ((petId: string) -> ())? = nil
	local evolvePetCb: ((petId: string) -> ())? = nil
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
				rewLbl.Text = string.format("🪙 Hadiah: +%s Coins", formatNumber(m.RewardCoins))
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
			extrasTitle.Text = "🐾 PET, TELUR & EVOLVE"

			local curCoins = st.Coins or 0
			local ownedPets = st.OwnedPets or {}
			local petEvolves = st.PetEvolves or {}
			local equippedPet = st.EquippedPet or ""

			-- Section 1: 3 Egg Hatching Cards (Awan, Galaksi & Robux Mythic!)
			local eggsRow = Instance.new("Frame")
			eggsRow.LayoutOrder = 1
			eggsRow.Size = UDim2.new(1, -10, 0, 162)
			eggsRow.BackgroundTransparency = 1
			eggsRow.ZIndex = 29
			eggsRow.Parent = extrasScroll

			local eggsLayout = Instance.new("UIListLayout")
			eggsLayout.FillDirection = Enum.FillDirection.Horizontal
			eggsLayout.Padding = UDim.new(0, 8)
			eggsLayout.Parent = eggsRow

			local eggCount = math.max(1, #BounceConfig.EGG_TIERS)
			for _, egg in ipairs(BounceConfig.EGG_TIERS) do
				local isRobux = (egg.RobuxPrice ~= nil and egg.RobuxPrice > 0)
				local canAfford = isRobux or (curCoins >= egg.Cost)
				local eCard = Instance.new("Frame")
				eCard.Size = UDim2.new(1 / eggCount, -6, 1, 0)
				eCard.BackgroundColor3 = if isRobux then Color3.fromRGB(255, 248, 224) else Color3.fromRGB(255, 255, 255)
				eCard.ZIndex = 30
				eCard.Parent = eggsRow
				addCorner(eCard, 16)
				addStroke(eCard, egg.AccentColor, if isRobux then 3.2 else 2.6, 0)

				local eIcon = Instance.new("TextLabel")
				eIcon.BackgroundTransparency = 1
				eIcon.AnchorPoint = Vector2.new(0.5, 0)
				eIcon.Position = UDim2.new(0.5, 0, 0, 6)
				eIcon.Size = UDim2.fromOffset(48, 42)
				eIcon.Font = Enum.Font.GothamBlack
				eIcon.Text = if isRobux then "💎" elseif egg.Id == "Egg_Galaksi" then "🌌" else "🥚"
				eIcon.TextSize = 34
				eIcon.ZIndex = 31
				eIcon.Parent = eCard

				local eName = Instance.new("TextLabel")
				eName.BackgroundTransparency = 1
				eName.Position = UDim2.fromOffset(8, 48)
				eName.Size = UDim2.new(1, -16, 0, 20)
				eName.Font = Enum.Font.GothamBlack
				eName.Text = egg.Name
				eName.TextColor3 = Color3.fromRGB(30, 27, 58)
				eName.TextSize = 14
				eName.ZIndex = 31
				eName.Parent = eCard

				local eDesc = Instance.new("TextLabel")
				eDesc.BackgroundTransparency = 1
				eDesc.Position = UDim2.fromOffset(8, 68)
				eDesc.Size = UDim2.new(1, -16, 0, 38)
				eDesc.Font = Enum.Font.GothamBold
				eDesc.Text = egg.Description
				eDesc.TextColor3 = Color3.fromRGB(86, 82, 118)
				eDesc.TextSize = 10
				eDesc.TextWrapped = true
				eDesc.TextYAlignment = Enum.TextYAlignment.Top
				eDesc.ZIndex = 31
				eDesc.Parent = eCard

				local hBtn = Instance.new("TextButton")
				hBtn.AnchorPoint = Vector2.new(0.5, 1)
				hBtn.Position = UDim2.new(0.5, 0, 1, -8)
				hBtn.Size = UDim2.new(1, -14, 0, 38)
				hBtn.BackgroundColor3 = if isRobux
					then Color3.fromRGB(165, 78, 245)
					elseif canAfford then Color3.fromRGB(56, 217, 108)
					else Color3.fromRGB(130, 136, 162)
				hBtn.Font = Enum.Font.GothamBlack
				hBtn.Text = if isRobux
					then string.format("R$ %d BELI", egg.RobuxPrice :: number)
					else string.format("🪙 %s C", formatNumber(egg.Cost))
				hBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				hBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
				hBtn.TextStrokeTransparency = 0.2
				hBtn.TextSize = 12
				hBtn.ZIndex = 31
				hBtn.Parent = eCard
				addCorner(hBtn, 11)
				addStroke(hBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)
				if isRobux then
					addGradient(hBtn, Color3.fromRGB(255, 188, 52), Color3.fromRGB(178, 72, 245), 45)
				elseif canAfford then
					addGradient(hBtn, Color3.fromRGB(82, 238, 132), Color3.fromRGB(38, 182, 88), 90)
				end
				hBtn.Activated:Connect(function()
					if hatchEggCb then
						hatchEggCb(egg.Id)
					end
				end)
			end

			-- Section 2: Pet Collection Header
			local petSec = Instance.new("Frame")
			petSec.LayoutOrder = 2
			petSec.Size = UDim2.new(1, -10, 0, 30)
			petSec.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
			petSec.ZIndex = 29
			petSec.Parent = extrasScroll
			addCorner(petSec, 10)
			local petSecLbl = Instance.new("TextLabel")
			petSecLbl.BackgroundTransparency = 1
			petSecLbl.Position = UDim2.fromOffset(12, 0)
			petSecLbl.Size = UDim2.new(1, -24, 1, 0)
			petSecLbl.Font = Enum.Font.GothamBlack
			petSecLbl.Text = "🐾 KOLEKSI PET — Kumpulkan 3x Pet Sama untuk EVOLVE (✨ Golden -> 🌈 Rainbow)!"
			petSecLbl.TextColor3 = Color3.fromRGB(255, 215, 85)
			petSecLbl.TextSize = 11
			petSecLbl.TextXAlignment = Enum.TextXAlignment.Left
			petSecLbl.ZIndex = 30
			petSecLbl.Parent = petSec

			for idx, pet in ipairs(BounceConfig.PETS) do
				local count = ownedPets[pet.Id] or 0
				local isOwned = count > 0
				local evLvl = petEvolves[pet.Id] or 0
				local evMult = BounceConfig.GetPetEvolveMultiplier(evLvl)
				local evTag = BounceConfig.GetPetEvolveLabel(evLvl)
				local canEvolve = (count >= BounceConfig.PET_EVOLVE_REQUIRED) and (evLvl < BounceConfig.PET_MAX_EVOLVE)
				local isEquipped = (equippedPet == pet.Id)
				local rarCol = if pet.Rarity == "MYTHIC"
					then Color3.fromRGB(255, 68, 188)
					elseif pet.Rarity == "LEGENDARY" then Color3.fromRGB(255, 195, 42)
					elseif pet.Rarity == "EPIC" then Color3.fromRGB(165, 85, 255)
					elseif pet.Rarity == "RARE" then Color3.fromRGB(68, 165, 255)
					else Color3.fromRGB(82, 205, 128)

				local pCard = Instance.new("Frame")
				pCard.LayoutOrder = idx + 2
				pCard.Size = UDim2.new(1, -10, 0, 88)
				pCard.BackgroundColor3 = if isEquipped
					then Color3.fromRGB(255, 250, 224)
					elseif isOwned then Color3.fromRGB(255, 255, 255)
					else Color3.fromRGB(238, 236, 246)
				pCard.ZIndex = 29
				pCard.Parent = extrasScroll
				addCorner(pCard, 16)
				addStroke(pCard, if isEquipped then Color3.fromRGB(255, 184, 48) else rarCol, if isEquipped then 3.2 else 2.2, 0)

				local pIconBox = Instance.new("Frame")
				pIconBox.Position = UDim2.fromOffset(12, 15)
				pIconBox.Size = UDim2.fromOffset(58, 58)
				pIconBox.BackgroundColor3 = if isOwned
					then (if evLvl == 1 then Color3.fromRGB(255, 206, 58) else pet.BodyColor)
					else Color3.fromRGB(190, 188, 205)
				pIconBox.ZIndex = 30
				pIconBox.Parent = pCard
				addCorner(pIconBox, 15)
				addStroke(pIconBox, Color3.fromRGB(30, 27, 58), 2.4, 0)

				local pIconLbl = Instance.new("TextLabel")
				pIconLbl.BackgroundTransparency = 1
				pIconLbl.Size = UDim2.fromScale(1, 1)
				pIconLbl.Font = Enum.Font.GothamBlack
				pIconLbl.Text = if isOwned then pet.Icon else "❓"
				pIconLbl.TextSize = 28
				pIconLbl.ZIndex = 31
				pIconLbl.Parent = pIconBox

				if isOwned then
					local cntPill = Instance.new("TextLabel")
					cntPill.AnchorPoint = Vector2.new(1, 1)
					cntPill.Position = UDim2.new(1, 4, 1, 4)
					cntPill.Size = UDim2.fromOffset(32, 20)
					cntPill.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
					cntPill.Font = Enum.Font.GothamBlack
					cntPill.Text = "x" .. tostring(count)
					cntPill.TextColor3 = Color3.fromRGB(255, 224, 85)
					cntPill.TextSize = 11
					cntPill.ZIndex = 32
					cntPill.Parent = pIconBox
					addCorner(cntPill, 8)
				end

				local titlePrefix = if evTag ~= "" then (evTag .. " ") else ""
				local pName = Instance.new("TextLabel")
				pName.BackgroundTransparency = 1
				pName.Position = UDim2.fromOffset(82, 10)
				pName.Size = UDim2.new(1, -242, 0, 22)
				pName.Font = Enum.Font.GothamBlack
				pName.Text = string.format("%s%s [%s]", titlePrefix, pet.Name, pet.Rarity)
				pName.TextColor3 = Color3.fromRGB(30, 27, 58)
				pName.TextSize = 13
				pName.TextTruncate = Enum.TextTruncate.AtEnd
				pName.TextXAlignment = Enum.TextXAlignment.Left
				pName.ZIndex = 30
				pName.Parent = pCard

				local pStats = Instance.new("TextLabel")
				pStats.BackgroundTransparency = 1
				pStats.Position = UDim2.fromOffset(82, 34)
				pStats.Size = UDim2.new(1, -242, 0, 20)
				pStats.Font = Enum.Font.GothamBold
				pStats.Text = string.format("⚡ Power x%.2f  •  🪙 Koin x%.2f", pet.PowerMult * evMult, pet.CoinMult * evMult)
				pStats.TextColor3 = Color3.fromRGB(84, 82, 118)
				pStats.TextSize = 12
				pStats.TextXAlignment = Enum.TextXAlignment.Left
				pStats.ZIndex = 30
				pStats.Parent = pCard

				local evHint = Instance.new("TextLabel")
				evHint.BackgroundTransparency = 1
				evHint.Position = UDim2.fromOffset(82, 56)
				evHint.Size = UDim2.new(1, -242, 0, 18)
				evHint.Font = Enum.Font.GothamBold
				evHint.Text = if evLvl >= BounceConfig.PET_MAX_EVOLVE
					then "🌈 MAX EVOLVE (x2,25 Bonus!)"
					else string.format("Evolve: %d / %d -> %s", math.min(count, BounceConfig.PET_EVOLVE_REQUIRED), BounceConfig.PET_EVOLVE_REQUIRED, BounceConfig.GetPetEvolveLabel(evLvl + 1))
				evHint.TextColor3 = if canEvolve then Color3.fromRGB(220, 118, 12) else Color3.fromRGB(122, 118, 148)
				evHint.TextSize = 11
				evHint.TextXAlignment = Enum.TextXAlignment.Left
				evHint.ZIndex = 30
				evHint.Parent = pCard

				-- Right-side Action Stack: EVOLVE button (when ready) + EQUIP button!
				if canEvolve then
					local evBtn = Instance.new("TextButton")
					evBtn.AnchorPoint = Vector2.new(1, 0)
					evBtn.Position = UDim2.new(1, -12, 0, 8)
					evBtn.Size = UDim2.fromOffset(136, 32)
					evBtn.BackgroundColor3 = Color3.fromRGB(255, 165, 38)
					evBtn.Font = Enum.Font.GothamBlack
					evBtn.Text = "⚡ EVOLVE!"
					evBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
					evBtn.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
					evBtn.TextStrokeTransparency = 0.2
					evBtn.TextSize = 13
					evBtn.ZIndex = 31
					evBtn.Parent = pCard
					addCorner(evBtn, 10)
					addStroke(evBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)
					addGradient(evBtn, Color3.fromRGB(255, 212, 58), Color3.fromRGB(255, 112, 48), 90)
					evBtn.Activated:Connect(function()
						if evolvePetCb then
							evolvePetCb(pet.Id)
						end
					end)
				end

				local eqBtn = Instance.new("TextButton")
				eqBtn.AnchorPoint = Vector2.new(1, if canEvolve then 1 else 0.5)
				eqBtn.Position = if canEvolve then UDim2.new(1, -12, 1, -8) else UDim2.new(1, -12, 0.5, 0)
				eqBtn.Size = UDim2.fromOffset(136, if canEvolve then 34 else 44)
				eqBtn.Font = Enum.Font.GothamBlack
				eqBtn.TextSize = 12
				eqBtn.ZIndex = 30
				eqBtn.Parent = pCard
				addCorner(eqBtn, 11)
				addStroke(eqBtn, Color3.fromRGB(30, 27, 58), 2.2, 0)

				if isEquipped then
					eqBtn.Text = "✔ DIPAKAI"
					eqBtn.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
					eqBtn.TextColor3 = Color3.fromRGB(30, 27, 58)
				elseif isOwned then
					eqBtn.Text = "PAKAI PET"
					eqBtn.BackgroundColor3 = Color3.fromRGB(77, 166, 255)
					eqBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				else
					eqBtn.Text = "🔒 TERKUNCI"
					eqBtn.BackgroundColor3 = Color3.fromRGB(150, 152, 175)
					eqBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				end

				eqBtn.Activated:Connect(function()
					if not isOwned or not equipPetCb then
						return
					end
					if isEquipped then
						equipPetCb("")
					else
						equipPetCb(pet.Id)
					end
				end)
			end
			extrasScroll.CanvasSize = UDim2.fromOffset(0, 0)
		else
			extrasHeader.BackgroundColor3 = Color3.fromRGB(145, 78, 245)
			extrasTitle.Text = "💎 GAME PASS & VIP"

			local passes = {
				{
					Key = "DoubleCoins",
					Title = "2x KOIN PERMANEN",
					Desc = "Semua koin dari Run, Misi Harian & Hadiah Login dikali 2x SELAMANYA! Tidak ikut reset saat Rebirth.",
					Price = BounceConfig.MONETIZATION.DoubleCoinsPriceRobux,
					Owned = st.HasDoubleCoins,
					Color = Color3.fromRGB(255, 184, 48),
				},
				{
					Key = "VIP",
					Title = "👑 VIP AURA & BONUS",
					Desc = "Aura Sparkles Emas eksklusif di Lobby & Arena + Bonus +20% Koin & +15% Skill AFK!",
					Price = BounceConfig.MONETIZATION.VipPriceRobux,
					Owned = st.HasVIP,
					Color = Color3.fromRGB(165, 85, 255),
				},
			}
			for idx, p in ipairs(passes) do
				local pCard = Instance.new("Frame")
				pCard.LayoutOrder = idx
				pCard.Size = UDim2.new(1, -10, 0, 122)
				pCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				pCard.ZIndex = 29
				pCard.Parent = extrasScroll
				addCorner(pCard, 18)
				addStroke(pCard, p.Color, 3, 0)

				local pt = Instance.new("TextLabel")
				pt.BackgroundTransparency = 1
				pt.Position = UDim2.fromOffset(18, 12)
				pt.Size = UDim2.new(1, -180, 0, 28)
				pt.Font = Enum.Font.GothamBlack
				pt.Text = p.Title
				pt.TextColor3 = Color3.fromRGB(30, 27, 58)
				pt.TextSize = 18
				pt.TextXAlignment = Enum.TextXAlignment.Left
				pt.ZIndex = 30
				pt.Parent = pCard

				local pd = Instance.new("TextLabel")
				pd.BackgroundTransparency = 1
				pd.Position = UDim2.fromOffset(18, 44)
				pd.Size = UDim2.new(1, -180, 0, 62)
				pd.Font = Enum.Font.GothamBold
				pd.Text = p.Desc
				pd.TextColor3 = Color3.fromRGB(84, 88, 120)
				pd.TextSize = 13
				pd.TextWrapped = true
				pd.TextXAlignment = Enum.TextXAlignment.Left
				pd.TextYAlignment = Enum.TextYAlignment.Top
				pd.ZIndex = 30
				pd.Parent = pCard

				local pBtn = Instance.new("TextButton")
				pBtn.AnchorPoint = Vector2.new(1, 0.5)
				pBtn.Position = UDim2.new(1, -16, 0.5, 0)
				pBtn.Size = UDim2.fromOffset(146, 52)
				pBtn.BackgroundColor3 = if p.Owned then Color3.fromRGB(255, 184, 48) else Color3.fromRGB(56, 217, 108)
				pBtn.Font = Enum.Font.GothamBlack
				pBtn.Text = if p.Owned then "✔ DIMILIKI" else string.format("R$ %d BELI", p.Price)
				pBtn.TextColor3 = if p.Owned then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(255, 255, 255)
				pBtn.TextSize = 16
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
			extrasScroll.CanvasSize = UDim2.fromOffset(0, 280)
		end
	end

	local function openExtras(mode: string): ()
		playUiClick()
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
	-- 🥚 EGG HATCH REVEAL CELEBRATION OVERLAY
	-- =========================================================================
	local hatchOverlay = Instance.new("Frame")
	hatchOverlay.Name = "EggHatchRevealOverlay"
	hatchOverlay.Size = UDim2.fromScale(1, 1)
	hatchOverlay.BackgroundColor3 = Color3.fromRGB(14, 12, 32)
	hatchOverlay.BackgroundTransparency = 0.25
	hatchOverlay.Visible = false
	hatchOverlay.ZIndex = 36
	hatchOverlay.Parent = screenGui

	local hatchCard = Instance.new("Frame")
	hatchCard.AnchorPoint = Vector2.new(0.5, 0.5)
	hatchCard.Position = UDim2.fromScale(0.5, 0.5)
	hatchCard.Size = UDim2.fromOffset(380, 350)
	hatchCard.BackgroundColor3 = Color3.fromRGB(255, 245, 228)
	hatchCard.ZIndex = 37
	hatchCard.Parent = hatchOverlay
	addCorner(hatchCard, 26)
	local hatchStroke = addStroke(hatchCard, Color3.fromRGB(255, 195, 48), 4.5, 0)
	attachResponsiveScale(hatchCard, 720, 520, 0.65)

	local hatchEmoji = Instance.new("TextLabel")
	hatchEmoji.BackgroundTransparency = 1
	hatchEmoji.AnchorPoint = Vector2.new(0.5, 0)
	hatchEmoji.Position = UDim2.new(0.5, 0, 0, 26)
	hatchEmoji.Size = UDim2.fromOffset(120, 110)
	hatchEmoji.Font = Enum.Font.GothamBlack
	hatchEmoji.Text = "🥚"
	hatchEmoji.TextSize = 86
	hatchEmoji.ZIndex = 38
	hatchEmoji.Parent = hatchCard

	local hatchRarity = Instance.new("TextLabel")
	hatchRarity.AnchorPoint = Vector2.new(0.5, 0)
	hatchRarity.Position = UDim2.new(0.5, 0, 0, 140)
	hatchRarity.Size = UDim2.fromOffset(140, 28)
	hatchRarity.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	hatchRarity.Font = Enum.Font.GothamBlack
	hatchRarity.Text = "LEGENDARY"
	hatchRarity.TextColor3 = Color3.fromRGB(255, 255, 255)
	hatchRarity.TextSize = 14
	hatchRarity.ZIndex = 38
	hatchRarity.Parent = hatchCard
	addCorner(hatchRarity, 14)
	addStroke(hatchRarity, Color3.fromRGB(30, 27, 58), 2.2, 0)

	local hatchName = Instance.new("TextLabel")
	hatchName.BackgroundTransparency = 1
	hatchName.Position = UDim2.fromOffset(16, 174)
	hatchName.Size = UDim2.new(1, -32, 0, 36)
	hatchName.Font = Enum.Font.GothamBlack
	hatchName.Text = "Raja Galaksi"
	hatchName.TextColor3 = Color3.fromRGB(30, 27, 58)
	hatchName.TextSize = 26
	hatchName.ZIndex = 38
	hatchName.Parent = hatchCard

	local hatchStats = Instance.new("TextLabel")
	hatchStats.BackgroundTransparency = 1
	hatchStats.Position = UDim2.fromOffset(16, 212)
	hatchStats.Size = UDim2.new(1, -32, 0, 46)
	hatchStats.Font = Enum.Font.GothamBold
	hatchStats.Text = "⚡ Power x5.00 • 🪙 Koin x2.50"
	hatchStats.TextColor3 = Color3.fromRGB(84, 80, 118)
	hatchStats.TextSize = 15
	hatchStats.TextWrapped = true
	hatchStats.ZIndex = 38
	hatchStats.Parent = hatchCard

	local hatchOkBtn = Instance.new("TextButton")
	hatchOkBtn.AnchorPoint = Vector2.new(0.5, 1)
	hatchOkBtn.Position = UDim2.new(0.5, 0, 1, -20)
	hatchOkBtn.Size = UDim2.new(1, -48, 0, 52)
	hatchOkBtn.BackgroundColor3 = Color3.fromRGB(56, 217, 108)
	hatchOkBtn.Font = Enum.Font.GothamBlack
	hatchOkBtn.Text = "✨ KEREN! SIMPAN PET"
	hatchOkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	hatchOkBtn.TextSize = 18
	hatchOkBtn.ZIndex = 38
	hatchOkBtn.Parent = hatchCard
	addCorner(hatchOkBtn, 16)
	addStroke(hatchOkBtn, Color3.fromRGB(30, 27, 58), 3, 0)
	addGradient(hatchOkBtn, Color3.fromRGB(82, 238, 132), Color3.fromRGB(38, 182, 88), 90)
	hatchOkBtn.Activated:Connect(function()
		playUiClick()
		hatchOverlay.Visible = false
	end)

	function handle:OpenPetsModal()
		openExtras("Pets")
	end

	function handle:ShowEggHatchReveal(petId: string, isDuplicate: boolean, msg: string)
		local def = BounceConfig.GetPetDef(petId)
		if not def then
			return
		end
		local rarCol = if def.Rarity == "LEGENDARY"
			then Color3.fromRGB(255, 195, 42)
			elseif def.Rarity == "EPIC" then Color3.fromRGB(165, 85, 255)
			elseif def.Rarity == "RARE" then Color3.fromRGB(68, 165, 255)
			else Color3.fromRGB(82, 205, 128)

		hatchOverlay.Visible = true
		hatchEmoji.Text = "🥚"
		hatchRarity.Visible = false
		hatchName.Text = "Menetas..."
		hatchStats.Text = ""
		hatchOkBtn.Visible = false
		hatchStroke.Color = Color3.fromRGB(255, 210, 72)

		task.spawn(function()
			-- Juicy 3-step egg wobble!
			for i = 1, 5 do
				local ang = if i % 2 == 0 then 16 else -16
				TweenService:Create(hatchEmoji, TweenInfo.new(0.08), { Rotation = ang }):Play()
				task.wait(0.09)
			end
			hatchEmoji.Rotation = 0
			self:FlashScreen(rarCol)

			hatchEmoji.Text = def.Icon
			hatchRarity.Visible = true
			hatchRarity.Text = def.Rarity
			hatchRarity.BackgroundColor3 = rarCol
			hatchStroke.Color = rarCol
			hatchName.Text = def.Name
			hatchStats.Text = string.format(
				"⚡ Power x%.2f  •  🪙 Koin x%.2f%s",
				def.PowerMult,
				def.CoinMult,
				if isDuplicate then "\n(Duplikat! +25% Refund Koin)" else "\n✨ Pet Baru Terbuka!"
			)
			hatchOkBtn.Visible = true
			hatchCard.Size = UDim2.fromOffset(320, 290)
			TweenService:Create(hatchCard, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(380, 350),
			}):Play()
		end)
	end

	function handle:OnHatchEgg(callback: (eggId: string) -> ())
		hatchEggCb = callback
	end

	function handle:OnEquipPet(callback: (petId: string) -> ())
		equipPetCb = callback
	end

	function handle:OnEvolvePet(callback: (petId: string) -> ())
		evolvePetCb = callback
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

	return handle
end

return BounceUI
