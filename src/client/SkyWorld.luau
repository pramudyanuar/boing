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
	local studsPerMeter = BounceConfig.STUDS_PER_METER

	-- =========================================================================
	-- 1. HOLOGRAPHIC MILESTONE GATES (Sleek Bloom-lit neon portals!)
	-- =========================================================================
	local milestoneGates: { MilestoneGate } = {}
	for _, meters in ipairs(BounceConfig.MILESTONES) do
		local worldY = restY + meters * studsPerMeter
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
	-- 1B. BLENDER 3D ENVIRONMENT & BACKGROUND AUTO HOT-SWAP (ReplicatedStorage/EnvModels)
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
	local orbiting3DProps: { Orbiting3DProp } = {}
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
			clone:ScaleTo(scaleFactor)
			for _, desc in ipairs(clone:GetDescendants()) do
				if desc:IsA("SpecialMesh") then
					desc.Scale = desc.Scale * scaleFactor
				end
			end
		end
		clone:PivotTo(targetCF)
		clone.Parent = propsFolder
		return clone
	end

	local hasCustomIslands = envModelsFolder ~= nil and envModelsFolder:FindFirstChild("Env_FloatingIsland") ~= nil

	if envModelsFolder then
		-- 0m-16m: Cozy Cutaway Bedroom sitting cleanly on Baseplate top (Y = -2.0), open front already faces +Z camera!
		cloneEnvModel("Env_BedroomStarter", CFrame.new(bedCenter.X, -2.0, bedCenter.Z), 1.15)

		-- Park Background: 3-Story Stylized Brick Townhouses & Organic Cartoon Trees (front doors face +Z!)
		cloneEnvModel("Env_Townhouse", CFrame.new(bedCenter.X - 38, -2.0, bedCenter.Z - 54) * CFrame.Angles(0, math.rad(16), 0), 1.35)
		cloneEnvModel("Env_Townhouse", CFrame.new(bedCenter.X + 38, -2.0, bedCenter.Z - 56) * CFrame.Angles(0, math.rad(-16), 0), 1.35)
		for i = 1, 10 do
			local ang = math.rad(18 + (i - 1) * 36)
			local dist = rng:NextNumber(32, 52)
			local tx = bedCenter.X + math.cos(ang) * dist
			local tz = bedCenter.Z + math.sin(ang) * dist
			if tz < 16 or math.abs(tx) > 26 then
				cloneEnvModel("Env_OrganicTree", CFrame.new(tx, -2.0, tz) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), rng:NextNumber(1.15, 1.75))
			end
		end

		-- 25m-1,500m: Chunky 3D Fluffy Clouds!
		for i = 1, 18 do
			local meters = 25 + i * 68
			local ang = i * 1.9
			local dist = rng:NextNumber(24, 58)
			local cy = restY + meters * studsPerMeter
			cloneEnvModel(
				"Env_CloudFluffy",
				CFrame.new(bedCenter.X + math.cos(ang) * dist, cy, bedCenter.Z + math.sin(ang) * dist) * CFrame.Angles(0, ang, 0),
				rng:NextNumber(1.4, 2.8)
			)
		end

		-- 45m-900m: Colorful Floating Hot Air Balloons!
		for i, meters in ipairs({ 45, 130, 260, 440, 680, 900 }) do
			local ang = i * 1.35
			local dist = rng:NextNumber(26, 46)
			local cy = restY + meters * studsPerMeter
			local m = cloneEnvModel("Env_HotAirBalloon", CFrame.new(bedCenter.X + math.cos(ang) * dist, cy, bedCenter.Z + math.sin(ang) * dist), rng:NextNumber(1.1, 1.5))
			if m then
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.08 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 3.5,
					FaceTangent = false,
					SpinnerPart = nil,
				})
			end
		end

		-- 350m-8,500m: Orbiting Cartoon Mini Planes (with spinning propellers!)
		for i, meters in ipairs({ 350, 900, 1800, 3200, 5600, 8200 }) do
			local ang = i * 1.7
			local dist = rng:NextNumber(30, 48)
			local cy = restY + meters * studsPerMeter
			local m = cloneEnvModel("Env_MiniPlane", CFrame.new(bedCenter.X + dist, cy, bedCenter.Z), 1.45)
			if m then
				local prop = m:FindFirstChild("Env_MiniPlane_Prop", true)
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.55 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 1.8,
					FaceTangent = true,
					SpinnerPart = if prop and prop:IsA("BasePart") then prop else nil,
				})
			end
		end

		-- 2,500m-14,000m: Orbiting Gold Weather Satellites!
		for i, meters in ipairs({ 2600, 4800, 7500, 11500 }) do
			local ang = i * 2.1
			local dist = rng:NextNumber(28, 44)
			local cy = restY + meters * studsPerMeter
			local m = cloneEnvModel("Env_Satellite", CFrame.new(bedCenter.X + dist, cy, bedCenter.Z), 1.6)
			if m then
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.35 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 2.0,
					FaceTangent = true,
					SpinnerPart = nil,
				})
			end
		end

		-- 10,000m-42,000m: Orbiting Cartoon UFOs & Space Asteroids!
		for i, meters in ipairs({ 10500, 18000, 28000, 39000 }) do
			local ang = i * 1.6
			local dist = rng:NextNumber(26, 42)
			local cy = restY + meters * studsPerMeter
			local m = cloneEnvModel("Env_UFO", CFrame.new(bedCenter.X + dist, cy, bedCenter.Z), 1.8)
			if m then
				table.insert(orbiting3DProps, {
					Model = m,
					CenterY = cy,
					OrbitRadius = dist,
					Angle = ang,
					AngularSpeed = 0.48 * (if i % 2 == 0 then 1 else -1),
					BobAmp = 3.0,
					FaceTangent = false,
					SpinnerPart = nil,
				})
			end
		end
		for i = 1, 14 do
			local meters = 10200 + i * 2700
			local ang = i * 2.3
			local dist = rng:NextNumber(24, 58)
			local cy = restY + meters * studsPerMeter
			cloneEnvModel(
				"Env_Asteroid",
				CFrame.new(bedCenter.X + math.cos(ang) * dist, cy, bedCenter.Z + math.sin(ang) * dist) * CFrame.Angles(ang, ang * 0.7, 0),
				rng:NextNumber(1.2, 2.6)
			)
		end

		-- 15,000m: Giant Glowing Crescent Moon Landmark!
		cloneEnvModel("Env_CrescentMoon", CFrame.new(bedCenter.X - 58, restY + 15000 * studsPerMeter, bedCenter.Z - 65) * CFrame.Angles(0, math.rad(25), 0), 3.4)

		-- 32,000m & 55,000m: Giant Stylized Ringed Planets!
		cloneEnvModel("Env_RingedPlanet", CFrame.new(bedCenter.X + 64, restY + 32000 * studsPerMeter, bedCenter.Z - 70), 3.2)
		cloneEnvModel("Env_RingedPlanet", CFrame.new(bedCenter.X - 68, restY + 55000 * studsPerMeter, bedCenter.Z - 75), 3.8)

		-- 50,000m: GIANT TRUE ENDING GALAXY PORTAL (player flies right through the center!)
		cloneEnvModel("Env_TrueEndingPortal", CFrame.new(bedCenter.X, restY + 50000 * studsPerMeter, bedCenter.Z), 1.35)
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
		local iy = restY + meters * studsPerMeter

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
		local cy = restY + meters * studsPerMeter
		local accent = beaconColors[((i - 1) % #beaconColors) + 1]

		local core = createDecorPart({
			Name = "OrbitCore",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4.2, 4.2, 4.2),
			CFrame = CFrame.new(0, cy, 0),
			Color = accent,
			Material = Enum.Material.Neon,
			Parent = propsFolder,
		})

		local ring = createDecorPart({
			Name = "OrbitHalo",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.45, 9.5, 9.5),
			CFrame = CFrame.new(0, cy, 0),
			Color = Color3.fromRGB(230, 242, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.35,
			Parent = propsFolder,
		})

		table.insert(beacons, {
			Core = core,
			Ring = ring,
			CenterY = cy,
			OrbitRadius = rng:NextNumber(32, 68),
			Angle = rng:NextNumber(0, math.pi * 2),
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
		CFrame = CFrame.new(bedCenter.X + 115, restY + 12000 * studsPerMeter, bedCenter.Z - 110),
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
			restY + meters * studsPerMeter,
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

	local function spawnCoinAtMeters(meters: number): ()
		local worldY = restY + meters * studsPerMeter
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
		local worldY = restY + meters * studsPerMeter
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

	local handle = {} :: SkyWorldHandle

	function handle:ResetRun()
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
			if math.abs(prop.CenterY - playerWorldY) < 1100 then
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

		local collectedValue = 0
		for _, coin in ipairs(skyCoins) do
			if not coin.Collected then
				local distY = math.abs(coin.WorldY - playerWorldY)
				if distY <= 12 then
					coin.Collected = true
					collectedValue += coin.Value
					TweenService:Create(
						coin.Part,
						TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In),
						{ Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }
					):Play()
				elseif distY < 450 then
					local pulse = 2.0 + math.sin(spinAngle * 2 + coin.WorldY * 0.05) * 0.35
					coin.Part.Size = Vector3.new(pulse, pulse, pulse)
				end
			end
		end

		local boostRingHits = 0
		for _, ring in ipairs(boostRings) do
			if not ring.Triggered and math.abs(ring.WorldY - playerWorldY) <= 10 then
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
