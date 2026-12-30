--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))

export type RetentionCallbacks = {
	OnProfileUpdated: (profile: any) -> (),
	OnShowEggReveal: (petId: string, isDup: boolean, msg: string, eggId: string, evolveLvl: number) -> (),
	OnToast: (text: string, isGood: boolean) -> (),
	OnPlaySound: (kind: "Click" | "Win" | "Error") -> (),
	OnServerEventChanged: (evState: { Active: boolean, CoinMult: number, LuckMult: number, PowerMult: number }) -> (),
	OnRequestEggHatch: ((eggId: string, count: number, autoDel: boolean) -> ())?,
	OnBuyPass: ((productKey: string) -> ())?,
	OnFriendCountChanged: ((friendCount: number) -> ())?,
}

export type RetentionUIHandle = {
	SyncProfile: (self: RetentionUIHandle, profile: any) -> (),
	OpenWheelModal: (self: RetentionUIHandle) -> (),
	OpenMerchantModal: (self: RetentionUIHandle) -> (),
	ShowRewardPopup: (self: RetentionUIHandle, icon: string, title: string, subtitle: string, accentColor: Color3?) -> (),
	SetNearEgg: (self: RetentionUIHandle, eggId: string?, eggName: string?) -> (),
	IsAutoDeleteCommon: (self: RetentionUIHandle) -> boolean,
	NotifyTutorialEvent: (self: RetentionUIHandle, kind: "Bounced" | "BoughtOrHatched" | "AfkTrained") -> (),
	NotifySkyBossHit: (self: RetentionUIHandle, altitude: number) -> (),
	SetVisible: (self: RetentionUIHandle, visible: boolean) -> (),
	IsModalOpen: (self: RetentionUIHandle) -> boolean,
}

local RetentionUI = {}

