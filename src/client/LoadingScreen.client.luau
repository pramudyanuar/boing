--!strict
-- BOING! loading screen (runs from ReplicatedFirst, before the world exists).
-- Covers the screen until the server finished building the map, the character
-- spawned and the HUD was created, so players never see the empty green baseplate.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local MAP_READY_ATTRIBUTE = "BoingMapReady"
local MIN_SHOW_SECONDS = 2.2
local MAX_WAIT_SECONDS = 75

pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local old = playerGui:FindFirstChild("BoingLoadingScreen")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "BoingLoadingScreen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None -- cover the notch / safe-area too (no green strips on phones)
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local root = Instance.new("CanvasGroup")
root.Name = "Root"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1
root.BorderSizePixel = 0
root.GroupTransparency = 0
root.Active = true
root.Parent = gui

-- Gradient lives on its own backdrop frame: a UIGradient on the CanvasGroup itself would tint (darken) all text and bars.
local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.new(1, 1, 1)
backdrop.BorderSizePixel = 0
backdrop.ZIndex = 0
backdrop.Parent = root

local bgGrad = Instance.new("UIGradient")
bgGrad.Rotation = 90
bgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 30, 112)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(24, 18, 64)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 8, 28)),
})
bgGrad.Parent = backdrop

-- Everything lives inside a centered column that scales with the screen height (phone friendly).
local column = Instance.new("Frame")
column.AnchorPoint = Vector2.new(0.5, 0.5)
column.Position = UDim2.fromScale(0.5, 0.5)
column.Size = UDim2.fromOffset(520, 330)
column.BackgroundTransparency = 1
column.Parent = root

local columnScale = Instance.new("UIScale")
columnScale.Parent = column

local function updateScale(): ()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	columnScale.Scale = math.clamp(math.min(vp.X / 600, vp.Y / 340), 0.45, 1.25)
end
updateScale()
do
	local cam = Workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
end

-- Floating stars in the background
local rng = Random.new()
for i = 1, 26 do
	local star = Instance.new("Frame")
	local sz = rng:NextInteger(3, 8)
	star.Size = UDim2.fromOffset(sz, sz)
	star.Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber())
	star.BackgroundColor3 = Color3.fromRGB(255, 244, 200)
	star.BackgroundTransparency = rng:NextNumber(0.2, 0.7)
	star.BorderSizePixel = 0
	star.ZIndex = 1
	star.Parent = root
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = star
	TweenService:Create(
		star,
		TweenInfo.new(rng:NextNumber(1.2, 3.2), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, rng:NextNumber(0, 1.5)),
		{ BackgroundTransparency = 0.95 }
	):Play()
end

local title = Instance.new("TextLabel")
title.Name = "Title"
title.AnchorPoint = Vector2.new(0.5, 0)
title.Position = UDim2.new(0.5, 0, 0, 10)
title.Size = UDim2.fromOffset(500, 110)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.Text = "BOING!"
title.TextSize = 100
title.TextColor3 = Color3.fromRGB(255, 208, 56)
title.Rotation = -4
title.ZIndex = 5
title.Parent = column
local titleStroke = Instance.new("UIStroke")
titleStroke.Thickness = 7
titleStroke.Color = Color3.fromRGB(30, 22, 70)
titleStroke.Parent = title

local subtitle = Instance.new("TextLabel")
subtitle.AnchorPoint = Vector2.new(0.5, 0)
subtitle.Position = UDim2.new(0.5, 0, 0, 120)
subtitle.Size = UDim2.fromOffset(460, 30)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.GothamBold
subtitle.Text = "Bounce to Space"
subtitle.TextSize = 24
subtitle.TextColor3 = Color3.fromRGB(130, 232, 255)
subtitle.ZIndex = 5
subtitle.Parent = column

TweenService:Create(
	title,
	TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Position = UDim2.new(0.5, 0, 0, -2), Rotation = 3 }
):Play()

-- Progress bar
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Position = UDim2.new(0.5, 0, 0, 190)
barBack.Size = UDim2.fromOffset(440, 26)
barBack.BackgroundColor3 = Color3.fromRGB(14, 10, 38)
barBack.ZIndex = 5
barBack.Parent = column
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 13)
	c.Parent = barBack
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(255, 208, 56)
	s.Parent = barBack
end

local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0.02, 1)
barFill.BackgroundColor3 = Color3.fromRGB(255, 196, 40)
barFill.BorderSizePixel = 0
barFill.ZIndex = 6
barFill.Parent = barBack
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 13)
	c.Parent = barFill
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(255, 232, 110), Color3.fromRGB(255, 150, 30))
	g.Rotation = 90
	g.Parent = barFill
end

