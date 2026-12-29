--!strict

local DataStoreService = game:GetService("DataStoreService")
local InsertService = game:GetService("InsertService")
local MarketplaceService = game:GetService("MarketplaceService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

pcall(function()
	PhysicsService:RegisterCollisionGroup("Players")
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
end)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))
local MeshManifest = require(ReplicatedStorage:WaitForChild("MeshManifest"))
local UploadedModels = require(ReplicatedStorage:WaitForChild("UploadedModels"))

local REMOTES_FOLDER_NAME = "BounceRemotes"
local BED_MODEL_NAME = "BounceBed"
local DATASTORE_NAME = "BOING_BounceToSpace_v2"

export type PlayerSaveData = {
	BestHeight: number,
	Coins: number,
	JumpSkill: number,
	Rebirths: number,
	OwnedBeds: { [string]: boolean },
	EquippedBed: string,
	OwnedShoes: { [string]: boolean },
	EquippedShoe: string,
	OwnedWings: { [string]: boolean },
	EquippedWing: string,
	OwnedPets: { [string]: number },
	PetEvolves: { [string]: number },
	EquippedPet: string,
	UnlockedEndings: { [string]: boolean },
	LoginStreak: number,
	DailyLoginClaimedDay: number,
	MissionResetDay: number,
	MissionProgress: { [string]: number },
	MissionClaimed: { [string]: boolean },
	TotalRuns: number,
	TotalPerfects: number,
	CareerClaimed: { [string]: boolean },
	HasDoubleCoins: boolean,
	HasVIP: boolean,
}

local playerProfiles: { [Player]: PlayerSaveData } = {}
local lastFinishTime: { [Player]: number } = {}
local activeAfkTrainer: { [Player]: string } = {}
local dataStore: DataStore? = nil
local dataStoreWarned = false

do
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		dataStore = store
	else
		warn("[BounceServer] DataStore unavailable (Studio API Services disabled?). Using session fallback.")
	end
end

local function getCurrentUtcDay(): number
	return math.floor(os.time() / 86400)
end

local function createDefaultProfile(): PlayerSaveData
	return {
		BestHeight = 0,
		Coins = 0,
		JumpSkill = 0,
		Rebirths = 0,
		OwnedBeds = {
			KasurKapuk = true,
		},
		EquippedBed = "KasurKapuk",
		OwnedShoes = {
			SandalJepit = true,
		},
		EquippedShoe = "SandalJepit",
		OwnedWings = {
			TanpaSayap = true,
		},
		EquippedWing = "TanpaSayap",
		OwnedPets = {},
		PetEvolves = {},
		EquippedPet = "",
		UnlockedEndings = {},
		LoginStreak = 0,
		DailyLoginClaimedDay = 0,
		MissionResetDay = getCurrentUtcDay(),
		MissionProgress = {},
		MissionClaimed = {},
		TotalRuns = 0,
		TotalPerfects = 0,
		CareerClaimed = {},
		HasDoubleCoins = false,
		HasVIP = false,
	}
end

local function ensureRemotes(): (
	RemoteEvent,
	RemoteEvent,
	RemoteEvent,
	RemoteEvent,
	RemoteEvent,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction,
	RemoteFunction
)
	-- Ensure folders for imported Blender 3D .FBX models exist in ReplicatedStorage
	local assetFolders: { [string]: Folder } = {}
	for _, folderName in ipairs({ "BedModels", "PropModels", "EnvModels" }) do
		local existingFolder = ReplicatedStorage:FindFirstChild(folderName)
		if existingFolder and existingFolder:IsA("Folder") then
			assetFolders[folderName] = existingFolder
		else
			local f = Instance.new("Folder")
			f.Name = folderName
			f.Parent = ReplicatedStorage
			assetFolders[folderName] = f
		end
	end

	-- Auto-sort any newly imported .FBX models dropped in Workspace into ReplicatedStorage folders!
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("Model") then
			local targetFolder: Folder? = nil
			if string.sub(child.Name, 1, 4) == "Bed_" then
				targetFolder = assetFolders["BedModels"]
			elseif string.sub(child.Name, 1, 5) == "Prop_" then
				targetFolder = assetFolders["PropModels"]
			elseif string.sub(child.Name, 1, 4) == "Env_" then
				targetFolder = assetFolders["EnvModels"]
			end
			if targetFolder then
				local old = targetFolder:FindFirstChild(child.Name)
				if old then
					old:Destroy()
				end
				child.Parent = targetFolder
			end
		end
	end

	-- Auto-populate all 21 Blender 3D models via local rbxasset://models/boing/*.mesh (ZERO manual import!)
	for modelName, submeshes in pairs(MeshManifest.MODELS) do
		local targetFolder: Folder? = nil
		if string.sub(modelName, 1, 4) == "Bed_" then
			targetFolder = assetFolders["BedModels"]
		elseif string.sub(modelName, 1, 5) == "Prop_" or string.sub(modelName, 1, 5) == "Shoe_" or string.sub(modelName, 1, 5) == "Wing_" then
			targetFolder = assetFolders["PropModels"]
		elseif string.sub(modelName, 1, 4) == "Env_" or string.sub(modelName, 1, 5) == "Shop_" then
			targetFolder = assetFolders["EnvModels"]
		end

		if targetFolder and not targetFolder:FindFirstChild(modelName) then
			-- 1) If published to Roblox Cloud via tools/upload_assets_opencloud.py, load real cloud MeshPart Model!
			local cloudAssetId = UploadedModels[modelName]
			if type(cloudAssetId) == "number" and cloudAssetId > 0 then
				local okLoad, container = pcall(function()
					return InsertService:LoadAsset(cloudAssetId)
				end)
				if okLoad and container then
					local loadedModel: Instance? = container:FindFirstChildWhichIsA("Model") or container:FindFirstChildWhichIsA("BasePart")
					if loadedModel then
						local wrap: Model
						if loadedModel:IsA("Model") then
							wrap = loadedModel
						else
							wrap = Instance.new("Model")
							loadedModel.Parent = wrap
						end
						wrap.Name = modelName
						for _, d in ipairs(wrap:GetDescendants()) do
							if d:IsA("BasePart") then
								d.Anchored = true
								d.CanCollide = false
								if string.find(d.Name, "_GlassSole", 1, true) then
									d.Material = Enum.Material.Glass
									d.Transparency = 0.52
									d.Color = Color3.fromRGB(77, 238, 255)
								elseif string.find(d.Name, "_Springs", 1, true) then
									d.Material = Enum.Material.Metal
								end
							end
						end
						wrap.Parent = targetFolder
						container:Destroy()
						continue
					end
					container:Destroy()
				end
			end

			-- 2) Local Studio fallback via MeshManifest (zero manual import!)
			local model = Instance.new("Model")
			model.Name = modelName
			local firstPart: Part? = nil

			for _, sm in ipairs(submeshes) do
				local part = Instance.new("Part")
				part.Name = sm.Name
				part.Size = sm.Size
				part.CFrame = CFrame.new(sm.Center)
				part.Color = Color3.fromRGB(255, 255, 255)
				part.Material = Enum.Material.SmoothPlastic
				if string.find(sm.Name, "_GlassSole", 1, true) then
					part.Material = Enum.Material.Glass
					part.Transparency = 0.52
					part.Color = Color3.fromRGB(77, 238, 255)
				elseif string.find(sm.Name, "_Springs", 1, true) then
					part.Material = Enum.Material.Metal
				end
				part.Anchored = true
				part.CanCollide = false
				part.TopSurface = Enum.SurfaceType.Smooth
				part.BottomSurface = Enum.SurfaceType.Smooth

				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.FileMesh
				mesh.MeshId = sm.MeshId
				mesh.TextureId = sm.TextureId
				mesh.Scale = Vector3.new(1, 1, 1)
				mesh.Parent = part

				part.Parent = model
				if not firstPart then
					firstPart = part
				end
			end

			model.WorldPivot = CFrame.new(0, 0, 0)
			model.Parent = targetFolder
		end
	end

	local existing = ReplicatedStorage:FindFirstChild(REMOTES_FOLDER_NAME)
	local folder: Folder
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = REMOTES_FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	local function getOrCreateEvent(name: string): RemoteEvent
		local found = folder:FindFirstChild(name)
		if found and found:IsA("RemoteEvent") then
			return found
		end
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end

	local function getOrCreateFunction(name: string): RemoteFunction
		local found = folder:FindFirstChild(name)
		if found and found:IsA("RemoteFunction") then
			return found
		end
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
		return remote
	end

	return getOrCreateEvent("UpdateStats"),
		getOrCreateEvent("SetBouncing"),
		getOrCreateEvent("UnlockEnding"),
		getOrCreateEvent("AfkTrainEvent"),
		getOrCreateEvent("MonetizationEvent"),
		getOrCreateFunction("GetProfile"),
		getOrCreateFunction("FinishRun"),
		getOrCreateFunction("BuyOrEquipBed"),
		getOrCreateFunction("Rebirth"),
		getOrCreateFunction("AdminAction"),
		getOrCreateFunction("ClaimDailyLogin"),
		getOrCreateFunction("ClaimDailyMission"),
		getOrCreateFunction("RequestMonetization"),
		getOrCreateFunction("HatchEgg"),
		getOrCreateFunction("EquipPet"),
		getOrCreateFunction("EvolvePet")
end

local function ensureBaseplate(): ()
	-- Enable native Roblox Volumetric 3D Clouds in Workspace.Terrain!
	local terrain = Workspace.Terrain
	if terrain and not terrain:FindFirstChildOfClass("Clouds") then
		local clouds = Instance.new("Clouds")
		clouds.Cover = 0.62
		clouds.Density = 0.7
		clouds.Color = Color3.fromRGB(245, 250, 255)
		clouds.Parent = terrain
	end

	if Workspace:FindFirstChild("Baseplate") then
		return
	end

	-- Rich cartoon grass meadow floor (zero white glare!)
	local baseplate = Instance.new("Part")
	baseplate.Name = "Baseplate"
	baseplate.Size = Vector3.new(2048, 4, 2048)
	baseplate.Position = Vector3.new(0, -4, 0)
	baseplate.Anchored = true
	baseplate.Material = Enum.Material.Grass
	baseplate.Color = Color3.fromRGB(82, 162, 86)
	baseplate.TopSurface = Enum.SurfaceType.Smooth
	baseplate.BottomSurface = Enum.SurfaceType.Smooth
	baseplate.Parent = Workspace
end

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	CanCollide: boolean?,
	Parent: Instance,
}): Part
	local part = Instance.new("Part")
	part.Name = props.Name
	part.Size = props.Size
	part.CFrame = props.CFrame
	part.Color = props.Color
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = props.Parent
	return part
end

