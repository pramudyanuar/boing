--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))

type SkyCoin = {
	Part: Part,
	WorldY: number,
	Collected: boolean,
	Value: number,
}

type BoostRing = {
	Segments: { Part },
	WorldY: number,
	Triggered: boolean,
}

type OrbitingBeacon = {
	Core: Part,
	Ring: Part,
	CenterY: number,
	OrbitRadius: number,
	Angle: number,
	AngularSpeed: number,
}

type MilestoneGate = {
	Meters: number,
	Segments: { Part },
	Label: TextLabel,
	Cleared: boolean,
}

export type SkyWorldHandle = {
	ResetRun: (self: SkyWorldHandle) -> (),
	MarkMilestoneCleared: (self: SkyWorldHandle, meters: number) -> (),
	CheckObstacleOpportunity: (self: SkyWorldHandle, playerWorldY: number) -> (number?, string?),
	ConsumeObstacleBounce: (self: SkyWorldHandle, obstacleIdx: number) -> (),
	CheckSkyBossHit: (self: SkyWorldHandle, playerWorldY: number) -> number?,
	SetArenaCenter: (self: SkyWorldHandle, newCenter: Vector3) -> (),
	Update: (self: SkyWorldHandle, dt: number, playerWorldY: number, targetApexMeters: number) -> (number, number),
}

local SkyWorld = {}

local function createDecorPart(props: {
	Name: string,
	Shape: Enum.PartType?,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Transparency: number?,
	Parent: Instance,
}): Part
	local part = Instance.new("Part")
	part.Name = props.Name
	if props.Shape then
		part.Shape = props.Shape
	end
	part.Size = props.Size
	part.CFrame = props.CFrame
	part.Color = props.Color
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Transparency = props.Transparency or 0
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = props.Parent
	return part
end