local percentLabel = Instance.new("TextLabel")
percentLabel.AnchorPoint = Vector2.new(0.5, 0.5)
percentLabel.Position = UDim2.fromScale(0.5, 0.5)
percentLabel.Size = UDim2.fromScale(1, 1)
percentLabel.BackgroundTransparency = 1
percentLabel.Font = Enum.Font.GothamBlack
percentLabel.Text = "0%"
percentLabel.TextSize = 15
percentLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
percentLabel.ZIndex = 8
percentLabel.Parent = barBack
do
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(30, 22, 70)
	s.Parent = percentLabel
end

local statusLabel = Instance.new("TextLabel")
statusLabel.AnchorPoint = Vector2.new(0.5, 0)
statusLabel.Position = UDim2.new(0.5, 0, 0, 226)
statusLabel.Size = UDim2.fromOffset(480, 24)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamBold
statusLabel.Text = "Menyambungkan ke server..."
statusLabel.TextSize = 17
statusLabel.TextColor3 = Color3.fromRGB(255, 244, 214)
statusLabel.ZIndex = 5
statusLabel.Parent = column

local tipLabel = Instance.new("TextLabel")
tipLabel.AnchorPoint = Vector2.new(0.5, 0)
tipLabel.Position = UDim2.new(0.5, 0, 0, 266)
tipLabel.Size = UDim2.fromOffset(500, 46)
tipLabel.BackgroundTransparency = 1
tipLabel.Font = Enum.Font.Gotham
tipLabel.TextWrapped = true
tipLabel.TextSize = 15
tipLabel.TextColor3 = Color3.fromRGB(176, 170, 220)
tipLabel.ZIndex = 5
tipLabel.Parent = column

local TIPS: { string } = {
	"Tip: Tap tepat di timing hijau untuk PERFECT dan combo makin tinggi!",
	"Tip: Beli kasur dan sepatu baru di toko biar loncatan makin tinggi.",
	"Tip: Telur Mythic punya peluang langka. Pasang Luck dulu sebelum gacha!",
	"Tip: Latihan di AFK Gym menambah Skill meski kamu sedang santai.",
	"Tip: Ajak teman main bareng untuk bonus Koin dan Luck.",
	"Tip: Klaim hadiah Playtime dan Daily Wheel setiap hari.",
}
local tipIndex = rng:NextInteger(1, #TIPS)
tipLabel.Text = TIPS[tipIndex]

task.spawn(function()
	while gui.Parent do
		task.wait(4)
		tipIndex = tipIndex % #TIPS + 1
		tipLabel.Text = TIPS[tipIndex]
	end
end)

-- ---------------------------------------------------------------------------
-- Readiness tracking
-- ---------------------------------------------------------------------------
local startClock = os.clock()
local shown = 0.0
local finishing = false

local function isMapReady(): boolean
	return Workspace:GetAttribute(MAP_READY_ATTRIBUTE) == true and Workspace:FindFirstChild("LobbyWorld") ~= nil
end

local function isCharacterReady(): boolean
	local char = player.Character
	return char ~= nil and char:FindFirstChild("HumanoidRootPart") ~= nil
end

local function isHudReady(): boolean
	return playerGui:FindFirstChild("BounceHUD") ~= nil
end

local function finish(): ()
	if finishing then
		return
	end
	finishing = true
	shown = 1
	barFill.Size = UDim2.fromScale(1, 1)
	percentLabel.Text = "100%"
	statusLabel.Text = "Siap! Selamat bermain!"
	task.wait(0.45)
	local tw = TweenService:Create(root, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 1,
	})
	tw:Play()
	tw.Completed:Wait()
	gui:Destroy()
end

RunService.Heartbeat:Connect(function(dt: number)
	if finishing or not gui.Parent then
		return
	end
	local elapsed = os.clock() - startClock

	local mapReady = isMapReady()
	local charReady = isCharacterReady()
	local hudReady = isHudReady()

	local target: number
	if not game:IsLoaded() then
		target = 0.12
		statusLabel.Text = "Menyambungkan ke server..."
	elseif not mapReady then
		-- slow asymptotic fake progress while the server builds the world
		target = 0.12 + 0.62 * (1 - math.exp(-elapsed / 14))
		statusLabel.Text = "Membangun dunia BOING..."
	elseif not charReady then
		target = 0.82
		statusLabel.Text = "Memanggil karaktermu..."
	elseif not hudReady then
		target = 0.92
		statusLabel.Text = "Menyiapkan tampilan..."
	else
		target = 1
	end

	shown = math.min(target, shown + dt * (if target >= 1 then 1.2 else 0.5))
	barFill.Size = UDim2.fromScale(math.max(shown, 0.02), 1)
	percentLabel.Text = string.format("%d%%", math.floor(shown * 100))

	local done = mapReady and charReady and hudReady and shown >= 0.999 and elapsed >= MIN_SHOW_SECONDS
	if done or elapsed >= MAX_WAIT_SECONDS then
		task.spawn(finish)
	end
end)