local function ensureBounceBed(): Model
	local existing = Workspace:FindFirstChild(BED_MODEL_NAME)
	if existing and existing:IsA("Model") then
		if not existing.PrimaryPart then
			local mattress = existing:FindFirstChild("Mattress")
			if mattress and mattress:IsA("BasePart") then
				existing.PrimaryPart = mattress
			else
				local firstPart = existing:FindFirstChildWhichIsA("BasePart")
				if firstPart then
					existing.PrimaryPart = firstPart
				end
			end
		end
		return existing
	elseif existing and existing:IsA("BasePart") then
		local wrapper = Instance.new("Model")
		wrapper.Name = BED_MODEL_NAME
		wrapper.Parent = Workspace
		existing.Name = "Mattress"
		existing.Anchored = true
		existing.Parent = wrapper
		wrapper.PrimaryPart = existing
		return wrapper
	end

	local bedModel = Instance.new("Model")
	bedModel.Name = BED_MODEL_NAME

	local center = BounceConfig.BED_CENTER
	local mSize = BounceConfig.MATTRESS_SIZE
	local baseH = BounceConfig.BED_BASE_HEIGHT

	local woodColor = Color3.fromRGB(115, 74, 48)
	local frameY = center.Y + baseH * 0.5

	makePart({
		Name = "BedFrame",
		Size = Vector3.new(mSize.X + 1.2, baseH, mSize.Z + 1.2),
		CFrame = CFrame.new(center.X, frameY, center.Z),
		Color = woodColor,
		Material = Enum.Material.Wood,
		Parent = bedModel,
	})

	makePart({
		Name = "Headboard",
		Size = Vector3.new(mSize.X + 1.6, 5.5, 1.0),
		CFrame = CFrame.new(center.X, center.Y + 2.75, center.Z - (mSize.Z * 0.5 + 0.8)),
		Color = Color3.fromRGB(95, 58, 36),
		Material = Enum.Material.Wood,
		Parent = bedModel,
	})

	makePart({
		Name = "Footboard",
		Size = Vector3.new(mSize.X + 1.4, 2.8, 0.8),
		CFrame = CFrame.new(center.X, center.Y + 1.4, center.Z + (mSize.Z * 0.5 + 0.7)),
		Color = Color3.fromRGB(95, 58, 36),
		Material = Enum.Material.Wood,
		Parent = bedModel,
	})

	local mattressY = center.Y + baseH + mSize.Y * 0.5
	local mattress = makePart({
		Name = "Mattress",
		Size = mSize,
		CFrame = CFrame.new(center.X, mattressY, center.Z),
		Color = Color3.fromRGB(255, 245, 228),
		Material = Enum.Material.SmoothPlastic,
		Parent = bedModel,
	})

	-- Custom Glossy Cartoon Mattress Top Decal (swaps dynamically for all 6 Bed Tiers!)
	local topDecal = Instance.new("Decal")
	topDecal.Name = "MattressTopDecal"
	topDecal.Face = Enum.NormalId.Top
	topDecal.Texture = "rbxasset://textures/boing/mattress_kapuk.png"
	topDecal.Parent = mattress

	-- Sleek glowing neon accent rim around the mattress instead of a flat slab covering the texture
	local pad = makePart({
		Name = "BouncePad",
		Size = Vector3.new(mSize.X + 0.3, 0.35, mSize.Z + 0.3),
		CFrame = CFrame.new(center.X, mattressY - mSize.Y * 0.35, center.Z),
		Color = Color3.fromRGB(77, 166, 255),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = bedModel,
	})

	-- 4 Chunky Corner Bed Posts with Golden Finial Spheres!
	for _, cornerOff in ipairs({
		Vector3.new(-(mSize.X * 0.5 + 0.5), 0, -(mSize.Z * 0.5 + 0.5)),
		Vector3.new((mSize.X * 0.5 + 0.5), 0, -(mSize.Z * 0.5 + 0.5)),
		Vector3.new(-(mSize.X * 0.5 + 0.5), 0, (mSize.Z * 0.5 + 0.5)),
		Vector3.new((mSize.X * 0.5 + 0.5), 0, (mSize.Z * 0.5 + 0.5)),
	}) do
		local isHead = cornerOff.Z < 0
		local postH = if isHead then 6.2 else 3.8
		local post = Instance.new("Part")
		post.Name = "BedPost"
		post.Shape = Enum.PartType.Cylinder
		post.Size = Vector3.new(postH, 1.1, 1.1)
		post.CFrame = CFrame.new(center.X + cornerOff.X, center.Y + postH * 0.5, center.Z + cornerOff.Z)
			* CFrame.Angles(0, 0, math.rad(90))
		post.Color = Color3.fromRGB(168, 112, 68)
		post.Material = Enum.Material.Wood
		post.Anchored = true
		post.Parent = bedModel

		local finial = Instance.new("Part")
		finial.Name = "PostFinial"
		finial.Shape = Enum.PartType.Ball
		finial.Size = Vector3.new(1.5, 1.5, 1.5)
		finial.CFrame = CFrame.new(center.X + cornerOff.X, center.Y + postH + 0.4, center.Z + cornerOff.Z)
		finial.Color = Color3.fromRGB(255, 184, 48)
		finial.Material = Enum.Material.Metal
		finial.Anchored = true
		finial.CanCollide = false
		finial.Parent = bedModel
	end

	-- Puffy Rounded Bolster Pillows at headboard
	for _, xOffset in ipairs({ -2.8, 2.8 }) do
		local pillow = Instance.new("Part")
		pillow.Name = "Pillow"
		pillow.Shape = Enum.PartType.Cylinder
		pillow.Size = Vector3.new(4.2, 1.6, 1.6)
		pillow.CFrame = CFrame.new(center.X + xOffset, mattressY + mSize.Y * 0.5 + 0.65, center.Z - mSize.Z * 0.5 + 1.6)
		pillow.Color = Color3.fromRGB(255, 250, 240)
		pillow.Material = Enum.Material.SmoothPlastic
		pillow.Anchored = true
		pillow.CanCollide = false
		pillow.Parent = bedModel
	end

	local burstAttachment = Instance.new("Attachment")
	burstAttachment.Name = "BurstAttachment"
	burstAttachment.Position = Vector3.new(0, 0.5, 0)
	burstAttachment.Parent = pad

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "PerfectSparkles"
	sparkles.Enabled = false
	sparkles.Rate = 0
	sparkles.Lifetime = NumberRange.new(0.45, 0.9)
	sparkles.Speed = NumberRange.new(14, 28)
	sparkles.SpreadAngle = Vector2.new(70, 70)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 255, 160)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(95, 235, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 235, 110)),
	})
	sparkles.LightEmission = 0.8
	sparkles.Parent = burstAttachment

	bedModel.PrimaryPart = mattress
	bedModel.Parent = Workspace

	-- Put the 3D Lobby Valley 990 studs away from the Bounce Arena so they can NEVER see each other or walk across!
	local lobbyCenter = Vector3.new(center.X + 700, 0, center.Z + 700)

	if not Workspace:FindFirstChildOfClass("SpawnLocation") then
		local spawnLoc = Instance.new("SpawnLocation")
		spawnLoc.Name = "LobbySpawn"
		spawnLoc.Size = Vector3.new(10, 1, 10)
		spawnLoc.Position = Vector3.new(lobbyCenter.X, 0.4, lobbyCenter.Z + 10)
		spawnLoc.Anchored = true
		spawnLoc.Transparency = 0.65
		spawnLoc.Color = Color3.fromRGB(77, 166, 255)
		spawnLoc.CanCollide = true
		spawnLoc.Neutral = true
		spawnLoc.Parent = Workspace
	end

	-- Sleek Modern Floating Sky-Arena Launchpad (Zero ugly boxy houses/ball trees!)
	if not Workspace:FindFirstChild("LaunchpadWorld") then
		local env = Instance.new("Folder")
		env.Name = "LaunchpadWorld"
		env.Parent = Workspace

		-- Clean stone curb framing the circular patio (no bright blue puddle Z-fighting!)
		local lowerTier = Instance.new("Part")
		lowerTier.Name = "ArenaLowerTier"
		lowerTier.Shape = Enum.PartType.Cylinder
		lowerTier.Size = Vector3.new(2.0, 55, 55)
		lowerTier.CFrame = CFrame.new(center.X, -1.3, center.Z) * CFrame.Angles(0, 0, math.rad(90))
		lowerTier.Color = Color3.fromRGB(92, 98, 112)
		lowerTier.Material = Enum.Material.Slate
		lowerTier.Anchored = true
		lowerTier.Parent = env

		local upperTier = Instance.new("Part")
		upperTier.Name = "ArenaUpperTier"
		upperTier.Shape = Enum.PartType.Cylinder
		upperTier.Size = Vector3.new(0.8, 52, 52)
		upperTier.CFrame = CFrame.new(center.X, 0.0, center.Z) * CFrame.Angles(0, 0, math.rad(90))
		upperTier.Color = Color3.fromRGB(182, 168, 148) -- Warm patio stone (zero white glare!)
		upperTier.Material = Enum.Material.Cobblestone
		upperTier.Anchored = true
		upperTier.Parent = env

		local innerDeck = Instance.new("Part")
		innerDeck.Name = "ArenaInnerDeck"
		innerDeck.Shape = Enum.PartType.Cylinder
		innerDeck.Size = Vector3.new(0.3, 34, 34)
		innerDeck.CFrame = CFrame.new(center.X, 0.35, center.Z) * CFrame.Angles(0, 0, math.rad(90))
		innerDeck.Color = Color3.fromRGB(196, 142, 92)
		innerDeck.Material = Enum.Material.WoodPlanks
		innerDeck.Anchored = true
		innerDeck.Parent = env

		-- Subtle Warm Gold Trim Rim around the circular arena (SmoothPlastic so zero bloom blowout)
		local neonRim = Instance.new("Part")
		neonRim.Name = "ArenaNeonRim"
		neonRim.Shape = Enum.PartType.Cylinder
		neonRim.Size = Vector3.new(0.35, 53.2, 53.2)
		neonRim.CFrame = CFrame.new(center.X, -0.05, center.Z) * CFrame.Angles(0, 0, math.rad(90))
		neonRim.Color = Color3.fromRGB(235, 175, 52)
		neonRim.Material = Enum.Material.SmoothPlastic
		neonRim.Anchored = true
		neonRim.CanCollide = false
		neonRim.Parent = env

		-- 8 Sleek Perimeter Pillars with Subtle Cozy Accent Lighting (No glitchy GlassRails!)
		local pillarRadius = 25.2
		for i = 1, 8 do
			local angle = (i - 1) * (math.pi * 2 / 8)
			local px = center.X + math.cos(angle) * pillarRadius
			local pz = center.Z + math.sin(angle) * pillarRadius

			makePart({
				Name = "ArenaPillar",
				Size = Vector3.new(1.1, 5.2, 1.1),
				CFrame = CFrame.new(px, 2.7, pz) * CFrame.Angles(0, -angle, 0),
				Color = Color3.fromRGB(46, 54, 72),
				Material = Enum.Material.Metal,
				Parent = env,
			})

			local cap = makePart({
				Name = "PillarGlowCap",
				Size = Vector3.new(1.25, 0.45, 1.25),
				CFrame = CFrame.new(px, 5.55, pz) * CFrame.Angles(0, -angle, 0),
				Color = Color3.fromRGB(95, 205, 245),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = env,
			})

			if i % 2 == 0 then
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(160, 225, 255)
				light.Brightness = 0.4
				light.Range = 14
				light.Shadows = false
				light.Parent = cap
			end
		end

		-- Sleek Holographic Altitude Beacon Pillar beside the Arena (10m -> 150m)
		local tx, tz = center.X + 26, center.Z - 16
		local towerHeight = 150 * BounceConfig.STUDS_PER_METER
		local beam = makePart({
			Name = "AltitudeLaserBeam",
			Size = Vector3.new(0.9, towerHeight, 0.9),
			CFrame = CFrame.new(tx, towerHeight * 0.5, tz),
			Color = Color3.fromRGB(90, 225, 255),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = env,
		})
		beam.Transparency = 0.45

		for _, markMeters in ipairs({ 10, 25, 50, 100, 150 }) do
			local markY = 3.5 + markMeters * BounceConfig.STUDS_PER_METER
			local ring = makePart({
				Name = "RulerMark_" .. tostring(markMeters),
				Size = Vector3.new(5.5, 0.5, 5.5),
				CFrame = CFrame.new(tx, markY, tz),
				Color = Color3.fromRGB(115, 240, 255),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = env,
			})
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(90, 32)
			bb.MaxDistance = 320
			bb.Parent = ring
			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.Font = Enum.Font.GothamBlack
			lbl.Text = tostring(markMeters) .. "m"
			lbl.TextColor3 = Color3.fromRGB(150, 248, 255)
			lbl.TextSize = 20
			lbl.TextStrokeTransparency = 0.25
			lbl.Parent = bb
		end

		-- Breakable Bedroom Roof Panel at ~18m above the bed (20-40s GDD "Atap Kamar Jebol!" moment)
		local roofY = 3.5 + 18 * BounceConfig.STUDS_PER_METER
		local roof = makePart({
			Name = "BreakableRoof",
			Size = Vector3.new(26, 1.2, 26),
			CFrame = CFrame.new(center.X, roofY, center.Z),
			Color = Color3.fromRGB(235, 224, 206),
			Material = Enum.Material.WoodPlanks,
			CanCollide = false,
			Parent = env,
		})
		roof.Transparency = 0.25
		local roofBB = Instance.new("BillboardGui")
		roofBB.Size = UDim2.fromOffset(220, 38)
		roofBB.MaxDistance = 160
		roofBB.Parent = roof
		local roofLbl = Instance.new("TextLabel")
		roofLbl.BackgroundTransparency = 1
		roofLbl.Size = UDim2.fromScale(1, 1)
		roofLbl.Font = Enum.Font.GothamBlack
		roofLbl.Text = "💥 JEBOL ATAP KAMAR! (18m) 💥"
		roofLbl.TextColor3 = Color3.fromRGB(255, 220, 95)
		roofLbl.TextSize = 15
		roofLbl.TextStrokeTransparency = 0.2
		roofLbl.Parent = roofBB
	end

	-- Rich 3D Scarlet-Skips-style Park Terrain enclosing the ENTIRE Bounce Arena 360 degrees!
	local terrain = Workspace.Terrain
	if terrain then
		for i = 1, 14 do
			local ang = (i - 1) * (math.pi * 2 / 14)
			local hx = center.X + math.cos(ang) * 76
			local hz = center.Z + math.sin(ang) * 76
			terrain:FillBall(Vector3.new(hx, -8 + (i % 3) * 4, hz), 36 + (i % 2) * 8, Enum.Material.Grass)
		end
		-- Distant 3D mountain peaks behind the neighborhood
		terrain:FillBall(Vector3.new(-95, 18, -145), 68, Enum.Material.Rock)
		terrain:FillBall(Vector3.new(-95, 62, -145), 34, Enum.Material.Snow)
		terrain:FillBall(Vector3.new(105, 22, -155), 74, Enum.Material.Rock)
		terrain:FillBall(Vector3.new(105, 68, -155), 36, Enum.Material.Snow)
		-- Worn dirt patch right around the Bounce Arena
		terrain:FillCylinder(CFrame.new(center.X, -3.2, center.Z), 1.4, 34, Enum.Material.Ground)
		-- Carve clean Air above the entire 66x66 Bounce Arena so terrain grass NEVER pokes inside the fence!
		terrain:FillBlock(CFrame.new(center.X, 10, center.Z), Vector3.new(66, 24, 66), Enum.Material.Air)
	end

	-- Old blocky procedural trees/townhouse are skipped when Blender 3D EnvModels are loaded!
	if false and not Workspace:FindFirstChild("ParkEnvironment3D") then
		local park = Instance.new("Folder")
		park.Name = "ParkEnvironment3D"
		park.Parent = Workspace

		local function buildOrganicTree(pos: Vector3, scale: number): ()
			-- Slightly tilted trunk + 2 organic branches + multi-cluster leafy canopy
			local trunkH = 14 * scale
			makePart({
				Name = "TreeTrunk",
				Size = Vector3.new(2.2 * scale, trunkH, 2.2 * scale),
				CFrame = CFrame.new(pos.X, pos.Y + trunkH * 0.5, pos.Z) * CFrame.Angles(math.rad(3), 0, math.rad(-4)),
				Color = Color3.fromRGB(112, 78, 52),
				Material = Enum.Material.Wood,
				Parent = park,
			})
			for _, bOff in ipairs({
				{ Off = Vector3.new(-2.8 * scale, trunkH * 0.72, 0.5), Ang = Vector3.new(0, 0, math.rad(38)) },
				{ Off = Vector3.new(2.6 * scale, trunkH * 0.78, -0.5), Ang = Vector3.new(0, 0, math.rad(-34)) },
			}) do
				makePart({
					Name = "TreeBranch",
					Size = Vector3.new(1.1 * scale, 6.5 * scale, 1.1 * scale),
					CFrame = CFrame.new(pos + bOff.Off) * CFrame.Angles(bOff.Ang.X, bOff.Ang.Y, bOff.Ang.Z),
					Color = Color3.fromRGB(112, 78, 52),
					Material = Enum.Material.Wood,
					CanCollide = false,
					Parent = park,
				})
			end
			-- Layered multi-tone leafy foliage puffs
			local canopyOffsets = {
				{ Off = Vector3.new(0, trunkH + 2.5 * scale, 0), Sz = 12 * scale, Col = Color3.fromRGB(54, 148, 86) },
				{ Off = Vector3.new(-4.5 * scale, trunkH + 0.5 * scale, 1.5 * scale), Sz = 9.5 * scale, Col = Color3.fromRGB(64, 168, 96) },
				{ Off = Vector3.new(4.5 * scale, trunkH + 1.0 * scale, -1.2 * scale), Sz = 10 * scale, Col = Color3.fromRGB(48, 134, 92) },
				{ Off = Vector3.new(0, trunkH + 5.5 * scale, -1.0 * scale), Sz = 8.5 * scale, Col = Color3.fromRGB(78, 186, 108) },
			}
			for _, c in ipairs(canopyOffsets) do
				local puff = Instance.new("Part")
				puff.Name = "Foliage"
				puff.Shape = Enum.PartType.Ball
				puff.Size = Vector3.new(c.Sz, c.Sz * 0.82, c.Sz)
				puff.CFrame = CFrame.new(pos + c.Off)
				puff.Color = c.Col
				puff.Material = Enum.Material.Grass
				puff.Anchored = true
				puff.CanCollide = false
				puff.Parent = park
			end
		end

		-- Frame left & right sides of the camera cleanly (just like Scarlet Skips!)
		buildOrganicTree(Vector3.new(-28, -2, -26), 1.3)
		buildOrganicTree(Vector3.new(28, -2, -26), 1.35)
		buildOrganicTree(Vector3.new(-46, 2, -44), 1.5)
		buildOrganicTree(Vector3.new(46, 2, -44), 1.45)
		buildOrganicTree(Vector3.new(-16, 4, -56), 1.15)
		buildOrganicTree(Vector3.new(18, 4, -58), 1.2)

		-- Real 3D 3-Story Brick Townhouse sitting on the hill behind the trees!
		local housePos = Vector3.new(0, 14, -76)
		makePart({
			Name = "TownhouseMain",
			Size = Vector3.new(38, 34, 24),
			CFrame = CFrame.new(housePos),
			Color = Color3.fromRGB(165, 76, 62),
			Material = Enum.Material.Brick,
			Parent = park,
		})
		makePart({
			Name = "TownhouseRoofCornice",
			Size = Vector3.new(41, 3.2, 27),
			CFrame = CFrame.new(housePos.X, housePos.Y + 18.2, housePos.Z),
			Color = Color3.fromRGB(224, 212, 194),
			Material = Enum.Material.Concrete,
			Parent = park,
		})
		-- Glowing warm windows across 3 stories (great height scale!)
		for row = 0, 2 do
			for col = -2, 2 do
				local win = makePart({
					Name = "TownhouseWindow",
					Size = Vector3.new(4.2, 6.2, 0.5),
					CFrame = CFrame.new(housePos.X + col * 6.8, housePos.Y - 9 + row * 10, housePos.Z + 12.1),
					Color = Color3.fromRGB(255, 224, 132),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = park,
				})
				if row == 1 and col == 0 then
					local l = Instance.new("PointLight")
					l.Color = Color3.fromRGB(255, 215, 130)
					l.Brightness = 1.6
					l.Range = 36
					l.Parent = win
				end
			end
		end

		-- Cute little wildflower tufts & mossy rocks around the grass
		local rockRng = Random.new(99)
		for _ = 1, 24 do
			local ang = rockRng:NextNumber(0, math.pi * 2)
			local r = rockRng:NextNumber(32, 60)
			local fx = center.X + math.cos(ang) * r
			local fz = center.Z + math.sin(ang) * r
			if fz < 65 then
				makePart({
					Name = "Wildflower",
					Size = Vector3.new(0.8, 0.4, 0.8),
					CFrame = CFrame.new(fx, -1.6, fz),
					Color = if rockRng:NextNumber() > 0.5 then Color3.fromRGB(255, 245, 200) else Color3.fromRGB(255, 195, 95),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = park,
				})
			end
		end
	end

	-- =========================================================================
	-- 3D WALKABLE LOBBY: TOKO KASUR, TOKO SEPATU, TOKO SAYAP, REBIRTH & LEADERBOARD
	-- =========================================================================
	if not Workspace:FindFirstChild("LobbyWorld") then
		local lobby = Instance.new("Folder")
		lobby.Name = "LobbyWorld"
		lobby.Parent = Workspace

		local padsFolder = Instance.new("Folder")
		padsFolder.Name = "ShopPads"
		padsFolder.Parent = lobby

		local portalsFolder = Instance.new("Folder")
		portalsFolder.Name = "TeleportPortals"
		portalsFolder.Parent = lobby

		local displaysFolder = Instance.new("Folder")
		displaysFolder.Name = "ShopDisplays"
		displaysFolder.Parent = lobby

		-- Grand Spacious Layered Stone Lobby Plaza Deck (168 studs diameter — 2x+ room to breathe!)
		local plazaFloor = Instance.new("Part")
		plazaFloor.Name = "LobbyPlazaDeck"
		plazaFloor.Shape = Enum.PartType.Cylinder
		plazaFloor.Size = Vector3.new(1.4, 168, 168)
		plazaFloor.CFrame = CFrame.new(lobbyCenter.X, -1.5, lobbyCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		plazaFloor.Color = Color3.fromRGB(218, 208, 190)
		plazaFloor.Material = Enum.Material.Cobblestone
		plazaFloor.Anchored = true
		plazaFloor.Parent = lobby

		local plazaMidRing = Instance.new("Part")
		plazaMidRing.Name = "LobbyPlazaMidRing"
		plazaMidRing.Shape = Enum.PartType.Cylinder
		plazaMidRing.Size = Vector3.new(0.25, 114, 114)
		plazaMidRing.CFrame = CFrame.new(lobbyCenter.X, -0.78, lobbyCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		plazaMidRing.Color = Color3.fromRGB(234, 224, 205)
		plazaMidRing.Material = Enum.Material.Slate
		plazaMidRing.Anchored = true
		plazaMidRing.CanCollide = false
		plazaMidRing.Parent = lobby

		local plazaInnerRing = Instance.new("Part")
		plazaInnerRing.Name = "LobbyPlazaInnerRing"
		plazaInnerRing.Shape = Enum.PartType.Cylinder
		plazaInnerRing.Size = Vector3.new(0.32, 42, 42)
		plazaInnerRing.CFrame = CFrame.new(lobbyCenter.X, -0.76, lobbyCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		plazaInnerRing.Color = Color3.fromRGB(196, 148, 102)
		plazaInnerRing.Material = Enum.Material.Brick
		plazaInnerRing.Anchored = true
		plazaInnerRing.CanCollide = false
		plazaInnerRing.Parent = lobby

		local plazaRim = Instance.new("Part")
		plazaRim.Name = "LobbyPlazaRim"
		plazaRim.Shape = Enum.PartType.Cylinder
		plazaRim.Size = Vector3.new(1.7, 171, 171)
		plazaRim.CFrame = CFrame.new(lobbyCenter.X, -1.55, lobbyCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		plazaRim.Color = Color3.fromRGB(98, 104, 118)
		plazaRim.Material = Enum.Material.Slate
		plazaRim.Anchored = true
		plazaRim.CanCollide = true
		plazaRim.Parent = lobby

		-- =====================================================================
		-- CENTRAL PLAZA GARDEN ROUNDABOUT + DIRECTIONAL SIGNPOST + LANTERNS + BUNTING
		-- =====================================================================
		local centerpiece = Instance.new("Folder")
		centerpiece.Name = "PlazaCenterpiece"
		centerpiece.Parent = lobby

		local planterWall = Instance.new("Part")
		planterWall.Name = "CenterPlanter"
		planterWall.Shape = Enum.PartType.Cylinder
		planterWall.Size = Vector3.new(1.8, 11.5, 11.5)
		planterWall.CFrame = CFrame.new(lobbyCenter.X, 0.0, lobbyCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		planterWall.Color = Color3.fromRGB(228, 218, 200)
		planterWall.Material = Enum.Material.Cobblestone
		planterWall.Anchored = true
		planterWall.Parent = centerpiece

		local planterGrass = Instance.new("Part")
		planterGrass.Name = "CenterGrass"
		planterGrass.Shape = Enum.PartType.Cylinder
		planterGrass.Size = Vector3.new(0.6, 9.6, 9.6)
		planterGrass.CFrame = CFrame.new(lobbyCenter.X, 0.75, lobbyCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		planterGrass.Color = Color3.fromRGB(76, 168, 86)
		planterGrass.Material = Enum.Material.Grass
		planterGrass.Anchored = true
		planterGrass.Parent = centerpiece

		-- Colorful flowers & small shrubs around the central planter
		local flowerColors = {
			Color3.fromRGB(255, 105, 120),
			Color3.fromRGB(255, 210, 72),
			Color3.fromRGB(110, 200, 255),
			Color3.fromRGB(215, 130, 255),
		}
		for f = 1, 10 do
			local ang = (f - 1) * (math.pi * 2 / 10)
			local fx = lobbyCenter.X + math.cos(ang) * 3.4
			local fz = lobbyCenter.Z + math.sin(ang) * 3.4
			local shrub = Instance.new("Part")
			shrub.Name = "CenterShrub"
			shrub.Shape = Enum.PartType.Ball
			shrub.Size = Vector3.new(1.8, 1.4, 1.8)
			shrub.CFrame = CFrame.new(fx, 1.25, fz)
			shrub.Color = Color3.fromRGB(64, 154, 78)
			shrub.Material = Enum.Material.Grass
			shrub.Anchored = true
			shrub.CanCollide = false
			shrub.Parent = centerpiece

			local bloomPart = Instance.new("Part")
			bloomPart.Name = "CenterFlower"
			bloomPart.Shape = Enum.PartType.Ball
			bloomPart.Size = Vector3.new(0.65, 0.65, 0.65)
			bloomPart.CFrame = CFrame.new(fx, 1.95, fz)
			bloomPart.Color = flowerColors[(f % #flowerColors) + 1]
			bloomPart.Material = Enum.Material.SmoothPlastic
			bloomPart.Anchored = true
			bloomPart.CanCollide = false
			bloomPart.Parent = centerpiece
		end

		-- Wooden Village Directional Signpost in center (tall so bunting arches cleanly overhead!)
		local signPostPole = Instance.new("Part")
		signPostPole.Name = "CenterSignPole"
		signPostPole.Shape = Enum.PartType.Cylinder
		signPostPole.Size = Vector3.new(14.0, 1.0, 1.0)
		signPostPole.CFrame = CFrame.new(lobbyCenter.X, 7.2, lobbyCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		signPostPole.Color = Color3.fromRGB(132, 86, 52)
		signPostPole.Material = Enum.Material.Wood
		signPostPole.Anchored = true
		signPostPole.Parent = centerpiece

		local topLantern = Instance.new("Part")
		topLantern.Name = "CenterLantern"
		topLantern.Shape = Enum.PartType.Ball
		topLantern.Size = Vector3.new(1.8, 1.8, 1.8)
		topLantern.CFrame = CFrame.new(lobbyCenter.X, 14.8, lobbyCenter.Z)
		topLantern.Color = Color3.fromRGB(255, 224, 138)
		topLantern.Material = Enum.Material.Neon
		topLantern.Anchored = true
		topLantern.CanCollide = false
		topLantern.Parent = centerpiece
		local topLight = Instance.new("PointLight")
		topLight.Color = Color3.fromRGB(255, 224, 150)
		topLight.Brightness = 1.35
		topLight.Range = 36
		topLight.Parent = topLantern

		local signArrows = {
			{ Y = 10.0, Yaw = 0, Text = "🚀 ARENA LONCAT", Col = Color3.fromRGB(56, 205, 110) },
			{ Y = 8.4, Yaw = 90, Text = "🛏️ TOKO KASUR", Col = Color3.fromRGB(255, 178, 48) },
			{ Y = 6.8, Yaw = -90, Text = "👟 SEPATU & GYM", Col = Color3.fromRGB(77, 166, 255) },
		}
		for _, arr in ipairs(signArrows) do
			-- Offset cleanly to the side (+3.25) so the wooden pole NEVER cuts through the text!
			local board = makePart({
				Name = "DirBoard",
				Size = Vector3.new(5.8, 1.2, 0.35),
				CFrame = CFrame.new(lobbyCenter.X, arr.Y, lobbyCenter.Z) * CFrame.Angles(0, math.rad(arr.Yaw), 0) * CFrame.new(3.25, 0, 0),
				Color = Color3.fromRGB(156, 106, 66),
				Material = Enum.Material.WoodPlanks,
				CanCollide = false,
				Parent = centerpiece,
			})
			for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
				local sg = Instance.new("SurfaceGui")
				sg.Face = face
				sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				sg.PixelsPerStud = 36
				sg.LightInfluence = 0
				sg.Parent = board
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1)
				tl.BackgroundTransparency = 1
				tl.Font = Enum.Font.GothamBlack
				tl.Text = arr.Text
				tl.TextColor3 = Color3.fromRGB(255, 248, 232)
				tl.TextStrokeColor3 = Color3.fromRGB(24, 20, 48)
				tl.TextStrokeTransparency = 0.2
				tl.TextScaled = true
				tl.Parent = sg
			end
		end

		-- 6 Vintage Park Lanterns + Overhead Festive Bunting Flag Garlands!
		local lanternPositions: { Vector3 } = {}
		local buntingColors = {
			Color3.fromRGB(255, 87, 87),
			Color3.fromRGB(255, 198, 52),
			Color3.fromRGB(77, 176, 255),
			Color3.fromRGB(68, 224, 128),
			Color3.fromRGB(178, 108, 255),
		}
		for i = 1, 6 do
			local ang = math.rad(25 + (i - 1) * 60)
			local lx = lobbyCenter.X + math.cos(ang) * 34
			local lz = lobbyCenter.Z + math.sin(ang) * 34
			local topPos = Vector3.new(lx, 13.8, lz)
			table.insert(lanternPositions, topPos)

			-- Tall Iron Lamp Post
			local pole = Instance.new("Part")
			pole.Name = "ParkLanternPole"
			pole.Shape = Enum.PartType.Cylinder
			pole.Size = Vector3.new(14.0, 0.65, 0.65)
			pole.CFrame = CFrame.new(lx, 6.4, lz) * CFrame.Angles(0, 0, math.rad(90))
			pole.Color = Color3.fromRGB(48, 52, 68)
			pole.Material = Enum.Material.Metal
			pole.Anchored = true
			pole.Parent = centerpiece

			makePart({
				Name = "ParkLanternBase",
				Size = Vector3.new(1.6, 1.2, 1.6),
				CFrame = CFrame.new(lx, -0.2, lz),
				Color = Color3.fromRGB(68, 72, 88),
				Material = Enum.Material.Slate,
				Parent = centerpiece,
			})

			local lampHead = makePart({
				Name = "ParkLanternBulb",
				Size = Vector3.new(1.3, 1.7, 1.3),
				CFrame = CFrame.new(topPos),
				Color = Color3.fromRGB(255, 226, 150),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = centerpiece,
			})
			makePart({
				Name = "ParkLanternCap",
				Size = Vector3.new(1.9, 0.45, 1.9),
				CFrame = CFrame.new(lx, 14.8, lz),
				Color = Color3.fromRGB(42, 46, 62),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = centerpiece,
			})

			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 218, 145)
			pl.Brightness = 0.9
			pl.Range = 28
			pl.Shadows = false
			pl.Parent = lampHead

			-- String festive bunting flags high overhead from this lamp post to the center pole!
			local pStart = topPos
			local pEnd = Vector3.new(lobbyCenter.X, 14.2, lobbyCenter.Z)
			local segs = 9
			for s = 1, segs do
				local t = s / (segs + 1)
				local sag = math.sin(t * math.pi) * 1.6
				local flagPos = pStart:Lerp(pEnd, t) - Vector3.new(0, sag, 0)
				local dirCF = CFrame.lookAt(flagPos, pEnd)
				makePart({
					Name = "BuntingFlag",
					Size = Vector3.new(0.18, 0.95, 1.05),
					CFrame = dirCF * CFrame.Angles(0, 0, math.rad(if s % 2 == 0 then 8 else -8)),
					Color = buntingColors[((i + s) % #buntingColors) + 1],
					Material = Enum.Material.Fabric,
					CanCollide = false,
					Parent = centerpiece,
				})
			end
		end

		-- 4 Cozy Wooden Park Benches tucked around the inner plaza ring
		for _, bAngDeg in ipairs({ 55, 125, 235, 305 }) do
			local bAng = math.rad(bAngDeg)
			local bx = lobbyCenter.X + math.cos(bAng) * 24.5
			local bz = lobbyCenter.Z + math.sin(bAng) * 24.5
			local bCF = CFrame.lookAt(Vector3.new(bx, -0.7, bz), Vector3.new(lobbyCenter.X, -0.7, lobbyCenter.Z))
			-- Seat
			makePart({
				Name = "BenchSeat",
				Size = Vector3.new(5.4, 0.45, 1.8),
				CFrame = bCF * CFrame.new(0, 1.45, 0),
				Color = Color3.fromRGB(162, 108, 64),
				Material = Enum.Material.WoodPlanks,
				Parent = centerpiece,
			})
			-- Backrest
			makePart({
				Name = "BenchBack",
				Size = Vector3.new(5.4, 1.5, 0.35),
				CFrame = bCF * CFrame.new(0, 2.35, 0.85) * CFrame.Angles(math.rad(-12), 0, 0),
				Color = Color3.fromRGB(148, 96, 56),
				Material = Enum.Material.WoodPlanks,
				Parent = centerpiece,
			})
			-- Iron Legs
			for _, lx in ipairs({ -2.1, 2.1 }) do
				makePart({
					Name = "BenchLeg",
					Size = Vector3.new(0.4, 1.4, 1.6),
					CFrame = bCF * CFrame.new(lx, 0.7, 0),
					Color = Color3.fromRGB(48, 52, 66),
					Material = Enum.Material.Metal,
					Parent = centerpiece,
				})
			end
		end

		local function makePortalArch(name: string, title: string, pos: Vector3, lookAt: Vector3, destPos: Vector3, color: Color3): ()
			local pCF = CFrame.lookAt(pos, Vector3.new(lookAt.X, pos.Y, lookAt.Z))
			local envFolderRef = ReplicatedStorage:FindFirstChild("EnvModels")
			local gateTpl = if envFolderRef then envFolderRef:FindFirstChild("Env_PortalGate") else nil
			local portalScale = 1.28 -- Clean, well-proportioned focal gateway (taller than shops, never oversized!)

			-- Clean stepped pedestal base
			makePart({
				Name = name .. "_Pedestal",
				Size = Vector3.new(18.5, 0.85, 7.6),
				CFrame = pCF * CFrame.new(0, 0.15, 0),
				Color = Color3.fromRGB(238, 232, 218),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = true,
				Parent = lobby,
			})
			makePart({
				Name = name .. "_PedestalTrim",
				Size = Vector3.new(19.0, 0.28, 8.1),
				CFrame = pCF * CFrame.new(0, 0.48, 0),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = lobby,
			})

			if gateTpl and gateTpl:IsA("Model") then
				local gClone = gateTpl:Clone()
				gClone.Name = name .. "_Gate3D"
				gClone:ScaleTo(portalScale)
				for _, d in ipairs(gClone:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * portalScale
					elseif d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				gClone:PivotTo(pCF * CFrame.new(0, 0.45, 0))
				gClone.Parent = lobby
			else
				for _, sx in ipairs({ -6.2, 6.2 }) do
					makePart({
						Name = name .. "_Pillar",
						Size = Vector3.new(2.0, 14, 2.0),
						CFrame = pCF * CFrame.new(sx, 7.0, 0),
						Color = Color3.fromRGB(48, 54, 76),
						Material = Enum.Material.Metal,
						Parent = lobby,
					})
				end
				makePart({
					Name = name .. "_Top",
					Size = Vector3.new(15.2, 2.0, 2.4),
					CFrame = pCF * CFrame.new(0, 14.5, 0),
					Color = color,
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = lobby,
				})
			end

			-- Solid collision boxes on the left & right portal pillars (center opening stays walkable!)
			for _, sx in ipairs({ -6.9, 6.9 }) do
				local col = makePart({
					Name = name .. "_PillarCollider",
					Size = Vector3.new(2.8, 17, 4.4),
					CFrame = pCF * CFrame.new(sx, 8.5, 0),
					Color = Color3.fromRGB(255, 255, 255),
					CanCollide = true,
					Parent = lobby,
				})
				col.Transparency = 1
				col.CastShadow = false
			end

			-- Glowing translucent energy field filling the archway cleanly
			local field = makePart({
				Name = name .. "_EnergyField",
				Size = Vector3.new(9.6, 10.6, 0.35),
				CFrame = pCF * CFrame.new(0, 7.6, 0),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = lobby,
			})
			field.Transparency = 0.54

			local fieldLight = Instance.new("PointLight")
			fieldLight.Color = color
			fieldLight.Brightness = 1.8
			fieldLight.Range = 28
			fieldLight.Parent = field

			local pad = makePart({
				Name = name,
				Size = Vector3.new(10.6, 0.65, 6.2),
				CFrame = pCF * CFrame.new(0, 0.9, 0),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = portalsFolder,
			})
			pad.Transparency = 0.34
			pad:SetAttribute("DestX", destPos.X)
			pad:SetAttribute("DestY", destPos.Y)
			pad:SetAttribute("DestZ", destPos.Z)

			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = title
			prompt.ObjectText = "Gerbang Utama"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 16
			prompt.RequiresLineOfSight = false
			prompt.Parent = pad

			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(290, 56)
			bb.StudsOffset = Vector3.new(0, 21.8, 0)
			bb.MaxDistance = 180
			bb.AlwaysOnTop = true
			bb.LightInfluence = 0
			bb.Parent = pad
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
			lbl.BackgroundTransparency = 0.05
			lbl.Font = Enum.Font.GothamBlack
			lbl.Text = title
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.TextSize = 21
			lbl.TextStrokeColor3 = Color3.fromRGB(10, 8, 22)
			lbl.TextStrokeTransparency = 0.1
			lbl.Parent = bb
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0, 15)
			cr.Parent = lbl
			local st = Instance.new("UIStroke")
			st.Color = color
			st.Thickness = 3
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Parent = lbl
		end

		-- Portal in Lobby -> Bounce Arena! (Grand spacious boulevard straight ahead at Z - 54!)
		makePortalArch(
			"PortalToArena",
			"🚀 KE ARENA LONCAT!",
			Vector3.new(lobbyCenter.X, -0.8, lobbyCenter.Z - 54),
			lobbyCenter,
			Vector3.new(center.X, 3.5, center.Z + 14),
			Color3.fromRGB(56, 217, 108)
		)

		-- Portal in Bounce Arena -> Back to Lobby Plaza! (Centered symmetrically right in front of the Bedroom!)
		makePortalArch(
			"PortalToLobby",
			"🏠 KEMBALI KE LOBBY",
			Vector3.new(center.X, -2.0, center.Z + 25),
			center,
			Vector3.new(lobbyCenter.X, 3.5, lobbyCenter.Z + 6),
			Color3.fromRGB(77, 166, 255)
		)

		local function makeWalkway(p1: Vector3, p2: Vector3): ()
			local mid = (p1 + p2) * 0.5
			local dist = (p2 - p1).Magnitude
			local path = makePart({
				Name = "LobbyPath",
				Size = Vector3.new(6.5, 0.35, dist),
				CFrame = CFrame.lookAt(Vector3.new(mid.X, -0.7, mid.Z), Vector3.new(p2.X, -0.7, p2.Z)),
				Color = Color3.fromRGB(218, 206, 186),
				Material = Enum.Material.Cobblestone,
				Parent = lobby,
			})
			path.TopSurface = Enum.SurfaceType.Smooth
		end

		local function buildShopBooth(cfg: {
			Name: string,
			Title: string,
			Tab: string,
			Pos: Vector3,
			LookAt: Vector3,
			Accent: Color3,
			Canopy: Color3,
			DisplayType: "Bed" | "Shoe" | "Wing" | "Rebirth",
		}): ()
			local cf = CFrame.lookAt(cfg.Pos, Vector3.new(cfg.LookAt.X, cfg.Pos.Y, cfg.LookAt.Z))
			makeWalkway(Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z), cfg.Pos)

			-- Helper to clone a 3D Blender prop onto a shop rooftop as a giant flashy centerpiece!
			local function mountRoofProp(folderName: string, modelName: string, scaleFac: number, targetCF: CFrame): boolean
				local fld = ReplicatedStorage:FindFirstChild(folderName)
				local tpl = if fld then fld:FindFirstChild(modelName) else nil
				if not tpl or not tpl:IsA("Model") then
					return false
				end
				local cl = tpl:Clone()
				cl.Name = cfg.Name .. "_RoofProp"
				cl:ScaleTo(scaleFac)
				for _, d in ipairs(cl:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * scaleFac
					elseif d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				cl:PivotTo(targetCF)
				cl.Parent = lobby
				return true
			end

			local trim: BasePart

			-- =================================================================
			-- MOUNT SCULPTED BLENDER 3D UNIQUE SHOP MODEL + SOLID COLLISIONS!
			-- =================================================================
			local shopModelMap: { [string]: string } = {
				Bed = "Shop_T1_Kasur",
				Shoe = "Shop_T2_Sepatu",
				Wing = "Shop_T3_Sayap",
				Rebirth = "Shop_T4_Rebirth",
			}
			local envFolderRef = ReplicatedStorage:FindFirstChild("EnvModels")
			local wantedShopModel = shopModelMap[cfg.DisplayType]
			local shopTpl = if envFolderRef and wantedShopModel then envFolderRef:FindFirstChild(wantedShopModel) else nil

			if shopTpl and shopTpl:IsA("Model") then
				local bClone = shopTpl:Clone()
				bClone.Name = cfg.Name .. "_Sculpted3D"
				for _, d in ipairs(bClone:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				bClone:PivotTo(cf * CFrame.new(0, -1.65, 0))
				bClone.Parent = lobby

				-- Solid invisible collision shell (floor, counter, back wall, side walls, roof)
				local function addBoothCollider(cName: string, sz: Vector3, offsetCF: CFrame): ()
					local c = makePart({
						Name = cfg.Name .. "_Col_" .. cName,
						Size = sz,
						CFrame = cf * offsetCF,
						Color = Color3.fromRGB(255, 255, 255),
						CanCollide = true,
						Parent = lobby,
					})
					c.Transparency = 1
					c.CastShadow = false
				end
				addBoothCollider("Floor", Vector3.new(18.0, 1.3, 15.6), CFrame.new(0, -1.1, 0))
				addBoothCollider("Counter", Vector3.new(14.8, 4.4, 3.6), CFrame.new(0, 1.6, 0.5))
				addBoothCollider("BackWall", Vector3.new(17.2, 11.4, 1.8), CFrame.new(0, 4.8, 6.4))
				addBoothCollider("SideL", Vector3.new(2.0, 11.4, 13.0), CFrame.new(-7.8, 4.8, 0.4))
				addBoothCollider("SideR", Vector3.new(2.0, 11.4, 13.0), CFrame.new(7.8, 4.8, 0.4))
				addBoothCollider("Roof", Vector3.new(18.6, 2.2, 15.6), CFrame.new(0, 10.6, 0.2))

				-- Subtle warm lighting anchor & themed rooftop hero accents
				trim = makePart({
					Name = cfg.Name .. "_LightAnchor",
					Size = Vector3.new(1, 1, 1),
					CFrame = cf * CFrame.new(0, 10.2, -3.2),
					Color = cfg.Accent,
					CanCollide = false,
					Parent = lobby,
				})
				trim.Transparency = 1

				if cfg.DisplayType == "Bed" then
					local spAnchor = makePart({
						Name = cfg.Name .. "_CrownSparkle",
						Size = Vector3.new(1, 1, 1),
						CFrame = cf * CFrame.new(0, 16.5, 1.6),
						Color = cfg.Accent,
						CanCollide = false,
						Parent = lobby,
					})
					spAnchor.Transparency = 1
					local sp = Instance.new("Sparkles")
					sp.SparkleColor = Color3.fromRGB(255, 220, 72)
					sp.Parent = spAnchor
				elseif cfg.DisplayType == "Shoe" then
					mountRoofProp("PropModels", "Prop_ShopShoe", 2.0, cf * CFrame.new(0, 13.4, 1.0) * CFrame.Angles(math.rad(-10), math.rad(35), math.rad(8)))
				elseif cfg.DisplayType == "Wing" then
					mountRoofProp("PropModels", "Prop_ShopWing", 2.15, cf * CFrame.new(0, 13.4, 1.4))
				else
					local spAnchor = makePart({
						Name = cfg.Name .. "_CosmicSparkle",
						Size = Vector3.new(1, 1, 1),
						CFrame = cf * CFrame.new(0, 14.8, 1.2),
						Color = cfg.Accent,
						CanCollide = false,
						Parent = lobby,
					})
					spAnchor.Transparency = 1
					local sp = Instance.new("Sparkles")
					sp.SparkleColor = Color3.fromRGB(220, 120, 255)
					sp.Parent = spAnchor
				end
			else
				-- Minimal fallback if Blender shop model not loaded
				makePart({ Name = cfg.Name .. "_Floor", Size = Vector3.new(17, 1.2, 15), CFrame = cf * CFrame.new(0, -1.4, 0), Color = Color3.fromRGB(255, 245, 228), Parent = lobby })
				makePart({ Name = cfg.Name .. "_Counter", Size = Vector3.new(14, 3.8, 3.2), CFrame = cf * CFrame.new(0, 1.1, 0.8), Color = cfg.Canopy, Parent = lobby })
				trim = makePart({ Name = cfg.Name .. "_Trim", Size = Vector3.new(17, 0.5, 15), CFrame = cf * CFrame.new(0, 9.5, 0), Color = cfg.Accent, Material = Enum.Material.Neon, CanCollide = false, Parent = lobby })
			end

			-- =================================================================
			-- REAL R15 ANIMATED SHOPKEEPER NPC (Replaces rigid 6-block dummy!)
			-- =================================================================
			local npcBaseCF = cf * CFrame.new(0, 3.3, 3.2)
			local npcThemes: { [string]: { Skin: Color3, Torso: Color3, Legs: Color3, Greeting: string } } = {
				Bed = {
					Skin = Color3.fromRGB(255, 214, 174),
					Torso = Color3.fromRGB(228, 62, 74),
					Legs = Color3.fromRGB(64, 52, 88),
					Greeting = "Penjual Kasur: 'Kasur sultan empuk nih!'",
				},
				Shoe = {
					Skin = Color3.fromRGB(242, 196, 156),
					Torso = Color3.fromRGB(48, 132, 245),
					Legs = Color3.fromRGB(36, 40, 62),
					Greeting = "Penjual Sepatu: 'Sepatu hypebeast ori!'",
				},
				Wing = {
					Skin = Color3.fromRGB(255, 224, 192),
					Torso = Color3.fromRGB(152, 98, 245),
					Legs = Color3.fromRGB(236, 232, 248),
					Greeting = "Penjual Sayap: 'Terbang ke kayangan!'",
				},
				Rebirth = {
					Skin = Color3.fromRGB(218, 198, 255),
					Torso = Color3.fromRGB(72, 32, 128),
					Legs = Color3.fromRGB(32, 18, 62),
					Greeting = "Penjaga Mimpi: 'Siap Rebirth Galaksi?'",
				},
			}
			local theme = npcThemes[cfg.DisplayType] or npcThemes.Bed

			local npcModel: Model? = nil
			local okR15, createdRig = pcall(function()
				local desc = Instance.new("HumanoidDescription")
				desc.HeadColor = theme.Skin
				desc.LeftArmColor = theme.Skin
				desc.RightArmColor = theme.Skin
				desc.TorsoColor = theme.Torso
				desc.LeftLegColor = theme.Legs
				desc.RightLegColor = theme.Legs
				return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
			end)

			local npcHead: BasePart? = nil
			if okR15 and createdRig and createdRig:IsA("Model") then
				npcModel = createdRig
				createdRig.Name = cfg.Name .. "_ShopkeeperNPC"
				local hum = createdRig:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				end
				for _, d in ipairs(createdRig:GetDescendants()) do
					if d:IsA("BasePart") then
						d.CanCollide = false
						d.Massless = true
					end
				end
				local hrp = createdRig:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") then
					hrp.Anchored = true
				end
				createdRig:PivotTo(npcBaseCF)
				createdRig.Parent = lobby

				local hd = createdRig:FindFirstChild("Head")
				if hd and hd:IsA("BasePart") then
					npcHead = hd
					-- Add cute shop hat welded to the R15 Head!
					local hat = makePart({
						Name = "ShopHat",
						Size = Vector3.new(1.55, 0.48, 1.55),
						CFrame = hd.CFrame * CFrame.new(0, 0.72, 0),
						Color = cfg.Accent,
						Material = Enum.Material.SmoothPlastic,
						CanCollide = false,
						Parent = createdRig,
					})
					hat.Anchored = false
					local w = Instance.new("WeldConstraint")
					w.Part0 = hd
					w.Part1 = hat
					w.Parent = hat
				end

				-- Gentle lively waving & head-bobbing Motor6D animation!
				local rightUpper = createdRig:FindFirstChild("RightUpperArm")
				local rShoulder = if rightUpper then rightUpper:FindFirstChild("RightShoulder") else nil
				local neck = if hd then hd:FindFirstChild("Neck") else nil
				if rShoulder and rShoulder:IsA("Motor6D") then
					local baseC0 = rShoulder.C0
					local neckBase = if neck and neck:IsA("Motor6D") then neck.C0 else nil
					task.spawn(function()
						local phase = math.random() * 6.28
						while createdRig.Parent do
							phase += 0.08
							rShoulder.C0 = baseC0
								* CFrame.Angles(math.rad(-25), 0, math.rad(125 + math.sin(phase * 2.2) * 18))
							if neck and neck:IsA("Motor6D") and neckBase then
								neck.C0 = neckBase * CFrame.Angles(math.sin(phase) * 0.08, math.cos(phase * 0.7) * 0.14, 0)
							end
							task.wait(0.035)
						end
					end)
				end
			else
				-- Fallback minimal stylized NPC if Studio offline
				local fallback = Instance.new("Model")
				fallback.Name = cfg.Name .. "_ShopkeeperNPC"
				fallback.Parent = lobby
				makePart({ Name = "Torso", Size = Vector3.new(2.0, 2.2, 1.1), CFrame = cf * CFrame.new(0, 2.6, 3.2), Color = theme.Torso, Parent = fallback })
				npcHead = makePart({ Name = "Head", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = cf * CFrame.new(0, 4.4, 3.2), Color = theme.Skin, Parent = fallback })
				npcModel = fallback
			end

			if npcHead then
				-- Close-range greeting bubble (MaxDistance = 24 so it NEVER clutters the plaza from afar!)
				local npcBB = Instance.new("BillboardGui")
				npcBB.Size = UDim2.fromOffset(220, 34)
				npcBB.StudsOffset = Vector3.new(0, 2.1, 0)
				npcBB.MaxDistance = 24
				npcBB.LightInfluence = 0
				npcBB.Parent = npcHead
				local npcLbl = Instance.new("TextLabel")
				npcLbl.Size = UDim2.fromScale(1, 1)
				npcLbl.BackgroundColor3 = Color3.fromRGB(255, 248, 232)
				npcLbl.BackgroundTransparency = 0.04
				npcLbl.Font = Enum.Font.GothamBold
				npcLbl.Text = theme.Greeting
				npcLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
				npcLbl.TextSize = 12
				npcLbl.Parent = npcBB
				local npcCr = Instance.new("UICorner")
				npcCr.CornerRadius = UDim.new(0, 10)
				npcCr.Parent = npcLbl
				local npcSt = Instance.new("UIStroke")
				npcSt.Color = Color3.fromRGB(30, 27, 58)
				npcSt.Thickness = 2
				npcSt.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				npcSt.Parent = npcLbl
			end

			-- Floating Signboard cleanly ABOVE each unique rooftop centerpiece (always readable, zero clipping!)
			local signPart = makePart({
				Name = cfg.Name .. "_Sign",
				Size = Vector3.new(1, 1, 1),
				CFrame = cf * CFrame.new(0, 22.4, -2.5),
				Color = cfg.Accent,
				CanCollide = false,
				Parent = lobby,
			})
			signPart.Transparency = 1

			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(250, 54)
			bb.MaxDistance = 160
			bb.AlwaysOnTop = true
			bb.LightInfluence = 0
			bb.Parent = signPart

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
			lbl.BackgroundTransparency = 0.06
			lbl.Font = Enum.Font.GothamBlack
			lbl.Text = cfg.Title
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.TextSize = 20
			lbl.TextStrokeColor3 = Color3.fromRGB(10, 8, 22)
			lbl.TextStrokeTransparency = 0.1
			lbl.Parent = bb
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0, 14)
			cr.Parent = lbl
			local sStroke = Instance.new("UIStroke")
			sStroke.Color = cfg.Accent
			sStroke.Thickness = 3
			sStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			sStroke.Parent = lbl

			-- Animated 3D Display Model right IN FRONT of the counter (-Z = -2.0!)
			local dispModel = Instance.new("Model")
			dispModel.Name = "Display_" .. cfg.DisplayType
			dispModel:SetAttribute("DisplayType", cfg.DisplayType)
			dispModel.Parent = displaysFolder

			local anchor = makePart({
				Name = "Pivot",
				Size = Vector3.new(0.5, 0.5, 0.5),
				CFrame = cf * CFrame.new(0, 3.6, -4.8),
				Color = cfg.Accent,
				CanCollide = false,
				Parent = dispModel,
			})
			anchor.Transparency = 1
			dispModel.PrimaryPart = anchor

			local dispSparkle = Instance.new("Sparkles")
			dispSparkle.SparkleColor = cfg.Accent
			dispSparkle.Parent = anchor

			local function attach3DDisplay(folderName: string, modelName: string, scaleFac: number, yOff: number): boolean
				local fld = ReplicatedStorage:FindFirstChild(folderName)
				local tpl = if fld then fld:FindFirstChild(modelName) else nil
				if not tpl or not tpl:IsA("Model") then
					return false
				end
				local cl = tpl:Clone()
				cl:ScaleTo(scaleFac)
				for _, d in ipairs(cl:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * scaleFac
					elseif d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
						d.CanTouch = false
						d.CanQuery = false
					end
				end
				cl:PivotTo(anchor.CFrame * CFrame.new(0, yOff, 0))
				for _, d in ipairs(cl:GetChildren()) do
					d.Parent = dispModel
				end
				cl:Destroy()
				return true
			end

			local mountedCustomDisp = false
			if cfg.DisplayType == "Bed" then
				mountedCustomDisp = attach3DDisplay("BedModels", "Bed_T2_Springbed", 0.44, -1.2)
			elseif cfg.DisplayType == "Shoe" then
				mountedCustomDisp = attach3DDisplay("PropModels", "Prop_ShopShoe", 0.95, -0.9)
			elseif cfg.DisplayType == "Wing" then
				mountedCustomDisp = attach3DDisplay("PropModels", "Prop_ShopWing", 0.90, -0.4)
			else
				mountedCustomDisp = attach3DDisplay("BedModels", "Bed_T6_PortalGravitasi", 0.44, -1.2)
			end

			if mountedCustomDisp then
				-- Real sculpted Blender 3D display mounted!
			elseif cfg.DisplayType == "Bed" then
				local miniMat = makePart({
					Name = "MiniMattress",
					Size = Vector3.new(5.2, 1.3, 4.0),
					CFrame = anchor.CFrame,
					Color = Color3.fromRGB(255, 245, 228),
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					Parent = dispModel,
				})
				local dec = Instance.new("Decal")
				dec.Face = Enum.NormalId.Top
				dec.Texture = "rbxasset://textures/boing/mattress_springbed.png"
				dec.Parent = miniMat

				local miniPillow = Instance.new("Part")
				miniPillow.Name = "MiniPillow"
				miniPillow.Shape = Enum.PartType.Cylinder
				miniPillow.Size = Vector3.new(3.6, 0.85, 0.85)
				miniPillow.CFrame = anchor.CFrame * CFrame.new(0, 0.95, -1.2)
				miniPillow.Color = Color3.fromRGB(255, 250, 240)
				miniPillow.Material = Enum.Material.SmoothPlastic
				miniPillow.Anchored = true
				miniPillow.CanCollide = false
				miniPillow.Parent = dispModel

				for _, sx in ipairs({ -1.8, 1.8 }) do
					for _, sz in ipairs({ -1.2, 1.2 }) do
						local sp = Instance.new("Part")
						sp.Shape = Enum.PartType.Cylinder
						sp.Size = Vector3.new(0.9, 0.7, 0.7)
						sp.CFrame = anchor.CFrame * CFrame.new(sx, -1.0, sz) * CFrame.Angles(0, 0, math.rad(90))
						sp.Color = Color3.fromRGB(255, 184, 48)
						sp.Material = Enum.Material.Metal
						sp.Anchored = true
						sp.CanCollide = false
						sp.Parent = dispModel
					end
				end
			elseif cfg.DisplayType == "Shoe" then
				makePart({
					Name = "ShoeSole",
					Size = Vector3.new(4.2, 0.85, 2.0),
					CFrame = anchor.CFrame * CFrame.new(0, -0.5, 0),
					Color = Color3.fromRGB(255, 245, 228),
					CanCollide = false,
					Parent = dispModel,
				})
				makePart({
					Name = "ShoeUpper",
					Size = Vector3.new(2.8, 1.5, 1.8),
					CFrame = anchor.CFrame * CFrame.new(-0.5, 0.55, 0),
					Color = Color3.fromRGB(77, 166, 255),
					CanCollide = false,
					Parent = dispModel,
				})
				makePart({
					Name = "ShoeStripe",
					Size = Vector3.new(3.2, 0.35, 1.95),
					CFrame = anchor.CFrame * CFrame.new(0.2, 0.15, 0),
					Color = Color3.fromRGB(255, 184, 48),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = dispModel,
				})
			elseif cfg.DisplayType == "Wing" then
				for _, s in ipairs({ -1, 1 }) do
					makePart({
						Name = if s < 0 then "WingLeft" else "WingRight",
						Size = Vector3.new(3.6, 1.8, 0.3),
						CFrame = anchor.CFrame * CFrame.new(s * 2.1, 0.2, 0) * CFrame.Angles(0, 0, math.rad(s * 18)),
						Color = Color3.fromRGB(165, 115, 255),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = dispModel,
					})
				end
			else
				local portalOrb = Instance.new("Part")
				portalOrb.Name = "RebirthPortalOrb"
				portalOrb.Shape = Enum.PartType.Ball
				portalOrb.Size = Vector3.new(3.2, 3.2, 3.2)
				portalOrb.CFrame = anchor.CFrame
				portalOrb.Color = Color3.fromRGB(124, 77, 255)
				portalOrb.Material = Enum.Material.Neon
				portalOrb.Anchored = true
				portalOrb.CanCollide = false
				portalOrb.Parent = dispModel

				local ringA = Instance.new("Part")
				ringA.Name = "PortalRing"
				ringA.Shape = Enum.PartType.Cylinder
				ringA.Size = Vector3.new(0.35, 5.4, 5.4)
				ringA.CFrame = anchor.CFrame * CFrame.Angles(math.rad(25), 0, math.rad(90))
				ringA.Color = Color3.fromRGB(255, 184, 48)
				ringA.Material = Enum.Material.Neon
				ringA.Transparency = 0.25
				ringA.Anchored = true
				ringA.CanCollide = false
				ringA.Parent = dispModel
			end

			-- Interactive Glowing Step-On Pad sitting cleanly ON TOP of LobbyPlazaDeck (top = -0.8 -> pad Y = -0.55!)
			local pad = makePart({
				Name = "ShopPad_" .. cfg.Name,
				Size = Vector3.new(9.5, 0.5, 6.2),
				CFrame = cf * CFrame.new(0, -0.55, -6.4),
				Color = cfg.Accent,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = padsFolder,
			})
			pad:SetAttribute("ShopTab", cfg.Tab)

			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Buka " .. cfg.Title
			prompt.ObjectText = "Toko Lobby"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 18
			prompt.RequiresLineOfSight = false
			prompt.Parent = pad

			local light = Instance.new("PointLight")
			light.Color = cfg.Accent
			light.Brightness = 1.4
			light.Range = 22
			light.Parent = trim
		end

		buildShopBooth({
			Name = "TokoKasur",
			Title = "🛏️ TOKO KASUR",
			Tab = "Bed",
			Pos = Vector3.new(lobbyCenter.X - 58, 0, lobbyCenter.Z + 2),
			LookAt = lobbyCenter,
			Accent = Color3.fromRGB(255, 184, 48),
			Canopy = Color3.fromRGB(255, 87, 87),
			DisplayType = "Bed",
		})

		buildShopBooth({
			Name = "TokoSepatu",
			Title = "👟 TOKO SEPATU",
			Tab = "Shoe",
			Pos = Vector3.new(lobbyCenter.X + 58, 0, lobbyCenter.Z - 10),
			LookAt = lobbyCenter,
			Accent = Color3.fromRGB(77, 166, 255),
			Canopy = Color3.fromRGB(45, 118, 220),
			DisplayType = "Shoe",
		})

		buildShopBooth({
			Name = "TokoSayap",
			Title = "🪽 TOKO SAYAP",
			Tab = "Wing",
			Pos = Vector3.new(lobbyCenter.X + 44, 0, lobbyCenter.Z - 44),
			LookAt = lobbyCenter,
			Accent = Color3.fromRGB(165, 110, 255),
			Canopy = Color3.fromRGB(124, 77, 255),
			DisplayType = "Wing",
		})

		buildShopBooth({
			Name = "PortalRebirth",
			Title = "🌙 PORTAL REBIRTH",
			Tab = "Rebirth",
			Pos = Vector3.new(lobbyCenter.X - 44, 0, lobbyCenter.Z - 44),
			LookAt = lobbyCenter,
			Accent = Color3.fromRGB(200, 120, 255),
			Canopy = Color3.fromRGB(62, 28, 112),
			DisplayType = "Rebirth",
		})

		-- =====================================================================
		-- 🥚 3D EGG HATCHING STAND ("KANDANG TELUR PET" — Telur Awan & Galaksi!)
		-- =====================================================================
		local eggStandFolder = Instance.new("Folder")
		eggStandFolder.Name = "EggHatchStand"
		eggStandFolder.Parent = lobby

		local eggStandPos = Vector3.new(lobbyCenter.X - 54, 0, lobbyCenter.Z + 32)
		local eggCF = CFrame.lookAt(eggStandPos, Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z))
		makeWalkway(Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z), eggStandPos)

		-- Cozy Wooden + Gold-Trimmed Egg Pavilion Deck (fits 3 Giant Eggs: Awan, Galaksi & Mythic Robux!)
		makePart({
			Name = "EggStandFloor",
			Size = Vector3.new(25.0, 1.2, 12.0),
			CFrame = eggCF * CFrame.new(0, -1.4, 0),
			Color = Color3.fromRGB(255, 245, 228),
			Material = Enum.Material.WoodPlanks,
			Parent = eggStandFolder,
		})
		makePart({
			Name = "EggStandRim",
			Size = Vector3.new(25.6, 0.35, 12.6),
			CFrame = eggCF * CFrame.new(0, -0.75, 0),
			Color = Color3.fromRGB(255, 195, 52),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = eggStandFolder,
		})
		-- Curved-feel Back Sign Wall
		makePart({
			Name = "EggStandBack",
			Size = Vector3.new(24.0, 8.4, 1.2),
			CFrame = eggCF * CFrame.new(0, 3.5, 4.8),
			Color = Color3.fromRGB(48, 38, 86),
			Material = Enum.Material.SmoothPlastic,
			Parent = eggStandFolder,
		})
		local eggHeaderPart = makePart({
			Name = "EggStandHeader",
			Size = Vector3.new(1, 1, 1),
			CFrame = eggCF * CFrame.new(0, 10.6, 3.2),
			Color = Color3.fromRGB(255, 205, 65),
			CanCollide = false,
			Parent = eggStandFolder,
		})
		eggHeaderPart.Transparency = 1
		local eggHeadBB = Instance.new("BillboardGui")
		eggHeadBB.Size = UDim2.fromOffset(280, 56)
		eggHeadBB.MaxDistance = 170
		eggHeadBB.AlwaysOnTop = true
		eggHeadBB.LightInfluence = 0
		eggHeadBB.Parent = eggHeaderPart
		local eggHeadLbl = Instance.new("TextLabel")
		eggHeadLbl.Size = UDim2.fromScale(1, 1)
		eggHeadLbl.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
		eggHeadLbl.Font = Enum.Font.GothamBlack
		eggHeadLbl.Text = "🥚 KANDANG TELUR PET"
		eggHeadLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		eggHeadLbl.TextSize = 20
		eggHeadLbl.Parent = eggHeadBB
		local eCr = Instance.new("UICorner")
		eCr.CornerRadius = UDim.new(0, 14)
		eCr.Parent = eggHeadLbl
		local eSt = Instance.new("UIStroke")
		eSt.Color = Color3.fromRGB(255, 205, 65)
		eSt.Thickness = 3
		eSt.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		eSt.Parent = eggHeadLbl

		-- 3 Giant Colorful 3D Spotted Eggs on Glowing Pedestals (Awan, Galaksi & Mythic Robux!)
		for idx, eggDef in ipairs(BounceConfig.EGG_TIERS) do
			local xOff = (idx - 2) * 7.4
			local pedCF = eggCF * CFrame.new(xOff, 0, -0.6)

			local ped = Instance.new("Part")
			ped.Name = "EggPedestal_" .. eggDef.Id
			ped.Shape = Enum.PartType.Cylinder
			ped.Size = Vector3.new(2.2, 5.2, 5.2)
			ped.CFrame = pedCF * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90))
			ped.Color = Color3.fromRGB(36, 32, 68)
			ped.Material = Enum.Material.SmoothPlastic
			ped.Anchored = true
			ped.Parent = eggStandFolder

			local pedRing = Instance.new("Part")
			pedRing.Name = "EggPedRing_" .. eggDef.Id
			pedRing.Shape = Enum.PartType.Cylinder
			pedRing.Size = Vector3.new(0.3, 5.6, 5.6)
			pedRing.CFrame = pedCF * CFrame.new(0, 1.32, 0) * CFrame.Angles(0, 0, math.rad(90))
			pedRing.Color = eggDef.AccentColor
			pedRing.Material = Enum.Material.Neon
			pedRing.Anchored = true
			pedRing.CanCollide = false
			pedRing.Parent = eggStandFolder

			-- Giant 3D Egg Shell (elongated sphere + decorative spots!)
			local eggPart = Instance.new("Part")
			eggPart.Name = "EggModel_" .. eggDef.Id
			eggPart.Shape = Enum.PartType.Ball
			eggPart.Size = Vector3.new(3.6, 4.8, 3.6)
			eggPart.CFrame = pedCF * CFrame.new(0, 3.7, 0)
			eggPart.Color = eggDef.ShellColor
			eggPart.Material = Enum.Material.SmoothPlastic
			eggPart.Anchored = true
			eggPart.CanCollide = true
			eggPart:SetAttribute("EggId", eggDef.Id)
			eggPart.Parent = eggStandFolder

			for _, spOff in ipairs({
				Vector3.new(1.2, 0.6, -1.0),
				Vector3.new(-1.1, -0.5, -1.1),
				Vector3.new(0.2, 1.2, -1.3),
				Vector3.new(-0.9, 0.9, 1.0),
			}) do
				local spot = Instance.new("Part")
				spot.Name = "EggSpot"
				spot.Shape = Enum.PartType.Ball
				spot.Size = Vector3.new(1.0, 1.0, 1.0)
				spot.CFrame = eggPart.CFrame * CFrame.new(spOff)
				spot.Color = eggDef.SpotColor
				spot.Material = Enum.Material.Neon
				spot.Anchored = true
				spot.CanCollide = false
				spot.Parent = eggStandFolder
			end

			local spk = Instance.new("Sparkles")
			spk.SparkleColor = eggDef.AccentColor
			spk.Parent = eggPart

			local isRobuxEgg = (eggDef.RobuxPrice ~= nil and eggDef.RobuxPrice > 0)
			local priceStr = if isRobuxEgg then string.format("R$ %d", eggDef.RobuxPrice :: number) else string.format("%d C", eggDef.Cost)

			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "HatchPrompt_" .. eggDef.Id
			prompt.ActionText = string.format("Tetaskan %s (%s)", eggDef.Name, priceStr)
			prompt.ObjectText = if isRobuxEgg then "💎 Telur Robux" else "Kandang Telur"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("EggId", eggDef.Id)
			prompt.Parent = eggPart

			local eBB = Instance.new("BillboardGui")
			eBB.Size = UDim2.fromOffset(180, 48)
			eBB.StudsOffset = Vector3.new(0, 3.5, 0)
			eBB.MaxDistance = 65
			eBB.LightInfluence = 0
			eBB.Parent = eggPart
			local eLbl = Instance.new("TextLabel")
			eLbl.Size = UDim2.fromScale(1, 1)
			eLbl.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
			eLbl.BackgroundTransparency = 0.08
			eLbl.Font = Enum.Font.GothamBlack
			eLbl.Text = if isRobuxEgg
				then string.format("💎 %s\nR$ %d Robux", eggDef.Name, eggDef.RobuxPrice :: number)
				else string.format("%s\n🪙 %d Coins", eggDef.Name, eggDef.Cost)
			eLbl.TextColor3 = Color3.fromRGB(255, 245, 228)
			eLbl.TextSize = 14
			eLbl.Parent = eBB
			local ec2 = Instance.new("UICorner")
			ec2.CornerRadius = UDim.new(0, 10)
			ec2.Parent = eLbl
			local es2 = Instance.new("UIStroke")
			es2.Color = eggDef.AccentColor
			es2.Thickness = 2.2
			es2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			es2.Parent = eLbl
		end

		-- Physical 3D Server Leaderboard Stand centered cleanly between Left & Right Billboards!
		local lbPos = Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z + 52)
		local lbCF = CFrame.lookAt(lbPos, Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z))
		makeWalkway(Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z), lbPos)

		local lbBoard = makePart({
			Name = "Leaderboard3D",
			Size = Vector3.new(12, 10, 1.2),
			CFrame = lbCF * CFrame.new(0, 5.2, 0),
			Color = Color3.fromRGB(28, 34, 54),
			Material = Enum.Material.SmoothPlastic,
			Parent = lobby,
		})
		makePart({
			Name = "LeaderboardFrame",
			Size = Vector3.new(12.6, 10.6, 0.8),
			CFrame = lbCF * CFrame.new(0, 5.2, 0),
			Color = Color3.fromRGB(255, 184, 48),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = lobby,
		})

		local lbGui = Instance.new("SurfaceGui")
		lbGui.Name = "LeaderboardGui"
		lbGui.Face = Enum.NormalId.Front
		lbGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		lbGui.PixelsPerStud = 40
		lbGui.Parent = lbBoard

		local lbHeader = Instance.new("TextLabel")
		lbHeader.Size = UDim2.new(1, 0, 0, 68)
		lbHeader.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
		lbHeader.Font = Enum.Font.GothamBlack
		lbHeader.Text = "🏆 TOP PEMAIN SERVER 🏆"
		lbHeader.TextColor3 = Color3.fromRGB(32, 22, 8)
		lbHeader.TextSize = 26
		lbHeader.Parent = lbGui

		local lbBody = Instance.new("TextLabel")
		lbBody.Name = "RankingText"
		lbBody.Position = UDim2.fromOffset(16, 76)
		lbBody.Size = UDim2.new(1, -32, 1, -88)
		lbBody.BackgroundTransparency = 1
		lbBody.Font = Enum.Font.GothamBold
		lbBody.Text = "Belum ada rekor..."
		lbBody.TextColor3 = Color3.fromRGB(255, 245, 228)
		lbBody.TextSize = 22
		lbBody.TextXAlignment = Enum.TextXAlignment.Left
		lbBody.TextYAlignment = Enum.TextYAlignment.Top
		lbBody.Parent = lbGui

		-- Live 3D Leaderboard auto-updater every 3 seconds
		task.spawn(function()
			while lbBoard.Parent do
				local rows: { { Name: string, Height: number, Coins: number } } = {}
				for plr, prof in pairs(playerProfiles) do
					table.insert(rows, { Name = plr.Name, Height = prof.BestHeight, Coins = prof.Coins })
				end
				table.sort(rows, function(a, b)
					return a.Height > b.Height
				end)
				local lines: { string } = {}
				for idx = 1, math.min(6, #rows) do
					local r = rows[idx]
					table.insert(lines, string.format("#%d  %s — %dm (%d C)", idx, r.Name, r.Height, r.Coins))
				end
				lbBody.Text = if #lines > 0 then table.concat(lines, "\n") else "Ayo loncat duluan!"
				task.wait(3)
			end
		end)

		-- =====================================================================
		-- MAP BOUNDARIES (Pagar Taman + Invisible Barrier Walls — NO Ceiling!)
		-- =====================================================================
		local function buildZoneBoundary(zoneName: string, zCenter: Vector3, halfX: number, halfZ: number, railColor: Color3, postGlow: Color3, openSide: string?, gateCoord: number?): ()
			local boundsFolder = Instance.new("Folder")
			boundsFolder.Name = zoneName .. "_Boundary"
			boundsFolder.Parent = lobby

			local groundY = -2.0
			local wallH = 30
			local sides = {
				{ Id = "N", Pos = Vector3.new(zCenter.X, groundY, zCenter.Z - halfZ), Len = halfX * 2, Axis = "X" },
				{ Id = "S", Pos = Vector3.new(zCenter.X, groundY, zCenter.Z + halfZ), Len = halfX * 2, Axis = "X" },
				{ Id = "W", Pos = Vector3.new(zCenter.X - halfX, groundY, zCenter.Z), Len = halfZ * 2, Axis = "Z" },
				{ Id = "E", Pos = Vector3.new(zCenter.X + halfX, groundY, zCenter.Z), Len = halfZ * 2, Axis = "Z" },
			}

			local function buildSegment(segIdx: string, segCenter: Vector3, segLen: number, axis: string): ()
				if segLen <= 1 then
					return
				end
				local sizeWall = if axis == "X" then Vector3.new(segLen + 1, wallH, 2) else Vector3.new(2, wallH, segLen + 1)
				local barrier = makePart({
					Name = zoneName .. "_Barrier_" .. segIdx,
					Size = sizeWall,
					CFrame = CFrame.new(segCenter.X, groundY + wallH * 0.5, segCenter.Z),
					Color = Color3.fromRGB(255, 255, 255),
					CanCollide = true,
					Parent = boundsFolder,
				})
				barrier.Transparency = 1
				barrier.CastShadow = false

				for _, railY in ipairs({ 1.6, 3.2 }) do
					local railSize = if axis == "X" then Vector3.new(segLen, 0.55, 0.45) else Vector3.new(0.45, 0.55, segLen)
					makePart({
						Name = "FenceRail",
						Size = railSize,
						CFrame = CFrame.new(segCenter.X, groundY + railY, segCenter.Z),
						Color = railColor,
						Material = Enum.Material.Wood,
						CanCollide = false,
						Parent = boundsFolder,
					})
				end

				local postCount = math.max(1, math.floor(segLen / 10))
				for p = 0, postCount do
					local offset = -segLen * 0.5 + (p / postCount) * segLen
					local px = if axis == "X" then segCenter.X + offset else segCenter.X
					local pz = if axis == "Z" then segCenter.Z + offset else segCenter.Z
					makePart({
						Name = "FencePost",
						Size = Vector3.new(0.95, 4.4, 0.95),
						CFrame = CFrame.new(px, groundY + 2.2, pz),
						Color = Color3.fromRGB(146, 98, 56),
						Material = Enum.Material.Wood,
						CanCollide = false,
						Parent = boundsFolder,
					})
					if p == 0 or p == postCount then
						makePart({
							Name = "CornerCap",
							Size = Vector3.new(1.25, 0.75, 1.25),
							CFrame = CFrame.new(px, groundY + 4.7, pz),
							Color = postGlow,
							Material = Enum.Material.Neon,
							CanCollide = false,
							Parent = boundsFolder,
						})
					end
				end
			end

			for i, s in ipairs(sides) do
				if openSide and s.Id == openSide and gateCoord then
					local gateHalf = 8.5
					local minEdge = (if s.Axis == "X" then s.Pos.X else s.Pos.Z) - s.Len * 0.5
					local maxEdge = (if s.Axis == "X" then s.Pos.X else s.Pos.Z) + s.Len * 0.5
					local lenA = (gateCoord - gateHalf) - minEdge
					local lenB = maxEdge - (gateCoord + gateHalf)
					if lenA > 1 then
						local midA = minEdge + lenA * 0.5
						local cA = if s.Axis == "X" then Vector3.new(midA, groundY, s.Pos.Z) else Vector3.new(s.Pos.X, groundY, midA)
						buildSegment(tostring(i) .. "A", cA, lenA, s.Axis)
					end
					if lenB > 1 then
						local midB = (gateCoord + gateHalf) + lenB * 0.5
						local cB = if s.Axis == "X" then Vector3.new(midB, groundY, s.Pos.Z) else Vector3.new(s.Pos.X, groundY, midB)
						buildSegment(tostring(i) .. "B", cB, lenB, s.Axis)
					end
				else
					buildSegment(tostring(i), s.Pos, s.Len, s.Axis)
				end
			end
		end

		local afkRoadZ = lobbyCenter.Z + 18
		local afkCenter = Vector3.new(lobbyCenter.X + 114, 0, afkRoadZ)

		-- Boundary around Bounce Arena Park (encloses Bedroom + PortalToLobby cleanly!)
		buildZoneBoundary("Arena", center, 30, 30, Color3.fromRGB(214, 155, 92), Color3.fromRGB(77, 166, 255))
		-- Boundary around Grand 3D Lobby Plaza (2x+ spacious, East gateway to AFK Gym!)
		buildZoneBoundary("Lobby", lobbyCenter, 76, 72, Color3.fromRGB(235, 188, 126), Color3.fromRGB(255, 184, 48), "E", afkRoadZ)
		-- Boundary around the dedicated AFK Jump-Rope Gym Courtyard (open West/-X side connected to the road!)
		buildZoneBoundary("AfkGym", afkCenter, 24, 34, Color3.fromRGB(165, 220, 140), Color3.fromRGB(56, 217, 108), "W", afkRoadZ)

		-- =====================================================================
		-- LOBBY LEFT & RIGHT DECOR (3D Blender Trees, Lamp Posts & 2 Big Billboards!)
		-- =====================================================================
		local lobbyDecor = Instance.new("Folder")
		lobbyDecor.Name = "LobbySideDecor"
		lobbyDecor.Parent = lobby

		local envModels = ReplicatedStorage:FindFirstChild("EnvModels")
		local treeTemplate = if envModels then envModels:FindFirstChild("Env_OrganicTree") else nil
		local houseTemplate = if envModels then envModels:FindFirstChild("Env_Townhouse") else nil
		local cloudTemplate = if envModels then envModels:FindFirstChild("Env_CloudFluffy") else nil
		local balloonTemplate = if envModels then envModels:FindFirstChild("Env_HotAirBalloon") else nil

		-- 360-DEGREE ENCLOSED VALLEY AROUND GRAND LOBBY
		if terrain then
			for i = 1, 16 do
				local ang = (i - 1) * (math.pi * 2 / 16)
				-- Rolling grassy hills enclosing the entire Lobby perimeter
				local hx = lobbyCenter.X + math.cos(ang) * 134
				local hz = lobbyCenter.Z + math.sin(ang) * 128
				terrain:FillBall(Vector3.new(hx, -4 + (i % 3) * 4, hz), 42 + (i % 2) * 8, Enum.Material.Grass)
				-- Taller rocky/snowy mountain backdrop peaks behind the hills
				if i % 2 == 0 then
					local mx = lobbyCenter.X + math.cos(ang) * 208
					local mz = lobbyCenter.Z + math.sin(ang) * 208
					terrain:FillBall(Vector3.new(mx, 22, mz), 72, Enum.Material.Rock)
					terrain:FillBall(Vector3.new(mx, 68, mz), 34, Enum.Material.Snow)
				end
			end
			-- Keep the Grand Lobby Plaza, Side Road & AFK Gym Courtyard 100% flat & clear of terrain grass!
			terrain:FillBlock(CFrame.new(lobbyCenter.X, 12, lobbyCenter.Z), Vector3.new(162, 28, 154), Enum.Material.Air)
			terrain:FillBlock(CFrame.new(afkCenter.X - 6, 12, afkCenter.Z), Vector3.new(78, 28, 76), Enum.Material.Air)
		end

		local leftAdPos = Vector3.new(lobbyCenter.X - 48, -2.0, lobbyCenter.Z + 46)
		local rightAdPos = Vector3.new(lobbyCenter.X + 48, -2.0, lobbyCenter.Z + 46)

		-- Scenic 360-degree ring of Blender 3D Trees cleanly OUTSIDE the Grand Lobby fence!
		local keepClearPoints = {
			leftAdPos,
			rightAdPos,
			Vector3.new(lobbyCenter.X - 58, -2.0, lobbyCenter.Z + 2),
			Vector3.new(lobbyCenter.X + 58, -2.0, lobbyCenter.Z - 10),
			Vector3.new(lobbyCenter.X + 44, -2.0, lobbyCenter.Z - 44),
			Vector3.new(lobbyCenter.X - 44, -2.0, lobbyCenter.Z - 44),
			Vector3.new(lobbyCenter.X, -2.0, lobbyCenter.Z - 54),
			Vector3.new(lobbyCenter.X + 82, -2.0, afkRoadZ),
			afkCenter,
		}
		for i = 1, 24 do
			local ang = (i - 1) * (math.pi * 2 / 24)
			local distX = 96 + (i % 3) * 12
			local distZ = 92 + (i % 2) * 12
			local tx = lobbyCenter.X + math.cos(ang) * distX
			local tz = lobbyCenter.Z + math.sin(ang) * distZ
			local tPos = Vector3.new(tx, -2.0, tz)
			local blocked = false
			for _, cp in ipairs(keepClearPoints) do
				if (tPos - cp).Magnitude < 24 then
					blocked = true
					break
				end
			end
			if blocked then
				continue
			end
			local sc = 0.95 + (i % 3) * 0.24
			if treeTemplate and treeTemplate:IsA("Model") then
				local tClone = treeTemplate:Clone()
				tClone.Name = "LobbyTree_" .. tostring(i)
				tClone:ScaleTo(sc)
				for _, d in ipairs(tClone:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * sc
					elseif d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				tClone:PivotTo(CFrame.new(tPos) * CFrame.Angles(0, ang, 0))
				tClone.Parent = lobbyDecor
			end
		end

		-- 6 Cozy 3D Brick Townhouses nestled around the Grand Lobby village hills!
		if houseTemplate and houseTemplate:IsA("Model") then
			for i = 1, 6 do
				local ang = math.rad(30 + (i - 1) * 60)
				local hx = lobbyCenter.X + math.cos(ang) * 106
				local hz = lobbyCenter.Z + math.sin(ang) * 102
				local hClone = houseTemplate:Clone()
				hClone.Name = "LobbyVillageHouse_" .. tostring(i)
				hClone:ScaleTo(1.25)
				for _, d in ipairs(hClone:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * 1.25
					elseif d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				hClone:PivotTo(CFrame.lookAt(Vector3.new(hx, -2.0, hz), Vector3.new(lobbyCenter.X, -2.0, lobbyCenter.Z)) * CFrame.Angles(0, math.pi, 0))
				hClone.Parent = lobbyDecor
			end
		end

		-- Floating 3D Clouds & Colorful Hot Air Balloons in the Lobby sky!
		if cloudTemplate and cloudTemplate:IsA("Model") then
			for i = 1, 8 do
				local ang = i * (math.pi / 4)
				local cl = cloudTemplate:Clone()
				cl:ScaleTo(2.4)
				for _, d in ipairs(cl:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * 2.4
					elseif d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				cl:PivotTo(CFrame.new(lobbyCenter.X + math.cos(ang) * 85, 42 + (i % 3) * 14, lobbyCenter.Z + math.sin(ang) * 85))
				cl.Parent = lobbyDecor
			end
		end
		if balloonTemplate and balloonTemplate:IsA("Model") then
			for i = 1, 4 do
				local ang = math.rad(45 + (i - 1) * 90)
				local bl = balloonTemplate:Clone()
				bl:ScaleTo(1.5)
				for _, d in ipairs(bl:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * 1.5
					elseif d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				bl:PivotTo(CFrame.new(lobbyCenter.X + math.cos(ang) * 72, 28 + i * 6, lobbyCenter.Z + math.sin(ang) * 72))
				bl.Parent = lobbyDecor
			end
		end

		-- 2 Big Glossy 3D Billboards (Papan Iklan Kosong Siap Pakai) on Left & Right sides of Lobby!
		local function buildLobbyBillboard(bName: string, bPos: Vector3, lookTarget: Vector3, titleText: string, subText: string, accent: Color3): ()
			local bCF = CFrame.lookAt(bPos, Vector3.new(lookTarget.X, bPos.Y, lookTarget.Z))
			-- Twin metal support legs
			for _, lx in ipairs({ -5.5, 5.5 }) do
				makePart({
					Name = bName .. "_Leg",
					Size = Vector3.new(1.1, 11.5, 1.1),
					CFrame = bCF * CFrame.new(lx, 3.8, 0),
					Color = Color3.fromRGB(58, 66, 92),
					Material = Enum.Material.Metal,
					Parent = lobbyDecor,
				})
			end
			-- Neon accent border frame
			makePart({
				Name = bName .. "_Frame",
				Size = Vector3.new(16.8, 9.6, 0.9),
				CFrame = bCF * CFrame.new(0, 11.2, 0.15),
				Color = accent,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = lobbyDecor,
			})
			-- Clean blank canvas board (ready for SurfaceGui / Decal image!)
			local board = makePart({
				Name = bName .. "_Canvas",
				Size = Vector3.new(15.8, 8.6, 1.1),
				CFrame = bCF * CFrame.new(0, 11.2, 0),
				Color = Color3.fromRGB(255, 245, 228),
				Material = Enum.Material.SmoothPlastic,
				Parent = lobbyDecor,
			})
			local sGui = Instance.new("SurfaceGui")
			sGui.Face = Enum.NormalId.Front
			sGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sGui.PixelsPerStud = 40
			sGui.Parent = board

			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = Color3.fromRGB(24, 28, 52)
			bg.BorderSizePixel = 0
			bg.Parent = sGui

			local tLbl = Instance.new("TextLabel")
			tLbl.Size = UDim2.new(1, -36, 0.55, 0)
			tLbl.Position = UDim2.new(0, 18, 0.1, 0)
			tLbl.BackgroundTransparency = 1
			tLbl.Font = Enum.Font.GothamBlack
			tLbl.Text = titleText
			tLbl.TextColor3 = accent
			tLbl.TextScaled = true
			tLbl.Parent = bg

			local sLbl = Instance.new("TextLabel")
			sLbl.Size = UDim2.new(1, -44, 0.28, 0)
			sLbl.Position = UDim2.new(0, 22, 0.65, 0)
			sLbl.BackgroundTransparency = 1
			sLbl.Font = Enum.Font.GothamBold
			sLbl.Text = subText
			sLbl.TextColor3 = Color3.fromRGB(235, 242, 255)
			sLbl.TextScaled = true
			sLbl.Parent = bg
		end

		-- Left & Right Billboards framing the Lobby Plaza cleanly (100% clear of trees!)
		buildLobbyBillboard(
			"PapanIklanKiri",
			leftAdPos,
			lobbyCenter,
			"📢 PAPAN IKLAN / EVENT",
			"Tempel gambar / promo game kamu di sini!",
			Color3.fromRGB(77, 166, 255)
		)
		buildLobbyBillboard(
			"PapanIklanKanan",
			rightAdPos,
			lobbyCenter,
			"⭐ INFO UPDATE & VIP",
			"Area iklan kosong — siap pasang banner!",
			Color3.fromRGB(255, 184, 48)
		)

		-- 4 Cozy Glowing Park Lamp Posts around the central plaza
		for _, lp in ipairs({
			Vector3.new(lobbyCenter.X - 16, -2.0, lobbyCenter.Z - 14),
			Vector3.new(lobbyCenter.X + 16, -2.0, lobbyCenter.Z - 14),
			Vector3.new(lobbyCenter.X - 16, -2.0, lobbyCenter.Z + 14),
			Vector3.new(lobbyCenter.X + 16, -2.0, lobbyCenter.Z + 14),
		}) do
			makePart({
				Name = "LampPole",
				Size = Vector3.new(0.75, 10.5, 0.75),
				CFrame = CFrame.new(lp.X, lp.Y + 5.25, lp.Z),
				Color = Color3.fromRGB(48, 54, 76),
				Material = Enum.Material.Metal,
				Parent = lobbyDecor,
			})
			local bulb = makePart({
				Name = "LampBulb",
				Size = Vector3.new(1.8, 1.8, 1.8),
				CFrame = CFrame.new(lp.X, lp.Y + 11.0, lp.Z),
				Color = Color3.fromRGB(255, 224, 130),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = lobbyDecor,
			})
			bulb.Shape = Enum.PartType.Ball
		end

		-- =====================================================================
		-- 🏋️ TAMAN KHUSUS LATIHAN AFK (OUTDOOR SPORTS & JUMP-ROPE GYM PARK!)
		-- =====================================================================
		local afkFolder = Instance.new("Folder")
		afkFolder.Name = "AfkTrainingStations"
		afkFolder.Parent = lobby

		local deckY = -1.3 -- top surface of AfkGymDeck (-1.65 + 0.35)

		-- 1) Wide Athletic Track Road connecting Grand Lobby Plaza (+X) -> AFK Gym Courtyard!
		makePart({
			Name = "AfkGymRoadBase",
			Size = Vector3.new(38, 0.55, 14.8),
			CFrame = CFrame.new(lobbyCenter.X + 80, -1.72, afkRoadZ),
			Color = Color3.fromRGB(235, 228, 212),
			Material = Enum.Material.SmoothPlastic,
			Parent = afkFolder,
		})
		-- Terracotta running track strip down the middle of the road
		makePart({
			Name = "AfkGymTrackStrip",
			Size = Vector3.new(36, 0.12, 10.6),
			CFrame = CFrame.new(lobbyCenter.X + 80, -1.42, afkRoadZ),
			Color = Color3.fromRGB(218, 92, 74),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = afkFolder,
		})
		-- Crisp white running track lane lines + glowing green direction chevrons
		for _, lz in ipairs({ -5.0, -1.7, 1.7, 5.0 }) do
			makePart({
				Name = "TrackLaneLine",
				Size = Vector3.new(34, 0.08, 0.24),
				CFrame = CFrame.new(lobbyCenter.X + 80, -1.35, afkRoadZ + lz),
				Color = Color3.fromRGB(255, 250, 240),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
		end
		for ci = 0, 3 do
			local cx = lobbyCenter.X + 67 + ci * 8.2
			for _, ang in ipairs({ 32, -32 }) do
				makePart({
					Name = "RoadChevron",
					Size = Vector3.new(2.2, 0.09, 0.5),
					CFrame = CFrame.new(cx, -1.34, afkRoadZ + (if ang > 0 then -0.6 else 0.6)) * CFrame.Angles(0, math.rad(ang), 0),
					Color = Color3.fromRGB(90, 255, 155),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = afkFolder,
				})
			end
		end

		-- Road side curbs, wooden planters with bright bushes & flowers + invisible barriers
		for _, rz in ipairs({ -8.0, 8.0 }) do
			makePart({
				Name = "RoadBarrier",
				Size = Vector3.new(20, 28, 1.5),
				CFrame = CFrame.new(lobbyCenter.X + 83, 12, afkRoadZ + rz),
				Color = Color3.fromRGB(255, 255, 255),
				CanCollide = true,
				Parent = afkFolder,
			}).Transparency = 1
			makePart({
				Name = "RoadFence",
				Size = Vector3.new(18, 0.55, 0.45),
				CFrame = CFrame.new(lobbyCenter.X + 83, 0.85, afkRoadZ + rz),
				Color = Color3.fromRGB(214, 155, 92),
				Material = Enum.Material.Wood,
				CanCollide = false,
				Parent = afkFolder,
			})
			for pi = 0, 2 do
				local px = lobbyCenter.X + 75 + pi * 7.5
				makePart({
					Name = "RoadPlanter",
					Size = Vector3.new(4.2, 1.1, 1.8),
					CFrame = CFrame.new(px, -0.9, afkRoadZ + rz * 0.92),
					Color = Color3.fromRGB(165, 108, 62),
					Material = Enum.Material.Wood,
					CanCollide = false,
					Parent = afkFolder,
				})
				local bush = makePart({
					Name = "RoadBush",
					Size = Vector3.new(3.6, 1.4, 1.6),
					CFrame = CFrame.new(px, -0.1, afkRoadZ + rz * 0.92),
					Color = Color3.fromRGB(68, 198, 92),
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					Parent = afkFolder,
				})
				bush.Shape = Enum.PartType.Ball
				local flower = makePart({
					Name = "RoadFlower",
					Size = Vector3.new(0.6, 0.6, 0.6),
					CFrame = CFrame.new(px + 0.8, 0.55, afkRoadZ + rz * 0.92),
					Color = if pi % 2 == 0 then Color3.fromRGB(255, 184, 48) else Color3.fromRGB(255, 95, 125),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = afkFolder,
				})
				flower.Shape = Enum.PartType.Ball
			end
		end

		-- 2) Upgraded Chunky Sports Stadium Entrance Archway!
		for _, gz in ipairs({ -7.6, 7.6 }) do
			-- Layered stone/blue stadium pillar
			makePart({
				Name = "AfkGateBase",
				Size = Vector3.new(2.8, 1.8, 2.8),
				CFrame = CFrame.new(lobbyCenter.X + 75, -0.6, afkRoadZ + gz),
				Color = Color3.fromRGB(38, 44, 72),
				Material = Enum.Material.SmoothPlastic,
				Parent = afkFolder,
			})
			makePart({
				Name = "AfkGatePost",
				Size = Vector3.new(1.8, 10.5, 1.8),
				CFrame = CFrame.new(lobbyCenter.X + 75, 5.1, afkRoadZ + gz),
				Color = Color3.fromRGB(77, 166, 255),
				Material = Enum.Material.SmoothPlastic,
				Parent = afkFolder,
			})
			makePart({
				Name = "AfkGateGoldTrim",
				Size = Vector3.new(2.1, 0.7, 2.1),
				CFrame = CFrame.new(lobbyCenter.X + 75, 9.8, afkRoadZ + gz),
				Color = Color3.fromRGB(255, 184, 48),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
			local topOrb = makePart({
				Name = "AfkGateOrb",
				Size = Vector3.new(1.6, 1.6, 1.6),
				CFrame = CFrame.new(lobbyCenter.X + 75, 11.1, afkRoadZ + gz),
				Color = Color3.fromRGB(56, 217, 108),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = afkFolder,
			})
			topOrb.Shape = Enum.PartType.Ball
		end
		-- Main Arch Roof Beam + Gold Trim + Pennant Flags
		local gateBeam = makePart({
			Name = "AfkGateBeam",
			Size = Vector3.new(2.6, 2.2, 18.2),
			CFrame = CFrame.new(lobbyCenter.X + 75, 9.8, afkRoadZ),
			Color = Color3.fromRGB(30, 34, 62),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = afkFolder,
		})
		makePart({
			Name = "AfkGateNeonStrip",
			Size = Vector3.new(2.8, 0.45, 17.6),
			CFrame = CFrame.new(lobbyCenter.X + 75, 8.75, afkRoadZ),
			Color = Color3.fromRGB(56, 217, 108),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = afkFolder,
		})
		-- Hanging colorful triangular pennant flags under the gate beam
		local pennantColors = {
			Color3.fromRGB(255, 87, 87),
			Color3.fromRGB(255, 184, 48),
			Color3.fromRGB(56, 217, 108),
			Color3.fromRGB(77, 166, 255),
			Color3.fromRGB(165, 95, 255),
		}
		for fi = 1, 7 do
			local fz = afkRoadZ - 6.0 + (fi - 1) * 2.0
			local flag = makePart({
				Name = "GatePennant",
				Size = Vector3.new(0.25, 1.3, 1.1),
				CFrame = CFrame.new(lobbyCenter.X + 75, 7.9, fz) * CFrame.Angles(math.rad(45), 0, 0),
				Color = pennantColors[(fi - 1) % #pennantColors + 1],
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
			flag.CastShadow = false
		end
		local gateBB = Instance.new("BillboardGui")
		gateBB.Size = UDim2.fromOffset(330, 56)
		gateBB.StudsOffset = Vector3.new(0, 2.7, 0)
		gateBB.MaxDistance = 240
		gateBB.Parent = gateBeam
		local gateLbl = Instance.new("TextLabel")
		gateLbl.Size = UDim2.fromScale(1, 1)
		gateLbl.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
		gateLbl.BackgroundTransparency = 0.06
		gateLbl.Font = Enum.Font.GothamBlack
		gateLbl.Text = "BOING! GYM PARK — LATIHAN AFK →"
		gateLbl.TextColor3 = Color3.fromRGB(100, 255, 155)
		gateLbl.TextSize = 15
		gateLbl.Parent = gateBB
		local glc = Instance.new("UICorner")
		glc.CornerRadius = UDim.new(0, 12)
		glc.Parent = gateLbl
		local gls = Instance.new("UIStroke")
		gls.Color = Color3.fromRGB(56, 217, 108)
		gls.Thickness = 2.5
		gls.Parent = gateLbl

		-- 3) Dedicated Sports Court Courtyard Deck (Warm Cream Stone + Blue/Red Athletic Track Walkway!)
		makePart({
			Name = "AfkGymDeck",
			Size = Vector3.new(46, 0.7, 66),
			CFrame = CFrame.new(afkCenter.X, -1.65, afkCenter.Z),
			Color = Color3.fromRGB(238, 232, 218),
			Material = Enum.Material.SmoothPlastic,
			Parent = afkFolder,
		})
		-- North-South Sports Track Walkway in front of the 5 Jump-Rope Bays
		makePart({
			Name = "GymWalkwayTrack",
			Size = Vector3.new(8.5, 0.1, 56),
			CFrame = CFrame.new(afkCenter.X - 5.2, deckY + 0.02, afkCenter.Z),
			Color = Color3.fromRGB(68, 152, 235),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = afkFolder,
		})
		for _, wx in ipairs({ -9.2, -1.2 }) do
			makePart({
				Name = "GymWalkwayTrim",
				Size = Vector3.new(0.35, 0.12, 56),
				CFrame = CFrame.new(afkCenter.X + wx, deckY + 0.03, afkCenter.Z),
				Color = Color3.fromRGB(255, 250, 240),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
		end
		-- Center Court Emblem Circle right where the entrance road meets the walkway
		local courtRing = Instance.new("Part")
		courtRing.Name = "GymCourtEmblem"
		courtRing.Shape = Enum.PartType.Cylinder
		courtRing.Size = Vector3.new(0.14, 9.2, 9.2)
		courtRing.CFrame = CFrame.new(afkCenter.X - 5.2, deckY + 0.05, afkCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		courtRing.Color = Color3.fromRGB(255, 184, 48)
		courtRing.Material = Enum.Material.SmoothPlastic
		courtRing.Anchored = true
		courtRing.CanCollide = false
		courtRing.Parent = afkFolder
		local courtInner = Instance.new("Part")
		courtInner.Name = "GymCourtInner"
		courtInner.Shape = Enum.PartType.Cylinder
		courtInner.Size = Vector3.new(0.16, 7.0, 7.0)
		courtInner.CFrame = CFrame.new(afkCenter.X - 5.2, deckY + 0.06, afkCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		courtInner.Color = Color3.fromRGB(36, 44, 78)
		courtInner.Material = Enum.Material.SmoothPlastic
		courtInner.Anchored = true
		courtInner.CanCollide = false
		courtInner.Parent = afkFolder

		-- 4) Balanced Cozy Park Lamps at the 4 corners + Overhead Festival String Lights!
		local lampCorners = {
			Vector3.new(afkCenter.X - 19, -2.0, afkCenter.Z - 29),
			Vector3.new(afkCenter.X + 19, -2.0, afkCenter.Z - 29),
			Vector3.new(afkCenter.X - 19, -2.0, afkCenter.Z + 29),
			Vector3.new(afkCenter.X + 19, -2.0, afkCenter.Z + 29),
		}
		for _, lp in ipairs(lampCorners) do
			makePart({
				Name = "AfkLampBase",
				Size = Vector3.new(1.8, 1.0, 1.8),
				CFrame = CFrame.new(lp.X, lp.Y + 1.0, lp.Z),
				Color = Color3.fromRGB(36, 40, 62),
				Material = Enum.Material.SmoothPlastic,
				Parent = afkFolder,
			})
			makePart({
				Name = "AfkLampPole",
				Size = Vector3.new(0.75, 11.5, 0.75),
				CFrame = CFrame.new(lp.X, lp.Y + 6.2, lp.Z),
				Color = Color3.fromRGB(48, 54, 76),
				Material = Enum.Material.Metal,
				Parent = afkFolder,
			})
			local bulb = makePart({
				Name = "AfkLampBulb",
				Size = Vector3.new(1.8, 1.8, 1.8),
				CFrame = CFrame.new(lp.X, lp.Y + 12.2, lp.Z),
				Color = Color3.fromRGB(255, 226, 155),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = afkFolder,
			})
			bulb.Shape = Enum.PartType.Ball
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 232, 185)
			pl.Brightness = 0.85
			pl.Range = 28
			pl.Shadows = false
			pl.Parent = bulb
		end

		-- Overhead String Lights & Colorful Pennants spanning across the Gym Courtyard!
		local stringSpans = {
			{ Vector3.new(afkCenter.X - 19, 10.2, afkCenter.Z - 29), Vector3.new(afkCenter.X + 19, 10.2, afkCenter.Z - 29) },
			{ Vector3.new(afkCenter.X - 19, 10.2, afkCenter.Z + 29), Vector3.new(afkCenter.X + 19, 10.2, afkCenter.Z + 29) },
			{ Vector3.new(afkCenter.X - 19, 10.2, afkCenter.Z - 29), Vector3.new(afkCenter.X + 19, 10.2, afkCenter.Z + 29) },
			{ Vector3.new(afkCenter.X + 19, 10.2, afkCenter.Z - 29), Vector3.new(afkCenter.X - 19, 10.2, afkCenter.Z + 29) },
		}
		for sIdx, span in ipairs(stringSpans) do
			local pA, pB = span[1], span[2]
			local dist = (pB - pA).Magnitude
			local mid = (pA + pB) * 0.5
			makePart({
				Name = "FestivalCord",
				Size = Vector3.new(0.14, 0.14, dist),
				CFrame = CFrame.lookAt(mid, pB),
				Color = Color3.fromRGB(45, 48, 66),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
			local bulbCount = if sIdx <= 2 then 7 else 11
			for bi = 1, bulbCount do
				local t = bi / (bulbCount + 1)
				local pos = pA:Lerp(pB, t) - Vector3.new(0, math.sin(t * math.pi) * 1.2, 0)
				local festBulb = makePart({
					Name = "FestivalBulb",
					Size = Vector3.new(0.65, 0.65, 0.65),
					CFrame = CFrame.new(pos),
					Color = pennantColors[(bi + sIdx) % #pennantColors + 1],
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = afkFolder,
				})
				festBulb.Shape = Enum.PartType.Ball
			end
		end

		-- =====================================================================
		-- 🥤 PROP ZONE A (NORTH-WEST): "ENERGY JUICE BAR" + COACH NPC!
		-- =====================================================================
		local jbPos = Vector3.new(afkCenter.X - 16.5, deckY, afkCenter.Z - 19.5)
		-- Wooden kiosk counter + top slab
		makePart({
			Name = "JuiceBarCounter",
			Size = Vector3.new(5.5, 3.2, 10.5),
			CFrame = CFrame.new(jbPos.X, jbPos.Y + 1.6, jbPos.Z),
			Color = Color3.fromRGB(217, 155, 82),
			Material = Enum.Material.Wood,
			Parent = afkFolder,
		})
		makePart({
			Name = "JuiceBarTop",
			Size = Vector3.new(6.2, 0.45, 11.2),
			CFrame = CFrame.new(jbPos.X + 0.2, jbPos.Y + 3.35, jbPos.Z),
			Color = Color3.fromRGB(255, 245, 228),
			Material = Enum.Material.SmoothPlastic,
			Parent = afkFolder,
		})
		-- 4 Corner Awning Posts
		for _, ax in ipairs({ -2.4, 2.4 }) do
			for _, az in ipairs({ -4.8, 4.8 }) do
				makePart({
					Name = "JuiceBarPost",
					Size = Vector3.new(0.55, 5.2, 0.55),
					CFrame = CFrame.new(jbPos.X + ax, jbPos.Y + 5.8, jbPos.Z + az),
					Color = Color3.fromRGB(255, 245, 228),
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					Parent = afkFolder,
				})
			end
		end
		-- Striped Coral Red & Cream Awning Roof
		for si = 0, 5 do
			local sz = jbPos.Z - 4.5 + si * 1.8
			makePart({
				Name = "JuiceAwningStripe",
				Size = Vector3.new(7.4, 0.55, 1.82),
				CFrame = CFrame.new(jbPos.X + 0.4, jbPos.Y + 8.4, sz) * CFrame.Angles(0, 0, math.rad(-10)),
				Color = if si % 2 == 0 then Color3.fromRGB(255, 87, 87) else Color3.fromRGB(255, 245, 228),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
		end
		-- Colorful Smoothie Cups & Blender on the Counter!
		local cupColors = {
			Color3.fromRGB(255, 95, 125),
			Color3.fromRGB(56, 217, 108),
			Color3.fromRGB(255, 184, 48),
			Color3.fromRGB(77, 166, 255),
		}
		for ci, cCol in ipairs(cupColors) do
			local cup = Instance.new("Part")
			cup.Name = "SmoothieCup"
			cup.Shape = Enum.PartType.Cylinder
			cup.Size = Vector3.new(1.1, 0.75, 0.75)
			cup.CFrame = CFrame.new(jbPos.X + 1.8, jbPos.Y + 4.1, jbPos.Z - 3.2 + (ci - 1) * 2.0) * CFrame.Angles(0, 0, math.rad(90))
			cup.Color = cCol
			cup.Material = Enum.Material.SmoothPlastic
			cup.Anchored = true
			cup.CanCollide = false
			cup.Parent = afkFolder
			-- White straw
			makePart({
				Name = "SmoothieStraw",
				Size = Vector3.new(0.12, 0.7, 0.12),
				CFrame = CFrame.new(jbPos.X + 1.8, jbPos.Y + 4.85, jbPos.Z - 3.2 + (ci - 1) * 2.0) * CFrame.Angles(0, 0, math.rad(15)),
				Color = Color3.fromRGB(255, 255, 255),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
		end
		-- Juice Bar Signboard
		local jbSign = makePart({
			Name = "JuiceBarSign",
			Size = Vector3.new(0.5, 1.8, 7.6),
			CFrame = CFrame.new(jbPos.X + 3.2, jbPos.Y + 9.6, jbPos.Z),
			Color = Color3.fromRGB(30, 34, 62),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = afkFolder,
		})
		local jbGui = Instance.new("SurfaceGui")
		jbGui.Face = Enum.NormalId.Right
		jbGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		jbGui.PixelsPerStud = 42
		jbGui.Parent = jbSign
		local jbTxt = Instance.new("TextLabel")
		jbTxt.Size = UDim2.fromScale(1, 1)
		jbTxt.BackgroundTransparency = 1
		jbTxt.Font = Enum.Font.GothamBlack
		jbTxt.Text = "ENERGY JUICE BAR"
		jbTxt.TextColor3 = Color3.fromRGB(255, 215, 70)
		jbTxt.TextScaled = true
		jbTxt.Parent = jbGui

		-- Friendly Gym Coach NPC standing beside the Juice Bar cheering players on!
		local coachPos = Vector3.new(jbPos.X + 4.8, deckY, jbPos.Z + 5.8)
		local coachParts = {
			{ Name = "LegL", Size = Vector3.new(0.9, 2.0, 0.9), Offset = Vector3.new(0, 1.0, -0.5), Color = Color3.fromRGB(36, 44, 78) },
			{ Name = "LegR", Size = Vector3.new(0.9, 2.0, 0.9), Offset = Vector3.new(0, 1.0, 0.5), Color = Color3.fromRGB(36, 44, 78) },
			{ Name = "Torso", Size = Vector3.new(1.1, 2.1, 2.0), Offset = Vector3.new(0, 3.05, 0), Color = Color3.fromRGB(255, 87, 87) },
			{ Name = "ArmL", Size = Vector3.new(0.85, 2.0, 0.85), Offset = Vector3.new(0.2, 3.2, -1.45), Color = Color3.fromRGB(255, 212, 165), Rot = CFrame.Angles(math.rad(-25), 0, math.rad(25)) },
			{ Name = "ArmR", Size = Vector3.new(0.85, 2.0, 0.85), Offset = Vector3.new(0.35, 3.85, 1.45), Color = Color3.fromRGB(255, 212, 165), Rot = CFrame.Angles(math.rad(20), 0, math.rad(135)) },
			{ Name = "Head", Size = Vector3.new(1.35, 1.35, 1.35), Offset = Vector3.new(0, 4.85, 0), Color = Color3.fromRGB(255, 212, 165), Round = true },
			{ Name = "Cap", Size = Vector3.new(1.45, 0.45, 1.45), Offset = Vector3.new(0, 5.55, 0), Color = Color3.fromRGB(77, 166, 255) },
			{ Name = "CapBrim", Size = Vector3.new(0.8, 0.16, 1.35), Offset = Vector3.new(0.75, 5.38, 0), Color = Color3.fromRGB(50, 130, 225) },
		}
		local coachHead: BasePart? = nil
		for _, cp in ipairs(coachParts) do
			local p = makePart({
				Name = "GymCoach_" .. cp.Name,
				Size = cp.Size,
				CFrame = CFrame.new(coachPos + cp.Offset) * (cp.Rot or CFrame.identity),
				Color = cp.Color,
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
			if cp.Round then
				p.Shape = Enum.PartType.Ball
				coachHead = p
			end
		end
		if coachHead then
			local cBB = Instance.new("BillboardGui")
			cBB.Size = UDim2.fromOffset(230, 52)
			cBB.StudsOffset = Vector3.new(0, 2.3, 0)
			cBB.MaxDistance = 80
			cBB.Parent = coachHead
			local cLbl = Instance.new("TextLabel")
			cLbl.Size = UDim2.fromScale(1, 1)
			cLbl.BackgroundColor3 = Color3.fromRGB(255, 250, 240)
			cLbl.Font = Enum.Font.GothamBold
			cLbl.Text = "COACH BOING:\nAyo AFK lompat tali biar makin kuat!"
			cLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
			cLbl.TextSize = 12
			cLbl.Parent = cBB
			local cc = Instance.new("UICorner")
			cc.CornerRadius = UDim.new(0, 10)
			cc.Parent = cLbl
			local cs = Instance.new("UIStroke")
			cs.Color = Color3.fromRGB(30, 27, 58)
			cs.Thickness = 2
			cs.Parent = cLbl
		end

		-- =====================================================================
		-- 🥊 PROP ZONE B (SOUTH-WEST): OUTDOOR GYM EQUIPMENT (PUNCHING BAGS, DUMBBELLS, PLYO BOXES!)
		-- =====================================================================
		local gymPos = Vector3.new(afkCenter.X - 16.2, deckY, afkCenter.Z + 19.5)
		-- Rubber dark-blue gym mat under the equipment
		makePart({
			Name = "GymEquipmentMat",
			Size = Vector3.new(10.5, 0.14, 15.5),
			CFrame = CFrame.new(gymPos.X, gymPos.Y + 0.07, gymPos.Z),
			Color = Color3.fromRGB(44, 52, 82),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = afkFolder,
		})

		-- Punching Bag Frame + 2 Colorful Punching Bags (Coral Red & Sky Blue)
		for _, pz in ipairs({ -4.5, 0.5 }) do
			makePart({
				Name = "BagStandPost",
				Size = Vector3.new(0.6, 8.2, 0.6),
				CFrame = CFrame.new(gymPos.X - 3.6, gymPos.Y + 4.1, gymPos.Z + pz),
				Color = Color3.fromRGB(36, 40, 58),
				Material = Enum.Material.Metal,
				Parent = afkFolder,
			})
		end
		makePart({
			Name = "BagStandBeam",
			Size = Vector3.new(3.6, 0.6, 5.8),
			CFrame = CFrame.new(gymPos.X - 2.1, gymPos.Y + 8.0, gymPos.Z - 2.0),
			Color = Color3.fromRGB(36, 40, 58),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = afkFolder,
		})
		for bi, bagInfo in ipairs({
			{ Z = -3.4, Color = Color3.fromRGB(255, 87, 87) },
			{ Z = -0.6, Color = Color3.fromRGB(77, 166, 255) },
		}) do
			-- Chain
			makePart({
				Name = "BagChain_" .. bi,
				Size = Vector3.new(0.18, 1.5, 0.18),
				CFrame = CFrame.new(gymPos.X - 1.2, gymPos.Y + 7.1, gymPos.Z + bagInfo.Z),
				Color = Color3.fromRGB(210, 215, 228),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = afkFolder,
			})
			local bag = Instance.new("Part")
			bag.Name = "PunchingBag_" .. bi
			bag.Shape = Enum.PartType.Cylinder
			bag.Size = Vector3.new(4.2, 1.9, 1.9)
			bag.CFrame = CFrame.new(gymPos.X - 1.2, gymPos.Y + 4.4, gymPos.Z + bagInfo.Z) * CFrame.Angles(0, 0, math.rad(90))
			bag.Color = bagInfo.Color
			bag.Material = Enum.Material.SmoothPlastic
			bag.Anchored = true
			bag.Parent = afkFolder
			-- White athletic stripe around the bag
			local stripe = Instance.new("Part")
			stripe.Name = "BagStripe_" .. bi
			stripe.Shape = Enum.PartType.Cylinder
			stripe.Size = Vector3.new(0.55, 1.98, 1.98)
			stripe.CFrame = CFrame.new(gymPos.X - 1.2, gymPos.Y + 4.9, gymPos.Z + bagInfo.Z) * CFrame.Angles(0, 0, math.rad(90))
			stripe.Color = Color3.fromRGB(255, 250, 240)
			stripe.Material = Enum.Material.SmoothPlastic
			stripe.Anchored = true
			stripe.CanCollide = false
			stripe.Parent = afkFolder
		end

		-- Chunky Dumbbell Rack with 3 Giant Cartoon Dumbbells!
		makePart({
			Name = "DumbbellRack",
			Size = Vector3.new(2.2, 2.0, 6.2),
			CFrame = CFrame.new(gymPos.X - 2.6, gymPos.Y + 1.0, gymPos.Z + 4.4),
			Color = Color3.fromRGB(36, 40, 58),
			Material = Enum.Material.Metal,
			Parent = afkFolder,
		})
		for di = 0, 2 do
			local dz = gymPos.Z + 2.4 + di * 2.0
			local weightScale = 0.8 + di * 0.25
			local dCol = if di == 0 then Color3.fromRGB(56, 217, 108) elseif di == 1 then Color3.fromRGB(77, 166, 255) else Color3.fromRGB(255, 184, 48)
			-- Handle bar
			local bar = Instance.new("Part")
			bar.Name = "DumbbellBar"
			bar.Shape = Enum.PartType.Cylinder
			bar.Size = Vector3.new(2.4, 0.28, 0.28)
			bar.CFrame = CFrame.new(gymPos.X - 2.6, gymPos.Y + 2.45, dz)
			bar.Color = Color3.fromRGB(220, 225, 238)
			bar.Material = Enum.Material.Metal
			bar.Anchored = true
			bar.CanCollide = false
			bar.Parent = afkFolder
			for _, wx in ipairs({ -1.0, 1.0 }) do
				local plate = Instance.new("Part")
				plate.Name = "DumbbellPlate"
				plate.Shape = Enum.PartType.Cylinder
				plate.Size = Vector3.new(0.45, 1.3 * weightScale, 1.3 * weightScale)
				plate.CFrame = CFrame.new(gymPos.X - 2.6 + wx, gymPos.Y + 2.45, dz)
				plate.Color = dCol
				plate.Material = Enum.Material.SmoothPlastic
				plate.Anchored = true
				plate.CanCollide = false
				plate.Parent = afkFolder
			end
		end

		-- 3 Stepped Colorful Plyo Agility Jump Boxes!
		local plyoSpecs = {
			{ H = 1.4, Z = -4.2, Col = Color3.fromRGB(56, 217, 108) },
			{ H = 2.2, Z = -1.6, Col = Color3.fromRGB(255, 184, 48) },
			{ H = 3.0, Z = 1.0, Col = Color3.fromRGB(255, 87, 87) },
		}
		for _, ps in ipairs(plyoSpecs) do
			makePart({
				Name = "PlyoBox",
				Size = Vector3.new(2.4, ps.H, 2.2),
				CFrame = CFrame.new(gymPos.X + 2.8, gymPos.Y + ps.H * 0.5, gymPos.Z + ps.Z),
				Color = ps.Col,
				Material = Enum.Material.SmoothPlastic,
				Parent = afkFolder,
			})
			makePart({
				Name = "PlyoBoxTop",
				Size = Vector3.new(2.5, 0.18, 2.3),
				CFrame = CFrame.new(gymPos.X + 2.8, gymPos.Y + ps.H + 0.08, gymPos.Z + ps.Z),
				Color = Color3.fromRGB(36, 40, 58),
				Material = Enum.Material.SmoothPlastic,
				Parent = afkFolder,
			})
		end

		-- =====================================================================
		-- 🪑 SPECTATOR BENCHES (WITH REAL ROBLOX SEATS!) FACING THE JUMP-ROPE BAYS
		-- =====================================================================
		for _, bz in ipairs({ -10.5, 10.5 }) do
			local bx = afkCenter.X - 12.2
			-- Wooden seat plank (actual Seat so players can sit & chill!)
			local seat = Instance.new("Seat")
			seat.Name = "GymBenchSeat"
			seat.Size = Vector3.new(2.0, 0.4, 6.2)
			seat.CFrame = CFrame.new(bx, deckY + 1.45, afkCenter.Z + bz) * CFrame.Angles(0, math.rad(-90), 0)
			seat.Color = Color3.fromRGB(217, 155, 82)
			seat.Material = Enum.Material.Wood
			seat.Anchored = true
			seat.Parent = afkFolder
			-- Backrest
			makePart({
				Name = "GymBenchBack",
				Size = Vector3.new(0.35, 1.4, 6.2),
				CFrame = CFrame.new(bx - 0.9, deckY + 2.25, afkCenter.Z + bz),
				Color = Color3.fromRGB(217, 155, 82),
				Material = Enum.Material.Wood,
				Parent = afkFolder,
			})
			for _, lz in ipairs({ -2.4, 2.4 }) do
				makePart({
					Name = "GymBenchLeg",
					Size = Vector3.new(1.8, 1.35, 0.4),
					CFrame = CFrame.new(bx, deckY + 0.68, afkCenter.Z + bz + lz),
					Color = Color3.fromRGB(48, 54, 76),
					Material = Enum.Material.Metal,
					Parent = afkFolder,
				})
			end
		end

		-- =====================================================================
		-- 🏆 PROP ZONE C (NORTH END): CHAMPION TROPHY PODIUM & MOTIVATION BOARD!
		-- =====================================================================
		local podPos = Vector3.new(afkCenter.X - 4.5, deckY, afkCenter.Z - 29.5)
		local podSteps = {
			{ X = -3.4, H = 1.6, Col = Color3.fromRGB(198, 206, 224), Num = "2" },
			{ X = 0, H = 2.6, Col = Color3.fromRGB(255, 196, 48), Num = "1" },
			{ X = 3.4, H = 1.2, Col = Color3.fromRGB(214, 134, 76), Num = "3" },
		}
		for _, st in ipairs(podSteps) do
			makePart({
				Name = "TrophyPodium_" .. st.Num,
				Size = Vector3.new(3.2, st.H, 3.2),
				CFrame = CFrame.new(podPos.X + st.X, podPos.Y + st.H * 0.5, podPos.Z),
				Color = st.Col,
				Material = Enum.Material.SmoothPlastic,
				Parent = afkFolder,
			})
		end
		-- Giant Golden Cup Trophy on #1 Podium!
		local tStem = Instance.new("Part")
		tStem.Name = "TrophyBase"
		tStem.Shape = Enum.PartType.Cylinder
		tStem.Size = Vector3.new(0.8, 1.8, 1.8)
		tStem.CFrame = CFrame.new(podPos.X, podPos.Y + 3.0, podPos.Z) * CFrame.Angles(0, 0, math.rad(90))
		tStem.Color = Color3.fromRGB(36, 40, 62)
		tStem.Material = Enum.Material.SmoothPlastic
		tStem.Anchored = true
		tStem.Parent = afkFolder
		local tCup = Instance.new("Part")
		tCup.Name = "TrophyCup"
		tCup.Shape = Enum.PartType.Ball
		tCup.Size = Vector3.new(2.2, 2.5, 2.2)
		tCup.CFrame = CFrame.new(podPos.X, podPos.Y + 4.7, podPos.Z)
		tCup.Color = Color3.fromRGB(255, 204, 48)
		tCup.Material = Enum.Material.Metal
		tCup.Anchored = true
		tCup.Parent = afkFolder
		local tStar = makePart({
			Name = "TrophyGlow",
			Size = Vector3.new(0.9, 0.9, 0.9),
			CFrame = CFrame.new(podPos.X, podPos.Y + 6.4, podPos.Z) * CFrame.Angles(math.rad(45), math.rad(45), 0),
			Color = Color3.fromRGB(255, 230, 95),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = afkFolder,
		})

		-- =====================================================================
		-- 🌿 PROP ZONE D (SOUTH END): COZY CHILL & STRETCHING PERGOLA GAZEBO!
		-- =====================================================================
		local gazPos = Vector3.new(afkCenter.X - 4.5, deckY, afkCenter.Z + 28.5)
		makePart({
			Name = "GazeboDeck",
			Size = Vector3.new(11.5, 0.25, 6.5),
			CFrame = CFrame.new(gazPos.X, gazPos.Y + 0.12, gazPos.Z),
			Color = Color3.fromRGB(196, 144, 88),
			Material = Enum.Material.Wood,
			Parent = afkFolder,
		})
		for _, gx in ipairs({ -5.2, 5.2 }) do
			for _, gz in ipairs({ -2.8, 2.8 }) do
				makePart({
					Name = "GazeboPost",
					Size = Vector3.new(0.6, 6.4, 0.6),
					CFrame = CFrame.new(gazPos.X + gx, gazPos.Y + 3.3, gazPos.Z + gz),
					Color = Color3.fromRGB(168, 114, 62),
					Material = Enum.Material.Wood,
					Parent = afkFolder,
				})
			end
		end
		-- Pergola slatted beams on top
		for bi = -4, 4 do
			makePart({
				Name = "GazeboSlat",
				Size = Vector3.new(0.45, 0.45, 6.6),
				CFrame = CFrame.new(gazPos.X + bi * 1.25, gazPos.Y + 6.65, gazPos.Z),
				Color = Color3.fromRGB(196, 144, 88),
				Material = Enum.Material.Wood,
				CanCollide = false,
				Parent = afkFolder,
			})
		end
		-- 2 Colorful Yoga / Stretching Mats + Water Cooler inside the Gazebo!
		for mi, mInfo in ipairs({
			{ X = -2.4, Col = Color3.fromRGB(77, 166, 255) },
			{ X = 1.2, Col = Color3.fromRGB(255, 110, 145) },
		}) do
			makePart({
				Name = "YogaMat_" .. mi,
				Size = Vector3.new(2.2, 0.12, 4.4),
				CFrame = CFrame.new(gazPos.X + mInfo.X, gazPos.Y + 0.3, gazPos.Z),
				Color = mInfo.Col,
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
		end
		-- Water Cooler Dispenser
		makePart({
			Name = "WaterCoolerBody",
			Size = Vector3.new(1.3, 2.4, 1.3),
			CFrame = CFrame.new(gazPos.X + 4.0, gazPos.Y + 1.45, gazPos.Z - 1.5),
			Color = Color3.fromRGB(245, 248, 255),
			Material = Enum.Material.SmoothPlastic,
			Parent = afkFolder,
		})
		local jug = Instance.new("Part")
		jug.Name = "WaterCoolerJug"
		jug.Shape = Enum.PartType.Cylinder
		jug.Size = Vector3.new(1.6, 1.25, 1.25)
		jug.CFrame = CFrame.new(gazPos.X + 4.0, gazPos.Y + 3.4, gazPos.Z - 1.5) * CFrame.Angles(0, 0, math.rad(90))
		jug.Color = Color3.fromRGB(95, 210, 255)
		jug.Material = Enum.Material.Glass
		jug.Transparency = 0.25
		jug.Anchored = true
		jug.Parent = afkFolder

		-- Overhead Neon Sign Banner inside the AFK Courtyard
		local afkBannerPart = makePart({
			Name = "AfkZoneBanner",
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(afkCenter.X + 6, 10.6, afkCenter.Z),
			Color = Color3.fromRGB(255, 184, 48),
			CanCollide = false,
			Parent = afkFolder,
		})
		afkBannerPart.Transparency = 1
		local afkZoneBB = Instance.new("BillboardGui")
		afkZoneBB.Size = UDim2.fromOffset(400, 56)
		afkZoneBB.MaxDistance = 240
		afkZoneBB.Parent = afkBannerPart
		local afkZoneLbl = Instance.new("TextLabel")
		afkZoneLbl.Size = UDim2.fromScale(1, 1)
		afkZoneLbl.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
		afkZoneLbl.BackgroundTransparency = 0.06
		afkZoneLbl.Font = Enum.Font.GothamBlack
		afkZoneLbl.Text = "PILIH ALAT LOMPAT TALI — BERDIRI UNTUK AFK!"
		afkZoneLbl.TextColor3 = Color3.fromRGB(255, 215, 90)
		afkZoneLbl.TextSize = 15
		afkZoneLbl.Parent = afkZoneBB
		local azc = Instance.new("UICorner")
		azc.CornerRadius = UDim.new(0, 12)
		azc.Parent = afkZoneLbl
		local azs = Instance.new("UIStroke")
		azs.Color = Color3.fromRGB(255, 184, 48)
		azs.Thickness = 2.5
		azs.Parent = afkZoneLbl

		-- =====================================================================
		-- 5) 5 Separated & Distinct Themed Mini-Arena Bays (with Overhead Arches & Unique Props!)
		-- =====================================================================
		local bayThemes = {
			{ FloorCol = Color3.fromRGB(82, 168, 86), FloorMat = Enum.Material.Grass, WallCol = Color3.fromRGB(165, 112, 64), WallMat = Enum.Material.Wood },
			{ FloorCol = Color3.fromRGB(58, 128, 212), FloorMat = Enum.Material.SmoothPlastic, WallCol = Color3.fromRGB(220, 234, 250), WallMat = Enum.Material.Metal },
			{ FloorCol = Color3.fromRGB(54, 58, 82), FloorMat = Enum.Material.DiamondPlate, WallCol = Color3.fromRGB(255, 184, 48), WallMat = Enum.Material.Metal },
			{ FloorCol = Color3.fromRGB(38, 30, 42), FloorMat = Enum.Material.Slate, WallCol = Color3.fromRGB(255, 87, 87), WallMat = Enum.Material.Metal },
			{ FloorCol = Color3.fromRGB(24, 18, 52), FloorMat = Enum.Material.SmoothPlastic, WallCol = Color3.fromRGB(145, 85, 255), WallMat = Enum.Material.Neon },
		}

		for idx, tier in ipairs(BounceConfig.AFK_TRAINERS) do
			local sx = afkCenter.X + 7
			local sz = afkCenter.Z + (idx - 3) * 12.2
			local basePos = Vector3.new(sx, -1.3, sz)
			local theme = bayThemes[idx] or bayThemes[1]
			local pillarH = 4.6 + idx * 0.45

			-- Distinct Individual Mini-Arena Floor Bay (14.5x10.2 studs, separated cleanly from neighbors!)
			makePart({
				Name = tier.Id .. "_BayFloor",
				Size = Vector3.new(14.5, 0.35, 10.2),
				CFrame = CFrame.new(basePos.X, basePos.Y + 0.15, basePos.Z),
				Color = theme.FloorCol,
				Material = theme.FloorMat,
				Parent = afkFolder,
			})

			-- Side Divider Low Walls + Back Accent Wall + 4 Tier Corner Pillars + Overhead Entry Arch!
			for _, dz in ipairs({ -5.2, 5.2 }) do
				makePart({
					Name = tier.Id .. "_Divider",
					Size = Vector3.new(14.5, 1.4, 0.45),
					CFrame = CFrame.new(basePos.X, basePos.Y + 0.85, basePos.Z + dz),
					Color = theme.WallCol,
					Material = theme.WallMat,
					CanCollide = false,
					Parent = afkFolder,
				})
			end
			makePart({
				Name = tier.Id .. "_BackPanel",
				Size = Vector3.new(0.6, 4.8, 10.6),
				CFrame = CFrame.new(basePos.X + 7.2, basePos.Y + 2.4, basePos.Z),
				Color = theme.WallCol,
				Material = theme.WallMat,
				CanCollide = false,
				Parent = afkFolder,
			})
			-- Glowing Tier Stripe along the Back Panel
			makePart({
				Name = tier.Id .. "_BackGlow",
				Size = Vector3.new(0.75, 0.45, 9.6),
				CFrame = CFrame.new(basePos.X + 7.15, basePos.Y + 4.3, basePos.Z),
				Color = tier.AccentColor,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = afkFolder,
			})
			for _, px in ipairs({ -7.0, 7.0 }) do
				for _, pz in ipairs({ -5.1, 5.1 }) do
					makePart({
						Name = tier.Id .. "_Pillar",
						Size = Vector3.new(0.85, pillarH, 0.85),
						CFrame = CFrame.new(basePos.X + px, basePos.Y + pillarH * 0.5, basePos.Z + pz),
						Color = theme.WallCol,
						Material = theme.WallMat,
						CanCollide = false,
						Parent = afkFolder,
					})
					local cap = makePart({
						Name = tier.Id .. "_Cap",
						Size = Vector3.new(1.0, 0.65, 1.0),
						CFrame = CFrame.new(basePos.X + px, basePos.Y + pillarH + 0.35, basePos.Z + pz),
						Color = tier.AccentColor,
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = afkFolder,
					})
					cap.Shape = Enum.PartType.Ball
				end
			end
			-- Overhead Front Arch Beam bridging the 2 front pillars of each Bay
			makePart({
				Name = tier.Id .. "_FrontArch",
				Size = Vector3.new(0.9, 0.7, 10.6),
				CFrame = CFrame.new(basePos.X - 7.0, basePos.Y + pillarH - 0.2, basePos.Z),
				Color = theme.WallCol,
				Material = theme.WallMat,
				CanCollide = false,
				Parent = afkFolder,
			})
			makePart({
				Name = tier.Id .. "_ArchNeon",
				Size = Vector3.new(1.0, 0.28, 9.2),
				CFrame = CFrame.new(basePos.X - 7.0, basePos.Y + pillarH - 0.65, basePos.Z),
				Color = tier.AccentColor,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = afkFolder,
			})

			-- Unique Decorative Side Props inside each Bay (rear corners) so every Tier feels distinct!
			for _, cz in ipairs({ -3.6, 3.6 }) do
				if idx == 1 then
					-- Tier 1: Potted park shrubs with yellow flowers
					makePart({
						Name = "Bay1Pot",
						Size = Vector3.new(1.4, 1.0, 1.4),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 0.8, basePos.Z + cz),
						Color = Color3.fromRGB(165, 102, 58),
						Material = Enum.Material.Wood,
						CanCollide = false,
						Parent = afkFolder,
					})
					local sh = makePart({
						Name = "Bay1Shrub",
						Size = Vector3.new(1.8, 1.6, 1.8),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 1.8, basePos.Z + cz),
						Color = Color3.fromRGB(68, 205, 95),
						Material = Enum.Material.SmoothPlastic,
						CanCollide = false,
						Parent = afkFolder,
					})
					sh.Shape = Enum.PartType.Ball
				elseif idx == 2 then
					-- Tier 2: Bright Sport Agility Cones
					makePart({
						Name = "Bay2ConeBase",
						Size = Vector3.new(1.3, 0.25, 1.3),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 0.45, basePos.Z + cz),
						Color = Color3.fromRGB(255, 145, 40),
						Material = Enum.Material.SmoothPlastic,
						CanCollide = false,
						Parent = afkFolder,
					})
					makePart({
						Name = "Bay2ConeTop",
						Size = Vector3.new(0.75, 1.5, 0.75),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 1.25, basePos.Z + cz),
						Color = Color3.fromRGB(255, 145, 40),
						Material = Enum.Material.SmoothPlastic,
						CanCollide = false,
						Parent = afkFolder,
					})
				elseif idx == 3 then
					-- Tier 3: Stacked Gold Weight Plates
					for wi = 0, 2 do
						local wp = Instance.new("Part")
						wp.Name = "Bay3Plate"
						wp.Shape = Enum.PartType.Cylinder
						wp.Size = Vector3.new(0.45, 2.0 - wi * 0.35, 2.0 - wi * 0.35)
						wp.CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 0.55 + wi * 0.46, basePos.Z + cz) * CFrame.Angles(0, 0, math.rad(90))
						wp.Color = Color3.fromRGB(255, 184, 48)
						wp.Material = Enum.Material.Metal
						wp.Anchored = true
						wp.CanCollide = false
						wp.Parent = afkFolder
					end
				elseif idx == 4 then
					-- Tier 4: Glowing Fire Ember Braziers
					makePart({
						Name = "Bay4Brazier",
						Size = Vector3.new(1.5, 1.6, 1.5),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 1.1, basePos.Z + cz),
						Color = Color3.fromRGB(40, 34, 44),
						Material = Enum.Material.Metal,
						CanCollide = false,
						Parent = afkFolder,
					})
					local ember = makePart({
						Name = "Bay4Flame",
						Size = Vector3.new(1.1, 1.3, 1.1),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 2.3, basePos.Z + cz) * CFrame.Angles(0, math.rad(45), 0),
						Color = Color3.fromRGB(255, 95, 45),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = afkFolder,
					})
					local f = Instance.new("Fire")
					f.Size = 3
					f.Heat = 6
					f.Color = Color3.fromRGB(255, 130, 40)
					f.SecondaryColor = Color3.fromRGB(255, 55, 55)
					f.Parent = ember
				elseif idx == 5 then
					-- Tier 5: Floating Cosmic Neon Crystals
					makePart({
						Name = "Bay5Crystal",
						Size = Vector3.new(1.0, 2.2, 1.0),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 2.6, basePos.Z + cz) * CFrame.Angles(math.rad(20), math.rad(45), math.rad(15)),
						Color = Color3.fromRGB(165, 95, 255),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = afkFolder,
					})
				end
			end

			-- Tier 5 Cosmic Bonus: Floating Neon Halo Overhead!
			if idx == 5 then
				local halo = Instance.new("Part")
				halo.Name = "CosmicBayHalo"
				halo.Shape = Enum.PartType.Cylinder
				halo.Size = Vector3.new(0.3, 8.8, 8.8)
				halo.CFrame = CFrame.new(basePos.X, basePos.Y + 8.6, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
				halo.Color = Color3.fromRGB(165, 85, 255)
				halo.Material = Enum.Material.Neon
				halo.Transparency = 0.25
				halo.Anchored = true
				halo.CanCollide = false
				halo.Parent = afkFolder
			end

			-- Chunky octagonal/round training base
			local tBase = Instance.new("Part")
			tBase.Name = tier.Id .. "_Base"
			tBase.Shape = Enum.PartType.Cylinder
			tBase.Size = Vector3.new(0.8, 6.8, 6.8)
			tBase.CFrame = CFrame.new(basePos.X, basePos.Y + 0.4, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
			tBase.Color = Color3.fromRGB(30, 34, 56)
			tBase.Material = Enum.Material.SmoothPlastic
			tBase.Anchored = true
			tBase.Parent = afkFolder

			-- Glowing Neon Rim Ring
			local tRim = Instance.new("Part")
			tRim.Name = tier.Id .. "_Rim"
			tRim.Shape = Enum.PartType.Cylinder
			tRim.Size = Vector3.new(0.35, 7.2, 7.2)
			tRim.CFrame = CFrame.new(basePos.X, basePos.Y + 0.72, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
			tRim.Color = tier.AccentColor
			tRim.Material = Enum.Material.Neon
			tRim.Anchored = true
			tRim.CanCollide = false
			tRim.Parent = afkFolder

			-- Interactive Bouncy Training Pad
			local tPad = Instance.new("Part")
			tPad.Name = tier.Id
			tPad.Shape = Enum.PartType.Cylinder
			tPad.Size = Vector3.new(0.45, 5.8, 5.8)
			tPad.CFrame = CFrame.new(basePos.X, basePos.Y + 0.92, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
			tPad.Color = tier.AccentColor
			tPad.Material = tier.PadMaterial
			tPad.Anchored = true
			tPad.CanCollide = true
			tPad:SetAttribute("TrainerId", tier.Id)
			tPad:SetAttribute("MinSkill", tier.MinSkill)
			tPad:SetAttribute("SkillPerSec", tier.SkillPerSec)
			tPad.Parent = afkFolder

			local padLight = Instance.new("PointLight")
			padLight.Color = tier.AccentColor
			padLight.Brightness = 0.55
			padLight.Range = 12
			padLight.Shadows = false
			padLight.Parent = tPad

			-- Floating Info Sign above each AFK Station
			local sBB = Instance.new("BillboardGui")
			sBB.Size = UDim2.fromOffset(180, 70)
			sBB.StudsOffset = Vector3.new(0, 4.9, 0)
			sBB.MaxDistance = 120
			sBB.Parent = tPad

			local sFrame = Instance.new("Frame")
			sFrame.Size = UDim2.fromScale(1, 1)
			sFrame.BackgroundColor3 = Color3.fromRGB(22, 25, 44)
			sFrame.BackgroundTransparency = 0.1
			sFrame.Parent = sBB
			local sfC = Instance.new("UICorner")
			sfC.CornerRadius = UDim.new(0, 12)
			sfC.Parent = sFrame
			local sfS = Instance.new("UIStroke")
			sfS.Color = tier.AccentColor
			sfS.Thickness = 2.4
			sfS.Parent = sFrame

			local nameL = Instance.new("TextLabel")
			nameL.BackgroundTransparency = 1
			nameL.Size = UDim2.new(1, -8, 0, 22)
			nameL.Position = UDim2.fromOffset(4, 4)
			nameL.Font = Enum.Font.GothamBlack
			nameL.Text = tier.Name
			nameL.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameL.TextScaled = true
			nameL.Parent = sFrame

			local rateL = Instance.new("TextLabel")
			rateL.BackgroundTransparency = 1
			rateL.Size = UDim2.new(1, -8, 0, 20)
			rateL.Position = UDim2.fromOffset(4, 26)
			rateL.Font = Enum.Font.GothamBlack
			rateL.Text = string.format("⚡ +%d Skill / detik", tier.SkillPerSec)
			rateL.TextColor3 = tier.AccentColor
			rateL.TextSize = 13
			rateL.Parent = sFrame

			local reqL = Instance.new("TextLabel")
			reqL.BackgroundTransparency = 1
			reqL.Size = UDim2.new(1, -8, 0, 18)
			reqL.Position = UDim2.fromOffset(4, 47)
			reqL.Font = Enum.Font.GothamBold
			reqL.Text = if tier.MinSkill == 0 then "GRATIS (Semua Pemain)" else string.format("Min %d Skill", tier.MinSkill)
			reqL.TextColor3 = Color3.fromRGB(215, 222, 245)
			reqL.TextSize = 11
			reqL.Parent = sFrame
		end
	end

	return bedModel
end

local function getBedStandCFrame(bedModel: Model): CFrame
	local primary = bedModel.PrimaryPart or bedModel:FindFirstChildWhichIsA("BasePart")
	if not primary then
		return CFrame.new(0, 6, 0)
	end
	local topY = primary.Position.Y + primary.Size.Y * 0.5 + 3.2
	return CFrame.new(primary.Position.X, topY, primary.Position.Z)
end

local function loadProfile(player: Player): PlayerSaveData
	local profile = createDefaultProfile()
	if not dataStore then
		return profile
	end

	local key = "player_" .. tostring(player.UserId)
	local ok, saved = pcall(function()
		return dataStore:GetAsync(key)
	end)

	if not ok then
		if not dataStoreWarned then
			dataStoreWarned = true
			warn("[BounceServer] DataStore GetAsync failed (enable 'Studio Access to API Services' in Game Settings). Using local session data.")
		end
		return profile
	end

	if type(saved) == "table" then
		if type(saved.BestHeight) == "number" then
			profile.BestHeight = math.clamp(math.floor(saved.BestHeight), 0, BounceConfig.MAX_HEIGHT_METERS)
		end
		if type(saved.Coins) == "number" then
			profile.Coins = math.max(0, math.floor(saved.Coins))
		end
		if type(saved.Rebirths) == "number" then
			profile.Rebirths = math.clamp(math.floor(saved.Rebirths), 0, 99)
		end
		if type(saved.OwnedBeds) == "table" then
			for bedId, owned in pairs(saved.OwnedBeds) do
				if type(bedId) == "string" and owned == true then
					profile.OwnedBeds[bedId] = true
				end
			end
		end
		profile.OwnedBeds.KasurKapuk = true

		if type(saved.EquippedBed) == "string" and profile.OwnedBeds[saved.EquippedBed] then
			profile.EquippedBed = saved.EquippedBed
		end

		if type(saved.OwnedShoes) == "table" then
			for id, owned in pairs(saved.OwnedShoes) do
				if type(id) == "string" and owned == true then
					profile.OwnedShoes[id] = true
				end
			end
		end
		profile.OwnedShoes.SandalJepit = true
		if type(saved.EquippedShoe) == "string" and profile.OwnedShoes[saved.EquippedShoe] then
			profile.EquippedShoe = saved.EquippedShoe
		end

		if type(saved.OwnedWings) == "table" then
			for id, owned in pairs(saved.OwnedWings) do
				if type(id) == "string" and owned == true then
					profile.OwnedWings[id] = true
				end
			end
		end
		profile.OwnedWings.TanpaSayap = true
		if type(saved.EquippedWing) == "string" and profile.OwnedWings[saved.EquippedWing] then
			profile.EquippedWing = saved.EquippedWing
		end

		if type(saved.OwnedPets) == "table" then
			for id, val in pairs(saved.OwnedPets) do
				if type(id) == "string" then
					if type(val) == "number" and val > 0 then
						profile.OwnedPets[id] = math.floor(val)
					elseif val == true then
						profile.OwnedPets[id] = 1
					end
				end
			end
		end
		if type(saved.PetEvolves) == "table" then
			for id, lvl in pairs(saved.PetEvolves) do
				if type(id) == "string" and type(lvl) == "number" then
					profile.PetEvolves[id] = math.clamp(math.floor(lvl), 0, BounceConfig.PET_MAX_EVOLVE)
				end
			end
		end
		if type(saved.EquippedPet) == "string" and (profile.OwnedPets[saved.EquippedPet] or 0) > 0 then
			profile.EquippedPet = saved.EquippedPet
		end

		if type(saved.JumpSkill) == "number" then
			profile.JumpSkill = math.max(0, math.floor(saved.JumpSkill))
		end
		if type(saved.LoginStreak) == "number" then
			profile.LoginStreak = math.clamp(math.floor(saved.LoginStreak), 0, #BounceConfig.DAILY_LOGIN_REWARDS)
		end
		if type(saved.DailyLoginClaimedDay) == "number" then
			profile.DailyLoginClaimedDay = math.floor(saved.DailyLoginClaimedDay)
		end
		if type(saved.HasDoubleCoins) == "boolean" then
			profile.HasDoubleCoins = saved.HasDoubleCoins
		end
		if type(saved.HasVIP) == "boolean" then
			profile.HasVIP = saved.HasVIP
		end
		if type(saved.TotalRuns) == "number" then
			profile.TotalRuns = math.max(0, math.floor(saved.TotalRuns))
		end
		if type(saved.TotalPerfects) == "number" then
			profile.TotalPerfects = math.max(0, math.floor(saved.TotalPerfects))
		end
		if type(saved.CareerClaimed) == "table" then
			for cId, cl in pairs(saved.CareerClaimed) do
				if type(cId) == "string" and cl == true then
					profile.CareerClaimed[cId] = true
				end
			end
		end

		local today = getCurrentUtcDay()
		if type(saved.MissionResetDay) == "number" and math.floor(saved.MissionResetDay) == today then
			profile.MissionResetDay = today
			if type(saved.MissionProgress) == "table" then
				for mId, val in pairs(saved.MissionProgress) do
					if type(mId) == "string" and type(val) == "number" then
						profile.MissionProgress[mId] = math.max(0, val)
					end
				end
			end
			if type(saved.MissionClaimed) == "table" then
				for mId, cl in pairs(saved.MissionClaimed) do
					if type(mId) == "string" and cl == true then
						profile.MissionClaimed[mId] = true
					end
				end
			end
		else
			profile.MissionResetDay = today
			profile.MissionProgress = {}
			profile.MissionClaimed = {}
		end

		if type(saved.UnlockedEndings) == "table" then
			for endingId, unlocked in pairs(saved.UnlockedEndings) do
				if type(endingId) == "string" and unlocked == true then
					profile.UnlockedEndings[endingId] = true
				end
			end
		end
	end

	-- Sync real Roblox Game Passes even for brand-new players (saved == nil)!
	if BounceConfig.MONETIZATION.DoubleCoinsPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.DoubleCoinsPassId)
		end)
		if okPass and owns then
			profile.HasDoubleCoins = true
		end
	end
	if BounceConfig.MONETIZATION.VipPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.VipPassId)
		end)
		if okPass and owns then
			profile.HasVIP = true
		end
	end

	return profile
end

local function saveProfile(player: Player): ()
	local profile = playerProfiles[player]
	if not profile or not dataStore then
		return
	end

	local key = "player_" .. tostring(player.UserId)
	local ok, err = pcall(function()
		dataStore:SetAsync(key, profile)
	end)
	if not ok and not dataStoreWarned then
		dataStoreWarned = true
		warn("[BounceServer] DataStore SetAsync fallback:", err)
	end
end

-- Initialize world & remotes
ensureBaseplate()
-- Populate ReplicatedStorage BedModels / PropModels / EnvModels FIRST so Lobby 3D Shops, Trees & Displays load immediately!
local updateStatsRemote, setBouncingRemote, unlockEndingRemote, afkTrainRemote, monetizationEvent, getProfileFunc, finishRunFunc, buyOrEquipBedFunc, rebirthFunc, adminActionFunc, claimDailyLoginFunc, claimDailyMissionFunc, requestMonetizationFunc, hatchEggFunc, equipPetFunc, evolvePetFunc = ensureRemotes()
local bounceBed = ensureBounceBed()

local function updateLeaderstats(player: Player, profile: PlayerSaveData): ()
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return
	end
	local bestVal = leaderstats:FindFirstChild("BestHeight")
	if bestVal and bestVal:IsA("IntValue") then
		bestVal.Value = profile.BestHeight
	end
	local skillVal = leaderstats:FindFirstChild("Skill")
	if skillVal and skillVal:IsA("IntValue") then
		skillVal.Value = profile.JumpSkill
	end
	local coinsVal = leaderstats:FindFirstChild("Coins")
	if coinsVal and coinsVal:IsA("IntValue") then
		coinsVal.Value = profile.Coins
	end
end

local function onPlayerAdded(player: Player): ()
	local profile = loadProfile(player)
	playerProfiles[player] = profile

	-- Stage 4 Leaderstats: BestHeight, Skill & Coins
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local bestHeight = Instance.new("IntValue")
	bestHeight.Name = "BestHeight"
	bestHeight.Value = profile.BestHeight
	bestHeight.Parent = leaderstats

	local skillValue = Instance.new("IntValue")
	skillValue.Name = "Skill"
	skillValue.Value = profile.JumpSkill
	skillValue.Parent = leaderstats

	local coinsValue = Instance.new("IntValue")
	coinsValue.Name = "Coins"
	coinsValue.Value = profile.Coins
	coinsValue.Parent = leaderstats

	local function placeAtLobbySpawn(character: Model): ()
		-- Disable player-to-player collision so 100+ players never push each other!
		for _, desc in ipairs(character:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.CollisionGroup = "Players"
			end
		end
		character.DescendantAdded:Connect(function(desc: Instance)
			if desc:IsA("BasePart") then
				desc.CollisionGroup = "Players"
			end
		end)

		local hrp = character:WaitForChild("HumanoidRootPart", 10)
		if hrp and hrp:IsA("BasePart") then
			task.wait(0.15)
			if character.Parent then
				-- Spawn in the dedicated 3D Lobby Plaza (700, 0, 700) facing the Shops & Portal to Bounce Arena!
				local lx = BounceConfig.BED_CENTER.X + 700
				local lz = BounceConfig.BED_CENTER.Z + 700
				local lobbySpawnCF = CFrame.lookAt(
					Vector3.new(lx, 4.0, lz + 10),
					Vector3.new(lx, 4.0, lz - 32)
				)
				character:PivotTo(lobbySpawnCF)
				if profile.HasVIP then
					local oldAura = hrp:FindFirstChild("VipGoldAura")
					if oldAura then
						oldAura:Destroy()
					end
					local sp = Instance.new("Sparkles")
					sp.Name = "VipGoldAura"
					sp.SparkleColor = Color3.fromRGB(255, 215, 75)
					sp.Parent = hrp
				end
			end
		end
	end

	player.CharacterAdded:Connect(placeAtLobbySpawn)
	if player.Character then
		task.spawn(placeAtLobbySpawn, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	saveProfile(player)
	playerProfiles[player] = nil
	lastFinishTime[player] = nil
	activeAfkTrainer[player] = nil
end)

-- Server-authoritative AFK Training handler & 1-second skill grant loop
afkTrainRemote.OnServerEvent:Connect(function(player: Player, trainerId: unknown)
	if trainerId == nil or trainerId == "" then
		activeAfkTrainer[player] = nil
		return
	end
	if type(trainerId) ~= "string" then
		return
	end
	local tier = BounceConfig.GetAfkTrainer(trainerId)
	local profile = playerProfiles[player]
	if not tier or not profile then
		return
	end
	if profile.JumpSkill < tier.MinSkill then
		afkTrainRemote:FireClient(player, profile.JumpSkill, 0, string.format("🔒 Butuh minimal %d Skill untuk %s!", tier.MinSkill, tier.Name))
		return
	end
	activeAfkTrainer[player] = tier.Id
end)

task.spawn(function()
	while true do
		task.wait(1.0)
		local lobbyWorld = Workspace:FindFirstChild("LobbyWorld")
		local afkFolder = if lobbyWorld then lobbyWorld:FindFirstChild("AfkTrainingStations") else nil
		if not afkFolder then
			continue
		end

		for player, trainerId in pairs(activeAfkTrainer) do
			local profile = playerProfiles[player]
			local tier = BounceConfig.GetAfkTrainer(trainerId)
			local char = player.Character
			local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
			local pad = afkFolder:FindFirstChild(trainerId)

			if not profile or not tier or not hrp or not hrp:IsA("BasePart") or not pad or not pad:IsA("BasePart") then
				activeAfkTrainer[player] = nil
				continue
			end

			local dist = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(pad.Position.X, 0, pad.Position.Z)).Magnitude
			if dist > 9.5 or profile.JumpSkill < tier.MinSkill then
				activeAfkTrainer[player] = nil
				continue
			end

			local gainedSkill = if profile.HasVIP
				then math.ceil(tier.SkillPerSec * 1.15)
				else tier.SkillPerSec
			profile.JumpSkill += gainedSkill
			updateLeaderstats(player, profile)
			afkTrainRemote:FireClient(player, profile.JumpSkill, gainedSkill, tier.Name)
		end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		saveProfile(player)
	end
	if not RunService:IsStudio() then
		task.wait(2)
	end
end)

-- Live BestHeight updates during run
updateStatsRemote.OnServerEvent:Connect(function(player: Player, reportedBest: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(reportedBest) ~= "number" then
		return
	end
	local clampedBest = math.clamp(math.floor(reportedBest), 0, BounceConfig.MAX_HEIGHT_METERS)
	if clampedBest > profile.BestHeight then
		profile.BestHeight = clampedBest
		updateLeaderstats(player, profile)
	end
end)

setBouncingRemote.OnServerEvent:Connect(function(player: Player, isBouncing: unknown)
	if typeof(isBouncing) ~= "boolean" then
		return
	end
	player:SetAttribute("IsBouncing", isBouncing)
end)

unlockEndingRemote.OnServerEvent:Connect(function(player: Player, endingId: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(endingId) ~= "string" then
		return
	end
	if BounceConfig.ENDINGS[endingId] ~= nil then
		profile.UnlockedEndings[endingId] = true
	end
end)

-- =============================================================================
-- 🛠️ ADMIN / DEV TESTING REMOTE (LOCKED STRICTLY TO OWNER USERID + STUDIO!)
-- =============================================================================
local ADMIN_USER_IDS: { [number]: boolean } = {
	[8790981449] = true, -- Owner account
}

adminActionFunc.OnServerInvoke = function(player: Player, action: unknown)
	local isOwner = ADMIN_USER_IDS[player.UserId] == true or (game.CreatorId > 0 and player.UserId == game.CreatorId)
	if not RunService:IsStudio() and not isOwner then
		return false, "Unauthorized", nil
	end
	local profile = playerProfiles[player]
	if not profile or type(action) ~= "string" then
		return false, "Invalid request", profile
	end

	local msg = "OK"
	if action == "AddCoins10k" then
		profile.Coins += 10000
		msg = "+10.000 Coins!"
	elseif action == "AddCoins500k" then
		profile.Coins += 500000
		msg = "+500.000 Coins!"
	elseif action == "AddSkill500" then
		profile.JumpSkill += 500
		msg = "+500 Skill Loncat!"
	elseif action == "AddSkill5k" then
		profile.JumpSkill += 5000
		msg = "+5.000 Skill Loncat!"
	elseif action == "SetHeight10k" then
		profile.BestHeight = math.max(profile.BestHeight, 10000)
		msg = "Rekor diset 10.000m (Rebirth terbuka)!"
	elseif action == "UnlockAll" then
		for _, t in ipairs(BounceConfig.BED_TIERS) do
			profile.OwnedBeds[t.Id] = true
		end
		for _, t in ipairs(BounceConfig.SHOE_TIERS) do
			profile.OwnedShoes[t.Id] = true
		end
		for _, t in ipairs(BounceConfig.WING_TIERS) do
			profile.OwnedWings[t.Id] = true
		end
		for _, p in ipairs(BounceConfig.PETS) do
			profile.OwnedPets[p.Id] = math.max(profile.OwnedPets[p.Id] or 0, 3)
		end
		msg = "Semua Kasur, Sepatu, Sayap & 3x Pet terbuka!"
	elseif action == "GivePetCopies" then
		for _, p in ipairs(BounceConfig.PETS) do
			profile.OwnedPets[p.Id] = (profile.OwnedPets[p.Id] or 0) + 3
		end
		msg = "+3x Semua Pet ditambahkan (Siap Tes Evolve!)"
	elseif action == "ResetAll" then
		local fresh = createDefaultProfile()
		playerProfiles[player] = fresh
		profile = fresh
		msg = "Data di-reset ke 0!"
	end

	updateLeaderstats(player, profile)
	return true, msg, profile
end

getProfileFunc.OnServerInvoke = function(player: Player)
	local profile = playerProfiles[player]
	if not profile then
		profile = createDefaultProfile()
		playerProfiles[player] = profile
	end
	return profile
end

-- Server-validated GDD Run End conversion:
-- Koin per run = floor(bestHeight / 10) + floor(maxCombo * 2) + skyCoins, multiplied by Bed & Rebirth!
finishRunFunc.OnServerInvoke = function(
	player: Player,
	maxAltitude: unknown,
	maxComboPoints: unknown,
	skyCoins: unknown,
	endingId: unknown,
	runPerfects: unknown,
	fireSurviveSec: unknown
)
	local profile = playerProfiles[player]
	if not profile then
		return 0, createDefaultProfile()
	end

	local now = os.clock()
	if lastFinishTime[player] and (now - lastFinishTime[player]) < 0.75 then
		return 0, profile
	end
	lastFinishTime[player] = now

	local safeAlt = if typeof(maxAltitude) == "number"
		then math.clamp(math.floor(maxAltitude), 0, BounceConfig.MAX_HEIGHT_METERS)
		else 0
	local safeCombo = if typeof(maxComboPoints) == "number"
		then math.clamp(maxComboPoints, 0, 5000)
		else 0
	local safeSkyCoins = if typeof(skyCoins) == "number"
		then math.clamp(math.floor(skyCoins), 0, 50000)
		else 0
	local safePerfects = if typeof(runPerfects) == "number"
		then math.clamp(math.floor(runPerfects), 0, 2000)
		else 0
	local safeFireSec = if typeof(fireSurviveSec) == "number"
		then math.clamp(math.floor(fireSurviveSec), 0, 600)
		else 0

	if safeAlt > profile.BestHeight then
		profile.BestHeight = safeAlt
	end

	if typeof(endingId) == "string" and BounceConfig.ENDINGS[endingId] ~= nil then
		profile.UnlockedEndings[endingId] = true
	end

	-- Update Lifetime Career Stats + 10 Daily Missions progress
	profile.TotalRuns += 1
	profile.TotalPerfects += safePerfects

	local today = getCurrentUtcDay()
	if profile.MissionResetDay ~= today then
		profile.MissionResetDay = today
		profile.MissionProgress = {}
		profile.MissionClaimed = {}
	end
	profile.MissionProgress.Perfect5 = math.max(profile.MissionProgress.Perfect5 or 0, safePerfects)
	profile.MissionProgress.Reach100m = math.max(profile.MissionProgress.Reach100m or 0, safeAlt)
	profile.MissionProgress.Perfect20 = math.max(profile.MissionProgress.Perfect20 or 0, safePerfects)
	profile.MissionProgress.Perfect75 = math.max(profile.MissionProgress.Perfect75 or 0, safePerfects)
	profile.MissionProgress.Reach1000m = math.max(profile.MissionProgress.Reach1000m or 0, safeAlt)
	profile.MissionProgress.Reach10000m = math.max(profile.MissionProgress.Reach10000m or 0, safeAlt)
	profile.MissionProgress.Reach50000m = math.max(profile.MissionProgress.Reach50000m or 0, safeAlt)
	profile.MissionProgress.FireSurvive30s = math.max(profile.MissionProgress.FireSurvive30s or 0, safeFireSec)
	profile.MissionProgress.FireSurvive90s = math.max(profile.MissionProgress.FireSurvive90s or 0, safeFireSec)
	profile.MissionProgress.Combo50 = math.max(profile.MissionProgress.Combo50 or 0, math.floor(safeCombo))
	profile.MissionProgress.TotalRuns5 = (profile.MissionProgress.TotalRuns5 or 0) + 1
	profile.MissionProgress.SkyCoins500 = math.max(profile.MissionProgress.SkyCoins500 or 0, safeSkyCoins)

	local bedTier = BounceConfig.GetBedTier(profile.EquippedBed)
	local wingTier = BounceConfig.GetWingTier(profile.EquippedWing)
	local petDef = if profile.EquippedPet ~= "" then BounceConfig.GetPetDef(profile.EquippedPet) else nil
	local petEvolveMult = if petDef then BounceConfig.GetPetEvolveMultiplier(profile.PetEvolves[petDef.Id] or 0) else 1.0
	local petCoinMult = if petDef then (petDef.CoinMult * petEvolveMult) else 1.0
	local rebirthMult = 1.0 + (profile.Rebirths * 0.25)
	local passMult = if profile.HasDoubleCoins then 2.0 else 1.0
	local vipMult = if profile.HasVIP then 1.2 else 1.0
	-- Balanced progression coin formula: rewarding early runs + smooth mid/late scaling!
	local starterBonus = if safeAlt >= 15 then 15 else 0
	local baseCoins = math.floor(safeAlt / 8) + math.floor(safeCombo * 2.2) + math.floor(safeSkyCoins * 0.85) + starterBonus
	local finalCoins = math.floor(baseCoins * bedTier.CoinMultiplier * wingTier.CoinMult * petCoinMult * rebirthMult * passMult * vipMult + 0.5)

	if finalCoins > 0 then
		profile.Coins += finalCoins
	end

	updateLeaderstats(player, profile)
	return finalCoins, profile
end

-- =============================================================================
-- 📅 DAILY LOGIN STREAK & DAILY MISSIONS REMOTES
-- =============================================================================
claimDailyLoginFunc.OnServerInvoke = function(player: Player)
	local profile = playerProfiles[player]
	if not profile then
		return false, "Profil belum dimuat.", 0, nil
	end
	local today = getCurrentUtcDay()
	if profile.DailyLoginClaimedDay == today then
		return false, "Hadiah login hari ini sudah diklaim! Balik lagi besok ya.", 0, profile
	end

	-- Gentle streak: no harsh reset if missed 1 day!
	local nextStreak = (profile.LoginStreak % #BounceConfig.DAILY_LOGIN_REWARDS) + 1
	profile.LoginStreak = nextStreak
	profile.DailyLoginClaimedDay = today

	local reward = BounceConfig.DAILY_LOGIN_REWARDS[nextStreak] or 100
	if profile.HasDoubleCoins then
		reward *= 2
	end
	profile.Coins += reward
	updateLeaderstats(player, profile)
	return true, string.format("🎁 Hari ke-%d diklaim! +%d Coins!", nextStreak, reward), reward, profile
end

claimDailyMissionFunc.OnServerInvoke = function(player: Player, missionId: unknown)
	local profile = playerProfiles[player]
	if not profile or type(missionId) ~= "string" then
		return false, "Misi tidak valid.", profile
	end

	-- Check Permanent Career Quests first!
	for _, cq in ipairs(BounceConfig.CAREER_QUESTS) do
		if cq.Id == missionId then
			if profile.CareerClaimed[missionId] then
				return false, "Pencapaian ini sudah diklaim!", profile
			end
			local curVal = 0
			if cq.StatKey == "TotalRuns" then
				curVal = profile.TotalRuns
			elseif cq.StatKey == "TotalPerfects" then
				curVal = profile.TotalPerfects
			elseif cq.StatKey == "JumpSkill" then
				curVal = profile.JumpSkill
			elseif cq.StatKey == "BestHeight" then
				curVal = profile.BestHeight
			elseif cq.StatKey == "Rebirths" then
				curVal = profile.Rebirths
			end
			if curVal < cq.Target then
				return false, string.format("Belum selesai! (%d / %d)", curVal, cq.Target), profile
			end
			profile.CareerClaimed[missionId] = true
			local reward = cq.RewardCoins * (if profile.HasDoubleCoins then 2 else 1)
			profile.Coins += reward
			updateLeaderstats(player, profile)
			return true, string.format("🏅 Pencapaian selesai! +%d Coins!", reward), profile
		end
	end

	local today = getCurrentUtcDay()
	if profile.MissionResetDay ~= today then
		profile.MissionResetDay = today
		profile.MissionProgress = {}
		profile.MissionClaimed = {}
	end
	if profile.MissionClaimed[missionId] then
		return false, "Hadiah misi ini sudah diklaim!", profile
	end

	local missionDef: BounceConfig.DailyMissionDef? = nil
	for _, m in ipairs(BounceConfig.DAILY_MISSIONS) do
		if m.Id == missionId then
			missionDef = m
			break
		end
	end
	if not missionDef then
		return false, "Misi tidak ditemukan.", profile
	end

	local prog = profile.MissionProgress[missionId] or 0
	if prog < missionDef.Target then
		return false, string.format("Belum selesai! (%d / %d)", prog, missionDef.Target), profile
	end

	profile.MissionClaimed[missionId] = true
	local reward = missionDef.RewardCoins * (if profile.HasDoubleCoins then 2 else 1)
	profile.Coins += reward
	updateLeaderstats(player, profile)
	return true, string.format("✅ Misi selesai! +%d Coins!", reward), profile
end

-- =============================================================================
-- 💎 ROBUX MONETIZATION (Revive 25 R$, 2x Coins 149 R$, VIP Aura/Trail 249 R$)
-- =============================================================================
local function applyVipCharacterAura(character: Model, enabled: boolean): ()
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end
	local oldAura = hrp:FindFirstChild("VipGoldAura")
	if oldAura then
		oldAura:Destroy()
	end
	if enabled then
		local sp = Instance.new("Sparkles")
		sp.Name = "VipGoldAura"
		sp.SparkleColor = Color3.fromRGB(255, 215, 75)
		sp.Parent = hrp
	end
end

requestMonetizationFunc.OnServerInvoke = function(player: Player, productKey: unknown)
	local profile = playerProfiles[player]
	if not profile or type(productKey) ~= "string" then
		return false, "Invalid request", profile
	end

	local mon = BounceConfig.MONETIZATION
	if productKey == "DoubleCoins" then
		if profile.HasDoubleCoins then
			return true, "2x Koin Permanen sudah aktif!", profile
		end
		if mon.DoubleCoinsPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.DoubleCoinsPassId)
			return false, "Membuka jendela pembelian Game Pass...", profile
		elseif RunService:IsStudio() then
			profile.HasDoubleCoins = true
			return true, "✨ [Studio Test] 2x Koin Permanen AKTIF!", profile
		end
		return false, "Set DoubleCoinsPassId di BounceConfig sebelum publish!", profile
	elseif productKey == "VIP" then
		if profile.HasVIP then
			return true, "VIP Aura & Trail sudah aktif!", profile
		end
		if mon.VipPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.VipPassId)
			return false, "Membuka jendela pembelian VIP Pass...", profile
		elseif RunService:IsStudio() then
			profile.HasVIP = true
			if player.Character then
				applyVipCharacterAura(player.Character, true)
			end
			return true, "👑 [Studio Test] VIP Aura Emas & Bonus AKTIF!", profile
		end
		return false, "Set VipPassId di BounceConfig sebelum publish!", profile
	elseif productKey == "Revive" then
		if mon.ReviveProductId > 0 then
			MarketplaceService:PromptProductPurchase(player, mon.ReviveProductId)
			return false, "Membuka jendela Revive (25 Robux)...", profile
		elseif RunService:IsStudio() then
			return true, "💖 [Studio Test] REVIVE BERHASIL! Lanjut loncat!", profile
		end
		return false, "Set ReviveProductId di BounceConfig sebelum publish!", profile
	end

	return false, "Produk tidak dikenal.", profile
end

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if receiptInfo.ProductId == BounceConfig.MONETIZATION.ReviveProductId and BounceConfig.MONETIZATION.ReviveProductId > 0 then
		monetizationEvent:FireClient(player, "ReviveGranted", playerProfiles[player])
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, wasPurchased: boolean)
	if not wasPurchased then
		return
	end
	local profile = playerProfiles[player]
	if not profile then
		return
	end
	if passId == BounceConfig.MONETIZATION.DoubleCoinsPassId then
		profile.HasDoubleCoins = true
		monetizationEvent:FireClient(player, "PassGranted", profile)
	elseif passId == BounceConfig.MONETIZATION.VipPassId then
		profile.HasVIP = true
		if player.Character then
			applyVipCharacterAura(player.Character, true)
		end
		monetizationEvent:FireClient(player, "PassGranted", profile)
	end
end)

-- Rebirth "Tidur Lagi" (Terbuka setelah mencapai 10.000m!)
rebirthFunc.OnServerInvoke = function(player: Player)
	local profile = playerProfiles[player]
	if not profile then
		return false, "Profil belum dimuat.", nil
	end
	if profile.BestHeight < BounceConfig.REBIRTH_MIN_HEIGHT then
		return false, "Butuh BestHeight minimal 10.000m untuk Rebirth!", profile
	end

	profile.Rebirths += 1
	profile.Coins = 0
	profile.OwnedBeds = { KasurKapuk = true }
	profile.EquippedBed = "KasurKapuk"
	profile.OwnedShoes = { SandalJepit = true }
	profile.EquippedShoe = "SandalJepit"
	profile.OwnedWings = { TanpaSayap = true }
	profile.EquippedWing = "TanpaSayap"
	updateLeaderstats(player, profile)

	local dreamName = BounceConfig.GetDreamWorldName(profile.Rebirths)
	return true, string.format("REBIRTH #%d! Dunia: %s (+%d%% Koin & +%d%% Power!)", profile.Rebirths, dreamName, profile.Rebirths * 25, profile.Rebirths * 15), profile
end

-- Server-validated Permanent Gear Shop (Handles Beds, Shoes & Wings!)
buyOrEquipBedFunc.OnServerInvoke = function(player: Player, itemId: unknown, category: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(itemId) ~= "string" then
		return false, "Data tidak valid.", profile
	end

	local cat = if typeof(category) == "string" then category else "Bed"

	if cat == "Shoe" then
		local tier = BounceConfig.GetShoeTier(itemId)
		if tier.Id ~= itemId then
			return false, "Sepatu tidak ditemukan.", profile
		end
		if profile.OwnedShoes[itemId] then
			profile.EquippedShoe = itemId
			return true, string.format("%s dipakai!", tier.Name), profile
		end
		if profile.Coins < tier.Cost then
			return false, string.format("Koin kurang! Butuh %d Coins.", tier.Cost), profile
		end
		profile.Coins -= tier.Cost
		profile.OwnedShoes[itemId] = true
		profile.EquippedShoe = itemId
		updateLeaderstats(player, profile)
		return true, string.format("Berhasil beli & pakai %s!", tier.Name), profile
	elseif cat == "Wing" then
		local tier = BounceConfig.GetWingTier(itemId)
		if tier.Id ~= itemId then
			return false, "Sayap tidak ditemukan.", profile
		end
		if profile.OwnedWings[itemId] then
			profile.EquippedWing = itemId
			return true, string.format("%s dipakai!", tier.Name), profile
		end
		if profile.Coins < tier.Cost then
			return false, string.format("Koin kurang! Butuh %d Coins.", tier.Cost), profile
		end
		profile.Coins -= tier.Cost
		profile.OwnedWings[itemId] = true
		profile.EquippedWing = itemId
		updateLeaderstats(player, profile)
		return true, string.format("Berhasil beli & pakai %s!", tier.Name), profile
	end

	local tier = BounceConfig.GetBedTier(itemId)
	if tier.Id ~= itemId then
		return false, "Kasur tidak ditemukan.", profile
	end

	if profile.OwnedBeds[itemId] then
		profile.EquippedBed = itemId
		return true, string.format("%s dipakai!", tier.Name), profile
	end

	if profile.Coins < tier.Cost then
		return false, string.format("Koin kurang! Butuh %d Coins.", tier.Cost), profile
	end

	profile.Coins -= tier.Cost
	profile.OwnedBeds[itemId] = true
	profile.EquippedBed = itemId
	updateLeaderstats(player, profile)

	return true, string.format("Berhasil beli & pakai %s!", tier.Name), profile
end

-- =============================================================================
-- 🥚 SERVER-AUTHORITATIVE EGG HATCHING (COINS & ROBUX), EQUIP & EVOLVE REMOTES
-- =============================================================================
local eggRng = Random.new()

local function rollAndGrantEggPet(player: Player, profile: PlayerSaveData, eggId: string): (BounceConfig.PetDef?, boolean)
	local pool: { BounceConfig.PetDef } = {}
	local totalWeight = 0
	for _, p in ipairs(BounceConfig.PETS) do
		if p.EggId == eggId then
			table.insert(pool, p)
			totalWeight += p.Weight
		end
	end
	if #pool == 0 or totalWeight <= 0 then
		return nil, false
	end

	local roll = eggRng:NextNumber(0, totalWeight)
	local acc = 0
	local chosen = pool[#pool]
	for _, p in ipairs(pool) do
		acc += p.Weight
		if roll <= acc then
			chosen = p
			break
		end
	end

	local prevCount = profile.OwnedPets[chosen.Id] or 0
	local isDuplicate = prevCount > 0
	profile.OwnedPets[chosen.Id] = prevCount + 1

	-- Auto-equip if player has no pet or newly hatched pet is stronger!
	local curPet = if profile.EquippedPet ~= "" then BounceConfig.GetPetDef(profile.EquippedPet) else nil
	if not curPet or chosen.PowerMult > curPet.PowerMult then
		profile.EquippedPet = chosen.Id
	end
	updateLeaderstats(player, profile)
	return chosen, isDuplicate
end

-- Extend ProcessReceipt to also grant Robux Mythic Egg purchases on live servers!
local baseProcessReceipt = MarketplaceService.ProcessReceipt
MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if player then
		local profile = playerProfiles[player]
		if profile then
			for _, egg in ipairs(BounceConfig.EGG_TIERS) do
				if egg.ProductId and egg.ProductId > 0 and receiptInfo.ProductId == egg.ProductId then
					local chosen, isDup = rollAndGrantEggPet(player, profile, egg.Id)
					if chosen then
						monetizationEvent:FireClient(player, "RobuxEggGranted", profile, chosen.Id, isDup)
						return Enum.ProductPurchaseDecision.PurchaseGranted
					end
				end
			end
		end
	end
	if baseProcessReceipt then
		return baseProcessReceipt(receiptInfo)
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

hatchEggFunc.OnServerInvoke = function(player: Player, eggId: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(eggId) ~= "string" then
		return false, "Telur tidak valid.", nil, false, profile
	end
	local eggDef = BounceConfig.GetEggDef(eggId)
	if not eggDef then
		return false, "Telur tidak ditemukan.", nil, false, profile
	end

	-- Robux Exclusive Egg Flow!
	if eggDef.RobuxPrice and eggDef.RobuxPrice > 0 then
		if eggDef.ProductId and eggDef.ProductId > 0 then
			MarketplaceService:PromptProductPurchase(player, eggDef.ProductId)
			return false, "Membuka jendela pembelian Robux...", nil, false, profile
		elseif not RunService:IsStudio() then
			return false, "Set ProductId Telur Robux di BounceConfig sebelum publish!", nil, false, profile
		end
		-- Studio free QA test mode!
		local chosen, isDup = rollAndGrantEggPet(player, profile, eggId)
		if not chosen then
			return false, "Isi telur kosong.", nil, false, profile
		end
		return true, string.format("💎 [Studio Test] Dapat %s (%s)!", chosen.Name, chosen.Rarity), chosen.Id, isDup, profile
	end

	if profile.Coins < eggDef.Cost then
		return false, string.format("Koin kurang! Butuh %d Coins.", eggDef.Cost), nil, false, profile
	end

	profile.Coins -= eggDef.Cost
	local chosen, isDup = rollAndGrantEggPet(player, profile, eggId)
	if not chosen then
		profile.Coins += eggDef.Cost
		return false, "Isi telur kosong.", nil, false, profile
	end

	local cnt = profile.OwnedPets[chosen.Id] or 1
	local stackNote = if isDup then string.format(" (Total x%d — kumpulkan 3x buat Evolve!)", cnt) else ""
	return true, string.format("🎉 Dapat %s (%s)!%s", chosen.Name, chosen.Rarity, stackNote), chosen.Id, isDup, profile
end

equipPetFunc.OnServerInvoke = function(player: Player, petId: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(petId) ~= "string" then
		return false, "Pet tidak valid.", profile
	end
	if petId == "" then
		profile.EquippedPet = ""
		return true, "Pet dilepas.", profile
	end
	if (profile.OwnedPets[petId] or 0) <= 0 then
		return false, "Kamu belum memiliki pet ini!", profile
	end
	local petDef = BounceConfig.GetPetDef(petId)
	if not petDef then
		return false, "Pet tidak ditemukan.", profile
	end
	profile.EquippedPet = petId
	return true, string.format("🐾 %s sekarang menemanimu!", petDef.Name), profile
end

evolvePetFunc.OnServerInvoke = function(player: Player, petId: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(petId) ~= "string" then
		return false, "Pet tidak valid.", 0, profile
	end
	local petDef = BounceConfig.GetPetDef(petId)
	if not petDef then
		return false, "Pet tidak ditemukan.", 0, profile
	end
	local curLvl = profile.PetEvolves[petId] or 0
	if curLvl >= BounceConfig.PET_MAX_EVOLVE then
		return false, "Pet sudah di level Evolve maksimal (🌈 RAINBOW)!", curLvl, profile
	end
	local count = profile.OwnedPets[petId] or 0
	if count < BounceConfig.PET_EVOLVE_REQUIRED then
		return false, string.format("Butuh %dx %s untuk Evolve! (Punya: %dx)", BounceConfig.PET_EVOLVE_REQUIRED, petDef.Name, count), curLvl, profile
	end

	-- Consume 2 copies (keeps 1 evolved pet) and upgrade evolve tier!
	profile.OwnedPets[petId] = count - (BounceConfig.PET_EVOLVE_REQUIRED - 1)
	local nextLvl = curLvl + 1
	profile.PetEvolves[petId] = nextLvl
	profile.EquippedPet = petId

	local tierName = BounceConfig.GetPetEvolveLabel(nextLvl)
	local mult = BounceConfig.GetPetEvolveMultiplier(nextLvl)
	return true, string.format("⚡ EVOLVE BERHASIL! %s %s (Bonus x%.2f!)", tierName, petDef.Name, mult), nextLvl, profile
end