local function addCorner(p: Instance, r: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
	return c
end

local function addStroke(p: Instance, col: Color3, thick: number, trans: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick
	s.Transparency = trans or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end

local function addGrad(p: Instance, c1: Color3, c2: Color3, rot: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rot or 90
	g.Parent = p
	return g
end

local function fmtTimer(sec: number): string
	local s = math.max(0, math.ceil(sec))
	return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

function RetentionUI.Create(parentGui: ScreenGui, remotesFolder: Folder, cbs: RetentionCallbacks): RetentionUIHandle
	local retFunc = remotesFolder:WaitForChild("RetentionAction", 15) :: RemoteFunction?
	local retEv = remotesFolder:WaitForChild("RetentionEvent", 15) :: RemoteEvent?

	local state = {
		Profile = nil :: any,
		TodayUtc = math.floor(os.time() / 86400),
		GlobalRows = {} :: { { Name: string, Height: number } },
		OnlinePlayers = {} :: { { UserId: number, Name: string } },
		EventActive = false,
		EventBanner = "",
		EventColor = Color3.fromRGB(255, 118, 52),
		EventCoinMult = 1.0,
		EventLuckMult = 1.0,
		EventPowerMult = 1.0,
		EventEndsAt = 0,
		EventNextAt = os.time() + 240,
		TradeSnap = { Active = false } :: any,
		IsWheelSpinning = false,
		FriendCount = 0,
		MerchantActive = false,
		MerchantEndsAt = 0,
		MerchantOfferIds = {} :: { string },
		MerchantBought = {} :: { [string]: number },
		TournamentActive = false,
		TournamentEndsAt = 0,
		TournamentTop = {} :: { { Name: string, Height: number } },
	}

	-- =========================================================================
	-- 1. TOP SERVER-WIDE EVENT LIVE BANNER + GLOBAL FLEX ANNOUNCEMENT TICKER
	-- =========================================================================
	local eventPill = Instance.new("Frame")
	eventPill.Name = "ServerEventBanner"
	eventPill.AnchorPoint = Vector2.new(0.5, 0)
	-- Sits cleanly 12px BELOW the BOING! logo bottom (Y=132 -> 144), ZERO overlap!
	eventPill.Position = UDim2.new(0.5, 0, 0, 144)
	eventPill.Size = UDim2.fromOffset(376, 28)
	eventPill.BackgroundColor3 = Color3.fromRGB(24, 20, 52)
	eventPill.BackgroundTransparency = 0.08
	eventPill.ZIndex = 24
	eventPill.Parent = parentGui
	addCorner(eventPill, 17)
	local eventStroke = addStroke(eventPill, Color3.fromRGB(255, 198, 52), 2.4, 0)

	local eventLbl = Instance.new("TextLabel")
	eventLbl.BackgroundTransparency = 1
	eventLbl.Size = UDim2.new(1, -20, 1, 0)
	eventLbl.Position = UDim2.fromOffset(10, 0)
	eventLbl.Font = Enum.Font.GothamBlack
	eventLbl.Text = "⚡ Event Server berikutnya: 04:00"
	eventLbl.TextColor3 = Color3.fromRGB(255, 240, 168)
	eventLbl.TextSize = 13
	eventLbl.TextScaled = true
	eventLbl.ZIndex = 25
	eventLbl.Parent = eventPill

	-- Global Flex Announcement Toast (compact sleek pill so it NEVER blocks gameplay or HUD!)
	local flexBanner = Instance.new("Frame")
	flexBanner.Name = "GlobalFlexBanner"
	flexBanner.AnchorPoint = Vector2.new(0.5, 0)
	flexBanner.Position = UDim2.new(0.5, 0, 0, -48)
	flexBanner.Size = UDim2.fromOffset(450, 32)
	flexBanner.BackgroundColor3 = Color3.fromRGB(28, 14, 58)
	flexBanner.BackgroundTransparency = 0.08
	flexBanner.Visible = false
	flexBanner.ZIndex = 42
	flexBanner.Parent = parentGui
	addCorner(flexBanner, 16)
	local flexStroke = addStroke(flexBanner, Color3.fromRGB(255, 86, 215), 2.4, 0)

	local flexLbl = Instance.new("TextLabel")
	flexLbl.BackgroundTransparency = 1
	flexLbl.Position = UDim2.fromOffset(14, 0)
	flexLbl.Size = UDim2.new(1, -28, 1, 0)
	flexLbl.Font = Enum.Font.GothamBlack
	flexLbl.Text = ""
	flexLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	flexLbl.TextStrokeColor3 = Color3.fromRGB(20, 12, 42)
	flexLbl.TextStrokeTransparency = 0.1
	flexLbl.TextSize = 13
	flexLbl.TextTruncate = Enum.TextTruncate.AtEnd
	flexLbl.ZIndex = 43
	flexLbl.Parent = flexBanner

	local flexSerial = 0
	local function showGlobalFlex(text: string, col: Color3): ()
		flexSerial += 1
		local mine = flexSerial
		flexLbl.Text = text
		flexStroke.Color = col
		flexBanner.Position = UDim2.new(0.5, 0, 0, -48)
		flexBanner.Visible = true
		TweenService:Create(flexBanner, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0, 40),
		}):Play()
		task.delay(3.5, function()
			if flexSerial == mine then
				local tw = TweenService:Create(flexBanner, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.new(0.5, 0, 0, -48),
				})
				tw:Play()
				tw.Completed:Connect(function()
					if flexSerial == mine then
						flexBanner.Visible = false
					end
				end)
			end
		end)
	end

	-- =========================================================================
	-- 🎉 CELEBRATORY REWARD CLAIMED POPUP (Wheel / Playtime / Codes / Season / Login!)
	-- =========================================================================
	local rewardOverlay = Instance.new("Frame")
	rewardOverlay.Name = "RewardCelebrationOverlay"
	rewardOverlay.Size = UDim2.fromScale(1, 1)
	rewardOverlay.BackgroundColor3 = Color3.fromRGB(10, 8, 26)
	rewardOverlay.BackgroundTransparency = 0.22
	rewardOverlay.Visible = false
	rewardOverlay.Active = true
	rewardOverlay.ZIndex = 46
	rewardOverlay.Parent = parentGui

	local rewardRays = Instance.new("Frame")
	rewardRays.AnchorPoint = Vector2.new(0.5, 0.5)
	rewardRays.Position = UDim2.fromScale(0.5, 0.48)
	rewardRays.Size = UDim2.fromOffset(480, 480)
	rewardRays.BackgroundTransparency = 1
	rewardRays.ZIndex = 47
	rewardRays.Parent = rewardOverlay
	local rBeams: { Frame } = {}
	for bi = 1, 6 do
		local bm = Instance.new("Frame")
		bm.AnchorPoint = Vector2.new(0.5, 0.5)
		bm.Position = UDim2.fromScale(0.5, 0.5)
		bm.Size = UDim2.fromOffset(58, 480)
		bm.Rotation = (bi - 1) * 30
		bm.BackgroundColor3 = Color3.fromRGB(255, 206, 52)
		bm.BackgroundTransparency = 0.78
		bm.BorderSizePixel = 0
		bm.ZIndex = 47
		bm.Parent = rewardRays
		table.insert(rBeams, bm)
	end

	local rewardConfettiLayer = Instance.new("Frame")
	rewardConfettiLayer.Size = UDim2.fromScale(1, 1)
	rewardConfettiLayer.BackgroundTransparency = 1
	rewardConfettiLayer.ZIndex = 50
	rewardConfettiLayer.Parent = rewardOverlay

	local rewardCard = Instance.new("Frame")
	rewardCard.AnchorPoint = Vector2.new(0.5, 0.5)
	rewardCard.Position = UDim2.fromScale(0.5, 0.5)
	rewardCard.Size = UDim2.fromOffset(430, 340)
	rewardCard.BackgroundColor3 = Color3.fromRGB(28, 22, 58)
	rewardCard.ZIndex = 48
	rewardCard.Parent = rewardOverlay
	addCorner(rewardCard, 28)
	local rewardCardStroke = addStroke(rewardCard, Color3.fromRGB(255, 206, 52), 4.5, 0)

	local rewardBanner = Instance.new("TextLabel")
	rewardBanner.AnchorPoint = Vector2.new(0.5, 0)
	rewardBanner.Position = UDim2.new(0.5, 0, 0, -20)
	rewardBanner.Size = UDim2.fromOffset(276, 40)
	rewardBanner.BackgroundColor3 = Color3.fromRGB(255, 196, 48)
	rewardBanner.Font = Enum.Font.GothamBlack
	rewardBanner.Text = "🎉 HADIAH DIDAPAT!! 🎉"
	rewardBanner.TextColor3 = Color3.fromRGB(28, 20, 48)
	rewardBanner.TextSize = 16
	rewardBanner.ZIndex = 51
	rewardBanner.Parent = rewardCard
	addCorner(rewardBanner, 20)
	addStroke(rewardBanner, Color3.fromRGB(255, 255, 255), 3, 0)

	local rewardMedallion = Instance.new("Frame")
	rewardMedallion.AnchorPoint = Vector2.new(0.5, 0)
	rewardMedallion.Position = UDim2.new(0.5, 0, 0, 36)
	rewardMedallion.Size = UDim2.fromOffset(114, 114)
	rewardMedallion.BackgroundColor3 = Color3.fromRGB(48, 36, 92)
	rewardMedallion.ZIndex = 49
	rewardMedallion.Parent = rewardCard
	addCorner(rewardMedallion, 57)
	local rewardMedStroke = addStroke(rewardMedallion, Color3.fromRGB(255, 212, 62), 4, 0)

	local rewardIconLbl = Instance.new("TextLabel")
	rewardIconLbl.BackgroundTransparency = 1
	rewardIconLbl.Size = UDim2.fromScale(1, 1)
	rewardIconLbl.Font = Enum.Font.GothamBlack
	rewardIconLbl.Text = "🎁"
	rewardIconLbl.TextSize = 60
	rewardIconLbl.ZIndex = 50
	rewardIconLbl.Parent = rewardMedallion

	local rewardTitleLbl = Instance.new("TextLabel")
	rewardTitleLbl.BackgroundTransparency = 1
	rewardTitleLbl.Position = UDim2.fromOffset(18, 160)
	rewardTitleLbl.Size = UDim2.new(1, -36, 0, 40)
	rewardTitleLbl.Font = Enum.Font.GothamBlack
	rewardTitleLbl.Text = "+1.500 COINS!"
	rewardTitleLbl.TextColor3 = Color3.fromRGB(255, 232, 110)
	rewardTitleLbl.TextStrokeColor3 = Color3.fromRGB(16, 12, 36)
	rewardTitleLbl.TextStrokeTransparency = 0
	rewardTitleLbl.TextScaled = true
	rewardTitleLbl.ZIndex = 49
	rewardTitleLbl.Parent = rewardCard

	local rewardSubLbl = Instance.new("TextLabel")
	rewardSubLbl.BackgroundTransparency = 1
	rewardSubLbl.Position = UDim2.fromOffset(22, 206)
	rewardSubLbl.Size = UDim2.new(1, -44, 0, 44)
	rewardSubLbl.Font = Enum.Font.GothamBold
	rewardSubLbl.Text = "Langsung masuk ke akunmu!"
	rewardSubLbl.TextColor3 = Color3.fromRGB(220, 228, 255)
	rewardSubLbl.TextWrapped = true
	rewardSubLbl.TextSize = 15
	rewardSubLbl.ZIndex = 49
	rewardSubLbl.Parent = rewardCard

	local rewardOkBtn = Instance.new("TextButton")
	rewardOkBtn.AnchorPoint = Vector2.new(0.5, 1)
	rewardOkBtn.Position = UDim2.new(0.5, 0, 1, -18)
	rewardOkBtn.Size = UDim2.new(1, -56, 0, 52)
	rewardOkBtn.BackgroundColor3 = Color3.fromRGB(46, 212, 108)
	rewardOkBtn.Font = Enum.Font.GothamBlack
	rewardOkBtn.Text = "✨ MANTAP! AMBIL"
	rewardOkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	rewardOkBtn.TextStrokeColor3 = Color3.fromRGB(20, 16, 44)
	rewardOkBtn.TextStrokeTransparency = 0.1
	rewardOkBtn.TextSize = 18
	rewardOkBtn.ZIndex = 51
	rewardOkBtn.Parent = rewardCard
	addCorner(rewardOkBtn, 16)
	addStroke(rewardOkBtn, Color3.fromRGB(255, 255, 255), 3, 0)
	addGrad(rewardOkBtn, Color3.fromRGB(78, 236, 128), Color3.fromRGB(32, 176, 86), 90)
	rewardOkBtn.Activated:Connect(function()
		cbs.OnPlaySound("Click")
		rewardOverlay.Visible = false
	end)

	task.spawn(function()
		while parentGui.Parent ~= nil do
			local dt = RunService.RenderStepped:Wait()
			if rewardOverlay.Visible then
				rewardRays.Rotation = (rewardRays.Rotation + dt * 46) % 360
			end
		end
	end)

	local function showRewardCelebration(icon: string, title: string, subtitle: string, accentColor: Color3?): ()
		local col = accentColor or Color3.fromRGB(255, 206, 52)
		rewardIconLbl.Text = icon
		rewardTitleLbl.Text = title
		rewardSubLbl.Text = subtitle
		rewardCardStroke.Color = col
		rewardMedStroke.Color = col
		rewardBanner.BackgroundColor3 = col
		for _, bm in ipairs(rBeams) do
			bm.BackgroundColor3 = col
		end

		rewardOverlay.Visible = true
		rewardCard.Size = UDim2.fromOffset(290, 230)
		TweenService:Create(rewardCard, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(430, 340),
		}):Play()

		-- Burst 22 celebratory confetti particles!
		local palette = { col, Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 255, 255), Color3.fromRGB(72, 235, 255), Color3.fromRGB(255, 92, 195) }
		for i = 1, 22 do
			local p = Instance.new("Frame")
			local sz = math.random(9, 18)
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Position = UDim2.fromScale(0.5, 0.48)
			p.Size = UDim2.fromOffset(sz, sz)
			p.Rotation = math.random(0, 360)
			p.BackgroundColor3 = palette[((i - 1) % #palette) + 1]
			p.BorderSizePixel = 0
			p.ZIndex = 50
			p.Parent = rewardConfettiLayer
			addCorner(p, if i % 2 == 0 then sz else 4)
			local ang = (i / 22) * math.pi * 2 + (math.random() - 0.5) * 0.3
			local dist = math.random(150, 330)
			local tw = TweenService:Create(p, TweenInfo.new(0.55 + math.random() * 0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, math.cos(ang) * dist, 0.48, math.sin(ang) * dist),
				Size = UDim2.fromOffset(2, 2),
				Rotation = p.Rotation + math.random(-220, 220),
				BackgroundTransparency = 1,
			})
			tw:Play()
			tw.Completed:Connect(function()
				if p.Parent then p:Destroy() end
			end)
		end
	end

	-- =========================================================================
	-- 🏁 LIVE 60s BOING TOURNAMENT BANNER + 👥 FRIEND BOOST PILL!
	-- =========================================================================
	local tourneyPill = Instance.new("Frame")
	tourneyPill.Name = "TournamentBanner"
	tourneyPill.AnchorPoint = Vector2.new(0.5, 0)
	tourneyPill.Position = UDim2.new(0.5, 0, 0, 178)
	tourneyPill.Size = UDim2.fromOffset(390, 30)
	tourneyPill.BackgroundColor3 = Color3.fromRGB(48, 24, 14)
	tourneyPill.Visible = false
	tourneyPill.ZIndex = 24
	tourneyPill.Parent = parentGui
	addCorner(tourneyPill, 18)
	addStroke(tourneyPill, Color3.fromRGB(255, 206, 52), 2.6, 0)

	local tourneyLbl = Instance.new("TextLabel")
	tourneyLbl.BackgroundTransparency = 1
	tourneyLbl.Position = UDim2.fromOffset(12, 0)
	tourneyLbl.Size = UDim2.new(1, -24, 1, 0)
	tourneyLbl.Font = Enum.Font.GothamBlack
	tourneyLbl.Text = "🏁 BOING TOURNAMENT 01:00!"
	tourneyLbl.TextColor3 = Color3.fromRGB(255, 232, 110)
	tourneyLbl.TextScaled = true
	tourneyLbl.ZIndex = 25
	tourneyLbl.Parent = tourneyPill

	local friendPill = Instance.new("TextLabel")
	friendPill.Name = "FriendBoostPill"
	friendPill.AnchorPoint = Vector2.new(1, 0)
	-- Sits cleanly 8px BELOW Target Upgrade card (Y = 64..140 -> 148), ZERO overlap!
	friendPill.Position = UDim2.new(1, -22, 0, 148)
	friendPill.Size = UDim2.fromOffset(264, 28)
	friendPill.BackgroundColor3 = Color3.fromRGB(24, 28, 56)
	friendPill.BackgroundTransparency = 0.10
	friendPill.Font = Enum.Font.GothamBold
	friendPill.Text = "👥 Teman: 0 (+10% Koin & Luck/Teman)"
	friendPill.TextColor3 = Color3.fromRGB(165, 232, 255)
	friendPill.TextSize = 11
	friendPill.ZIndex = 22
	friendPill.Parent = parentGui
	addCorner(friendPill, 12)
	addStroke(friendPill, Color3.fromRGB(72, 186, 255), 1.8, 0.2)

	-- =========================================================================
	-- 2. COMPACT SLEEK BOTTOM-CENTER-RIGHT RETENTION BAR (4 Clean Pills!)
	--    Sits cleanly along top-right below topbar so it NEVER overlaps left or right docks!
	-- =========================================================================
	local barHost = Instance.new("Frame")
	barHost.Name = "RetentionQuickBar"
	barHost.AnchorPoint = Vector2.new(1, 0)
	barHost.Position = UDim2.new(1, -22, 0, 12)
	barHost.Size = UDim2.fromOffset(594, 44)
	barHost.BackgroundTransparency = 1
	barHost.ZIndex = 22
	barHost.Parent = parentGui

	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	barLayout.Padding = UDim.new(0, 8)
	barLayout.Parent = barHost

	local function makeMiniBtn(icon: string, labelText: string, c1: Color3, c2: Color3): (TextButton, Frame)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(112, 42)
		b.BackgroundColor3 = c1
		b.AutoButtonColor = false
		b.Text = ""
		b.ZIndex = 23
		b.Parent = barHost
		addCorner(b, 14)
		addStroke(b, Color3.fromRGB(30, 27, 58), 2.8, 0)
		addGrad(b, c1, c2, 90)

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.new(1, -8, 1, 0)
		lbl.Position = UDim2.fromOffset(4, 0)
		lbl.Font = Enum.Font.GothamBlack
		lbl.Text = icon .. " " .. labelText
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
		lbl.TextStrokeTransparency = 0.1
		lbl.TextSize = 13
		lbl.ZIndex = 24
		lbl.Parent = b

		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(1, 0)
		dot.Position = UDim2.new(1, 4, 0, -4)
		dot.Size = UDim2.fromOffset(14, 14)
		dot.BackgroundColor3 = Color3.fromRGB(255, 52, 72)
		dot.Visible = false
		dot.ZIndex = 25
		dot.Parent = b
		addCorner(dot, 7)
		addStroke(dot, Color3.fromRGB(255, 255, 255), 2, 0)

		b.MouseEnter:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(118, 45) }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(112, 42) }):Play()
		end)
		return b, dot
	end

	local btnIndexCodes, _ = makeMiniBtn("📚", "INDEX", Color3.fromRGB(78, 178, 255), Color3.fromRGB(42, 118, 232))
	local btnSeasonTop, seasonDot = makeMiniBtn("🎫", "SEASON", Color3.fromRGB(182, 102, 255), Color3.fromRGB(118, 52, 224))
	local btnTrails, _ = makeMiniBtn("✨", "TRAIL", Color3.fromRGB(255, 102, 188), Color3.fromRGB(198, 46, 148))
	local btnWheel, wheelDot = makeMiniBtn("🎡", "WHEEL", Color3.fromRGB(255, 198, 52), Color3.fromRGB(238, 118, 36))
	local btnTrade, tradeDot = makeMiniBtn("🤝", "TRADE", Color3.fromRGB(68, 224, 132), Color3.fromRGB(32, 168, 86))

	-- =========================================================================
	-- 3. SHARED MODAL SHELL (Index / Codes / Season Pass / Global Top / Wheel / Trade!)
	-- =========================================================================
	local modalOverlay = Instance.new("Frame")
	modalOverlay.Name = "RetentionModalOverlay"
	modalOverlay.Size = UDim2.fromScale(1, 1)
	modalOverlay.BackgroundColor3 = Color3.fromRGB(10, 8, 26)
	modalOverlay.BackgroundTransparency = 0.28
	modalOverlay.Visible = false
	modalOverlay.Active = true
	modalOverlay.ZIndex = 34
	modalOverlay.Parent = parentGui

	local modalPanel = Instance.new("Frame")
	modalPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	modalPanel.Position = UDim2.fromScale(0.5, 0.5)
	modalPanel.Size = UDim2.fromOffset(700, 560)
	modalPanel.BackgroundColor3 = Color3.fromRGB(255, 246, 230)
	modalPanel.ZIndex = 35
	modalPanel.Parent = modalOverlay
	addCorner(modalPanel, 28)
	addStroke(modalPanel, Color3.fromRGB(30, 27, 58), 4.5, 0)

	-- Phone-friendly: shrink the big modal so it always fits the screen (never cut off top/bottom)
	;(function()
		local ws = game:GetService("Workspace")
		local sc = Instance.new("UIScale")
		sc.Parent = modalPanel
		local function upd(): ()
			local cam = ws.CurrentCamera
			if not cam then
				return
			end
			local vp = cam.ViewportSize
			sc.Scale = math.clamp(math.min(vp.X / 780, vp.Y / 620), 0.38, 1)
		end
		upd()
		local function bind(): ()
			local cam = ws.CurrentCamera
			if cam then
				cam:GetPropertyChangedSignal("ViewportSize"):Connect(upd)
				upd()
			end
		end
		ws:GetPropertyChangedSignal("CurrentCamera"):Connect(bind)
		bind()
	end)()

	local modalHeader = Instance.new("Frame")
	modalHeader.Size = UDim2.new(1, 0, 0, 64)
	modalHeader.BackgroundColor3 = Color3.fromRGB(68, 152, 255)
	modalHeader.BorderSizePixel = 0
	modalHeader.ZIndex = 36
	modalHeader.Parent = modalPanel
	addCorner(modalHeader, 24)

	local modalTitle = Instance.new("TextLabel")
	modalTitle.BackgroundTransparency = 1
	modalTitle.Position = UDim2.fromOffset(22, 0)
	modalTitle.Size = UDim2.new(1, -92, 1, 0)
	modalTitle.Font = Enum.Font.GothamBlack
	modalTitle.Text = "📚 INDEX & KODE"
	modalTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	modalTitle.TextStrokeColor3 = Color3.fromRGB(30, 27, 58)
	modalTitle.TextStrokeTransparency = 0
	modalTitle.TextSize = 23
	modalTitle.TextXAlignment = Enum.TextXAlignment.Left
	modalTitle.ZIndex = 37
	modalTitle.Parent = modalHeader

	local modalClose = Instance.new("TextButton")
	modalClose.AnchorPoint = Vector2.new(1, 0.5)
	modalClose.Position = UDim2.new(1, -14, 0.5, 0)
	modalClose.Size = UDim2.fromOffset(42, 42)
	modalClose.BackgroundColor3 = Color3.fromRGB(255, 82, 86)
	modalClose.Font = Enum.Font.GothamBlack
	modalClose.Text = "X"
	modalClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	modalClose.TextSize = 20
	modalClose.ZIndex = 38
	modalClose.Parent = modalHeader
	addCorner(modalClose, 13)
	addStroke(modalClose, Color3.fromRGB(30, 27, 58), 2.8, 0)
	modalClose.Activated:Connect(function()
		cbs.OnPlaySound("Click")
		modalOverlay.Visible = false
	end)

	local tabRow = Instance.new("Frame")
	tabRow.BackgroundTransparency = 1
	tabRow.Position = UDim2.fromOffset(20, 72)
	tabRow.Size = UDim2.new(1, -40, 0, 38)
	tabRow.ZIndex = 36
	tabRow.Parent = modalPanel
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 10)
	tabLayout.Parent = tabRow

	local bodyHost = Instance.new("Frame")
	bodyHost.BackgroundTransparency = 1
	bodyHost.Position = UDim2.fromOffset(18, 118)
	bodyHost.Size = UDim2.new(1, -36, 1, -134)
	bodyHost.ZIndex = 36
	bodyHost.Parent = modalPanel

	local activeTab = "Index"

	local function clearChildren(inst: Instance): ()
		for _, ch in ipairs(inst:GetChildren()) do
			if not ch:IsA("UIListLayout") and not ch:IsA("UIGridLayout") and not ch:IsA("UIPadding") then
				ch:Destroy()
			end
		end
	end

	local function invokeServer(action: string, argA: any?, argB: any?): (boolean, boolean, any, any)
		if not retFunc then
			return false, false, "Remote belum siap.", nil
		end
		return pcall(function()
			return retFunc:InvokeServer(action, argA, argB)
		end)
	end

	local rebuildModal: () -> ()

	local function addSubTab(id: string, label: string, col: Color3): ()
		local tb = Instance.new("TextButton")
		tb.Size = UDim2.fromOffset(166, 36)
		tb.BackgroundColor3 = if activeTab == id then col else Color3.fromRGB(232, 224, 208)
		tb.Font = Enum.Font.GothamBlack
		tb.Text = label
		tb.TextColor3 = if activeTab == id then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(48, 42, 82)
		tb.TextSize = 14
		tb.ZIndex = 37
		tb.Parent = tabRow
		addCorner(tb, 12)
		addStroke(tb, Color3.fromRGB(30, 27, 58), 2.2, 0)
		tb.Activated:Connect(function()
			cbs.OnPlaySound("Click")
			activeTab = id
			rebuildModal()
		end)
	end

	-- =========================================================================
	-- TAB RENDERERS (Clean Modular Functions -> Zero Register Bloat!)
	-- =========================================================================
	local function renderIndexTab(): ()
		local prof = state.Profile
		local discovered = 0
		local items: { { Name: string, Icon: string, Owned: boolean, Tag: string, Folder: string?, ModelName: string? } } = {}

		local SHOE_MODELS: { [string]: string } = {
			SandalJepit = "Shoe_T1_SandalJepit",
			SepatuOlahraga = "Shoe_T2_SepatuOlahraga",
			SepatuPer = "Shoe_T3_SepatuPer",
			SepatuRoket = "Shoe_T4_SepatuRoket",
			SepatuPetir = "Shoe_T5_SepatuPetir",
			SepatuNaga = "Shoe_T6_SepatuNaga",
			SepatuKosmik = "Shoe_T7_SepatuKosmik",
			SepatuDewa = "Shoe_T8_SepatuDewa",
		}
		local WING_MODELS: { [string]: string } = {
			SayapKertas = "Wing_T2_SayapKertas",
			SayapKupu = "Wing_T3_SayapKupu",
			SayapMalaikat = "Wing_T4_SayapMalaikat",
			SayapJet = "Wing_T5_SayapJet",
			SayapNaga = "Wing_T6_SayapNaga",
			SayapGalaksi = "Wing_T7_SayapGalaksi",
			SayapDewa = "Wing_T8_SayapDewa",
		}

		for _, b in ipairs(BounceConfig.BED_TIERS) do
			local own = prof and prof.OwnedBeds and prof.OwnedBeds[b.Id] == true
			if own then discovered += 1 end
			table.insert(items, { Name = b.Name, Icon = "🛏️", Owned = own, Tag = "KASUR", Folder = "BedModels", ModelName = BounceConfig.BED_MODEL_NAMES[b.Id] })
		end
		for _, s in ipairs(BounceConfig.SHOE_TIERS) do
			local own = prof and prof.OwnedShoes and prof.OwnedShoes[s.Id] == true
			if own then discovered += 1 end
			table.insert(items, { Name = s.Name, Icon = "👟", Owned = own, Tag = "SEPATU", Folder = "PropModels", ModelName = SHOE_MODELS[s.Id] })
		end
		for _, w in ipairs(BounceConfig.WING_TIERS) do
			local own = prof and prof.OwnedWings and prof.OwnedWings[w.Id] == true
			if own then discovered += 1 end
			table.insert(items, { Name = w.Name, Icon = "✨", Owned = own, Tag = "SAYAP", Folder = "PropModels", ModelName = WING_MODELS[w.Id] })
		end
		for _, p in ipairs(BounceConfig.PETS) do
			local own = prof and prof.DiscoveredPets and prof.DiscoveredPets[p.Id] == true
			if own then discovered += 1 end
			table.insert(items, { Name = p.Name, Icon = p.Icon, Owned = own, Tag = p.Rarity, Folder = "PropModels", ModelName = "Pet_" .. p.Id })
		end

		local function mountIndex3D(box: GuiObject, folderName: string?, modelName: string?, owned: boolean): boolean
			if not folderName or not modelName then return false end
			local fld = ReplicatedStorage:FindFirstChild(folderName)
			local tpl = if fld then fld:FindFirstChild(modelName) else nil
			if not tpl or not tpl:IsA("Model") then return false end

			local vp = Instance.new("ViewportFrame")
			vp.Size = UDim2.fromScale(1, 1)
			vp.BackgroundTransparency = 1
			vp.Ambient = if owned then Color3.fromRGB(195, 205, 230) else Color3.fromRGB(0, 0, 0)
			vp.LightColor = if owned then Color3.fromRGB(255, 250, 236) else Color3.fromRGB(0, 0, 0)
			vp.LightDirection = Vector3.new(-0.45, -0.68, -0.82)
			vp.ZIndex = box.ZIndex + 1
			vp.Parent = box

			local wm = Instance.new("WorldModel")
			wm.Parent = vp
			local cl = tpl:Clone()
			for _, d in ipairs(cl:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CastShadow = false
					if not owned then
						local sm = d:FindFirstChildOfClass("SpecialMesh")
						if sm then sm.TextureId = "" end
						d.Color = Color3.fromRGB(26, 22, 46)
						d.Material = Enum.Material.SmoothPlastic
					end
				end
			end
			cl.Parent = wm
			local bbCF, bbSize = cl:GetBoundingBox()
			local maxDim = math.max(bbSize.X, bbSize.Y, bbSize.Z, 0.1)
			cl.WorldPivot = CFrame.new(bbCF.Position)
			cl:PivotTo(CFrame.Angles(0, math.rad(30), 0))
			local cam = Instance.new("Camera")
			cam.FieldOfView = 36
			cam.CFrame = CFrame.lookAt(Vector3.new(0, maxDim * 0.25, maxDim * 1.9), Vector3.new(0, 0, 0))
			cam.Parent = vp
			vp.CurrentCamera = cam
			return true
		end

		local total = #items
		local pct = if total > 0 then math.floor((discovered / total) * 100) else 0

		local progBanner = Instance.new("Frame")
		progBanner.Size = UDim2.new(1, 0, 0, 74)
		progBanner.BackgroundColor3 = Color3.fromRGB(30, 27, 58)
		progBanner.ZIndex = 37
		progBanner.Parent = bodyHost
		addCorner(progBanner, 16)
		addStroke(progBanner, Color3.fromRGB(78, 178, 255), 2.4, 0)

		local pTxt = Instance.new("TextLabel")
		pTxt.BackgroundTransparency = 1
		pTxt.Position = UDim2.fromOffset(14, 6)
		pTxt.Size = UDim2.new(1, -28, 0, 24)
		pTxt.Font = Enum.Font.GothamBlack
		pTxt.Text = string.format("📖 KOLEKSI INDEX: %d / %d (%d%%) — Bonus Permanen Aktif Otomatis!", discovered, total, pct)
		pTxt.TextColor3 = Color3.fromRGB(255, 232, 120)
		pTxt.TextSize = 14
		pTxt.TextXAlignment = Enum.TextXAlignment.Left
		pTxt.ZIndex = 38
		pTxt.Parent = progBanner

		local msRow = Instance.new("Frame")
		msRow.BackgroundTransparency = 1
		msRow.Position = UDim2.fromOffset(12, 34)
		msRow.Size = UDim2.new(1, -24, 0, 32)
		msRow.ZIndex = 38
		msRow.Parent = progBanner
		local msLay = Instance.new("UIListLayout")
		msLay.FillDirection = Enum.FillDirection.Horizontal
		msLay.Padding = UDim.new(0, 6)
		msLay.Parent = msRow

		for _, ms in ipairs(BounceConfig.INDEX_MILESTONES) do
			local unlocked = pct >= ms.Percent
			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.new(0.242, 0, 1, 0)
			pill.BackgroundColor3 = if unlocked then Color3.fromRGB(46, 206, 108) else Color3.fromRGB(54, 48, 92)
			pill.Font = Enum.Font.GothamBlack
			pill.Text = (if unlocked then "✔ " else "🔒 ") .. ms.Percent .. "%: " .. ms.Desc
			pill.TextColor3 = Color3.fromRGB(255, 255, 255)
			pill.TextScaled = true
			pill.ZIndex = 39
			pill.Parent = msRow
			addCorner(pill, 9)
		end

		local sc = Instance.new("ScrollingFrame")
		sc.Position = UDim2.fromOffset(0, 82)
		sc.Size = UDim2.new(1, 0, 1, -82)
		sc.BackgroundTransparency = 1
		sc.ScrollBarThickness = 8
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.CanvasSize = UDim2.fromOffset(0, 0)
		sc.ZIndex = 37
		sc.Parent = bodyHost

		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.fromOffset(154, 82)
		g.CellPadding = UDim2.fromOffset(10, 10)
		g.Parent = sc

		for _, it in ipairs(items) do
			local tile = Instance.new("Frame")
			tile.BackgroundColor3 = if it.Owned then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(220, 214, 204)
			tile.ZIndex = 38
			tile.Parent = sc
			addCorner(tile, 14)
			addStroke(tile, if it.Owned then Color3.fromRGB(56, 204, 112) else Color3.fromRGB(150, 146, 168), 2.4, 0)

			local thumbBox = Instance.new("Frame")
			thumbBox.Position = UDim2.fromOffset(8, 12)
			thumbBox.Size = UDim2.fromOffset(56, 56)
			thumbBox.BackgroundColor3 = if it.Owned then Color3.fromRGB(32, 28, 62) else Color3.fromRGB(190, 184, 198)
			thumbBox.ZIndex = 39
			thumbBox.Parent = tile
			addCorner(thumbBox, 12)

			if not mountIndex3D(thumbBox, it.Folder, it.ModelName, it.Owned) then
				local ic = Instance.new("TextLabel")
				ic.BackgroundTransparency = 1
				ic.Size = UDim2.fromScale(1, 1)
				ic.Font = Enum.Font.GothamBlack
				ic.Text = if it.Owned then it.Icon else "❓"
				ic.TextSize = 26
				ic.ZIndex = 40
				ic.Parent = thumbBox
			end

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(70, 10)
			nm.Size = UDim2.new(1, -76, 0, 38)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = if it.Owned then it.Name else "???"
			nm.TextColor3 = if it.Owned then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(115, 110, 136)
			nm.TextWrapped = true
			nm.TextScaled = true
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.ZIndex = 39
			nm.Parent = tile

			local tg = Instance.new("TextLabel")
			tg.BackgroundTransparency = 1
			tg.Position = UDim2.fromOffset(70, 52)
			tg.Size = UDim2.new(1, -76, 0, 20)
			tg.Font = Enum.Font.GothamBold
			tg.Text = if it.Owned then ("✔ " .. it.Tag) else ("🔒 " .. it.Tag)
			tg.TextColor3 = if it.Owned then Color3.fromRGB(32, 168, 86) else Color3.fromRGB(125, 120, 146)
			tg.TextSize = 11
			tg.TextXAlignment = Enum.TextXAlignment.Left
			tg.ZIndex = 39
			tg.Parent = tile
		end
	end

	local function renderCodesTab(): ()
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 174)
		card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		card.ZIndex = 37
		card.Parent = bodyHost
		addCorner(card, 20)
		addStroke(card, Color3.fromRGB(78, 178, 255), 3, 0)

		local ttl = Instance.new("TextLabel")
		ttl.BackgroundTransparency = 1
		ttl.Position = UDim2.fromOffset(18, 14)
		ttl.Size = UDim2.new(1, -36, 0, 28)
		ttl.Font = Enum.Font.GothamBlack
		ttl.Text = "🎁 MASUKKAN KODE PROMO / TIKTOK / DISCORD!"
		ttl.TextColor3 = Color3.fromRGB(30, 27, 58)
		ttl.TextSize = 18
		ttl.TextXAlignment = Enum.TextXAlignment.Left
		ttl.ZIndex = 38
		ttl.Parent = card

		local box = Instance.new("TextBox")
		box.Position = UDim2.fromOffset(18, 52)
		box.Size = UDim2.new(1, -186, 0, 52)
		box.BackgroundColor3 = Color3.fromRGB(244, 240, 232)
		box.Font = Enum.Font.GothamBlack
		box.PlaceholderText = "Ketik kode di sini... (contoh: BOING2026)"
		box.Text = ""
		box.TextColor3 = Color3.fromRGB(30, 27, 58)
		box.TextSize = 18
		box.ClearTextOnFocus = false
		box.ZIndex = 38
		box.Parent = card
		addCorner(box, 14)
		addStroke(box, Color3.fromRGB(30, 27, 58), 2.5, 0)

		local statusLbl = Instance.new("TextLabel")
		statusLbl.BackgroundTransparency = 1
		statusLbl.Position = UDim2.fromOffset(18, 114)
		statusLbl.Size = UDim2.new(1, -36, 0, 44)
		statusLbl.Font = Enum.Font.GothamBold
		statusLbl.Text = "💡 Tips: Coba kode BOING2026, SULTAN, LUCKY777, SPACEBOING, atau GRATIS!"
		statusLbl.TextColor3 = Color3.fromRGB(84, 88, 120)
		statusLbl.TextSize = 14
		statusLbl.TextWrapped = true
		statusLbl.TextXAlignment = Enum.TextXAlignment.Left
		statusLbl.ZIndex = 38
		statusLbl.Parent = card

		local claimBtn = Instance.new("TextButton")
		claimBtn.AnchorPoint = Vector2.new(1, 0)
		claimBtn.Position = UDim2.new(1, -18, 0, 52)
		claimBtn.Size = UDim2.fromOffset(146, 52)
		claimBtn.BackgroundColor3 = Color3.fromRGB(46, 212, 108)
		claimBtn.Font = Enum.Font.GothamBlack
		claimBtn.Text = "🎁 KLAIM!"
		claimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		claimBtn.TextSize = 18
		claimBtn.ZIndex = 38
		claimBtn.Parent = card
		addCorner(claimBtn, 14)
		addStroke(claimBtn, Color3.fromRGB(30, 27, 58), 2.8, 0)

		claimBtn.Activated:Connect(function()
			local code = box.Text
			if string.gsub(code, "%s+", "") == "" then
				statusLbl.Text = "Ketik kode dulu ya!"
				statusLbl.TextColor3 = Color3.fromRGB(225, 65, 72)
				return
			end
			local ok, success, msg, prof = invokeServer("RedeemCode", code)
			if ok and type(prof) == "table" then
				state.Profile = prof
				cbs.OnProfileUpdated(prof)
			end
			statusLbl.Text = tostring(msg or "Gagal.")
			if ok and success then
				statusLbl.TextColor3 = Color3.fromRGB(28, 168, 86)
				cbs.OnPlaySound("Win")
				cbs.OnToast(tostring(msg), true)
				box.Text = ""
				showRewardCelebration("🎁", "KODE " .. string.upper((string.gsub(code, "%s+", ""))) .. " SUKSES!", tostring(msg or "Hadiah masuk akun!"), Color3.fromRGB(56, 217, 108))
			else
				statusLbl.TextColor3 = Color3.fromRGB(225, 65, 72)
				cbs.OnPlaySound("Error")
			end
		end)

		-- Active Promo Code Status Cards below
		local list = Instance.new("Frame")
		list.BackgroundTransparency = 1
		list.Position = UDim2.fromOffset(0, 188)
		list.Size = UDim2.new(1, 0, 1, -188)
		list.ZIndex = 37
		list.Parent = bodyHost
		local lay = Instance.new("UIGridLayout")
		lay.CellSize = UDim2.fromOffset(210, 68)
		lay.CellPadding = UDim2.fromOffset(12, 10)
		lay.Parent = list

		for codeKey, cDef in pairs(BounceConfig.REDEEM_CODES) do
			local used = state.Profile and state.Profile.RedeemedCodes and state.Profile.RedeemedCodes[codeKey] == true
			local chip = Instance.new("TextButton")
			chip.BackgroundColor3 = if used then Color3.fromRGB(224, 220, 212) else Color3.fromRGB(255, 255, 255)
			chip.Text = ""
			chip.ZIndex = 38
			chip.Parent = list
			addCorner(chip, 14)
			addStroke(chip, if used then Color3.fromRGB(160, 155, 175) else Color3.fromRGB(255, 184, 48), 2.2, 0)

			local kLbl = Instance.new("TextLabel")
			kLbl.BackgroundTransparency = 1
			kLbl.Position = UDim2.fromOffset(10, 6)
			kLbl.Size = UDim2.new(1, -20, 0, 24)
			kLbl.Font = Enum.Font.GothamBlack
			kLbl.Text = (if used then "✔ " else "🔑 ") .. codeKey
			kLbl.TextColor3 = if used then Color3.fromRGB(120, 118, 138) else Color3.fromRGB(30, 27, 58)
			kLbl.TextSize = 15
			kLbl.TextXAlignment = Enum.TextXAlignment.Left
			kLbl.ZIndex = 39
			kLbl.Parent = chip

			local dLbl = Instance.new("TextLabel")
			dLbl.BackgroundTransparency = 1
			dLbl.Position = UDim2.fromOffset(10, 32)
			dLbl.Size = UDim2.new(1, -20, 0, 28)
			dLbl.Font = Enum.Font.GothamBold
			dLbl.Text = if used then "Sudah diklaim!" else cDef.Title
			dLbl.TextColor3 = Color3.fromRGB(84, 88, 120)
			dLbl.TextScaled = true
			dLbl.TextXAlignment = Enum.TextXAlignment.Left
			dLbl.ZIndex = 39
			dLbl.Parent = chip

			chip.Activated:Connect(function()
				if not used then
					box.Text = codeKey
					cbs.OnPlaySound("Click")
				end
			end)
		end
	end

	local function renderSeasonTab(): ()
		local prof = state.Profile
		local xp = if prof and type(prof.SeasonXP) == "number" then prof.SeasonXP else 0
		local lv = BounceConfig.GetSeasonLevelFromXP(xp)
		local hasPrem = prof and prof.HasSeasonPremium == true

		local topBar = Instance.new("Frame")
		topBar.Size = UDim2.new(1, 0, 0, 74)
		topBar.BackgroundColor3 = Color3.fromRGB(32, 22, 68)
		topBar.ZIndex = 37
		topBar.Parent = bodyHost
		addCorner(topBar, 16)
		addStroke(topBar, Color3.fromRGB(255, 198, 52), 2.5, 0)

		local sLbl = Instance.new("TextLabel")
		sLbl.BackgroundTransparency = 1
		sLbl.Position = UDim2.fromOffset(16, 8)
		sLbl.Size = UDim2.new(1, -210, 0, 28)
		sLbl.Font = Enum.Font.GothamBlack
		sLbl.Text = string.format("%s  •  LV.%d / 30", BounceConfig.SEASON_PASS_NAME, lv)
		sLbl.TextColor3 = Color3.fromRGB(255, 228, 92)
		sLbl.TextSize = 16
		sLbl.TextXAlignment = Enum.TextXAlignment.Left
		sLbl.ZIndex = 38
		sLbl.Parent = topBar

		local nextTier = BounceConfig.SEASON_PASS_TIERS[math.min(30, lv + 1)]
		local xpTxt = Instance.new("TextLabel")
		xpTxt.BackgroundTransparency = 1
		xpTxt.Position = UDim2.fromOffset(16, 38)
		xpTxt.Size = UDim2.new(1, -210, 0, 24)
		xpTxt.Font = Enum.Font.GothamBold
		xpTxt.Text = string.format("XP: %d / %d (Loncat terus buat naik level Season!)", xp, if nextTier then nextTier.RequiredXP else xp)
		xpTxt.TextColor3 = Color3.fromRGB(215, 224, 255)
		xpTxt.TextSize = 13
		xpTxt.TextXAlignment = Enum.TextXAlignment.Left
		xpTxt.ZIndex = 38
		xpTxt.Parent = topBar

		local premBtn = Instance.new("TextButton")
		premBtn.AnchorPoint = Vector2.new(1, 0.5)
		premBtn.Position = UDim2.new(1, -12, 0.5, 0)
		premBtn.Size = UDim2.fromOffset(182, 48)
		premBtn.BackgroundColor3 = if hasPrem then Color3.fromRGB(255, 198, 52) else Color3.fromRGB(255, 78, 178)
		premBtn.Font = Enum.Font.GothamBlack
		premBtn.Text = if hasPrem then "👑 PREMIUM AKTIF" else string.format("👑 PREMIUM R$ %d", BounceConfig.MONETIZATION.SeasonPremiumPriceRobux)
		premBtn.TextColor3 = if hasPrem then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(255, 255, 255)
		premBtn.TextSize = 14
		premBtn.ZIndex = 38
		premBtn.Parent = topBar
		addCorner(premBtn, 14)
		addStroke(premBtn, Color3.fromRGB(255, 255, 255), 2.2, 0)
		premBtn.Activated:Connect(function()
			if hasPrem then return end
			local ok, success, msg, newProf = invokeServer("BuySeasonPremium")
			if ok and type(newProf) == "table" then
				state.Profile = newProf
				cbs.OnProfileUpdated(newProf)
			end
			cbs.OnPlaySound(if ok and success then "Win" else "Click")
			cbs.OnToast(tostring(msg or ""), ok and success)
			rebuildModal()
		end)

		local sc = Instance.new("ScrollingFrame")
		sc.Position = UDim2.fromOffset(0, 82)
		sc.Size = UDim2.new(1, 0, 1, -82)
		sc.BackgroundTransparency = 1
		sc.ScrollBarThickness = 8
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.CanvasSize = UDim2.fromOffset(0, 0)
		sc.ZIndex = 37
		sc.Parent = bodyHost
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 8)
		lay.Parent = sc

		for _, tier in ipairs(BounceConfig.SEASON_PASS_TIERS) do
			local reached = xp >= tier.RequiredXP
			local k = tostring(tier.Level)
			local freeClaimed = prof and prof.ClaimedSeasonFree and prof.ClaimedSeasonFree[k] == true
			local premClaimed = prof and prof.ClaimedSeasonPrem and prof.ClaimedSeasonPrem[k] == true

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 68)
			row.BackgroundColor3 = if reached then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(232, 226, 214)
			row.ZIndex = 38
			row.Parent = sc
			addCorner(row, 14)
			addStroke(row, if reached then Color3.fromRGB(165, 92, 255) else Color3.fromRGB(170, 165, 185), 2.2, 0)

			local lvBadge = Instance.new("TextLabel")
			lvBadge.Position = UDim2.fromOffset(8, 12)
			lvBadge.Size = UDim2.fromOffset(58, 44)
			lvBadge.BackgroundColor3 = if reached then Color3.fromRGB(132, 62, 245) else Color3.fromRGB(95, 92, 120)
			lvBadge.Font = Enum.Font.GothamBlack
			lvBadge.Text = "LV." .. k
			lvBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
			lvBadge.TextSize = 15
			lvBadge.ZIndex = 39
			lvBadge.Parent = row
			addCorner(lvBadge, 11)

			local function makeTrackBtn(xOff: number, wPx: number, item: BounceConfig.SeasonRewardItem, track: string, isClaimed: boolean, lockedPrem: boolean): ()
				local b = Instance.new("TextButton")
				b.Position = UDim2.fromOffset(xOff, 8)
				b.Size = UDim2.fromOffset(wPx, 52)
				b.BackgroundColor3 = if isClaimed
					then Color3.fromRGB(255, 206, 68)
					elseif reached and not lockedPrem then Color3.fromRGB(46, 212, 108)
					elseif track == "Premium" then Color3.fromRGB(62, 34, 98)
					else Color3.fromRGB(145, 148, 172)
				b.Font = Enum.Font.GothamBlack
				local prefix = if isClaimed then "✔ " elseif lockedPrem then "🔒👑 " elseif reached then "🎁 " else ""
				b.Text = string.format("%s%s %s", prefix, item.Icon, item.Label)
				b.TextColor3 = if isClaimed then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(255, 255, 255)
				b.TextSize = 13
				b.TextWrapped = true
				b.ZIndex = 39
				b.Parent = row
				addCorner(b, 12)
				addStroke(b, Color3.fromRGB(30, 27, 58), 2, 0)
				b.Activated:Connect(function()
					if isClaimed or not reached then return end
					if lockedPrem then
						cbs.OnToast("Buka Season Pass Premium (R$ 299) dulu!", false)
						return
					end
					local ok, success, msg, res = invokeServer("ClaimSeasonTier", tier.Level, track)
					if ok and type(res) == "table" and type(res.Profile) == "table" then
						state.Profile = res.Profile
						cbs.OnProfileUpdated(res.Profile)
						if type(res.HatchedPetId) == "string" then
							modalOverlay.Visible = false
							cbs.OnShowEggReveal(res.HatchedPetId, res.IsDup == true, tostring(msg or ""), tostring(res.HatchedEggId or "Egg_Mythic"), tonumber(res.EvolveLvl) or 0)
						elseif success then
							showRewardCelebration(item.Icon, item.Label, string.format("Season Pass Lv.%d (%s) berhasil diklaim!", tier.Level, track), if track == "Premium" then Color3.fromRGB(255, 198, 52) else Color3.fromRGB(165, 92, 255))
						end
					end
					cbs.OnPlaySound(if ok and success then "Win" else "Error")
					cbs.OnToast(tostring(msg or ""), ok and success)
					if modalOverlay.Visible then
						rebuildModal()
					end
				end)
			end

			makeTrackBtn(76, 274, tier.Free, "Free", freeClaimed, false)
			makeTrackBtn(360, 286, tier.Premium, "Premium", premClaimed, not hasPrem)
		end
	end

	local function renderGlobalTab(): ()
		local sc = Instance.new("ScrollingFrame")
		sc.Size = UDim2.fromScale(1, 1)
		sc.BackgroundTransparency = 1
		sc.ScrollBarThickness = 8
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.CanvasSize = UDim2.fromOffset(0, 0)
		sc.ZIndex = 37
		sc.Parent = bodyHost
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 8)
		lay.Parent = sc

		if #state.GlobalRows == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 60)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamBlack
			empty.Text = "Belum ada rekor global. Ayo loncat setinggi mungkin!"
			empty.TextColor3 = Color3.fromRGB(70, 66, 102)
			empty.TextSize = 16
			empty.ZIndex = 38
			empty.Parent = sc
			return
		end

		for i, r in ipairs(state.GlobalRows) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 48)
			row.BackgroundColor3 = if i == 1 then Color3.fromRGB(255, 240, 178) elseif i <= 3 then Color3.fromRGB(242, 246, 255) else Color3.fromRGB(255, 255, 255)
			row.ZIndex = 38
			row.Parent = sc
			addCorner(row, 13)
			addStroke(row, if i == 1 then Color3.fromRGB(255, 196, 48) else Color3.fromRGB(205, 198, 224), 2.2, 0)

			local medal = if i == 1 then "🥇" elseif i == 2 then "🥈" elseif i == 3 then "🥉" else ("#" .. tostring(i))
			local nLbl = Instance.new("TextLabel")
			nLbl.BackgroundTransparency = 1
			nLbl.Position = UDim2.fromOffset(16, 0)
			nLbl.Size = UDim2.new(0.65, 0, 1, 0)
			nLbl.Font = Enum.Font.GothamBlack
			nLbl.Text = string.format("%s  %s", medal, r.Name)
			nLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
			nLbl.TextSize = 17
			nLbl.TextXAlignment = Enum.TextXAlignment.Left
			nLbl.ZIndex = 39
			nLbl.Parent = row

			local hLbl = Instance.new("TextLabel")
			hLbl.BackgroundTransparency = 1
			hLbl.AnchorPoint = Vector2.new(1, 0)
			hLbl.Position = UDim2.new(1, -16, 0, 0)
			hLbl.Size = UDim2.new(0.32, 0, 1, 0)
			hLbl.Font = Enum.Font.GothamBlack
			hLbl.Text = string.format("🚀 %d m", math.floor(r.Height))
			hLbl.TextColor3 = Color3.fromRGB(48, 128, 235)
			hLbl.TextSize = 17
			hLbl.TextXAlignment = Enum.TextXAlignment.Right
			hLbl.ZIndex = 39
			hLbl.Parent = row
		end
	end

	local function renderWheelTab(): ()
		local prof = state.Profile
		local hasDailyFree = prof and (prof.LastDailyWheelDay ~= state.TodayUtc)
		local tickets = if prof and type(prof.WheelSpins) == "number" then prof.WheelSpins else 0

		local slots = BounceConfig.DAILY_WHEEL_SLOTS
		local totalW = 0
		for _, s in ipairs(slots) do totalW += s.Weight end

		-- 1. LUXURY DARK COSMIC NEON ROULETTE REEL STAGE (CS:GO / Pet Sim 99 Style — 100% Upright & Crisp!)
		local reelFrame = Instance.new("Frame")
		reelFrame.Position = UDim2.fromOffset(0, 0)
		reelFrame.Size = UDim2.new(1, 0, 0, 148)
		reelFrame.BackgroundColor3 = Color3.fromRGB(18, 14, 42)
		reelFrame.ClipsDescendants = true
		reelFrame.ZIndex = 37
		reelFrame.Parent = bodyHost
		addCorner(reelFrame, 20)
		addStroke(reelFrame, Color3.fromRGB(255, 206, 52), 4, 0)

		-- Glowing Center Vertical Laser Line + Top & Bottom Golden Arrows!
		local laserLine = Instance.new("Frame")
		laserLine.AnchorPoint = Vector2.new(0.5, 0)
		laserLine.Position = UDim2.new(0.5, 0, 0, 0)
		laserLine.Size = UDim2.new(0, 4, 1, 0)
		laserLine.BackgroundColor3 = Color3.fromRGB(255, 224, 72)
		laserLine.BorderSizePixel = 0
		laserLine.ZIndex = 42
		laserLine.Parent = reelFrame

		local ptrTop = Instance.new("TextLabel")
		ptrTop.AnchorPoint = Vector2.new(0.5, 0)
		ptrTop.Position = UDim2.new(0.5, 0, 0, -4)
		ptrTop.Size = UDim2.fromOffset(30, 24)
		ptrTop.BackgroundTransparency = 1
		ptrTop.Font = Enum.Font.GothamBlack
		ptrTop.Text = "▼"
		ptrTop.TextColor3 = Color3.fromRGB(255, 224, 72)
		ptrTop.TextStrokeColor3 = Color3.fromRGB(30, 18, 48)
		ptrTop.TextStrokeTransparency = 0
		ptrTop.TextSize = 22
		ptrTop.ZIndex = 43
		ptrTop.Parent = reelFrame

		local ptrBot = Instance.new("TextLabel")
		ptrBot.AnchorPoint = Vector2.new(0.5, 1)
		ptrBot.Position = UDim2.new(0.5, 0, 1, 4)
		ptrBot.Size = UDim2.fromOffset(30, 24)
		ptrBot.BackgroundTransparency = 1
		ptrBot.Font = Enum.Font.GothamBlack
		ptrBot.Text = "▲"
		ptrBot.TextColor3 = Color3.fromRGB(255, 224, 72)
		ptrBot.TextStrokeColor3 = Color3.fromRGB(30, 18, 48)
		ptrBot.TextStrokeTransparency = 0
		ptrBot.TextSize = 22
		ptrBot.ZIndex = 43
		ptrBot.Parent = reelFrame

		local CARD_W = 114
		local CARD_GAP = 10
		local STEP_W = CARD_W + CARD_GAP
		local WIN_INDEX = 36
		local TOTAL_CARDS = 44

		local reelStrip = Instance.new("Frame")
		reelStrip.BackgroundTransparency = 1
		reelStrip.Position = UDim2.fromOffset(0, 14)
		reelStrip.Size = UDim2.fromOffset(TOTAL_CARDS * STEP_W, 120)
		reelStrip.ZIndex = 38
		reelStrip.Parent = reelFrame

		local function pickRandomSlot(): BounceConfig.WheelSlotDef
			return slots[math.random(1, #slots)]
		end

		local function populateReel(winSlotIdx: number?): Frame?
			for _, c in ipairs(reelStrip:GetChildren()) do c:Destroy() end
			local winCard: Frame? = nil
			for ci = 1, TOTAL_CARDS do
				local sDef: BounceConfig.WheelSlotDef
				if winSlotIdx and ci == WIN_INDEX then
					sDef = slots[winSlotIdx]
				elseif winSlotIdx and (ci == WIN_INDEX - 1 or ci == WIN_INDEX + 1) then
					-- Dramatic near-miss tease with Jackpot right next to the winner!
					sDef = slots[if ci == WIN_INDEX - 1 then #slots else math.max(1, #slots - 1)]
				else
					sDef = pickRandomSlot()
				end

				local pct = (sDef.Weight / math.max(totalW, 0.01)) * 100
				local pctStr = if pct < 1 then string.format("%.1f%%", pct) else string.format("%.0f%%", pct)

				local card = Instance.new("Frame")
				card.Position = UDim2.fromOffset((ci - 1) * STEP_W, 0)
				card.Size = UDim2.fromOffset(CARD_W, 120)
				card.BackgroundColor3 = Color3.fromRGB(32, 24, 66)
				card.ZIndex = 39
				card.Parent = reelStrip
				addCorner(card, 16)
				addStroke(card, sDef.Color, if sDef.IsJackpot then 3.5 else 2.5, 0)

				local topBar = Instance.new("Frame")
				topBar.Size = UDim2.new(1, 0, 0, 22)
				topBar.BackgroundColor3 = sDef.Color
				topBar.BorderSizePixel = 0
				topBar.ZIndex = 40
				topBar.Parent = card
				addCorner(topBar, 12)

				local pctLbl = Instance.new("TextLabel")
				pctLbl.BackgroundTransparency = 1
				pctLbl.Size = UDim2.fromScale(1, 1)
				pctLbl.Font = Enum.Font.GothamBlack
				pctLbl.Text = if sDef.IsJackpot then ("🔥 " .. pctStr) else pctStr
				pctLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
				pctLbl.TextStrokeColor3 = Color3.fromRGB(20, 14, 42)
				pctLbl.TextStrokeTransparency = 0.1
				pctLbl.TextSize = 11
				pctLbl.ZIndex = 41
				pctLbl.Parent = topBar

				local ico = Instance.new("TextLabel")
				ico.BackgroundTransparency = 1
				ico.Position = UDim2.fromOffset(0, 26)
				ico.Size = UDim2.new(1, 0, 0, 50)
				ico.Font = Enum.Font.GothamBlack
				ico.Text = sDef.Icon
				ico.TextSize = 36
				ico.ZIndex = 40
				ico.Parent = card

				local nm = Instance.new("TextLabel")
				nm.BackgroundTransparency = 1
				nm.Position = UDim2.fromOffset(6, 78)
				nm.Size = UDim2.new(1, -12, 0, 36)
				nm.Font = Enum.Font.GothamBlack
				nm.Text = sDef.Label
				nm.TextColor3 = Color3.fromRGB(255, 255, 255)
				nm.TextWrapped = true
				nm.TextScaled = true
				nm.ZIndex = 40
				nm.Parent = card

				if ci == WIN_INDEX then
					winCard = card
				end
			end
			reelStrip.Position = UDim2.fromOffset(0, 14)
			return winCard
		end
		populateReel(nil)

		-- 2. ACTION BUTTONS ROW (Free Daily Spin + R$ 29 Extra Spin + Live Status!)
		local actionRow = Instance.new("Frame")
		actionRow.BackgroundTransparency = 1
		actionRow.Position = UDim2.fromOffset(0, 158)
		actionRow.Size = UDim2.new(1, 0, 0, 56)
		actionRow.ZIndex = 37
		actionRow.Parent = bodyHost

		local resBanner = Instance.new("TextLabel")
		resBanner.BackgroundColor3 = Color3.fromRGB(28, 22, 58)
		resBanner.Position = UDim2.fromOffset(0, 222)
		resBanner.Size = UDim2.new(1, 0, 0, 30)
		resBanner.Font = Enum.Font.GothamBlack
		resBanner.Text = if hasDailyFree then "🎁 1x SPIN GRATIS HARI INI SIAP DIPUTAR!" elseif tickets > 0 then string.format("🎟️ Punya %d Tiket Spin Gratis!", tickets) else "Putar lagi pakai R$ 29 atau klaim Tiket dari Playtime & Season Pass!"
		resBanner.TextColor3 = Color3.fromRGB(255, 228, 92)
		resBanner.TextSize = 13
		resBanner.ZIndex = 38
		resBanner.Parent = bodyHost
		addCorner(resBanner, 11)

		local function triggerSpin(mode: string): ()
			if state.IsWheelSpinning then return end
			state.IsWheelSpinning = true
			local ok, success, msg, data = invokeServer("SpinWheel", mode)
			if not ok or not success or type(data) ~= "table" then
				state.IsWheelSpinning = false
				resBanner.Text = tostring(msg or "Gagal spin.")
				cbs.OnPlaySound("Error")
				return
			end

			local idx = tonumber(data.SlotIndex) or 1
			local slotDef = slots[idx]
			local winCard = populateReel(idx)

			local viewW = math.max(reelFrame.AbsoluteSize.X, 664)
			local jitter = math.random(-24, 24)
			local targetX = -((WIN_INDEX - 1) * STEP_W + CARD_W * 0.5) + (viewW * 0.5) + jitter

			resBanner.Text = "🎡 MEMUTAR ROULETTE KEBERUNTUNGAN..."
			resBanner.TextColor3 = Color3.fromRGB(115, 245, 255)

			task.spawn(function()
				local dur = 3.85
				local elapsed = 0.0
				local lastPassed = 0
				while elapsed < dur and reelStrip.Parent ~= nil do
					local dt = RunService.RenderStepped:Wait()
					elapsed = math.min(dur, elapsed + dt)
					local t = elapsed / dur
					local ease = 1 - ((1 - t) ^ 4.2)
					local curX = targetX * ease
					reelStrip.Position = UDim2.fromOffset(math.floor(curX), 14)

					local passed = math.floor(math.abs(curX) / STEP_W)
					if passed ~= lastPassed then
						lastPassed = passed
						cbs.OnPlaySound("Click")
						laserLine.BackgroundColor3 = if passed % 2 == 0 then Color3.fromRGB(255, 232, 92) else Color3.fromRGB(255, 92, 195)
					end
				end
				reelStrip.Position = UDim2.fromOffset(math.floor(targetX), 14)
				laserLine.BackgroundColor3 = Color3.fromRGB(255, 224, 72)

				if winCard and winCard.Parent then
					TweenService:Create(winCard, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
						BackgroundColor3 = Color3.fromRGB(68, 42, 128),
					}):Play()
				end
				task.wait(0.32)

				state.IsWheelSpinning = false
				state.Profile = data.Profile
				if type(data.TodayUtc) == "number" then state.TodayUtc = data.TodayUtc end
				cbs.OnProfileUpdated(data.Profile)
				cbs.OnPlaySound("Win")
				cbs.OnToast(tostring(msg or "🎉 MENANG!"), true)

				if type(data.HatchedPetId) == "string" then
					modalOverlay.Visible = false
					cbs.OnShowEggReveal(data.HatchedPetId, data.IsDup == true, tostring(msg or ""), tostring(data.HatchedEggId or "Egg_Galaksi"), tonumber(data.EvolveLvl) or 0)
				elseif slotDef then
					showRewardCelebration(
						slotDef.Icon,
						slotDef.Label,
						if slotDef.IsJackpot then "🔥 JACKPOT DAILY SPIN!! Hadiah masuk akun!" else "🎡 Hadiah Daily Spin masuk akunmu!",
						slotDef.Color
					)
					if modalOverlay.Visible and activeTab == "Wheel" then
						rebuildModal()
					end
				end
			end)
		end

		local freeBtn = Instance.new("TextButton")
		freeBtn.Position = UDim2.fromOffset(0, 0)
		freeBtn.Size = UDim2.new(0.5, -6, 1, 0)
		freeBtn.BackgroundColor3 = if (hasDailyFree or tickets > 0) then Color3.fromRGB(46, 212, 108) else Color3.fromRGB(130, 134, 158)
		freeBtn.Font = Enum.Font.GothamBlack
		freeBtn.Text = if hasDailyFree then "🎁 PUTAR GRATIS (1x/HARI)" elseif tickets > 0 then string.format("🎟️ PAKAI TIKET (%d)", tickets) else "✔ SPIN HARIAN TERPAKAI"
		freeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		freeBtn.TextStrokeColor3 = Color3.fromRGB(20, 16, 44)
		freeBtn.TextStrokeTransparency = 0.2
		freeBtn.TextSize = 16
		freeBtn.ZIndex = 38
		freeBtn.Parent = actionRow
		addCorner(freeBtn, 16)
		addStroke(freeBtn, Color3.fromRGB(30, 27, 58), 2.8, 0)
		if hasDailyFree or tickets > 0 then
			addGrad(freeBtn, Color3.fromRGB(78, 236, 128), Color3.fromRGB(32, 176, 86), 90)
		end
		freeBtn.Activated:Connect(function() triggerSpin("Free") end)

		local rbxBtn = Instance.new("TextButton")
		rbxBtn.Position = UDim2.new(0.5, 6, 0, 0)
		rbxBtn.Size = UDim2.new(0.5, -6, 1, 0)
		rbxBtn.BackgroundColor3 = Color3.fromRGB(255, 86, 175)
		rbxBtn.Font = Enum.Font.GothamBlack
		rbxBtn.Text = string.format("💎 PUTAR LAGI (R$ %d)", BounceConfig.MONETIZATION.WheelSpin1xPriceRobux)
		rbxBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		rbxBtn.TextStrokeColor3 = Color3.fromRGB(20, 16, 44)
		rbxBtn.TextStrokeTransparency = 0.2
		rbxBtn.TextSize = 16
		rbxBtn.ZIndex = 38
		rbxBtn.Parent = actionRow
		addCorner(rbxBtn, 16)
		addStroke(rbxBtn, Color3.fromRGB(30, 27, 58), 2.8, 0)
		addGrad(rbxBtn, Color3.fromRGB(255, 118, 205), Color3.fromRGB(215, 48, 148), 90)
		rbxBtn.Activated:Connect(function() triggerSpin("Robux") end)

		-- 3. CLEAN 4x2 PRIZE ODDS SHOWCASE GRID BELOW!
		local oddsGrid = Instance.new("Frame")
		oddsGrid.BackgroundTransparency = 1
		oddsGrid.Position = UDim2.fromOffset(0, 262)
		oddsGrid.Size = UDim2.new(1, 0, 1, -264)
		oddsGrid.ZIndex = 37
		oddsGrid.Parent = bodyHost
		local ogLay = Instance.new("UIGridLayout")
		ogLay.CellSize = UDim2.fromOffset(158, 72)
		ogLay.CellPadding = UDim2.fromOffset(10, 10)
		ogLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
		ogLay.Parent = oddsGrid

		for _, sDef in ipairs(slots) do
			local pct = (sDef.Weight / math.max(totalW, 0.01)) * 100
			local pctStr = if pct < 1 then string.format("%.1f%%", pct) else string.format("%.0f%%", pct)
			local chip = Instance.new("Frame")
			chip.BackgroundColor3 = if sDef.IsJackpot then Color3.fromRGB(255, 245, 200) else Color3.fromRGB(255, 255, 255)
			chip.ZIndex = 38
			chip.Parent = oddsGrid
			addCorner(chip, 14)
			addStroke(chip, sDef.Color, if sDef.IsJackpot then 3 else 2.2, 0)

			local ci = Instance.new("TextLabel")
			ci.BackgroundTransparency = 1
			ci.Position = UDim2.fromOffset(8, 10)
			ci.Size = UDim2.fromOffset(44, 48)
			ci.Font = Enum.Font.GothamBlack
			ci.Text = sDef.Icon
			ci.TextSize = 30
			ci.ZIndex = 39
			ci.Parent = chip

			local cn = Instance.new("TextLabel")
			cn.BackgroundTransparency = 1
			cn.Position = UDim2.fromOffset(54, 8)
			cn.Size = UDim2.new(1, -60, 0, 32)
			cn.Font = Enum.Font.GothamBlack
			cn.Text = sDef.Label
			cn.TextColor3 = Color3.fromRGB(30, 27, 58)
			cn.TextWrapped = true
			cn.TextScaled = true
			cn.TextXAlignment = Enum.TextXAlignment.Left
			cn.ZIndex = 39
			cn.Parent = chip

			local cp = Instance.new("TextLabel")
			cp.BackgroundTransparency = 1
			cp.Position = UDim2.fromOffset(54, 42)
			cp.Size = UDim2.new(1, -60, 0, 22)
			cp.Font = Enum.Font.GothamBlack
			cp.Text = if sDef.IsJackpot then ("🔥 JACKPOT " .. pctStr) else ("Peluang: " .. pctStr)
			cp.TextColor3 = if sDef.IsJackpot then Color3.fromRGB(225, 86, 28) else Color3.fromRGB(92, 88, 128)
			cp.TextSize = 11
			cp.TextXAlignment = Enum.TextXAlignment.Left
			cp.ZIndex = 39
			cp.Parent = chip
		end
	end

	local function renderTradeTab(): ()
		local snap = state.TradeSnap
		if snap and snap.Active == true then
			local hdr = Instance.new("TextLabel")
			hdr.Size = UDim2.new(1, 0, 0, 32)
			hdr.BackgroundTransparency = 1
			hdr.Font = Enum.Font.GothamBlack
			hdr.Text = string.format("🤝 TRADING DENGAN: %s  |  Kamu: %s  •  Partner: %s", tostring(snap.PartnerName), if snap.MyReady then "✔ SIAP" else "Memilih...", if snap.TheirReady then "✔ SIAP" else "Memilih...")
			hdr.TextColor3 = Color3.fromRGB(30, 27, 58)
			hdr.TextSize = 15
			hdr.ZIndex = 38
			hdr.Parent = bodyHost

			local mySel: { [string]: boolean } = {}
			for _, u in ipairs(snap.MyOfferUids or {}) do
				mySel[u] = true
			end

			local leftCol = Instance.new("ScrollingFrame")
			leftCol.Position = UDim2.fromOffset(0, 40)
			leftCol.Size = UDim2.new(0.48, 0, 1, -104)
			leftCol.BackgroundColor3 = Color3.fromRGB(246, 242, 234)
			leftCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
			leftCol.CanvasSize = UDim2.fromOffset(0, 0)
			leftCol.ZIndex = 37
			leftCol.Parent = bodyHost
			addCorner(leftCol, 14)
			local lLay = Instance.new("UIListLayout")
			lLay.Padding = UDim.new(0, 6)
			lLay.Parent = leftCol

			local inv = if state.Profile and type(state.Profile.PetInventory) == "table" then state.Profile.PetInventory else {}
			for _, inst in ipairs(inv) do
				local def = BounceConfig.GetPetDef(inst.PetId)
				if def then
					local picked = mySel[inst.Uid] == true
					local b = Instance.new("TextButton")
					b.Size = UDim2.new(1, -10, 0, 38)
					b.BackgroundColor3 = if picked then Color3.fromRGB(46, 212, 108) else Color3.fromRGB(255, 255, 255)
					b.Font = Enum.Font.GothamBlack
					local evTag = BounceConfig.GetPetEvolveLabel(inst.Evolve or 0)
					b.Text = string.format("%s %s %s %s", if picked then "✔" else "+", def.Icon, evTag, def.Name)
					b.TextColor3 = if picked then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(30, 27, 58)
					b.TextSize = 13
					b.ZIndex = 38
					b.Parent = leftCol
					addCorner(b, 10)
					b.Activated:Connect(function()
						invokeServer("ToggleTradePet", inst.Uid)
					end)
				end
			end

			local rightCol = Instance.new("ScrollingFrame")
			rightCol.Position = UDim2.new(0.52, 0, 0, 40)
			rightCol.Size = UDim2.new(0.48, 0, 1, -104)
			rightCol.BackgroundColor3 = Color3.fromRGB(240, 246, 255)
			rightCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
			rightCol.CanvasSize = UDim2.fromOffset(0, 0)
			rightCol.ZIndex = 37
			rightCol.Parent = bodyHost
			addCorner(rightCol, 14)
			local rLay = Instance.new("UIListLayout")
			rLay.Padding = UDim.new(0, 6)
			rLay.Parent = rightCol

			for _, tInst in ipairs(snap.TheirOffers or {}) do
				local def = BounceConfig.GetPetDef(tInst.PetId)
				if def then
					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.new(1, -10, 0, 38)
					lbl.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					lbl.Font = Enum.Font.GothamBlack
					lbl.Text = string.format("%s %s %s", def.Icon, BounceConfig.GetPetEvolveLabel(tInst.Evolve or 0), def.Name)
					lbl.TextColor3 = Color3.fromRGB(30, 27, 58)
					lbl.TextSize = 13
					lbl.ZIndex = 38
					lbl.Parent = rightCol
					addCorner(lbl, 10)
				end
			end

			local okBtn = Instance.new("TextButton")
			okBtn.AnchorPoint = Vector2.new(0, 1)
			okBtn.Position = UDim2.new(0, 0, 1, 0)
			okBtn.Size = UDim2.new(0.48, 0, 0, 48)
			okBtn.BackgroundColor3 = if snap.MyReady then Color3.fromRGB(255, 196, 48) else Color3.fromRGB(46, 212, 108)
			okBtn.Font = Enum.Font.GothamBlack
			okBtn.Text = if snap.MyReady then "⏳ MENUNGGU PARTNER..." else "✔ SIAP TRADE!"
			okBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			okBtn.TextSize = 16
			okBtn.ZIndex = 38
			okBtn.Parent = bodyHost
			addCorner(okBtn, 14)
			okBtn.Activated:Connect(function()
				invokeServer("ConfirmTrade")
			end)

			local canBtn = Instance.new("TextButton")
			canBtn.AnchorPoint = Vector2.new(1, 1)
			canBtn.Position = UDim2.new(1, 0, 1, 0)
			canBtn.Size = UDim2.new(0.48, 0, 0, 48)
			canBtn.BackgroundColor3 = Color3.fromRGB(235, 72, 78)
			canBtn.Font = Enum.Font.GothamBlack
			canBtn.Text = "✖ BATALKAN TRADE"
			canBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			canBtn.TextSize = 16
			canBtn.ZIndex = 38
			canBtn.Parent = bodyHost
			addCorner(canBtn, 14)
			canBtn.Activated:Connect(function()
				invokeServer("CancelTrade")
			end)
			return
		end

		-- Lobby Player List for Sending Trade Requests
		local info = Instance.new("TextLabel")
		info.Size = UDim2.new(1, 0, 0, 34)
		info.BackgroundTransparency = 1
		info.Font = Enum.Font.GothamBlack
		info.Text = "🤝 PILIH PEMAIN DI SERVER UNTUK TRADE PET:"
		info.TextColor3 = Color3.fromRGB(30, 27, 58)
		info.TextSize = 16
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.ZIndex = 38
		info.Parent = bodyHost

		local sc = Instance.new("ScrollingFrame")
		sc.Position = UDim2.fromOffset(0, 40)
		sc.Size = UDim2.new(1, 0, 1, -40)
		sc.BackgroundTransparency = 1
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.CanvasSize = UDim2.fromOffset(0, 0)
		sc.ZIndex = 37
		sc.Parent = bodyHost
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 8)
		lay.Parent = sc

		local others: { Player } = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= Players.LocalPlayer then
				table.insert(others, p)
			end
		end
		if #others == 0 then
			local none = Instance.new("TextLabel")
			none.Size = UDim2.new(1, 0, 0, 80)
			none.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			none.Font = Enum.Font.GothamBold
			none.Text = "Belum ada pemain lain di server ini.\nAjak teman main bareng biar bisa saling tukar Pet langka! 🐾"
			none.TextColor3 = Color3.fromRGB(84, 88, 120)
			none.TextSize = 15
			none.TextWrapped = true
			none.ZIndex = 38
			none.Parent = sc
			addCorner(none, 16)
			return
		end

		for _, other in ipairs(others) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 54)
			row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			row.ZIndex = 38
			row.Parent = sc
			addCorner(row, 14)
			addStroke(row, Color3.fromRGB(56, 206, 118), 2.2, 0)

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(16, 0)
			nm.Size = UDim2.new(1, -160, 1, 0)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = "👤 " .. other.DisplayName
			nm.TextColor3 = Color3.fromRGB(30, 27, 58)
			nm.TextSize = 16
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.ZIndex = 39
			nm.Parent = row

			local reqBtn = Instance.new("TextButton")
			reqBtn.AnchorPoint = Vector2.new(1, 0.5)
			reqBtn.Position = UDim2.new(1, -12, 0.5, 0)
			reqBtn.Size = UDim2.fromOffset(132, 38)
			reqBtn.BackgroundColor3 = Color3.fromRGB(46, 212, 108)
			reqBtn.Font = Enum.Font.GothamBlack
			reqBtn.Text = "🤝 AJAK TRADE"
			reqBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			reqBtn.TextSize = 13
			reqBtn.ZIndex = 39
			reqBtn.Parent = row
			addCorner(reqBtn, 11)
			reqBtn.Activated:Connect(function()
				local ok, success, msg = invokeServer("SendTrade", other.UserId)
				cbs.OnToast(tostring(msg or ""), ok and success)
			end)
		end
	end

	local function renderTrailsTab(): ()
		local prof = state.Profile
		local owned = if prof and type(prof.OwnedTrails) == "table" then prof.OwnedTrails else { Trail_None = true }
		local eqId = if prof and type(prof.EquippedTrail) == "string" then prof.EquippedTrail else "Trail_None"

		local sc = Instance.new("ScrollingFrame")
		sc.Size = UDim2.fromScale(1, 1)
		sc.BackgroundTransparency = 1
		sc.ScrollBarThickness = 8
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.CanvasSize = UDim2.fromOffset(0, 0)
		sc.ZIndex = 37
		sc.Parent = bodyHost
		local lay = Instance.new("UIGridLayout")
		lay.CellSize = UDim2.fromOffset(316, 112)
		lay.CellPadding = UDim2.fromOffset(12, 12)
		lay.Parent = sc

		for _, tr in ipairs(BounceConfig.TRAIL_TIERS) do
			local isOwned = owned[tr.Id] == true
			local isEq = (eqId == tr.Id)
			local card = Instance.new("Frame")
			card.BackgroundColor3 = if isEq then Color3.fromRGB(255, 249, 220) else Color3.fromRGB(255, 255, 255)
			card.ZIndex = 38
			card.Parent = sc
			addCorner(card, 18)
			addStroke(card, if isEq then Color3.fromRGB(255, 196, 48) else tr.ColorA, 3, 0)

			local ico = Instance.new("TextLabel")
			ico.Position = UDim2.fromOffset(12, 14)
			ico.Size = UDim2.fromOffset(52, 52)
			ico.BackgroundColor3 = tr.ColorA
			ico.Font = Enum.Font.GothamBlack
			ico.Text = tr.Icon
			ico.TextSize = 28
			ico.ZIndex = 39
			ico.Parent = card
			addCorner(ico, 14)
			addGrad(ico, tr.ColorA, tr.ColorB, 45)

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(74, 10)
			nm.Size = UDim2.new(1, -84, 0, 24)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = tr.Name
			nm.TextColor3 = Color3.fromRGB(30, 27, 58)
			nm.TextSize = 15
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.ZIndex = 39
			nm.Parent = card

			local ds = Instance.new("TextLabel")
			ds.BackgroundTransparency = 1
			ds.Position = UDim2.fromOffset(74, 34)
			ds.Size = UDim2.new(1, -84, 0, 32)
			ds.Font = Enum.Font.GothamBold
			ds.Text = tr.Desc
			ds.TextColor3 = Color3.fromRGB(84, 88, 120)
			ds.TextSize = 11
			ds.TextWrapped = true
			ds.TextXAlignment = Enum.TextXAlignment.Left
			ds.ZIndex = 39
			ds.Parent = card

			local btn = Instance.new("TextButton")
			btn.AnchorPoint = Vector2.new(0.5, 1)
			btn.Position = UDim2.new(0.5, 0, 1, -8)
			btn.Size = UDim2.new(1, -20, 0, 32)
			btn.BackgroundColor3 = if isEq then Color3.fromRGB(255, 196, 48) elseif isOwned then Color3.fromRGB(72, 168, 255) else Color3.fromRGB(46, 212, 108)
			btn.Font = Enum.Font.GothamBlack
			btn.Text = if isEq then "✔ DIPAKAI" elseif isOwned then "PAKAI TRAIL" else string.format("💰 %d COINS", tr.Cost)
			btn.TextColor3 = if isEq then Color3.fromRGB(30, 27, 58) else Color3.fromRGB(255, 255, 255)
			btn.TextSize = 13
			btn.ZIndex = 39
			btn.Parent = card
			addCorner(btn, 10)
			btn.Activated:Connect(function()
				if isEq then return end
				local ok, success, msg, newProf = invokeServer("BuyOrEquipTrail", tr.Id)
				if ok and type(newProf) == "table" then
					state.Profile = newProf
					cbs.OnProfileUpdated(newProf)
				end
				cbs.OnPlaySound(if ok and success then "Win" else "Error")
				cbs.OnToast(tostring(msg or ""), ok and success)
				rebuildModal()
			end)
		end
	end

	local function renderEnchantTab(): ()
		local prof = state.Profile
		local inv = if prof and type(prof.PetInventory) == "table" then prof.PetInventory else {}

		local hdr = Instance.new("TextLabel")
		hdr.Size = UDim2.new(1, 0, 0, 44)
		hdr.BackgroundColor3 = Color3.fromRGB(36, 20, 72)
		hdr.Font = Enum.Font.GothamBlack
		hdr.Text = string.format("🔮 MESIN ENCHANT PET — 💰 %d Coins/Roll • Bisa dapat 👑 GODLY (+65%% Power & +0.5x Luck!)", BounceConfig.PET_ENCHANT_COST)
		hdr.TextColor3 = Color3.fromRGB(255, 228, 120)
		hdr.TextScaled = true
		hdr.ZIndex = 38
		hdr.Parent = bodyHost
		addCorner(hdr, 14)

		local sc = Instance.new("ScrollingFrame")
		sc.Position = UDim2.fromOffset(0, 52)
		sc.Size = UDim2.new(1, 0, 1, -52)
		sc.BackgroundTransparency = 1
		sc.ScrollBarThickness = 8
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.CanvasSize = UDim2.fromOffset(0, 0)
		sc.ZIndex = 37
		sc.Parent = bodyHost
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 8)
		lay.Parent = sc

		if #inv == 0 then
			local em = Instance.new("TextLabel")
			em.Size = UDim2.new(1, 0, 0, 64)
			em.BackgroundTransparency = 1
			em.Font = Enum.Font.GothamBold
			em.Text = "Tetaskan telur di Lobby dulu biar punya Pet untuk di-Enchant!"
			em.TextColor3 = Color3.fromRGB(84, 88, 120)
			em.TextSize = 15
			em.ZIndex = 38
			em.Parent = sc
			return
		end

		for _, inst in ipairs(inv) do
			local def = BounceConfig.GetPetDef(inst.PetId)
			if not def then continue end
			local ench = BounceConfig.GetPetEnchant(inst.Enchant)
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 58)
			row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			row.ZIndex = 38
			row.Parent = sc
			addCorner(row, 14)
			addStroke(row, if ench then ench.Color else Color3.fromRGB(185, 178, 210), 2.5, 0)

			local evTag = BounceConfig.GetPetEvolveLabel(inst.Evolve or 0)
			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(14, 6)
			nm.Size = UDim2.new(1, -184, 0, 24)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = string.format("%s %s %s", def.Icon, evTag, def.Name)
			nm.TextColor3 = Color3.fromRGB(30, 27, 58)
			nm.TextSize = 15
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.ZIndex = 39
			nm.Parent = row

			local eLbl = Instance.new("TextLabel")
			eLbl.BackgroundTransparency = 1
			eLbl.Position = UDim2.fromOffset(14, 30)
			eLbl.Size = UDim2.new(1, -184, 0, 22)
			eLbl.Font = Enum.Font.GothamBold
			eLbl.Text = if ench then (ench.Icon .. " Enchant: " .. ench.Name) else "Belum di-Enchant"
			eLbl.TextColor3 = if ench then ench.Color else Color3.fromRGB(120, 118, 142)
			eLbl.TextSize = 12
			eLbl.TextXAlignment = Enum.TextXAlignment.Left
			eLbl.ZIndex = 39
			eLbl.Parent = row

			local rollBtn = Instance.new("TextButton")
			rollBtn.AnchorPoint = Vector2.new(1, 0.5)
			rollBtn.Position = UDim2.new(1, -10, 0.5, 0)
			rollBtn.Size = UDim2.fromOffset(158, 40)
			rollBtn.BackgroundColor3 = Color3.fromRGB(165, 72, 245)
			rollBtn.Font = Enum.Font.GothamBlack
			rollBtn.Text = string.format("🔮 ENCHANT (%dC)", BounceConfig.PET_ENCHANT_COST)
			rollBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			rollBtn.TextSize = 12
			rollBtn.ZIndex = 39
			rollBtn.Parent = row
			addCorner(rollBtn, 11)
			rollBtn.Activated:Connect(function()
				local ok, success, msg, data = invokeServer("EnchantPet", inst.Uid)
				if ok and success and type(data) == "table" and type(data.Profile) == "table" then
					state.Profile = data.Profile
					cbs.OnProfileUpdated(data.Profile)
					cbs.OnPlaySound("Win")
					local en = data.Enchant
					if type(en) == "table" then
						showRewardCelebration(tostring(en.Icon or "🔮"), tostring(en.Name or "ENCHANT!"), "Dipasang ke " .. def.Name .. "!", if typeof(en.Color) == "Color3" then en.Color else Color3.fromRGB(182, 86, 255))
					end
					rebuildModal()
				else
					cbs.OnPlaySound("Error")
					cbs.OnToast(tostring(msg or "Koin kurang!"), false)
				end
			end)
		end
	end

	local function renderMerchantTab(): ()
		if not state.MerchantActive or os.time() >= state.MerchantEndsAt then
			local em = Instance.new("TextLabel")
			em.Size = UDim2.new(1, 0, 0, 96)
			em.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			em.Font = Enum.Font.GothamBold
			em.Text = "🔮 Pedagang Misterius sedang dalam perjalanan!\nTunggu pengumuman saat dia mampir ke Lobby bawa item langka pakai Koin!"
			em.TextColor3 = Color3.fromRGB(84, 88, 120)
			em.TextWrapped = true
			em.TextSize = 15
			em.ZIndex = 38
			em.Parent = bodyHost
			addCorner(em, 18)
			return
		end

		local rem = math.max(0, state.MerchantEndsAt - os.time())
		local hdr = Instance.new("TextLabel")
		hdr.Size = UDim2.new(1, 0, 0, 44)
		hdr.BackgroundColor3 = Color3.fromRGB(48, 20, 88)
		hdr.Font = Enum.Font.GothamBlack
		hdr.Text = string.format("🔮 PEDAGANG MISTERIUS PERGI DALAM: %s  •  STOK TERBATAS!", fmtTimer(rem))
		hdr.TextColor3 = Color3.fromRGB(255, 228, 92)
		hdr.TextScaled = true
		hdr.ZIndex = 38
		hdr.Parent = bodyHost
		addCorner(hdr, 14)

		local list = Instance.new("Frame")
		list.BackgroundTransparency = 1
		list.Position = UDim2.fromOffset(0, 56)
		list.Size = UDim2.new(1, 0, 1, -56)
		list.ZIndex = 37
		list.Parent = bodyHost
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 12)
		lay.Parent = list

		for _, oid in ipairs(state.MerchantOfferIds) do
			local offer: BounceConfig.MerchantOfferDef? = nil
			for _, o in ipairs(BounceConfig.MERCHANT_OFFERS) do
				if o.Id == oid then offer = o; break end
			end
			if not offer then continue end
			local bought = state.MerchantBought[offer.Id] or 0
			local leftStock = math.max(0, offer.MaxStock - bought)

			local card = Instance.new("Frame")
			card.Size = UDim2.new(1, 0, 0, 102)
			card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			card.ZIndex = 38
			card.Parent = list
			addCorner(card, 18)
			addStroke(card, offer.Color, 3, 0)

			local ico = Instance.new("TextLabel")
			ico.Position = UDim2.fromOffset(14, 18)
			ico.Size = UDim2.fromOffset(64, 64)
			ico.BackgroundColor3 = Color3.fromRGB(32, 22, 66)
			ico.Font = Enum.Font.GothamBlack
			ico.Text = offer.Icon
			ico.TextSize = 36
			ico.ZIndex = 39
			ico.Parent = card
			addCorner(ico, 16)

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(90, 12)
			nm.Size = UDim2.new(1, -264, 0, 28)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = offer.Title
			nm.TextColor3 = Color3.fromRGB(30, 27, 58)
			nm.TextSize = 18
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.ZIndex = 39
			nm.Parent = card

			local ds = Instance.new("TextLabel")
			ds.BackgroundTransparency = 1
			ds.Position = UDim2.fromOffset(90, 42)
			ds.Size = UDim2.new(1, -264, 0, 44)
			ds.Font = Enum.Font.GothamBold
			ds.Text = string.format("%s\nStok tersisa: %d / %d", offer.Desc, leftStock, offer.MaxStock)
			ds.TextColor3 = Color3.fromRGB(84, 88, 120)
			ds.TextSize = 13
			ds.TextWrapped = true
			ds.TextXAlignment = Enum.TextXAlignment.Left
			ds.ZIndex = 39
			ds.Parent = card

			local buyBtn = Instance.new("TextButton")
			buyBtn.AnchorPoint = Vector2.new(1, 0.5)
			buyBtn.Position = UDim2.new(1, -14, 0.5, 0)
			buyBtn.Size = UDim2.fromOffset(156, 52)
			buyBtn.BackgroundColor3 = if leftStock > 0 then Color3.fromRGB(46, 212, 108) else Color3.fromRGB(150, 148, 168)
			buyBtn.Font = Enum.Font.GothamBlack
			buyBtn.Text = if leftStock > 0 then string.format("💰 %d C", offer.CoinCost) else "HABIS ✔"
			buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			buyBtn.TextSize = 16
			buyBtn.ZIndex = 39
			buyBtn.Parent = card
			addCorner(buyBtn, 14)
			addStroke(buyBtn, Color3.fromRGB(30, 27, 58), 2.5, 0)
			buyBtn.Activated:Connect(function()
				if leftStock <= 0 then return end
				local ok, success, msg, data = invokeServer("BuyMerchantItem", offer.Id)
				if ok and success and type(data) == "table" then
					if type(data.Profile) == "table" then
						state.Profile = data.Profile
						cbs.OnProfileUpdated(data.Profile)
					end
					if type(data.Bought) == "table" then
						state.MerchantBought = data.Bought
					end
					cbs.OnPlaySound("Win")
					if type(data.HatchedPetId) == "string" then
						modalOverlay.Visible = false
						cbs.OnShowEggReveal(data.HatchedPetId, data.IsDup == true, tostring(msg or ""), tostring(data.HatchedEggId or "Egg_VIP_Robux"), tonumber(data.EvolveLvl) or 0)
					else
						showRewardCelebration(offer.Icon, offer.Title, "🔮 Diborong dari Pedagang Misterius!", offer.Color)
						rebuildModal()
					end
				else
					cbs.OnPlaySound("Error")
					cbs.OnToast(tostring(msg or "Gagal membeli."), false)
				end
			end)
		end
	end

	rebuildModal = function()
		clearChildren(tabRow)
		clearChildren(bodyHost)
		if activeTab == "Index" or activeTab == "Codes" then
			modalHeader.BackgroundColor3 = Color3.fromRGB(68, 152, 255)
			modalTitle.Text = "📚 BUKU INDEX & KODE REDEEM"
			addSubTab("Index", "📖 BUKU INDEX", Color3.fromRGB(68, 152, 255))
			addSubTab("Codes", "🎁 KODE REDEEM", Color3.fromRGB(46, 204, 112))
			if activeTab == "Index" then renderIndexTab() else renderCodesTab() end
		elseif activeTab == "Season" or activeTab == "Global" then
			modalHeader.BackgroundColor3 = Color3.fromRGB(145, 72, 245)
			modalTitle.Text = "🎫 SEASON PASS & GLOBAL TOP"
			addSubTab("Season", "🎫 SEASON PASS", Color3.fromRGB(145, 72, 245))
			addSubTab("Global", "🏆 GLOBAL TOP 15", Color3.fromRGB(255, 178, 42))
			if activeTab == "Season" then renderSeasonTab() else renderGlobalTab() end
		elseif activeTab == "Trails" or activeTab == "Enchant" then
			modalHeader.BackgroundColor3 = Color3.fromRGB(225, 68, 168)
			modalTitle.Text = "✨ TRAIL KAKI & ENCHANT PET"
			addSubTab("Trails", "✨ TOKO TRAIL", Color3.fromRGB(225, 68, 168))
			addSubTab("Enchant", "🔮 ENCHANT PET", Color3.fromRGB(148, 68, 245))
			if activeTab == "Trails" then renderTrailsTab() else renderEnchantTab() end
		elseif activeTab == "Merchant" then
			modalHeader.BackgroundColor3 = Color3.fromRGB(132, 48, 215)
			modalTitle.Text = "🔮 TOKO PEDAGANG MISTERIUS"
			renderMerchantTab()
		elseif activeTab == "Wheel" then
			modalHeader.BackgroundColor3 = Color3.fromRGB(245, 158, 36)
			modalTitle.Text = "🎡 DAILY SPIN WHEEL (GRATIS 1x/HARI!)"
			renderWheelTab()
		elseif activeTab == "Trade" then
			modalHeader.BackgroundColor3 = Color3.fromRGB(42, 196, 108)
			modalTitle.Text = "🤝 TRADE PET ANTAR PEMAIN"
			renderTradeTab()
		end
	end

	local function openModal(tab: string): ()
		cbs.OnPlaySound("Click")
		activeTab = tab
		task.spawn(function()
			local ok, success, payload = invokeServer("GetState")
			if ok and success and type(payload) == "table" then
				if type(payload.Profile) == "table" then state.Profile = payload.Profile end
				if type(payload.GlobalLeaderboard) == "table" then state.GlobalRows = payload.GlobalLeaderboard end
				if type(payload.TodayUtc) == "number" then state.TodayUtc = payload.TodayUtc end
				if modalOverlay.Visible then
					rebuildModal()
				end
			end
		end)
		rebuildModal()
		modalPanel.Size = UDim2.fromOffset(620, 490)
		modalOverlay.Visible = true
		TweenService:Create(modalPanel, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(700, 560),
		}):Play()
	end

	-- Incoming Trade Invite Toast Popup
	local invitePopup = Instance.new("Frame")
	invitePopup.AnchorPoint = Vector2.new(0.5, 1)
	invitePopup.Position = UDim2.new(0.5, 0, 1, -104)
	invitePopup.Size = UDim2.fromOffset(380, 96)
	invitePopup.BackgroundColor3 = Color3.fromRGB(28, 22, 58)
	invitePopup.Visible = false
	invitePopup.ZIndex = 41
	invitePopup.Parent = parentGui
	addCorner(invitePopup, 18)
	addStroke(invitePopup, Color3.fromRGB(56, 226, 128), 3, 0)

	local invLbl = Instance.new("TextLabel")
	invLbl.BackgroundTransparency = 1
	invLbl.Position = UDim2.fromOffset(14, 8)
	invLbl.Size = UDim2.new(1, -28, 0, 32)
	invLbl.Font = Enum.Font.GothamBlack
	invLbl.Text = "🤝 Permintaan Trade!"
	invLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	invLbl.TextSize = 15
	invLbl.ZIndex = 42
	invLbl.Parent = invitePopup

	local invAcc = Instance.new("TextButton")
	invAcc.Position = UDim2.fromOffset(14, 48)
	invAcc.Size = UDim2.fromOffset(168, 36)
	invAcc.BackgroundColor3 = Color3.fromRGB(46, 212, 108)
	invAcc.Font = Enum.Font.GothamBlack
	invAcc.Text = "✔ TERIMA"
	invAcc.TextColor3 = Color3.fromRGB(255, 255, 255)
	invAcc.TextSize = 14
	invAcc.ZIndex = 42
	invAcc.Parent = invitePopup
	addCorner(invAcc, 10)
	invAcc.Activated:Connect(function()
		invitePopup.Visible = false
		invokeServer("RespondTrade", true)
	end)

	local invDec = Instance.new("TextButton")
	invDec.AnchorPoint = Vector2.new(1, 0)
	invDec.Position = UDim2.new(1, -14, 0, 48)
	invDec.Size = UDim2.fromOffset(168, 36)
	invDec.BackgroundColor3 = Color3.fromRGB(235, 72, 78)
	invDec.Font = Enum.Font.GothamBlack
	invDec.Text = "✖ TOLAK"
	invDec.TextColor3 = Color3.fromRGB(255, 255, 255)
	invDec.TextSize = 14
	invDec.ZIndex = 42
	invDec.Parent = invitePopup
	addCorner(invDec, 10)
	invDec.Activated:Connect(function()
		invitePopup.Visible = false
		invokeServer("RespondTrade", false)
	end)

	btnIndexCodes.Activated:Connect(function() openModal("Index") end)
	btnSeasonTop.Activated:Connect(function() openModal("Season") end)
	btnTrails.Activated:Connect(function() openModal("Trails") end)
	btnWheel.Activated:Connect(function() openModal("Wheel") end)
	btnTrade.Activated:Connect(function() openModal("Trade") end)

	-- =========================================================================
	-- 🥚 NEAR-EGG TRIPLE-HATCH / AUTO-HATCH / AUTO-DELETE FLOATING CONTROL BAR!
	-- =========================================================================
	local nearEggId: string? = nil
	local autoHatchOn = false
	local autoDeleteCommonOn = false

	local eggBar = Instance.new("Frame")
	eggBar.Name = "EggHatchControlBar"
	eggBar.AnchorPoint = Vector2.new(0.5, 1)
	eggBar.Position = UDim2.new(0.5, 0, 1, -18)
	eggBar.Size = UDim2.fromOffset(586, 56)
	eggBar.BackgroundColor3 = Color3.fromRGB(26, 20, 54)
	eggBar.BackgroundTransparency = 0.06
	eggBar.Visible = false
	eggBar.ZIndex = 26
	eggBar.Parent = parentGui
	addCorner(eggBar, 18)
	addStroke(eggBar, Color3.fromRGB(255, 206, 52), 2.8, 0)

	local ebLay = Instance.new("UIListLayout")
	ebLay.FillDirection = Enum.FillDirection.Horizontal
	ebLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ebLay.VerticalAlignment = Enum.VerticalAlignment.Center
	ebLay.Padding = UDim.new(0, 8)
	ebLay.Parent = eggBar

	local function makeEggCtrlBtn(txt: string, w: number, col: Color3): TextButton
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(w, 40)
		b.BackgroundColor3 = col
		b.Font = Enum.Font.GothamBlack
		b.Text = txt
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.TextSize = 13
		b.ZIndex = 27
		b.Parent = eggBar
		addCorner(b, 12)
		addStroke(b, Color3.fromRGB(30, 27, 58), 2.2, 0)
		return b
	end

	local btnHatch1x = makeEggCtrlBtn("🥚 BUKA 1x", 118, Color3.fromRGB(56, 178, 255))
	local btnHatch3x = makeEggCtrlBtn("🔥 BUKA 3x", 124, Color3.fromRGB(255, 138, 42))
	local btnAutoHatch = makeEggCtrlBtn("🤖 AUTO: OFF", 142, Color3.fromRGB(110, 108, 142))
	local btnAutoDel = makeEggCtrlBtn("🗑️ HAPUS COMMON: OFF", 168, Color3.fromRGB(110, 108, 142))

	btnHatch1x.Activated:Connect(function()
		if nearEggId and cbs.OnRequestEggHatch then
			cbs.OnRequestEggHatch(nearEggId, 1, autoDeleteCommonOn)
		end
	end)
	btnHatch3x.Activated:Connect(function()
		if not nearEggId then return end
		if not (state.Profile and state.Profile.HasTripleHatch) then
			if cbs.OnBuyPass then cbs.OnBuyPass("TripleHatch") end
			return
		end
		if cbs.OnRequestEggHatch then
			cbs.OnRequestEggHatch(nearEggId, 3, autoDeleteCommonOn)
		end
	end)
	btnAutoHatch.Activated:Connect(function()
		if not (state.Profile and state.Profile.HasAutoHatch) then
			if cbs.OnBuyPass then cbs.OnBuyPass("AutoHatch") end
			return
		end
		autoHatchOn = not autoHatchOn
		btnAutoHatch.Text = if autoHatchOn then "🤖 AUTO: ON!" else "🤖 AUTO: OFF"
		btnAutoHatch.BackgroundColor3 = if autoHatchOn then Color3.fromRGB(46, 212, 108) else Color3.fromRGB(110, 108, 142)
	end)
	btnAutoDel.Activated:Connect(function()
		autoDeleteCommonOn = not autoDeleteCommonOn
		btnAutoDel.Text = if autoDeleteCommonOn then "🗑️ HAPUS COMMON: ON" else "🗑️ HAPUS COMMON: OFF"
		btnAutoDel.BackgroundColor3 = if autoDeleteCommonOn then Color3.fromRGB(235, 72, 86) else Color3.fromRGB(110, 108, 142)
	end)

	task.spawn(function()
		while parentGui.Parent ~= nil do
			task.wait(1.6)
			if autoHatchOn and nearEggId and cbs.OnRequestEggHatch and not modalOverlay.Visible and not rewardOverlay.Visible then
				local cnt = if state.Profile and state.Profile.HasTripleHatch then 3 else 1
				cbs.OnRequestEggHatch(nearEggId, cnt, autoDeleteCommonOn)
			end
		end
	end)

	-- =========================================================================
	-- 📍 GUIDED 3D ONBOARDING ARROW + 3-STEP TUTORIAL TRACKER (+500 COINS!)
	-- =========================================================================
	local tutStep = 1 -- 1: Portal & Bounce, 2: Hatch/Buy, 3: AFK Gym, 4: Done!
	local tutCard = Instance.new("Frame")
	tutCard.Name = "OnboardingTutorialCard"
	tutCard.AnchorPoint = Vector2.new(0.5, 1)
	-- Sits cleanly at bottom-center (never collides with BOING! logo or Event pill!)
	tutCard.Position = UDim2.new(0.5, 0, 1, -84)
	tutCard.Size = UDim2.fromOffset(440, 44)
	tutCard.BackgroundColor3 = Color3.fromRGB(26, 48, 86)
	tutCard.BackgroundTransparency = 0.08
	tutCard.Visible = false
	tutCard.ZIndex = 23
	tutCard.Parent = parentGui
	addCorner(tutCard, 15)
	addStroke(tutCard, Color3.fromRGB(72, 245, 255), 2.5, 0)

	local tutLbl = Instance.new("TextLabel")
	tutLbl.BackgroundTransparency = 1
	tutLbl.Position = UDim2.fromOffset(14, 0)
	tutLbl.Size = UDim2.new(1, -86, 1, 0)
	tutLbl.Font = Enum.Font.GothamBlack
	tutLbl.Text = "📍 TUTORIAL 1/3: Ikuti garis neon ke Portal Hijau & Loncat!"
	tutLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tutLbl.TextScaled = true
	tutLbl.TextXAlignment = Enum.TextXAlignment.Left
	tutLbl.ZIndex = 24
	tutLbl.Parent = tutCard

	local tutSkip = Instance.new("TextButton")
	tutSkip.AnchorPoint = Vector2.new(1, 0.5)
	tutSkip.Position = UDim2.new(1, -8, 0.5, 0)
	tutSkip.Size = UDim2.fromOffset(66, 30)
	tutSkip.BackgroundColor3 = Color3.fromRGB(68, 72, 108)
	tutSkip.Font = Enum.Font.GothamBold
	tutSkip.Text = "Lewati"
	tutSkip.TextColor3 = Color3.fromRGB(220, 224, 245)
	tutSkip.TextSize = 11
	tutSkip.ZIndex = 25
	tutSkip.Parent = tutCard
	addCorner(tutSkip, 8)

	local guideBeam: Beam? = nil
	local guideTargetPart: Part? = nil
	local guideAtt0: Attachment? = nil

	local function clearGuideBeam(): ()
		if guideBeam then guideBeam:Destroy(); guideBeam = nil end
		if guideTargetPart then guideTargetPart:Destroy(); guideTargetPart = nil end
		if guideAtt0 then guideAtt0:Destroy(); guideAtt0 = nil end
	end

	local function refreshTutorialUI(): ()
		if state.Profile and state.Profile.TutorialCompleted == true then
			tutStep = 4
		end
		if tutStep >= 4 then
			tutCard.Visible = false
			clearGuideBeam()
			return
		end
		tutCard.Visible = true
		if tutStep == 1 then
			tutLbl.Text = "📍 PANDUAN 1/3: Ikuti garis biru ke Portal Hijau & Loncat!"
		elseif tutStep == 2 then
			tutLbl.Text = "📍 PANDUAN 2/3: Tetaskan 1 Telur atau Beli Upgrade di Toko!"
		else
			tutLbl.Text = "📍 PANDUAN 3/3: Coba Latihan di AFK Gym Timur (+500 Coins!)"
		end
	end

	tutSkip.Activated:Connect(function()
		tutStep = 4
		refreshTutorialUI()
		task.spawn(function()
			local ok, _, _, prof = invokeServer("CompleteTutorial")
			if ok and type(prof) == "table" then
				state.Profile = prof
				cbs.OnProfileUpdated(prof)
			end
		end)
	end)

	-- Live 3D Neon Floor Guide Beam pointing from player to current tutorial target!
	task.spawn(function()
		local WorkspaceRef = game:GetService("Workspace")
		while parentGui.Parent ~= nil do
			task.wait(0.35)
			if tutStep >= 4 or (state.Profile and state.Profile.TutorialCompleted == true) then
				clearGuideBeam()
				continue
			end
			local char = Players.LocalPlayer.Character
			local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
			local lobbyW = WorkspaceRef:FindFirstChild("LobbyWorld")
			if not hrp or not hrp:IsA("BasePart") or not lobbyW then
				continue
			end
			-- Only show Lobby guide beam while player is inside the Lobby area!
			if (hrp.Position - Vector3.new(700, 0, 700)).Magnitude > 170 then
				if guideBeam then guideBeam.Enabled = false end
				continue
			end

			local targetPos = Vector3.new(700, 1.5, 646) -- Step 1: PortalToArena
			if tutStep == 2 then
				targetPos = Vector3.new(646, 1.5, 726) -- Step 2: EggHatchStand
			elseif tutStep == 3 then
				targetPos = Vector3.new(806, 1.5, 718) -- Step 3: AFK Gym
			end

			if not guideTargetPart or not guideTargetPart.Parent then
				local tp = Instance.new("Part")
				tp.Name = "TutorialGuideTarget"
				tp.Size = Vector3.new(1, 1, 1)
				tp.Transparency = 1
				tp.Anchored = true
				tp.CanCollide = false
				tp.Parent = WorkspaceRef
				local a1 = Instance.new("Attachment")
				a1.Parent = tp
				guideTargetPart = tp
			end
			guideTargetPart.Position = targetPos

			if not guideAtt0 or guideAtt0.Parent ~= hrp then
				if guideAtt0 then guideAtt0:Destroy() end
				local a0 = Instance.new("Attachment")
				a0.Position = Vector3.new(0, -1.5, 0)
				a0.Parent = hrp
				guideAtt0 = a0
			end
			if not guideBeam or not guideBeam.Parent then
				local bm = Instance.new("Beam")
				bm.Name = "TutorialNeonGuide"
				bm.Color = ColorSequence.new(Color3.fromRGB(72, 245, 255), Color3.fromRGB(56, 255, 148))
				bm.Width0 = 1.1
				bm.Width1 = 1.6
				bm.FaceCamera = true
				bm.LightEmission = 1
				bm.Transparency = NumberSequence.new(0.18)
				bm.Parent = guideTargetPart
				guideBeam = bm
			end
			guideBeam.Attachment0 = guideAtt0
			guideBeam.Attachment1 = guideTargetPart:FindFirstChildOfClass("Attachment")
			guideBeam.Enabled = true
		end
	end)

	UserInputService.InputBegan:Connect(function(inp: InputObject, gp: boolean)
		if not gp and inp.KeyCode == Enum.KeyCode.Escape and modalOverlay.Visible then
			modalOverlay.Visible = false
		end
	end)

	local function applyServerEvent(evData: any): ()
		if type(evData) ~= "table" then return end
		state.EventActive = evData.Active == true
		state.EventBanner = tostring(evData.Banner or "")
		state.EventColor = if typeof(evData.Color) == "Color3" then evData.Color else Color3.fromRGB(255, 118, 52)
		state.EventCoinMult = if type(evData.CoinMult) == "number" then evData.CoinMult else 1.0
		state.EventLuckMult = if type(evData.LuckMult) == "number" then evData.LuckMult else 1.0
		state.EventPowerMult = if type(evData.PowerMult) == "number" then evData.PowerMult else 1.0
		state.EventEndsAt = tonumber(evData.EndsAt) or 0
		state.EventNextAt = tonumber(evData.NextAt) or (os.time() + 240)
		cbs.OnServerEventChanged({
			Active = state.EventActive,
			CoinMult = state.EventCoinMult,
			LuckMult = state.EventLuckMult,
			PowerMult = state.EventPowerMult,
		})
	end

	-- Listen to Live Server Events, Global Flexes & Trade Updates!
	if retEv then
		retEv.OnClientEvent:Connect(function(kind: unknown, payload: unknown, extraMsg: unknown)
			if kind == "ServerEvent" then
				applyServerEvent(payload)
				if type(payload) == "table" and payload.Active == true then
					cbs.OnPlaySound("Win")
					showGlobalFlex(tostring(payload.Banner or "⚡ EVENT SERVER AKTIF!"), if typeof(payload.Color) == "Color3" then payload.Color else Color3.fromRGB(255, 198, 52))
				end
			elseif kind == "GlobalFlex" and type(payload) == "table" then
				cbs.OnPlaySound("Win")
				showGlobalFlex(tostring(payload.Text or ""), if typeof(payload.Color) == "Color3" then payload.Color else Color3.fromRGB(255, 86, 215))
			elseif kind == "TradeInvite" and type(payload) == "table" then
				invLbl.Text = "🤝 " .. tostring(payload.FromName or "Pemain") .. " mengajakmu Trade Pet!"
				invitePopup.Visible = true
				tradeDot.Visible = true
				cbs.OnPlaySound("Click")
			elseif kind == "TradeUpdate" and type(payload) == "table" then
				state.TradeSnap = payload
				tradeDot.Visible = false
				if type(extraMsg) == "string" then
					cbs.OnToast(extraMsg, true)
				end
				if payload.Active == true then
					if not modalOverlay.Visible or activeTab ~= "Trade" then
						openModal("Trade")
					else
						rebuildModal()
					end
				elseif modalOverlay.Visible and activeTab == "Trade" then
					rebuildModal()
				end
			elseif kind == "TradeComplete" and type(payload) == "table" then
				state.Profile = payload
				state.TradeSnap = { Active = false }
				cbs.OnProfileUpdated(payload)
				cbs.OnPlaySound("Win")
				cbs.OnToast(tostring(extraMsg or "🤝 TRADE BERHASIL!"), true)
				if modalOverlay.Visible and activeTab == "Trade" then
					rebuildModal()
				end
			elseif kind == "FriendBoost" and type(payload) == "number" then
				state.FriendCount = payload
				if cbs.OnFriendCountChanged then
					cbs.OnFriendCountChanged(payload)
				end
			elseif kind == "MerchantUpdate" and type(payload) == "table" then
				state.MerchantActive = payload.Active == true
				state.MerchantEndsAt = tonumber(payload.EndsAt) or 0
				state.MerchantOfferIds = if type(payload.OfferIds) == "table" then payload.OfferIds else {}
				if type(payload.Bought) == "table" then
					state.MerchantBought = payload.Bought
				end
				if modalOverlay.Visible and activeTab == "Merchant" then
					rebuildModal()
				end
			elseif kind == "TournamentUpdate" and type(payload) == "table" then
				state.TournamentActive = payload.Active == true
				state.TournamentEndsAt = tonumber(payload.EndsAt) or 0
				state.TournamentTop = if type(payload.Top) == "table" then payload.Top else {}
			elseif kind == "TournamentWon" and type(payload) == "table" then
				if type(payload.Profile) == "table" then
					state.Profile = payload.Profile
					cbs.OnProfileUpdated(payload.Profile)
				end
				cbs.OnPlaySound("Win")
				showRewardCelebration("🏆", tostring(payload.Label or "JUARA TURNAMEN!"), string.format("Rekor turnamenmu: %dm!", math.floor(tonumber(payload.Height) or 0)), Color3.fromRGB(255, 212, 54))
			end
		end)
	end

	-- Auto-bind 3D Traveling Merchant ProximityPrompt whenever the booth spawns in LobbyWorld!
	task.spawn(function()
		local ws = game:GetService("Workspace")
		local lw = ws:WaitForChild("LobbyWorld", 15)
		if not lw then return end
		local boundM: { [ProximityPrompt]: boolean } = {}
		local function bindMP(inst: Instance): ()
			if inst:IsA("ProximityPrompt") and inst.Name == "MerchantPrompt" and not boundM[inst] then
				boundM[inst] = true
				inst.Triggered:Connect(function()
					openModal("Merchant")
				end)
			end
		end
		for _, d in ipairs(lw:GetDescendants()) do bindMP(d) end
		lw.DescendantAdded:Connect(bindMP)
	end)

	-- Initial State Fetch + Live 1s Server Event Countdown Ticker!
	task.spawn(function()
		local ok, success, payload = invokeServer("GetState")
		if ok and success and type(payload) == "table" then
			if type(payload.Profile) == "table" then state.Profile = payload.Profile end
			if type(payload.GlobalLeaderboard) == "table" then state.GlobalRows = payload.GlobalLeaderboard end
			if type(payload.TodayUtc) == "number" then state.TodayUtc = payload.TodayUtc end
			if type(payload.FriendCount) == "number" then
				state.FriendCount = payload.FriendCount
				if cbs.OnFriendCountChanged then cbs.OnFriendCountChanged(payload.FriendCount) end
			end
			if type(payload.Merchant) == "table" then
				state.MerchantActive = payload.Merchant.Active == true
				state.MerchantEndsAt = tonumber(payload.Merchant.EndsAt) or 0
				state.MerchantOfferIds = if type(payload.Merchant.OfferIds) == "table" then payload.Merchant.OfferIds else {}
				if type(payload.Merchant.Bought) == "table" then state.MerchantBought = payload.Merchant.Bought end
			end
			if type(payload.Tournament) == "table" then
				state.TournamentActive = payload.Tournament.Active == true
				state.TournamentEndsAt = tonumber(payload.Tournament.EndsAt) or 0
				state.TournamentTop = if type(payload.Tournament.Top) == "table" then payload.Tournament.Top else {}
			end
			applyServerEvent(payload.ServerEvent)
		end

		while parentGui.Parent ~= nil do
			local now = os.time()
			-- Update Friend Boost Pill
			local fc = state.FriendCount
			if fc > 0 then
				friendPill.Text = string.format("👥 Friend Boost (%d): +%d%% Koin • +%.2fx Luck!", fc, fc * 10, fc * 0.25)
				friendPill.TextColor3 = Color3.fromRGB(115, 255, 165)
			else
				friendPill.Text = "👥 Teman: 0 (Ajak Teman +10% Koin & +0.25x Luck!)"
				friendPill.TextColor3 = Color3.fromRGB(165, 224, 255)
			end
			-- Update Live 60s Tournament Banner
			if state.TournamentActive and now < state.TournamentEndsAt then
				local tRem = state.TournamentEndsAt - now
				local top1 = state.TournamentTop[1]
				local leaderStr = if top1 then string.format("🥇 %s (%dm)", tostring(top1.Name), math.floor(top1.Height)) else "Ayo loncat!"
				tourneyLbl.Text = string.format("🏁 TURNAMEN %s  |  %s", fmtTimer(tRem), leaderStr)
				tourneyPill.Visible = true
			else
				tourneyPill.Visible = false
			end
			if state.EventActive and now < state.EventEndsAt then
				local rem = state.EventEndsAt - now
				eventLbl.Text = string.format("%s  (%s)", state.EventBanner, fmtTimer(rem))
				eventStroke.Color = state.EventColor
				eventLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
				eventPill.BackgroundColor3 = Color3.fromRGB(42, 18, 68)
			else
				if state.EventActive then
					state.EventActive = false
					cbs.OnServerEventChanged({ Active = false, CoinMult = 1, LuckMult = 1, PowerMult = 1 })
				end
				local remNext = math.max(0, state.EventNextAt - now)
				eventLbl.Text = string.format("⚡ Event Server berikutnya: %s  •  Koin & Luck Boost!", fmtTimer(remNext))
				eventStroke.Color = Color3.fromRGB(255, 198, 52)
				eventLbl.TextColor3 = Color3.fromRGB(255, 240, 168)
				eventPill.BackgroundColor3 = Color3.fromRGB(24, 20, 52)
			end

			local prof = state.Profile
			if prof then
				wheelDot.Visible = (prof.LastDailyWheelDay ~= state.TodayUtc) or ((prof.WheelSpins or 0) > 0)
				local xp = tonumber(prof.SeasonXP) or 0
				local hasClaimableSeason = false
				for _, t in ipairs(BounceConfig.SEASON_PASS_TIERS) do
					if xp >= t.RequiredXP then
						local k = tostring(t.Level)
						if not (prof.ClaimedSeasonFree and prof.ClaimedSeasonFree[k]) then
							hasClaimableSeason = true
							break
						end
						if prof.HasSeasonPremium and not (prof.ClaimedSeasonPrem and prof.ClaimedSeasonPrem[k]) then
							hasClaimableSeason = true
							break
						end
					end
				end
				seasonDot.Visible = hasClaimableSeason
			end
			task.wait(1)
		end
	end)

	local handle: RetentionUIHandle = {} :: any
	function handle:SyncProfile(profile: any)
		state.Profile = profile
		refreshTutorialUI()
		-- NEVER destroy the spinning wheel mid-animation!
		if modalOverlay.Visible and not state.IsWheelSpinning then
			rebuildModal()
		end
	end
	function handle:OpenWheelModal()
		openModal("Wheel")
	end
	function handle:OpenMerchantModal()
		openModal("Merchant")
	end
	function handle:ShowRewardPopup(icon: string, title: string, subtitle: string, accentColor: Color3?)
		showRewardCelebration(icon, title, subtitle, accentColor)
	end
	function handle:SetNearEgg(eggId: string?, _eggName: string?)
		nearEggId = eggId
		eggBar.Visible = (eggId ~= nil)
		if eggId == nil then
			autoHatchOn = false
			btnAutoHatch.Text = "🤖 AUTO: OFF"
			btnAutoHatch.BackgroundColor3 = Color3.fromRGB(110, 108, 142)
		end
	end
	function handle:IsAutoDeleteCommon(): boolean
		return autoDeleteCommonOn
	end
	function handle:NotifyTutorialEvent(kind: "Bounced" | "BoughtOrHatched" | "AfkTrained")
		if tutStep >= 4 or (state.Profile and state.Profile.TutorialCompleted == true) then
			return
		end
		if kind == "Bounced" and tutStep == 1 then
			tutStep = 2
			refreshTutorialUI()
			cbs.OnToast("📍 Langkah 1/3 Selesai! Sekarang tetaskan 1 Telur di Lobby!", true)
		elseif kind == "BoughtOrHatched" and tutStep == 2 then
			tutStep = 3
			refreshTutorialUI()
			cbs.OnToast("📍 Langkah 2/3 Selesai! Coba Latihan di AFK Gym Timur!", true)
		elseif kind == "AfkTrained" and tutStep == 3 then
			tutStep = 4
			refreshTutorialUI()
			task.spawn(function()
				local ok, success, msg, prof = invokeServer("CompleteTutorial")
				if ok and type(prof) == "table" then
					state.Profile = prof
					cbs.OnProfileUpdated(prof)
				end
				if ok and success then
					cbs.OnPlaySound("Win")
					showRewardCelebration("📍", "+500 COINS!", "🎉 Tutorial Pemula Selesai! Kamu siap jadi Sultan Angkasa!", Color3.fromRGB(72, 245, 255))
				end
			end)
		end
	end
	function handle:NotifySkyBossHit(altitude: number)
		task.spawn(function()
			local ok, success, msg, prof = invokeServer("SkyBossDefeated", altitude)
			if ok and type(prof) == "table" then
				state.Profile = prof
				cbs.OnProfileUpdated(prof)
			end
			if ok and success then
				cbs.OnPlaySound("Win")
				cbs.OnToast(tostring(msg or "👾 SKY BOSS PECAH!"), true)
			end
		end)
	end
	function handle:SetVisible(visible: boolean)
		barHost.Visible = visible
		eventPill.Visible = visible
		friendPill.Visible = visible
		if not visible then
			tutCard.Visible = false
			modalOverlay.Visible = false
		else
			refreshTutorialUI()
		end
	end
	function handle:IsModalOpen(): boolean
		return modalOverlay.Visible or rewardOverlay.Visible
	end
	return handle
end

return RetentionUI