function SkyWorld.Create(bedCenter: Vector3, restY: number): SkyWorldHandle
	local existing = Workspace:FindFirstChild("SkyWorldDecor")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "SkyWorldDecor"
	root.Parent = Workspace

	local gatesFolder = Instance.new("Folder")
	gatesFolder.Name = "MilestoneGates"
	gatesFolder.Parent = root

	local propsFolder = Instance.new("Folder")
	propsFolder.Name = "SkyProps"
	propsFolder.Parent = root

	local coinsFolder = Instance.new("Folder")
	coinsFolder.Name = "SkyCoins"
	coinsFolder.Parent = root

	local ringsFolder = Instance.new("Folder")
	ringsFolder.Name = "BoostRings"
	ringsFolder.Parent = root

	local rng = Random.new(42069)
	local function metersToWorldY(meters: number): number
		return restY + BounceConfig.MetersToStuds(meters)
	end

	-- =========================================================================
	-- 1. HOLOGRAPHIC MILESTONE GATES (Sleek Bloom-lit neon portals!)
	-- =========================================================================
	local milestoneGates: { MilestoneGate } = {}
	for _, meters in ipairs(BounceConfig.MILESTONES) do
		local worldY = metersToWorldY(meters)
		local segments: { Part } = {}
		local radius = 17
		local segCount = 12
		local segLen = 2 * radius * math.sin(math.pi / segCount) + 0.35

		for i = 1, segCount do
			local angle = (i - 1) * (math.pi * 2 / segCount)
			local px = bedCenter.X + math.cos(angle) * radius
			local pz = bedCenter.Z + math.sin(angle) * radius
			local cf = CFrame.new(px, worldY, pz) * CFrame.Angles(0, -angle, 0)

			local seg = createDecorPart({
				Name = "GateSeg",
				Size = Vector3.new(0.55, 0.55, segLen),
				CFrame = cf,
				Color = Color3.fromRGB(95, 225, 255),
				Material = Enum.Material.Neon,
				Transparency = 0.1,
				Parent = gatesFolder,
			})
			table.insert(segments, seg)
		end

		local signAnchor = createDecorPart({
			Name = "MilestoneSign_" .. tostring(meters),
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(bedCenter.X, worldY + 3.5, bedCenter.Z - radius),
			Color = Color3.fromRGB(255, 255, 255),
			Transparency = 1,
			Parent = gatesFolder,
		})

		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(230, 46)
		billboard.AlwaysOnTop = false
		billboard.MaxDistance = 520
		billboard.Parent = signAnchor

		local label = Instance.new("TextLabel")
		label.BackgroundColor3 = Color3.fromRGB(14, 18, 34)
		label.BackgroundTransparency = 0.22
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.Text = string.format("★ %d m ★", meters)
		label.TextColor3 = Color3.fromRGB(125, 240, 255)
		label.TextSize = 20
		label.Parent = billboard

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = label

		table.insert(milestoneGates, {
			Meters = meters,
			Segments = segments,
			Label = label,
			Cleared = false,
		})
	end

	-- 2.5D flat backdrop stickers removed! Real 3D Terrain, Hills, Trees & Sky Landmarks are used instead.

	-- =========================================================================
	-- 1B. BLENDER 3D ENVIRONMENT & LIVING SKY TRAFFIC (5 DISTINCT ALTITUDE ZONES!)
	-- =========================================================================
	type Orbiting3DProp = {
		Model: Model,
		Label: string?,
		CenterY: number,
		OrbitRadius: number,
		Angle: number,
		AngularSpeed: number,
		BobAmp: number,
		FaceTangent: boolean,
		SpinnerPart: BasePart?,
		CooldownUntil: number?,
	}
	type FlyByProp = {
		Model: Model,
		CenterY: number,
		DepthZ: number,
		SpanX: number,
		OffsetX: number,
		SpeedX: number,
		BobAmp: number,
		Phase: number,
		TiltZ: number,
		SpinnerPart: BasePart?,
	}
	local orbiting3DProps: { Orbiting3DProp } = {}
	local flyByProps: { FlyByProp } = {}
	local auroraRibbons: { { Part: Part, BaseCF: CFrame, Phase: number } } = {}
	local envModelsFolder = ReplicatedStorage:FindFirstChild("EnvModels")

	local function cloneEnvModel(name: string, targetCF: CFrame, scaleFactor: number?): Model?
		if not envModelsFolder then
			return nil
		end
		local template = envModelsFolder:FindFirstChild(name)
		if not template or not template:IsA("Model") then
			return nil
		end
		local clone = template:Clone()
		for _, desc in ipairs(clone:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Anchored = true
				desc.CanCollide = false
				desc.CanTouch = false
				desc.CanQuery = false
				desc.CastShadow = false
			end
		end
		if scaleFactor and scaleFactor ~= 1 then
			-- NOTE: Model:ScaleTo() in Roblox already scales SpecialMesh.Scale automatically!
			clone:ScaleTo(scaleFactor)
		end
		clone:PivotTo(targetCF)
		clone.Parent = propsFolder
		return clone
	end

	-- Helper: Procedural Stylized 3D Rainbow Arch in the -Z backdrop!
	local function buildRainbowArch(meters: number, depthZ: number, radius: number): ()
		local cy = metersToWorldY(meters)
		local colors = {
			Color3.fromRGB(255, 78, 88),
			Color3.fromRGB(255, 168, 52),
			Color3.fromRGB(255, 232, 72),
			Color3.fromRGB(72, 224, 128),
			Color3.fromRGB(72, 182, 255),
			Color3.fromRGB(168, 92, 255),
		}
		for ci, col in ipairs(colors) do
			local r = radius - (ci - 1) * 2.2
			local segs = 12
			for s = 0, segs - 1 do
				local a0 = math.rad(15 + (s / segs) * 150)
				local a1 = math.rad(15 + ((s + 1) / segs) * 150)
				local p0 = Vector3.new(bedCenter.X + math.cos(a0) * r, cy + math.sin(a0) * r * 0.65, bedCenter.Z - depthZ)
				local p1 = Vector3.new(bedCenter.X + math.cos(a1) * r, cy + math.sin(a1) * r * 0.65, bedCenter.Z - depthZ)
				local mid = (p0 + p1) * 0.5
				local len = (p1 - p0).Magnitude + 0.6
				createDecorPart({
					Name = "RainbowSeg",
					Size = Vector3.new(1.8, 2.0, len),
					CFrame = CFrame.lookAt(mid, p1),
					Color = col,
					Material = Enum.Material.Neon,
					Transparency = 0.28,
					Parent = propsFolder,
				})
			end
		end
	end

	-- Helper: Procedural Flying Stylized Bird Flock / Commercial Jetliner / Blimp / Space Rocket / Comet / ISS!
	local function buildFlyByBirdFlock(meters: number, depthZ: number, dirSign: number, phase: number): ()
		local m = Instance.new("Model")
		m.Name = "SkyBirdFlock"
		local cy = metersToWorldY(meters)
		local offsets = {
			Vector3.new(0, 0, 0),
			Vector3.new(-3.2 * dirSign, 1.4, -2.0),
			Vector3.new(-3.4 * dirSign, -1.1, 2.2),
			Vector3.new(-6.4 * dirSign, 0.5, -3.5),
		}
		for bi, off in ipairs(offsets) do
			local col = if bi == 1 then Color3.fromRGB(255, 250, 240) else Color3.fromRGB(255, 232, 165)
			local body = createDecorPart({
				Name = "BirdBody",
				Size = Vector3.new(2.0, 0.7, 0.8),
				CFrame = CFrame.new(off),
				Color = col,
				Parent = m,
			})
			if bi == 1 then
				m.PrimaryPart = body
			end
			for _, wz in ipairs({ -1.2, 1.2 }) do
				createDecorPart({
					Name = "BirdWing",
					Size = Vector3.new(0.85, 0.22, 2.2),
					CFrame = CFrame.new(off + Vector3.new(0, 0.35, wz)) * CFrame.Angles(math.rad(wz * 18), 0, 0),
					Color = Color3.fromRGB(255, 255, 255),
					Parent = m,
				})
			end
		end
		local initX = rng:NextNumber(-90, 90)
		m.WorldPivot = CFrame.new(0, 0, 0)
		m.Parent = propsFolder
		m:PivotTo(CFrame.new(bedCenter.X + initX, cy, bedCenter.Z - depthZ))
		table.insert(flyByProps, {
			Model = m,
			CenterY = cy,
			DepthZ = depthZ,
			SpanX = 115,
			OffsetX = initX,
			SpeedX = dirSign * rng:NextNumber(16, 24),
			BobAmp = 2.4,
			Phase = phase,
			TiltZ = 0,
			SpinnerPart = nil,
		})
	end

	local function buildFlyByCommercialJet(meters: number, depthZ: number, dirSign: number, accentCol: Color3): ()
		local m = Instance.new("Model")
		m.Name = "CommercialJetliner"
		local cy = metersToWorldY(meters)
		local fuselage = createDecorPart({
			Name = "JetFuselage",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(16.5, 3.0, 3.0),
			CFrame = CFrame.new(0, 0, 0),
			Color = Color3.fromRGB(248, 250, 255),
			Parent = m,
		})
		m.PrimaryPart = fuselage
		createDecorPart({
			Name = "JetNose",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4.2, 2.9, 2.9),
			CFrame = CFrame.new(8.2 * dirSign, -0.1, 0),
			Color = Color3.fromRGB(248, 250, 255),
			Parent = m,
		})
		createDecorPart({
			Name = "JetCockpit",
			Size = Vector3.new(2.2, 1.1, 2.2),
			CFrame = CFrame.new(7.2 * dirSign, 0.7, 0),
			Color = Color3.fromRGB(42, 182, 255),
			Material = Enum.Material.Neon,
			Parent = m,
		})
		-- Swept wings + bright airline tail fin + glowing white contrail beams!
		createDecorPart({
			Name = "JetWings",
			Size = Vector3.new(3.8, 0.45, 16.5),
			CFrame = CFrame.new(0.5 * dirSign, -0.35, 0),
			Color = accentCol,
			Parent = m,
		})
		createDecorPart({
			Name = "JetTailFin",
			Size = Vector3.new(3.2, 4.2, 0.55),
			CFrame = CFrame.new(-7.0 * dirSign, 2.3, 0),
			Color = accentCol,
			Parent = m,
		})
		createDecorPart({
			Name = "JetTailHoriz",
			Size = Vector3.new(2.0, 0.35, 6.8),
			CFrame = CFrame.new(-7.2 * dirSign, 0.4, 0),
			Color = Color3.fromRGB(245, 248, 255),
			Parent = m,
		})
		-- Twin glowing white contrail vapor ribbons trailing behind!
		for _, cz in ipairs({ -3.8, 3.8 }) do
			createDecorPart({
				Name = "Contrail",
				Size = Vector3.new(24.0, 0.55, 0.55),
				CFrame = CFrame.new(-14.5 * dirSign, -0.35, cz),
				Color = Color3.fromRGB(255, 255, 255),
				Material = Enum.Material.Neon,
				Transparency = 0.42,
				Parent = m,
			})
		end
		local initX = rng:NextNumber(-120, 120)
		m.WorldPivot = CFrame.new(0, 0, 0)
		m.Parent = propsFolder
		m:PivotTo(CFrame.new(bedCenter.X + initX, cy, bedCenter.Z - depthZ))
		table.insert(flyByProps, {
			Model = m,
			CenterY = cy,
			DepthZ = depthZ,
			SpanX = 145,
			OffsetX = initX,
			SpeedX = dirSign * rng:NextNumber(28, 42),
			BobAmp = 1.4,
			Phase = rng:NextNumber(0, 6.28),
			TiltZ = 0,
			SpinnerPart = nil,
		})
	end

	local function buildFlyByBlimp(meters: number, depthZ: number): ()
		local m = Instance.new("Model")
		m.Name = "BoingAirBlimp"
		local cy = metersToWorldY(meters)
		local hull = createDecorPart({
			Name = "BlimpHull",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(28, 12.5, 12.5),
			CFrame = CFrame.new(0, 0, 0),
			Color = Color3.fromRGB(56, 152, 255),
			Parent = m,
		})
		m.PrimaryPart = hull
		createDecorPart({
			Name = "BlimpStripe",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(28.5, 4.2, 13.0),
			CFrame = CFrame.new(0, 0, 0),
			Color = Color3.fromRGB(255, 206, 54),
			Material = Enum.Material.Neon,
			Parent = m,
		})
		createDecorPart({
			Name = "BlimpGondola",
			Size = Vector3.new(8.5, 3.2, 4.0),
			CFrame = CFrame.new(0, -7.2, 0),
			Color = Color3.fromRGB(30, 27, 58),
			Parent = m,
		})
		createDecorPart({
			Name = "BlimpFinV",
			Size = Vector3.new(6.2, 10.5, 0.7),
			CFrame = CFrame.new(-12.5, 0, 0),
			Color = Color3.fromRGB(255, 87, 87),
			Parent = m,
		})
		createDecorPart({
			Name = "BlimpFinH",
			Size = Vector3.new(6.2, 0.7, 10.5),
			CFrame = CFrame.new(-12.5, 0, 0),
			Color = Color3.fromRGB(255, 87, 87),
			Parent = m,
		})
		local initX = -45
		m.WorldPivot = CFrame.new(0, 0, 0)
		m.Parent = propsFolder
		m:PivotTo(CFrame.new(bedCenter.X + initX, cy, bedCenter.Z - depthZ))
		table.insert(flyByProps, {
			Model = m,
			CenterY = cy,
			DepthZ = depthZ,
			SpanX = 135,
			OffsetX = initX,
			SpeedX = 11,
			BobAmp = 3.0,
			Phase = 0.5,
			TiltZ = 0,
			SpinnerPart = nil,
		})
	end

	local function buildFlyByComet(meters: number, depthZ: number, dirSign: number, col: Color3): ()
		local m = Instance.new("Model")
		m.Name = "ShootingComet"
		local cy = metersToWorldY(meters)
		local head = createDecorPart({
			Name = "CometHead",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4.2, 4.2, 4.2),
			CFrame = CFrame.new(0, 0, 0),
			Color = Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.Neon,
			Parent = m,
		})
		m.PrimaryPart = head
		createDecorPart({
			Name = "CometTailA",
			Size = Vector3.new(18.0, 2.2, 2.2),
			CFrame = CFrame.new(-9.5 * dirSign, 2.2, 0) * CFrame.Angles(0, 0, math.rad(-14 * dirSign)),
			Color = col,
			Material = Enum.Material.Neon,
			Transparency = 0.25,
			Parent = m,
		})
		createDecorPart({
			Name = "CometTailB",
			Size = Vector3.new(26.0, 1.1, 1.1),
			CFrame = CFrame.new(-16.0 * dirSign, 3.8, 0) * CFrame.Angles(0, 0, math.rad(-14 * dirSign)),
			Color = col,
			Material = Enum.Material.Neon,
			Transparency = 0.55,
			Parent = m,
		})
		local initX = rng:NextNumber(-140, 140)
		m.WorldPivot = CFrame.new(0, 0, 0)
		m.Parent = propsFolder
		m:PivotTo(CFrame.new(bedCenter.X + initX, cy, bedCenter.Z - depthZ))
		table.insert(flyByProps, {
			Model = m,
			CenterY = cy,
			DepthZ = depthZ,
			SpanX = 165,
			OffsetX = initX,
			SpeedX = dirSign * rng:NextNumber(48, 68),
			BobAmp = 6.5,
			Phase = rng:NextNumber(0, 6.28),
			TiltZ = 0,
			SpinnerPart = nil,
		})
	end

	local function buildSpaceStation(meters: number, depthZ: number): ()
		local m = Instance.new("Model")
		m.Name = "SpaceStationISS"
		local cy = metersToWorldY(meters)
		local truss = createDecorPart({
			Name = "ISSTruss",
			Size = Vector3.new(34.0, 1.4, 1.4),
			CFrame = CFrame.new(0, 0, 0),
			Color = Color3.fromRGB(220, 228, 242),
			Material = Enum.Material.Metal,
			Parent = m,
		})
		m.PrimaryPart = truss
		createDecorPart({
			Name = "ISSHab",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(11.0, 3.8, 3.8),
			CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(245, 248, 255),
			Parent = m,
		})
		for _, sx in ipairs({ -13.5, -8.5, 8.5, 13.5 }) do
			createDecorPart({
				Name = "ISSSolarPanel",
				Size = Vector3.new(3.8, 12.5, 0.35),
				CFrame = CFrame.new(sx, 0, 0) * CFrame.Angles(math.rad(18), 0, 0),
				Color = Color3.fromRGB(58, 165, 255),
				Material = Enum.Material.Neon,
				Transparency = 0.15,
				Parent = m,
			})
		end
		local initX = -30
		local tiltZ = math.rad(8)
		m.WorldPivot = CFrame.new(0, 0, 0)
		m.Parent = propsFolder
		m:PivotTo(CFrame.new(bedCenter.X + initX, cy, bedCenter.Z - depthZ) * CFrame.Angles(0, 0, tiltZ))
		table.insert(flyByProps, {
			Model = m,
			CenterY = cy,
			DepthZ = depthZ,
			SpanX = 140,
			OffsetX = initX,
			SpeedX = 14,
			BobAmp = 2.0,
			Phase = 1.2,
			TiltZ = tiltZ,
			SpinnerPart = nil,
		})
	end

	-- Giant Iconic Zone Transition Portals (500m, 2,500m, 10,000m, 50,000m)!
	for _, zInfo in ipairs({
		{ Meters = 500, Title = "✈️ ZONA AWAN & PESAWAT (500m)", Col = Color3.fromRGB(120, 224, 255) },
		{ Meters = 2500, Title = "🛰️ ZONA STRATOSFER & AURORA (2.500m)", Col = Color3.fromRGB(82, 255, 195) },
		{ Meters = 10000, Title = "🛸 ZONA LUAR ANGKASA (10.000m)", Col = Color3.fromRGB(190, 120, 255) },
		{ Meters = 50000, Title = "🌌 ZONA GALAKSI KOSMIK (50.000m)", Col = Color3.fromRGB(255, 212, 72) },
	}) do
		local zy = metersToWorldY(zInfo.Meters)
		local signAnchor = createDecorPart({
			Name = "ZoneBanner_" .. tostring(zInfo.Meters),
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(bedCenter.X, zy + 7.5, bedCenter.Z - 26),
			Color = zInfo.Col,
			Transparency = 1,
			Parent = propsFolder,
		})
		local zBB = Instance.new("BillboardGui")
		zBB.Size = UDim2.fromOffset(390, 56)
		zBB.MaxDistance = 750
		zBB.LightInfluence = 0
		zBB.Parent = signAnchor
		local zLbl = Instance.new("TextLabel")
		zLbl.Size = UDim2.fromScale(1, 1)
		zLbl.BackgroundColor3 = Color3.fromRGB(18, 16, 40)
		zLbl.BackgroundTransparency = 0.1
		zLbl.Font = Enum.Font.GothamBlack
		zLbl.Text = zInfo.Title
		zLbl.TextColor3 = zInfo.Col
		zLbl.TextSize = 18
		zLbl.Parent = zBB
		local zc = Instance.new("UICorner")
		zc.CornerRadius = UDim.new(0, 14)
		zc.Parent = zLbl
		local zs = Instance.new("UIStroke")
		zs.Color = zInfo.Col
		zs.Thickness = 2.8
		zs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		zs.Parent = zLbl
	end

	local hasCustomIslands = envModelsFolder ~= nil and envModelsFolder:FindFirstChild("Env_FloatingIsland") ~= nil

	-- =========================================================================
	-- ZONE 1 (0m - 500m): 🌤️ LANGIT CERAH, PELANGI, BURUNG, BALON UDARA & AWAN!
	-- =========================================================================
	buildRainbowArch(135, 62, 54)
	buildRainbowArch(410, 68, 62)
	for bi = 1, 8 do
		buildFlyByBirdFlock(35 + bi * 55, rng:NextNumber(26, 56), if bi % 2 == 0 then 1 else -1, bi * 1.1)
	end

	-- =========================================================================
	-- ZONE 2 (500m - 2,500m): ✈️ LAUTAN AWAN, PESAWAT KOMERSIAL & ZEPPELIN BLIMP!
	-- =========================================================================
	local airlineColors = {
		Color3.fromRGB(255, 78, 88),
		Color3.fromRGB(58, 165, 255),
		Color3.fromRGB(255, 195, 48),
		Color3.fromRGB(56, 217, 108),
	}
	for ji = 1, 10 do
		local mAlt = 540 + (ji - 1) * 205
		buildFlyByCommercialJet(mAlt, rng:NextNumber(34, 68), if ji % 2 == 0 then 1 else -1, airlineColors[(ji - 1) % #airlineColors + 1])
	end
	buildFlyByBlimp(1180, 56)

	-- =========================================================================
	-- ZONE 3 (2,500m - 10,000m): 🛰️ STRATOSFER, PITA AURORA NEON & ROKET!
	-- =========================================================================
	local auroraCols = {
		Color3.fromRGB(52, 255, 190),
		Color3.fromRGB(72, 210, 255),
		Color3.fromRGB(168, 92, 255),
	}
	for ai = 1, 8 do
		local mAlt = 2700 + (ai - 1) * 920
		local ay = metersToWorldY(mAlt)
		local az = bedCenter.Z - rng:NextNumber(52, 82)
		local ax = bedCenter.X + ((ai % 2 == 0) and 18 or -18)
		local aCF = CFrame.new(ax, ay, az) * CFrame.Angles(math.rad(12), math.rad((ai % 2 == 0) and -14 or 14), math.rad(if ai % 2 == 0 then 8 else -8))
		local rib = createDecorPart({
			Name = "AuroraRibbon_" .. ai,
			Size = Vector3.new(95, 24, 1.4),
			CFrame = aCF,
			Color = auroraCols[(ai - 1) % #auroraCols + 1],
			Material = Enum.Material.Neon,
			Transparency = 0.62,
			Parent = propsFolder,
		})
		table.insert(auroraRibbons, { Part = rib, BaseCF = aCF, Phase = ai * 1.3 })
	end

	-- =========================================================================
	-- ZONE 4 (10,000m - 50,000m): 🛸 LUAR ANGKASA, KOMET, ISS, UFO & ASTEROID!
	-- =========================================================================
	local cometCols = {
		Color3.fromRGB(72, 244, 255),
		Color3.fromRGB(255, 218, 82),
		Color3.fromRGB(255, 96, 195),
	}
	for ci = 1, 8 do
		buildFlyByComet(11200 + (ci - 1) * 4800, rng:NextNumber(38, 76), if ci % 2 == 0 then 1 else -1, cometCols[(ci - 1) % #cometCols + 1])
	end
	buildSpaceStation(18500, 56)

	-- =========================================================================
	-- ZONE 5 (50,000m+): 🌌 NEBULA GALAKSI BERCAHAYA & MONOLIT KRISTAL!
	-- =========================================================================
	local nebCols = {
		Color3.fromRGB(255, 68, 192),
		Color3.fromRGB(145, 62, 255),
		Color3.fromRGB(62, 232, 255),
		Color3.fromRGB(255, 206, 62),
	}
	for ni = 1, 14 do
		local mAlt = 46000 + (ni - 1) * 14000
		local ny = metersToWorldY(mAlt)
		local nx = bedCenter.X + rng:NextNumber(-75, 75)
		local nz = bedCenter.Z - rng:NextNumber(48, 92)
		local sz = rng:NextNumber(34, 68)
		createDecorPart({
			Name = "GalaxyNebula_" .. ni,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(sz * 1.4, sz * 0.72, sz * 0.9),
			CFrame = CFrame.new(nx, ny, nz) * CFrame.Angles(0, rng:NextNumber(0, 3.14), rng:NextNumber(-0.4, 0.4)),
			Color = nebCols[(ni - 1) % #nebCols + 1],
			Material = Enum.Material.Neon,
			Transparency = 0.68,
			Parent = propsFolder,
		})
	end

	if envModelsFolder then
		-- 0m-16m: Cozy Cutaway Bedroom sitting cleanly on Baseplate top (Y = -2.0), open front already faces +Z camera!
		cloneEnvModel("Env_BedroomStarter", CFrame.new(bedCenter.X, -2.0, bedCenter.Z), 1.15)

		-- Park Background: 3-Story Stylized Brick Townhouses & Organic Cartoon Trees (front doors face +Z, clear of hills!)
		cloneEnvModel("Env_Townhouse", CFrame.new(bedCenter.X - 32, -2.0, bedCenter.Z - 38) * CFrame.Angles(0, math.rad(18), 0), 1.15)
		cloneEnvModel("Env_Townhouse", CFrame.new(bedCenter.X + 32, -2.0, bedCenter.Z - 38) * CFrame.Angles(0, math.rad(-18), 0), 1.15)
		for i = 1, 10 do
			local ang = math.rad(18 + (i - 1) * 36)
			local dist = rng:NextNumber(32, 52)
			local tx = bedCenter.X + math.cos(ang) * dist
			local tz = bedCenter.Z + math.sin(ang) * dist
			if tz < 16 or math.abs(tx) > 26 then
				cloneEnvModel("Env_OrganicTree", CFrame.new(tx, -2.0, tz) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), rng:NextNumber(1.15, 1.75))
			end
		end

		-- Dense Layered 3D Fluffy Clouds packed across the -Z camera backdrop (18m -> 2,400m!)
		for i = 1, 44 do
			local meters = if i <= 26 then (18 + i * 19) else (510 + (i - 26) * 105)
			local cx = bedCenter.X + rng:NextNumber(-72, 72)
			local cz = bedCenter.Z - rng:NextNumber(24, 78)
			local cy = metersToWorldY(meters)
			cloneEnvModel(
				"Env_CloudFluffy",
				CFrame.new(cx, cy, cz) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
				rng:NextNumber(1.6, 3.4)
			)
		end

		-- Dramatic Dense Cloud-Sea Ring right at the 500m Zone 2 border!
		for i = 1, 10 do
			local ang = (i - 1) * (math.pi * 2 / 10)
			local cx = bedCenter.X + math.cos(ang) * 36
			local cz = bedCenter.Z + math.sin(ang) * 36
			cloneEnvModel("Env_CloudFluffy", CFrame.new(cx, metersToWorldY(495), cz) * CFrame.Angles(0, ang, 0), 3.6)
		end

		-- 40m-950m: 12 Colorful Floating Hot Air Balloons visible in the -Z backdrop & orbit!
		for i, meters in ipairs({ 42, 95, 160, 230, 310, 395, 480, 580, 690, 810, 940, 1120 }) do
			local ang = i * 1.15
			local dist = rng:NextNumber(26, 48)
			local cy = metersToWorldY(meters)
			local m = cloneEnvModel("Env_HotAirBalloon", CFrame.new(bedCenter.X + math.cos(ang) * dist, cy, bedCenter.Z + math.sin(ang) * dist), rng:NextNumber(1.25, 1.7))
			if m then
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.12 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 3.5,
					FaceTangent = false,
					SpinnerPart = nil,
				})
			end
		end

		-- 320m-2,600m: 10 Orbiting Cartoon Mini Planes (with spinning propellers!)
		for i, meters in ipairs({ 320, 560, 780, 1020, 1280, 1550, 1840, 2120, 2380, 2650 }) do
			local ang = i * 1.55
			local dist = rng:NextNumber(28, 46)
			local cy = metersToWorldY(meters)
			local m = cloneEnvModel("Env_MiniPlane", CFrame.new(bedCenter.X + dist, cy, bedCenter.Z), 1.6)
			if m then
				local prop = m:FindFirstChild("Env_MiniPlane_Prop", true)
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.62 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 2.0,
					FaceTangent = true,
					SpinnerPart = if prop and prop:IsA("BasePart") then prop else nil,
				})
			end
		end

		-- 2,600m-11,500m: 10 Orbiting Gold Weather Satellites!
		for i, meters in ipairs({ 2650, 3400, 4200, 5100, 6100, 7200, 8400, 9600, 10800, 12200 }) do
			local ang = i * 1.85
			local dist = rng:NextNumber(26, 44)
			local cy = metersToWorldY(meters)
			local m = cloneEnvModel("Env_Satellite", CFrame.new(bedCenter.X + dist, cy, bedCenter.Z), 1.75)
			if m then
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.42 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 2.2,
					FaceTangent = true,
					SpinnerPart = nil,
				})
			end
		end

		-- 10,500m-48,000m: 10 Orbiting Cartoon UFOs + 28 Space Asteroids in the -Z backdrop!
		for i, meters in ipairs({ 10600, 13800, 17500, 21500, 25800, 30200, 34800, 39500, 44200, 48500 }) do
			local ang = i * 1.6
			local dist = rng:NextNumber(26, 44)
			local cy = metersToWorldY(meters)
			local m = cloneEnvModel("Env_UFO", CFrame.new(bedCenter.X + dist, cy, bedCenter.Z), 1.95)
			if m then
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.52 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 3.2,
					FaceTangent = false,
					SpinnerPart = nil,
				})
			end
		end
		for i = 1, 28 do
			local meters = 10400 + i * 1450
			local ax = bedCenter.X + rng:NextNumber(-68, 68)
			local az = bedCenter.Z - rng:NextNumber(24, 72)
			local cy = metersToWorldY(meters)
			cloneEnvModel(
				"Env_Asteroid",
				CFrame.new(ax, cy, az) * CFrame.Angles(i * 1.2, i * 0.7, 0),
				rng:NextNumber(1.4, 3.0)
			)
		end

		-- 14,500m: Giant Glowing Crescent Moon Landmark RIGHT in the -Z camera backdrop!
		cloneEnvModel("Env_CrescentMoon", CFrame.new(bedCenter.X - 42, metersToWorldY(14500), bedCenter.Z - 64) * CFrame.Angles(0, math.rad(20), 0), 3.8)

		-- 25,000m, 39,000m & 62,000m: Giant Stylized Ringed Saturn Planets in -Z backdrop!
		cloneEnvModel("Env_RingedPlanet", CFrame.new(bedCenter.X + 48, metersToWorldY(25000), bedCenter.Z - 68), 3.6)
		cloneEnvModel("Env_RingedPlanet", CFrame.new(bedCenter.X - 52, metersToWorldY(39000), bedCenter.Z - 72), 4.0)
		cloneEnvModel("Env_RingedPlanet", CFrame.new(bedCenter.X + 46, metersToWorldY(62000), bedCenter.Z - 76), 4.4)

		-- 50,000m: GIANT TRUE ENDING GALAXY PORTAL (player flies right through the center!)
		cloneEnvModel("Env_TrueEndingPortal", CFrame.new(bedCenter.X, metersToWorldY(50000), bedCenter.Z), 1.45)
	end

	-- =========================================================================
	-- 2. FLOATING SKY ISLANDS & CRYSTALS (15m -> 2,200m so sky is NEVER empty!)
	-- =========================================================================
	local islandHeights = { 16, 32, 52, 78, 110, 155, 215, 290, 390, 520, 700, 950, 1300, 1800 }
	local crystalColors = {
		Color3.fromRGB(77, 166, 255),
		Color3.fromRGB(255, 184, 48),
		Color3.fromRGB(124, 77, 255),
		Color3.fromRGB(255, 87, 87),
	}

	for i, meters in ipairs(islandHeights) do
		local angle = i * 1.45
		local dist = rng:NextNumber(26, 48)
		local ix = bedCenter.X + math.cos(angle) * dist
		local iz = bedCenter.Z + math.sin(angle) * dist
		local iy = metersToWorldY(meters)

		if hasCustomIslands then
			cloneEnvModel("Env_FloatingIsland", CFrame.new(ix, iy, iz) * CFrame.Angles(0, angle, 0), rng:NextNumber(1.3, 2.2))
			continue
		end

		local radius = rng:NextNumber(12, 22)

		-- Lush grass top disk
		createDecorPart({
			Name = "SkyIslandTop_" .. tostring(i),
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2.2, radius, radius),
			CFrame = CFrame.new(ix, iy, iz) * CFrame.Angles(0, 0, math.rad(90)),
			Color = if meters >= 500 then Color3.fromRGB(150, 215, 255) else Color3.fromRGB(88, 188, 96),
			Material = Enum.Material.Grass,
			Parent = propsFolder,
		})

		-- Chunky rocky underside
		createDecorPart({
			Name = "SkyIslandRock_" .. tostring(i),
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(radius * 0.85, radius * 0.65, radius * 0.85),
			CFrame = CFrame.new(ix, iy - radius * 0.28, iz),
			Color = Color3.fromRGB(124, 102, 86),
			Material = Enum.Material.Rock,
			Parent = propsFolder,
		})

		-- Glowing crystal spire on the island
		local cColor = crystalColors[((i - 1) % #crystalColors) + 1]
		createDecorPart({
			Name = "IslandCrystal_" .. tostring(i),
			Size = Vector3.new(2.4, 7.5, 2.4),
			CFrame = CFrame.new(ix, iy + 4.2, iz) * CFrame.Angles(math.rad(8), angle, math.rad(-10)),
			Color = cColor,
			Material = Enum.Material.Neon,
			Parent = propsFolder,
		})
	end

	-- =========================================================================
	-- 2B. ORBITING HOLOGRAPHIC SKY DRONES / SPACE BEACONS (Clean Neon + Metal)
	-- =========================================================================
	local beacons: { OrbitingBeacon } = {}
	local beaconColors = {
		Color3.fromRGB(95, 235, 255),
		Color3.fromRGB(255, 210, 75),
		Color3.fromRGB(195, 115, 255),
		Color3.fromRGB(100, 255, 175),
	}

	for i = 1, 16 do
		local t = i / 16
		local meters = 70 * (260 ^ t)
		local cy = metersToWorldY(meters)
		local accent = beaconColors[((i - 1) % #beaconColors) + 1]

		local orbitR = rng:NextNumber(32, 68)
		local initAng = rng:NextNumber(0, math.pi * 2)
		local initPos = Vector3.new(bedCenter.X + math.cos(initAng) * orbitR, cy, bedCenter.Z + math.sin(initAng) * orbitR)

		local core = createDecorPart({
			Name = "OrbitCore",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4.2, 4.2, 4.2),
			CFrame = CFrame.new(initPos),
			Color = accent,
			Material = Enum.Material.Neon,
			Parent = propsFolder,
		})

		local ring = createDecorPart({
			Name = "OrbitHalo",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.45, 9.5, 9.5),
			CFrame = CFrame.new(initPos) * CFrame.Angles(math.rad(22), initAng, math.rad(90)),
			Color = Color3.fromRGB(230, 242, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.35,
			Parent = propsFolder,
		})

		table.insert(beacons, {
			Core = core,
			Ring = ring,
			CenterY = cy,
			OrbitRadius = orbitR,
			Angle = initAng,
			AngularSpeed = rng:NextNumber(0.35, 0.75) * (if i % 2 == 0 then 1 else -1),
		})
	end

	-- =========================================================================
	-- 3. LUMINOUS CELESTIAL PLANETS & MOON (Look crisp with Future + Bloom!)
	-- =========================================================================
	local moon = createDecorPart({
		Name = "GiantMoon",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(110, 110, 110),
		CFrame = CFrame.new(bedCenter.X + 115, metersToWorldY(12000), bedCenter.Z - 110),
		Color = Color3.fromRGB(220, 228, 242),
		Material = Enum.Material.Rock,
		Parent = propsFolder,
	})
	local moonGlow = Instance.new("PointLight")
	moonGlow.Color = Color3.fromRGB(190, 215, 255)
	moonGlow.Brightness = 1.5
	moonGlow.Range = 60
	moonGlow.Parent = moon

	local planetPalette = {
		Color3.fromRGB(255, 130, 95),
		Color3.fromRGB(110, 185, 255),
		Color3.fromRGB(190, 115, 255),
		Color3.fromRGB(255, 210, 110),
		Color3.fromRGB(95, 235, 200),
	}

	for i = 1, 14 do
		local t = i / 14
		local meters = 2800 * (32 ^ t)
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(75, 155)
		local size = rng:NextNumber(26, 56)
		local pos = Vector3.new(
			bedCenter.X + math.cos(angle) * dist,
			metersToWorldY(meters),
			bedCenter.Z + math.sin(angle) * dist
		)
		local color = planetPalette[((i - 1) % #planetPalette) + 1]

		createDecorPart({
			Name = "CelestialPlanet_" .. tostring(i),
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.new(pos),
			Color = color,
			Material = Enum.Material.Glass,
			Parent = propsFolder,
		})

		if i % 2 == 0 then
			createDecorPart({
				Name = "CelestialRing_" .. tostring(i),
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.8, size * 1.95, size * 1.95),
				CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(20), 0, math.rad(90)),
				Color = color,
				Material = Enum.Material.Neon,
				Transparency = 0.55,
				Parent = propsFolder,
			})
		end
	end

	-- =========================================================================
	-- 4. RADIANT SKY ORBS (COINS) & NEON BOOST RINGS
	-- =========================================================================
	local skyCoins: { SkyCoin } = {}
	local boostRings: { BoostRing } = {}
	local highestCoinMeters = 5
	local highestRingMeters = 18
	local spinAngle = 0
	local lastPlayerWorldY: number? = nil

	local function spawnCoinAtMeters(meters: number): ()
		local worldY = metersToWorldY(meters)
		local value = math.max(1, math.floor(1 + math.log10(1 + meters) * 3))
		local part = createDecorPart({
			Name = "SkyOrb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2.2, 2.2, 2.2),
			CFrame = CFrame.new(bedCenter.X, worldY, bedCenter.Z),
			Color = Color3.fromRGB(255, 220, 75),
			Material = Enum.Material.Neon,
			Parent = coinsFolder,
		})

		table.insert(skyCoins, {
			Part = part,
			WorldY = worldY,
			Collected = false,
			Value = value,
		})
	end

	local function spawnBoostRingAtMeters(meters: number): ()
		local worldY = metersToWorldY(meters)
		local segs: { Part } = {}
		local radius = 9.2
		local count = 10
		local segLen = 2 * radius * math.sin(math.pi / count) + 0.3

		for i = 1, count do
			local angle = (i - 1) * (math.pi * 2 / count)
			local px = bedCenter.X + math.cos(angle) * radius
			local pz = bedCenter.Z + math.sin(angle) * radius
			local seg = createDecorPart({
				Name = "BoostRingSeg",
				Size = Vector3.new(0.45, 0.45, segLen),
				CFrame = CFrame.new(px, worldY, pz) * CFrame.Angles(0, -angle, 0),
				Color = Color3.fromRGB(255, 215, 70),
				Material = Enum.Material.Neon,
				Transparency = 0.08,
				Parent = ringsFolder,
			})
			table.insert(segs, seg)
		end

		table.insert(boostRings, {
			Segments = segs,
			WorldY = worldY,
			Triggered = false,
		})
	end

	local function ensureCollectiblesUpTo(targetMeters: number): ()
		local limit = math.min(targetMeters, BounceConfig.MAX_HEIGHT_METERS)
		while highestCoinMeters < limit and #skyCoins < 160 do
			local step = math.max(5, highestCoinMeters * 0.15)
			highestCoinMeters += step
			spawnCoinAtMeters(highestCoinMeters)
		end
		while highestRingMeters < limit and #boostRings < 45 do
			local step = math.max(20, highestRingMeters * 0.44)
			highestRingMeters += step
			spawnBoostRingAtMeters(highestRingMeters)
		end
	end

	-- 👾 SKY BOSS PIÑATAS (Golden Meteor / UFO Bosses hovering at milestone heights!)
	type SkyBossNode = {
		Altitude: number,
		WorldY: number,
		Body: Part,
		Ring: Part,
		Defeated: boolean,
	}
	local skyBosses: { SkyBossNode } = {}
	for _, bAlt in ipairs(BounceConfig.SKY_BOSS_ALTITUDES) do
		local wy = restY + BounceConfig.MetersToStuds(bAlt)
		local body = Instance.new("Part")
		body.Name = "SkyBossPinata_" .. tostring(bAlt)
		body.Shape = Enum.PartType.Ball
		body.Size = Vector3.new(9.2, 9.2, 9.2)
		body.CFrame = CFrame.new(bedCenter.X, wy, bedCenter.Z)
		body.Color = Color3.fromRGB(255, 206, 48)
		body.Material = Enum.Material.Neon
		body.Anchored = true
		body.CanCollide = false
		body.CastShadow = false
		body.Parent = folder

		local ring = Instance.new("Part")
		ring.Name = "SkyBossRing_" .. tostring(bAlt)
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.65, 14.5, 14.5)
		ring.CFrame = CFrame.new(bedCenter.X, wy, bedCenter.Z) * CFrame.Angles(math.rad(22), 0, math.rad(90))
		ring.Color = Color3.fromRGB(255, 78, 195)
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.25
		ring.Anchored = true
		ring.CanCollide = false
		ring.CastShadow = false
		ring.Parent = folder

		local spk = Instance.new("Sparkles")
		spk.SparkleColor = Color3.fromRGB(255, 232, 92)
		spk.Parent = body

		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(12, 0, 3.2, 0)
		bb.StudsOffset = Vector3.new(0, 7.2, 0)
		bb.MaxDistance = 260
		bb.LightInfluence = 0
		bb.Parent = body
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Color3.fromRGB(36, 16, 68)
		lbl.Font = Enum.Font.GothamBlack
		lbl.Text = string.format("👾 SKY BOSS %dm!\n💥 TABRAK = KOIN x5 & LUCK x2!", bAlt)
		lbl.TextColor3 = Color3.fromRGB(255, 224, 72)
		lbl.TextScaled = true
		lbl.Parent = bb
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0.25, 0)
		cr.Parent = lbl

		table.insert(skyBosses, {
			Altitude = bAlt,
			WorldY = wy,
			Body = body,
			Ring = ring,
			Defeated = false,
		})
	end

	local handle = {} :: SkyWorldHandle

	function handle:ResetRun()
		for _, sb in ipairs(skyBosses) do
			sb.Defeated = false
			sb.Body.Transparency = 0
			sb.Ring.Transparency = 0.25
		end
		for _, coin in ipairs(skyCoins) do
			coin.Part:Destroy()
		end
		table.clear(skyCoins)

		for _, ring in ipairs(boostRings) do
			for _, seg in ipairs(ring.Segments) do
				seg:Destroy()
			end
		end
		table.clear(boostRings)

		highestCoinMeters = 5
		highestRingMeters = 18
		lastPlayerWorldY = nil
		ensureCollectiblesUpTo(80)

		for _, gate in ipairs(milestoneGates) do
			gate.Cleared = false
			gate.Label.TextColor3 = Color3.fromRGB(125, 240, 255)
			for _, seg in ipairs(gate.Segments) do
				seg.Color = Color3.fromRGB(95, 225, 255)
				seg.Transparency = 0.1
			end
		end
	end

	function handle:MarkMilestoneCleared(meters: number)
		for _, gate in ipairs(milestoneGates) do
			if gate.Meters == meters and not gate.Cleared then
				gate.Cleared = true
				gate.Label.TextColor3 = Color3.fromRGB(110, 255, 160)
				for _, seg in ipairs(gate.Segments) do
					seg.Color = Color3.fromRGB(90, 255, 155)
					seg.Transparency = 0.04
				end
				break
			end
		end
	end

	function handle:CheckObstacleOpportunity(playerWorldY: number): (number?, string?)
		local now = os.clock()
		for idx, prop in ipairs(orbiting3DProps) do
			if (prop.CooldownUntil or 0) <= now and math.abs(prop.CenterY - playerWorldY) <= 32 then
				local lbl = prop.Label
				if not lbl then
					local nm = prop.Model.Name
					if string.find(nm, "Plane") then
						lbl = "✈️ PESAWAT"
					elseif string.find(nm, "UFO") then
						lbl = "🛸 UFO"
					elseif string.find(nm, "Satellite") then
						lbl = "🛰️ SATELIT"
					else
						lbl = "🎈 BALON UDARA"
					end
					prop.Label = lbl
				end
				return idx, lbl
			end
		end
		return nil, nil
	end

	function handle:ConsumeObstacleBounce(obstacleIdx: number)
		local prop = orbiting3DProps[obstacleIdx]
		if prop then
			prop.CooldownUntil = os.clock() + 3.5
		end
	end

	function handle:CheckSkyBossHit(playerWorldY: number): number?
		for _, sb in ipairs(skyBosses) do
			if not sb.Defeated and math.abs(sb.WorldY - playerWorldY) <= 14 then
				sb.Defeated = true
				sb.Body.Transparency = 1
				sb.Ring.Transparency = 1
				return sb.Altitude
			end
		end
		return nil
	end

	function handle:SetArenaCenter(newCenter: Vector3)
		local delta = Vector3.new(newCenter.X - bedCenter.X, 0, newCenter.Z - bedCenter.Z)
		if delta.Magnitude < 1 then
			return
		end
		bedCenter = newCenter
		for _, desc in ipairs(root:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.CFrame = desc.CFrame + delta
			end
		end
		for _, sb in ipairs(skyBosses) do
			sb.Body.CFrame = CFrame.new(newCenter.X, sb.WorldY, newCenter.Z)
			sb.Ring.CFrame = CFrame.new(newCenter.X, sb.WorldY, newCenter.Z) * CFrame.Angles(math.rad(22), 0, math.rad(90))
		end
	end

	function handle:Update(dt: number, playerWorldY: number, targetApexMeters: number): (number, number)
		ensureCollectiblesUpTo(targetApexMeters * 1.25 + 35)
		spinAngle += dt * 3.0

		for _, beacon in ipairs(beacons) do
			if math.abs(beacon.CenterY - playerWorldY) < 850 then
				beacon.Angle += beacon.AngularSpeed * dt
				local cx = bedCenter.X + math.cos(beacon.Angle) * beacon.OrbitRadius
				local cz = bedCenter.Z + math.sin(beacon.Angle) * beacon.OrbitRadius
				local pos = Vector3.new(cx, beacon.CenterY + math.sin(spinAngle + beacon.Angle) * 2.5, cz)
				beacon.Core.CFrame = CFrame.new(pos)
				beacon.Ring.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(22), spinAngle, math.rad(90))
			end
		end

		for _, prop in ipairs(orbiting3DProps) do
			if math.abs(prop.CenterY - playerWorldY) < 900 then
				prop.Angle += prop.AngularSpeed * dt
				local cx = bedCenter.X + math.cos(prop.Angle) * prop.OrbitRadius
				local cz = bedCenter.Z + math.sin(prop.Angle) * prop.OrbitRadius
				local cy = prop.CenterY + math.sin(spinAngle * 0.7 + prop.Angle) * prop.BobAmp
				local pos = Vector3.new(cx, cy, cz)
				if prop.FaceTangent then
					local dir = if prop.AngularSpeed >= 0 then 1 else -1
					local nextPos = Vector3.new(
						bedCenter.X + math.cos(prop.Angle + 0.05 * dir) * prop.OrbitRadius,
						cy,
						bedCenter.Z + math.sin(prop.Angle + 0.05 * dir) * prop.OrbitRadius
					)
					prop.Model:PivotTo(CFrame.lookAt(pos, nextPos))
				else
					prop.Model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, prop.Angle, 0))
				end
				if prop.SpinnerPart then
					prop.SpinnerPart.CFrame = prop.SpinnerPart.CFrame * CFrame.Angles(0, 0, dt * 18)
				end
			end
		end

		-- Animate Cross-Flying Background Traffic (Birds, Commercial Jets, Blimp, Comets, ISS) right across -Z!
		for _, fb in ipairs(flyByProps) do
			if math.abs(fb.CenterY - playerWorldY) < 1100 then
				fb.OffsetX += fb.SpeedX * dt
				if fb.OffsetX > fb.SpanX then
					fb.OffsetX = -fb.SpanX
				elseif fb.OffsetX < -fb.SpanX then
					fb.OffsetX = fb.SpanX
				end
				local fy = fb.CenterY + math.sin(spinAngle * 0.8 + fb.Phase) * fb.BobAmp
				fb.Model:PivotTo(CFrame.new(bedCenter.X + fb.OffsetX, fy, bedCenter.Z - fb.DepthZ) * CFrame.Angles(0, 0, fb.TiltZ))
			end
		end

		-- Gently undulate Stratosphere Aurora Ribbons!
		for _, ar in ipairs(auroraRibbons) do
			if math.abs(ar.BaseCF.Position.Y - playerWorldY) < 1100 then
				local sway = math.sin(spinAngle * 0.55 + ar.Phase) * 6.5
				ar.Part.CFrame = ar.BaseCF * CFrame.new(sway, math.cos(spinAngle * 0.4 + ar.Phase) * 2.5, 0)
			end
		end

		local prevY = lastPlayerWorldY or playerWorldY
		lastPlayerWorldY = playerWorldY
		local sweepMin = math.min(prevY, playerWorldY) - 12
		local sweepMax = math.max(prevY, playerWorldY) + 12

		local collectedValue = 0
		for _, coin in ipairs(skyCoins) do
			if not coin.Collected then
				if coin.WorldY >= sweepMin and coin.WorldY <= sweepMax then
					coin.Collected = true
					collectedValue += coin.Value
					TweenService:Create(
						coin.Part,
						TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In),
						{ Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }
					):Play()
				elseif math.abs(coin.WorldY - playerWorldY) < 420 then
					local pulse = 2.0 + math.sin(spinAngle * 2 + coin.WorldY * 0.05) * 0.35
					coin.Part.Size = Vector3.new(pulse, pulse, pulse)
				end
			end
		end

		local boostRingHits = 0
		for _, ring in ipairs(boostRings) do
			if not ring.Triggered and ring.WorldY >= sweepMin and ring.WorldY <= sweepMax then
				ring.Triggered = true
				boostRingHits += 1
				for _, seg in ipairs(ring.Segments) do
					seg.Color = Color3.fromRGB(115, 255, 165)
					TweenService:Create(
						seg,
						TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ Transparency = 1, Size = seg.Size * 2.1 }
					):Play()
				end
			end
		end

		return collectedValue, boostRingHits
	end

	handle:ResetRun()
	return handle
end

return SkyWorld
