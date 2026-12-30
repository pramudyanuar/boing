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

export type PetInstance = {
	Uid: string,
	PetId: string,
	Evolve: number,
	Enchant: string?,
}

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
	PetInventory: { PetInstance },
	EquippedPetUids: { string },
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
	HasExtraPetSlots: boolean,
	HasLuckyPass: boolean,
	HasSuperLuckyPass: boolean,
	LuckPotionMult: number,
	LuckPotionEndsAt: number,
	GachaPity: number,
	GachaTickets: number,
	FreeGachaNextTime: number,
	RedeemedCodes: { [string]: boolean },
	DiscoveredPets: { [string]: boolean },
	LastDailyWheelDay: number,
	WheelSpins: number,
	SeasonXP: number,
	HasSeasonPremium: boolean,
	ClaimedSeasonFree: { [string]: boolean },
	ClaimedSeasonPrem: { [string]: boolean },
	HasTripleHatch: boolean,
	HasAutoHatch: boolean,
	HasVipArena: boolean,
	OwnedTrails: { [string]: boolean },
	EquippedTrail: string,
	TutorialCompleted: boolean,
}

local playerProfiles: { [Player]: PlayerSaveData } = {}
local playerFriendCounts: { [Player]: number } = {}
local playerSessionStart: { [Player]: number } = {}
local playerPlaytimeBonusSec: { [Player]: number } = {}
local playerClaimedPlaytime: { [Player]: { [string]: boolean } } = {}
local lastFinishTime: { [Player]: number } = {}
local activeAfkTrainer: { [Player]: string } = {}
local activeServerEvent: BounceConfig.ServerEventDef? = nil
local serverEventEndsAt = 0
local nextServerEventAt = os.time() + 240 -- First Server Event fires 4 min after server boot, then every 12m!
local serverEventCycleIdx = 0
local globalHeightStore: OrderedDataStore? = nil
pcall(function()
	globalHeightStore = DataStoreService:GetOrderedDataStore("BOING_GlobalBestHeight_v1")
end)
local globalBoardCache: { { Name: string, Height: number } } = {}
local retentionEventRemote: RemoteEvent? = nil
local merchantActive = false
local merchantEndsAt = 0
local merchantNextAt = os.time() + 180
local merchantOfferIds: { string } = {}
local merchantBoughtByPlayer: { [Player]: { [string]: number } } = {}
local tournamentActive = false
local tournamentEndsAt = 0
local tournamentNextAt = os.time() + 150
local tournamentScores: { [Player]: number } = {}
local triggerMerchantNowFn: (() -> ())? = nil
local triggerTournamentNowFn: (() -> ())? = nil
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
		PetInventory = {},
		EquippedPetUids = {},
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
		HasExtraPetSlots = false,
		HasLuckyPass = false,
		HasSuperLuckyPass = false,
		LuckPotionMult = 1.0,
		LuckPotionEndsAt = 0,
		GachaPity = 0,
		GachaTickets = 1,
		FreeGachaNextTime = 0,
		RedeemedCodes = {},
		DiscoveredPets = {},
		LastDailyWheelDay = 0,
		WheelSpins = 1,
		SeasonXP = 0,
		HasSeasonPremium = false,
		ClaimedSeasonFree = {},
		ClaimedSeasonPrem = {},
		HasTripleHatch = false,
		HasAutoHatch = false,
		HasVipArena = false,
		OwnedTrails = { Trail_None = true },
		EquippedTrail = "Trail_None",
		TutorialCompleted = false,
	}
end

local petUidCounter = 0
local function nextPetUid(): string
	petUidCounter += 1
	return string.format("pet_%d_%d", os.time(), petUidCounter)
end

local function computeIndexBonuses(profile: PlayerSaveData): (number, number, number, number, number, number)
	local discovered = 0
	local total = #BounceConfig.BED_TIERS + #BounceConfig.SHOE_TIERS + #BounceConfig.WING_TIERS + #BounceConfig.PETS
	for _, b in ipairs(BounceConfig.BED_TIERS) do
		if profile.OwnedBeds[b.Id] then
			discovered += 1
		end
	end
	for _, s in ipairs(BounceConfig.SHOE_TIERS) do
		if profile.OwnedShoes[s.Id] then
			discovered += 1
		end
	end
	for _, w in ipairs(BounceConfig.WING_TIERS) do
		if profile.OwnedWings[w.Id] then
			discovered += 1
		end
	end
	for _, p in ipairs(BounceConfig.PETS) do
		if profile.DiscoveredPets[p.Id] then
			discovered += 1
		end
	end
	local pct = if total > 0 then (discovered / total) * 100 else 0
	local coinBonus, powerBonus, luckBonus, extraSlot = 0, 0, 0, 0
	for _, ms in ipairs(BounceConfig.INDEX_MILESTONES) do
		if pct >= ms.Percent then
			coinBonus += ms.CoinBonus
			powerBonus += ms.PowerBonus
			luckBonus += ms.LuckBonus
			extraSlot += ms.ExtraPetSlot
		end
	end
	return discovered, total, coinBonus, powerBonus, luckBonus, extraSlot
end

local function getMaxPetSlots(profile: PlayerSaveData): number
	local _, _, _, _, _, indexExtraSlot = computeIndexBonuses(profile)
	return BounceConfig.BASE_PET_SLOTS
		+ (if profile.HasExtraPetSlots then BounceConfig.EXTRA_PET_SLOTS_BONUS else 0)
		+ indexExtraSlot
end

local function getPlayerLuckMultiplier(profile: PlayerSaveData): number
	local activePot = if os.time() < profile.LuckPotionEndsAt then profile.LuckPotionMult else 1.0
	local _, _, _, _, indexLuckBonus = computeIndexBonuses(profile)
	local trailLuck = BounceConfig.GetTrailTier(profile.EquippedTrail).LuckBonus
	local enchantLuck = 0
	local byUid: { [string]: PetInstance } = {}
	for _, inst in ipairs(profile.PetInventory) do
		byUid[inst.Uid] = inst
	end
	for _, uid in ipairs(profile.EquippedPetUids) do
		local inst = byUid[uid]
		local ench = if inst then BounceConfig.GetPetEnchant(inst.Enchant) else nil
		if ench then
			enchantLuck += ench.LuckBonus
		end
	end
	local evLuck = if activeServerEvent and os.time() < serverEventEndsAt then activeServerEvent.LuckMult else 1.0
	local friendBonusLuck = 0
	for plr, prof in pairs(playerProfiles) do
		if prof == profile then
			local fc = math.min(playerFriendCounts[plr] or 0, BounceConfig.FRIEND_BOOST_MAX_FRIENDS)
			friendBonusLuck = fc * BounceConfig.FRIEND_BOOST_LUCK_PER_FRIEND
			break
		end
	end
	return (BounceConfig.ComputeTotalLuckMultiplier(
		profile.HasLuckyPass,
		profile.HasSuperLuckyPass,
		profile.HasVIP,
		profile.Rebirths,
		activePot
	) + indexLuckBonus + trailLuck + enchantLuck + friendBonusLuck) * evLuck
end

local function broadcastGlobalFlex(playerName: string, headline: string, col: Color3): ()
	if retentionEventRemote then
		retentionEventRemote:FireAllClients("GlobalFlex", {
			PlayerName = playerName,
			Text = headline,
			Color = col,
		})
	end
end

local function getEquippedPetBonuses(profile: PlayerSaveData): (number, number)
	local byUid: { [string]: PetInstance } = {}
	for _, inst in ipairs(profile.PetInventory) do
		byUid[inst.Uid] = inst
	end
	local powerBonus = 0
	local coinBonus = 0
	for _, uid in ipairs(profile.EquippedPetUids) do
		local inst = byUid[uid]
		if inst then
			local def = BounceConfig.GetPetDef(inst.PetId)
			if def then
				local evMult = BounceConfig.GetPetEvolveMultiplier(inst.Evolve)
				local ench = BounceConfig.GetPetEnchant(inst.Enchant)
				local ePow = if ench then ench.PowerBonus else 0
				local eCoin = if ench then ench.CoinBonus else 0
				powerBonus += math.max(0, def.PowerMult * evMult * (1 + ePow) - 1.0)
				coinBonus += math.max(0, def.CoinMult * evMult * (1 + eCoin) - 1.0)
			end
		end
	end
	return 1.0 + powerBonus, 1.0 + coinBonus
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

	;(function() -- isolated closure: own local-register frame
	-- TRUE LOBBY-FIRST TWO-STAGE STREAMING:
	-- Stage 1: Load ONLY the 17 models actually visible in the Lobby first (uncongested, ~2-4s!).
	-- Stage 2: Once the Lobby & player are live, silently stream the remaining 43 Sky/Pet/Gear models in the background!
	local LOBBY_CRITICAL_MODELS: { [string]: boolean } = {
		Shop_Booth = true,
		Shop_T1_Kasur = true,
		Shop_T2_Sepatu = true,
		Shop_T3_Sayap = true,
		Shop_T4_Rebirth = true,
		Env_OrganicTree = true,
		Env_Townhouse = true,
		Env_PortalGate = true,
		Env_BedroomStarter = true,
		Prop_ShopShoe = true,
		Prop_ShopWing = true,
		Egg_T1_Awan = true,
		Egg_T2_Galaksi = true,
		Egg_T3_Mythic = true,
		Bed_T1_Kapuk = true,
		Bed_T2_Springbed = true,
		Bed_T6_PortalGravitasi = true,
	}

	local function getTargetFolderForModel(modelName: string): Folder?
		if string.sub(modelName, 1, 4) == "Bed_" then
			return assetFolders["BedModels"]
		elseif string.sub(modelName, 1, 5) == "Prop_" or string.sub(modelName, 1, 5) == "Shoe_" or string.sub(modelName, 1, 5) == "Wing_" or string.sub(modelName, 1, 4) == "Egg_" or string.sub(modelName, 1, 4) == "Pet_" then
			return assetFolders["PropModels"]
		elseif string.sub(modelName, 1, 4) == "Env_" or string.sub(modelName, 1, 5) == "Shop_" then
			return assetFolders["EnvModels"]
		end
		return nil
	end

	local function installOneModel(modelName: string, submeshes: any, container: Instance?): ()
		local targetFolder = getTargetFolderForModel(modelName)
		if not targetFolder or targetFolder:FindFirstChild(modelName) then
			if container then
				container:Destroy()
			end
			return
		end

		if container then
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
						if d:IsA("MeshPart") then
							-- CRITICAL: Destroy any auto-imported FBX SurfaceAppearance!
							-- In Roblox, a SurfaceAppearance child overrides & hides MeshPart.TextureID!
							for _, sub in ipairs(d:GetChildren()) do
								if sub:IsA("SurfaceAppearance") or sub:IsA("Texture") or sub:IsA("Decal") then
									sub:Destroy()
								end
							end
							-- Force Approved full-color hand-painted palette texture on EVERY Cloud MeshPart!
							if MeshManifest.PALETTE_TEXTURE and MeshManifest.PALETTE_TEXTURE ~= "" then
								d.TextureID = MeshManifest.PALETTE_TEXTURE
							end
							d.Color = Color3.fromRGB(255, 255, 255)
							d.Material = Enum.Material.SmoothPlastic
						end
						if string.find(d.Name, "_GlassSole", 1, true) then
							d.Material = Enum.Material.Glass
							d.Transparency = 0.52
							d.Color = Color3.fromRGB(77, 238, 255)
						elseif string.find(d.Name, "_Springs", 1, true) then
							d.Material = Enum.Material.Metal
						end
					end
				end
				-- Align upright PivotRoot:
				-- Shops, Beds, Env, Eggs, Props natively face -Z (Front) after Blender bake_space_transform!
				-- Wings sweep back along +Z when rotated 180° on Y (visually verified on Sayap Dewa!).
				local existingPivot = wrap:FindFirstChild("PivotRoot")
				local needsYawFlip = (string.sub(modelName, 1, 5) == "Wing_" or modelName == "Sky_Bounce_Wings")
				local pivotCF = if needsYawFlip then CFrame.Angles(0, math.pi, 0) else CFrame.new(0, 0, 0)
				if not existingPivot then
					local pivotRoot = Instance.new("Part")
					pivotRoot.Name = "PivotRoot"
					pivotRoot.Size = Vector3.new(0.1, 0.1, 0.1)
					pivotRoot.CFrame = pivotCF
					pivotRoot.Transparency = 1
					pivotRoot.Anchored = true
					pivotRoot.CanCollide = false
					pivotRoot.CanTouch = false
					pivotRoot.CanQuery = false
					pivotRoot.CastShadow = false
					pivotRoot.Parent = wrap
					wrap.PrimaryPart = pivotRoot
				elseif existingPivot:IsA("BasePart") then
					existingPivot.CFrame = pivotCF
					wrap.PrimaryPart = existingPivot
				end
				wrap.WorldPivot = pivotCF
				wrap.Parent = targetFolder
				container:Destroy()
				return
			end
			container:Destroy()
		end

		-- Local Studio fallback via MeshManifest (zero manual import!)
		local model = Instance.new("Model")
		model.Name = modelName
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
		end
		model.WorldPivot = CFrame.new(0, 0, 0)
		model.Parent = targetFolder
	end

	local preloadStart = os.clock()
	local criticalList: { string } = {}
	local deferredList: { string } = {}
	for modelName in pairs(MeshManifest.MODELS) do
		if LOBBY_CRITICAL_MODELS[modelName] then
			table.insert(criticalList, modelName)
		else
			table.insert(deferredList, modelName)
		end
	end

	-- STAGE 1: Load ONLY the 17 Lobby-critical models first (parallel, uncongested, 8s cap!)
	local criticalLoaded: { [string]: Instance } = {}
	local pendingCrit = 0
	for _, mName in ipairs(criticalList) do
		local aid = UploadedModels[mName]
		if type(aid) == "number" and aid > 0 then
			pendingCrit += 1
			task.spawn(function()
				for _ = 1, 2 do
					local ok, cont = pcall(function()
						return InsertService:LoadAsset(aid)
					end)
					if ok and cont then
						criticalLoaded[mName] = cont
						break
					end
					task.wait(0.4)
				end
				pendingCrit -= 1
			end)
		end
	end
	while pendingCrit > 0 and os.clock() - preloadStart < 8 do
		task.wait()
	end
	for _, mName in ipairs(criticalList) do
		installOneModel(mName, MeshManifest.MODELS[mName], criticalLoaded[mName])
		criticalLoaded[mName] = nil
	end
	print(string.format("[BOING] Stage 1 Lobby models (%d) ready in %.2fs! Streaming %d sky/pet/gear models in background...", #criticalList, os.clock() - preloadStart, #deferredList))

	-- STAGE 2: Stream the remaining 43 Sky/Pet/High-Tier Gear models in smooth batches of 8 while players already explore Lobby!
	task.spawn(function()
		local BATCH = 8
		for i = 1, #deferredList, BATCH do
			local batchPending = 0
			local batchEnd = math.min(i + BATCH - 1, #deferredList)
			for j = i, batchEnd do
				local mName = deferredList[j]
				local aid = UploadedModels[mName]
				if type(aid) == "number" and aid > 0 then
					batchPending += 1
					task.spawn(function()
						local loadedCont: Instance? = nil
						for _ = 1, 3 do
							local ok, cont = pcall(function()
								return InsertService:LoadAsset(aid)
							end)
							if ok and cont then
								loadedCont = cont
								break
							end
							task.wait(0.8)
						end
						installOneModel(mName, MeshManifest.MODELS[mName], loadedCont)
						batchPending -= 1
					end)
				else
					installOneModel(mName, MeshManifest.MODELS[mName], nil)
				end
			end
			local bT0 = os.clock()
			while batchPending > 0 and os.clock() - bT0 < 15 do
				task.wait(0.1)
			end
		end
		ReplicatedStorage:SetAttribute("BoingModelsReady", true)
		print(string.format("[BOING] Stage 2 ALL background models installed in %.1fs!", os.clock() - preloadStart))
	end)
	end)() -- end lobby-first model loading closure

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
		getOrCreateFunction("EvolvePet"),
		getOrCreateFunction("GachaSpin")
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

	local existingBaseplate = Workspace:FindFirstChild("Baseplate")
	if existingBaseplate and existingBaseplate:IsA("BasePart") then
		-- Replace Studio's ugly default grey checkerboard Baseplate with lush green meadow!
		for _, child in ipairs(existingBaseplate:GetChildren()) do
			if child:IsA("Texture") or child:IsA("Decal") then
				child:Destroy()
			end
		end
		existingBaseplate.Size = Vector3.new(2048, 4, 2048)
		existingBaseplate.Position = Vector3.new(0, -4, 0)
		existingBaseplate.Anchored = true
		existingBaseplate.Material = Enum.Material.Grass
		existingBaseplate.Color = Color3.fromRGB(78, 154, 80)
		existingBaseplate.TopSurface = Enum.SurfaceType.Smooth
		existingBaseplate.BottomSurface = Enum.SurfaceType.Smooth
		return
	end

	-- Rich cartoon grass meadow floor (zero white glare!)
	local baseplate = Instance.new("Part")
	baseplate.Name = "Baseplate"
	baseplate.Size = Vector3.new(2048, 4, 2048)
	baseplate.Position = Vector3.new(0, -4, 0)
	baseplate.Anchored = true
	baseplate.Material = Enum.Material.Grass
	baseplate.Color = Color3.fromRGB(78, 154, 80)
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
	topDecal.Texture = "rbxassetid://131687249965215"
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
		for i = 1, 16 do
			local ang = (i - 1) * (math.pi * 2 / 16)
			local hx = center.X + math.cos(ang) * 102
			local hz = center.Z + math.sin(ang) * 102
			terrain:FillBall(Vector3.new(hx, 0 + (i % 3) * 5, hz), 46 + (i % 2) * 8, Enum.Material.Grass)
			if i % 2 == 0 then
				local mx = center.X + math.cos(ang) * 174
				local mz = center.Z + math.sin(ang) * 174
				terrain:FillBall(Vector3.new(mx, 22, mz), 70, Enum.Material.Rock)
				terrain:FillBall(Vector3.new(mx, 68, mz), 34, Enum.Material.Snow)
			end
		end
		-- Worn dirt patch right around the Bounce Arena
		terrain:FillCylinder(CFrame.new(center.X, -3.2, center.Z), 1.4, 34, Enum.Material.Ground)
		-- Carve clean Air deep below floor (-8 studs!) across the Bounce Arena & 2 Townhouse pads so grass NEVER clips!
		terrain:FillBlock(CFrame.new(center.X, 10, center.Z), Vector3.new(70, 36, 70), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(center.X - 32, 10, center.Z - 38), Vector3.new(28, 36, 28), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(center.X + 32, 10, center.Z - 38), Vector3.new(28, 36, 28), Enum.Material.Air)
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
			bb.Size = UDim2.new(11.5, 0, 2.3, 0)
			bb.StudsOffset = Vector3.new(0, 21.8, 0)
			bb.MaxDistance = 44
			bb.AlwaysOnTop = false
			bb.LightInfluence = 0
			bb.Parent = pad
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
			lbl.BackgroundTransparency = 0.08
			lbl.Font = Enum.Font.GothamBlack
			lbl.Text = title
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.TextScaled = true
			lbl.TextStrokeColor3 = Color3.fromRGB(10, 8, 22)
			lbl.TextStrokeTransparency = 0.1
			lbl.Parent = bb
			local padL = Instance.new("UIPadding")
			padL.PaddingLeft = UDim.new(0.06, 0)
			padL.PaddingRight = UDim.new(0.06, 0)
			padL.PaddingTop = UDim.new(0.14, 0)
			padL.PaddingBottom = UDim.new(0.14, 0)
			padL.Parent = lbl
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0.28, 0)
			cr.Parent = lbl
			local st = Instance.new("UIStroke")
			st.Color = color
			st.Thickness = 3
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Parent = lbl
		end

		-- Portal 1 in Lobby -> Normal Bounce Arena (North-Left of twin portals!)
		makePortalArch(
			"PortalToArena",
			"🚀 KE ARENA LONCAT!",
			Vector3.new(lobbyCenter.X - 11, -0.8, lobbyCenter.Z - 54),
			lobbyCenter,
			Vector3.new(center.X, 3.5, center.Z + 14),
			Color3.fromRGB(56, 217, 108)
		)

		-- Portal 2 in Lobby -> 💎 VIP COSMIC ARENA (ROBUX R$ 299 • KOIN x3 • POWER x1.5!)
		local vipCenter = BounceConfig.VIP_ARENA_CENTER
		makePortalArch(
			"PortalToVipArena",
			"💎 ARENA VIP (R$ 299 • KOIN x3!)",
			Vector3.new(lobbyCenter.X + 11, -0.8, lobbyCenter.Z - 54),
			lobbyCenter,
			Vector3.new(vipCenter.X, 3.5, vipCenter.Z + 15),
			Color3.fromRGB(255, 188, 42)
		)
		local vipPortalPad = portalsFolder:FindFirstChild("PortalToVipArena")
		if vipPortalPad then
			vipPortalPad:SetAttribute("RequireVipArena", true)
		end

		-- Portal in Bounce Arena -> Back to Lobby Plaza! (Centered symmetrically right in front of the Bedroom!)
		makePortalArch(
			"PortalToLobby",
			"🏠 KEMBALI KE LOBBY",
			Vector3.new(center.X, -2.0, center.Z + 25),
			center,
			Vector3.new(lobbyCenter.X, 3.5, lobbyCenter.Z + 6),
			Color3.fromRGB(77, 166, 255)
		)

		-- =====================================================================
		-- 👑 DEDICATED 2ND ARENA: VIP SULTAN SKY PENTHOUSE PALACE (-700, 0, 0)!
		--    Exclusive Robux Arena with KOIN x3 • POWER x1.5 • SEASON XP x2!
		-- =====================================================================
		local vipWorld = Instance.new("Folder")
		vipWorld.Name = "VipArenaWorld"
		vipWorld.Parent = lobby

		-- 1) Multi-Tier Floating Royal Marble & Obsidian Sky Island
		local vipOuterDeck = Instance.new("Part")
		vipOuterDeck.Name = "VipArenaFloor"
		vipOuterDeck.Shape = Enum.PartType.Cylinder
		vipOuterDeck.Size = Vector3.new(2.8, 86, 86)
		vipOuterDeck.CFrame = CFrame.new(vipCenter.X, -3.4, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		vipOuterDeck.Color = Color3.fromRGB(246, 242, 232)
		vipOuterDeck.Material = Enum.Material.Marble
		vipOuterDeck.Anchored = true
		vipOuterDeck.Parent = vipWorld

		local vipInnerDeck = Instance.new("Part")
		vipInnerDeck.Name = "VipArenaInnerObsidian"
		vipInnerDeck.Shape = Enum.PartType.Cylinder
		vipInnerDeck.Size = Vector3.new(0.45, 58, 58)
		vipInnerDeck.CFrame = CFrame.new(vipCenter.X, -1.95, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		vipInnerDeck.Color = Color3.fromRGB(26, 18, 56)
		vipInnerDeck.Material = Enum.Material.Granite
		vipInnerDeck.Anchored = true
		vipInnerDeck.Parent = vipWorld

		-- Concentric Glowing Gold & Cyan Royal Inlay Rings on the Palace Floor
		for _, rSpec in ipairs({
			{ Diam = 87.2, Y = -2.02, Col = Color3.fromRGB(255, 202, 56), Mat = Enum.Material.Neon },
			{ Diam = 59.4, Y = -1.78, Col = Color3.fromRGB(255, 208, 72), Mat = Enum.Material.Neon },
			{ Diam = 34.0, Y = -1.72, Col = Color3.fromRGB(82, 238, 255), Mat = Enum.Material.Neon },
		}) do
			local ring = Instance.new("Part")
			ring.Name = "VipFloorGoldRing"
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.24, rSpec.Diam, rSpec.Diam)
			ring.CFrame = CFrame.new(vipCenter.X, rSpec.Y, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
			ring.Color = rSpec.Col
			ring.Material = rSpec.Mat
			ring.Anchored = true
			ring.CanCollide = false
			ring.Parent = vipWorld
		end

		-- Floating Crystal Underside Foundation & Levitation Energy Rings beneath the Island!
		for idx, uSpec in ipairs({
			{ Y = -6.2, Diam = 62, H = 3.2, Col = Color3.fromRGB(48, 32, 92), Mat = Enum.Material.Marble },
			{ Y = -10.5, Diam = 38, H = 5.4, Col = Color3.fromRGB(32, 20, 68), Mat = Enum.Material.Granite },
			{ Y = -15.5, Diam = 16, H = 5.0, Col = Color3.fromRGB(255, 198, 52), Mat = Enum.Material.Neon },
		}) do
			local under = Instance.new("Part")
			under.Name = "VipIslandUnder_" .. idx
			under.Shape = Enum.PartType.Cylinder
			under.Size = Vector3.new(uSpec.H, uSpec.Diam, uSpec.Diam)
			under.CFrame = CFrame.new(vipCenter.X, uSpec.Y, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
			under.Color = uSpec.Col
			under.Material = uSpec.Mat
			under.Anchored = true
			under.CanCollide = false
			under.Parent = vipWorld
		end

		-- Royal Velvet Red-Carpet Runway from South Return Portal straight to the Sultan Bed!
		makePart({
			Name = "VipRedCarpet",
			Size = Vector3.new(9.2, 0.22, 34),
			CFrame = CFrame.new(vipCenter.X, -1.68, vipCenter.Z + 17),
			Color = Color3.fromRGB(192, 26, 68),
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = vipWorld,
		})
		for _, sx in ipairs({ -4.85, 4.85 }) do
			makePart({
				Name = "VipCarpetGoldTrim",
				Size = Vector3.new(0.45, 0.26, 34),
				CFrame = CFrame.new(vipCenter.X + sx, -1.66, vipCenter.Z + 17),
				Color = Color3.fromRGB(255, 206, 58),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = vipWorld,
			})
		end

		-- 2) Full 360° Solid Enclosed Royal Palace Courtyard Walls + Seamless Tall Invisible Barrier!
		--    Blocks ALL sightlines to empty void & prevents any player from walking/jumping out (zero gaps!).
		local numWallSegs = 16
		local wallRadius = 41.2
		for pi = 0, numWallSegs - 1 do
			local ang = (pi / numWallSegs) * math.pi * 2
			local nextAng = ((pi + 1) / numWallSegs) * math.pi * 2
			local px = vipCenter.X + math.sin(ang) * wallRadius
			local pz = vipCenter.Z + math.cos(ang) * wallRadius
			local nx = vipCenter.X + math.sin(nextAng) * wallRadius
			local nz = vipCenter.Z + math.cos(nextAng) * wallRadius
			local midX = (px + nx) * 0.5
			local midZ = (pz + nz) * 0.5
			local segLen = math.sqrt((nx - px) ^ 2 + (nz - pz) ^ 2) + 1.4
			local segCF = CFrame.lookAt(Vector3.new(midX, 0, midZ), Vector3.new(nx, 0, nz))

			-- Corner Royal Marble & Gold Buttress Pillar at every vertex (360° sealed!)
			makePart({
				Name = "VipWallButtress_" .. pi,
				Size = Vector3.new(3.4, 24.0, 3.4),
				CFrame = CFrame.new(px, 10.0, pz) * CFrame.Angles(0, ang, 0),
				Color = Color3.fromRGB(246, 242, 232),
				Material = Enum.Material.Marble,
				Parent = vipWorld,
			})
			makePart({
				Name = "VipWallButtressCap_" .. pi,
				Size = Vector3.new(4.2, 1.3, 4.2),
				CFrame = CFrame.new(px, 22.4, pz) * CFrame.Angles(0, ang, 0),
				Color = Color3.fromRGB(255, 202, 54),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = vipWorld,
			})
			local finOrb = Instance.new("Part")
			finOrb.Name = "VipWallOrb_" .. pi
			finOrb.Shape = Enum.PartType.Ball
			finOrb.Size = Vector3.new(2.0, 2.0, 2.0)
			finOrb.CFrame = CFrame.new(px, 24.2, pz)
			finOrb.Color = if pi % 2 == 0 then Color3.fromRGB(255, 214, 62) else Color3.fromRGB(115, 245, 255)
			finOrb.Material = Enum.Material.Neon
			finOrb.Anchored = true
			finOrb.CanCollide = false
			finOrb.Parent = vipWorld

			-- Solid Tall Opaque Royal Palace Enclosure Wall (22.5 studs tall — completely seals out the void!)
			makePart({
				Name = "VipPalaceWall_" .. pi,
				Size = Vector3.new(2.4, 22.5, segLen),
				CFrame = segCF * CFrame.new(0, 9.25, 0),
				Color = Color3.fromRGB(30, 18, 66),
				Material = Enum.Material.Marble,
				Parent = vipWorld,
			})
			-- Lower White Marble Wainscoting Dado
			makePart({
				Name = "VipWallDado_" .. pi,
				Size = Vector3.new(2.85, 4.4, segLen - 0.3),
				CFrame = segCF * CFrame.new(0, 0.2, 0),
				Color = Color3.fromRGB(244, 238, 226),
				Material = Enum.Material.Marble,
				CanCollide = false,
				Parent = vipWorld,
			})
			-- Upper Royal Gold Cornice Molding + Glowing Starlight Trim Band
			makePart({
				Name = "VipWallGoldCornice_" .. pi,
				Size = Vector3.new(3.2, 1.25, segLen + 0.4),
				CFrame = segCF * CFrame.new(0, 20.6, 0),
				Color = Color3.fromRGB(255, 202, 54),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = vipWorld,
			})
			makePart({
				Name = "VipWallGlowStrip_" .. pi,
				Size = Vector3.new(2.95, 0.42, segLen - 0.4),
				CFrame = segCF * CFrame.new(0, 2.55, 0),
				Color = Color3.fromRGB(255, 208, 62),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = vipWorld,
			})
			-- Decorative Opaque Luminous Celestial Alcove Window Panel (looks like glowing stained-glass, NOT void!)
			makePart({
				Name = "VipWallStainedGlass_" .. pi,
				Size = Vector3.new(2.75, 11.2, segLen * 0.48),
				CFrame = segCF * CFrame.new(0, 11.4, 0),
				Color = if pi % 2 == 0 then Color3.fromRGB(110, 56, 215) else Color3.fromRGB(64, 158, 235),
				Material = Enum.Material.Neon,
				Transparency = 0.32,
				CanCollide = false,
				Parent = vipWorld,
			})
			-- Tall Invisible Collision Barrier right inside the Palace Wall (48 studs tall, NO ceiling!)
			local invisWall = makePart({
				Name = "VipInvisibleBarrier_" .. pi,
				Size = Vector3.new(2.2, 48, segLen + 1.5),
				CFrame = segCF * CFrame.new(0, 22.0, 0),
				Color = Color3.fromRGB(255, 255, 255),
				Material = Enum.Material.SmoothPlastic,
				Transparency = 1,
				CanCollide = true,
				Parent = vipWorld,
			})
			invisWall.CastShadow = false
		end

		-- Wide Scenic Golden Cloud-Sea Floor & Surrounding Royal Cloud Ring underneath/around the Palace
		-- (So even when bouncing 50m–200m high and looking down, you see a lush Cloud Kingdom instead of empty void!)
		local cloudSea = Instance.new("Part")
		cloudSea.Name = "VipCloudSeaHorizon"
		cloudSea.Shape = Enum.PartType.Cylinder
		cloudSea.Size = Vector3.new(2.5, 320, 320)
		cloudSea.CFrame = CFrame.new(vipCenter.X, -14.0, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		cloudSea.Color = Color3.fromRGB(218, 212, 245)
		cloudSea.Material = Enum.Material.SmoothPlastic
		cloudSea.Anchored = true
		cloudSea.CanCollide = false
		cloudSea.Parent = vipWorld
		for cl = 0, 15 do
			local cAng = (cl / 16) * math.pi * 2
			local cDist = 66 + (cl % 3) * 18
			local cBall = Instance.new("Part")
			cBall.Name = "VipOuterCloud_" .. cl
			cBall.Shape = Enum.PartType.Ball
			local cSz = 26 + (cl % 4) * 8
			cBall.Size = Vector3.new(cSz * 1.4, cSz * 0.65, cSz * 1.4)
			cBall.CFrame = CFrame.new(vipCenter.X + math.sin(cAng) * cDist, -10.5 + (cl % 3) * 2.5, vipCenter.Z + math.cos(cAng) * cDist)
			cBall.Color = if cl % 2 == 0 then Color3.fromRGB(246, 240, 255) else Color3.fromRGB(255, 236, 210)
			cBall.Material = Enum.Material.SmoothPlastic
			cBall.Anchored = true
			cBall.CanCollide = false
			cBall.Parent = vipWorld
		end

		-- 8 Grand White-Marble & Gold Palace Columns with Flaming Celestial Braziers + Overhead Observatory Ribs!
		for ci = 0, 7 do
			local ang = math.rad(22.5 + ci * 45)
			local cx = vipCenter.X + math.sin(ang) * 30.5
			local cz = vipCenter.Z + math.cos(ang) * 30.5
			-- Stepped Marble Pedestal
			makePart({
				Name = "VipColPedestal_" .. ci,
				Size = Vector3.new(5.4, 2.2, 5.4),
				CFrame = CFrame.new(cx, -0.9, cz),
				Color = Color3.fromRGB(240, 236, 224),
				Material = Enum.Material.Marble,
				Parent = vipWorld,
			})
			makePart({
				Name = "VipColGoldCollar_" .. ci,
				Size = Vector3.new(5.8, 0.65, 5.8),
				CFrame = CFrame.new(cx, 0.35, cz),
				Color = Color3.fromRGB(255, 200, 52),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = vipWorld,
			})
			-- Tall Fluted Marble Column Shaft
			local colShaft = Instance.new("Part")
			colShaft.Name = "VipColShaft_" .. ci
			colShaft.Shape = Enum.PartType.Cylinder
			colShaft.Size = Vector3.new(21.0, 3.6, 3.6)
			colShaft.CFrame = CFrame.new(cx, 11.1, cz) * CFrame.Angles(0, 0, math.rad(90))
			colShaft.Color = Color3.fromRGB(250, 248, 242)
			colShaft.Material = Enum.Material.Marble
			colShaft.Anchored = true
			colShaft.Parent = vipWorld
			-- Royal Gold Capital Crown
			makePart({
				Name = "VipColCap_" .. ci,
				Size = Vector3.new(5.2, 1.4, 5.2),
				CFrame = CFrame.new(cx, 22.1, cz),
				Color = Color3.fromRGB(255, 202, 54),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = vipWorld,
			})
			-- Floating Celestial Golden Flame Brazier Crystal atop every Column!
			local brazier = Instance.new("Part")
			brazier.Name = "VipBrazierCrystal_" .. ci
			brazier.Size = Vector3.new(2.2, 3.8, 2.2)
			brazier.CFrame = CFrame.new(cx, 25.2, cz) * CFrame.Angles(math.rad(14), ang, math.rad(14))
			brazier.Color = if ci % 2 == 0 then Color3.fromRGB(255, 214, 62) else Color3.fromRGB(168, 92, 255)
			brazier.Material = Enum.Material.Neon
			brazier.Anchored = true
			brazier.CanCollide = false
			brazier.Parent = vipWorld
			local bSpk = Instance.new("Sparkles")
			bSpk.SparkleColor = Color3.fromRGB(255, 228, 92)
			bSpk.Parent = brazier
			if ci % 2 == 0 then
				local bLight = Instance.new("PointLight")
				bLight.Color = Color3.fromRGB(255, 224, 140)
				bLight.Brightness = 1.6
				bLight.Range = 36
				bLight.Parent = brazier
			end
			-- Sweeping Royal Gold Observatory Arch Rib connecting Column -> Upper Skylight Ring!
			local colTop = Vector3.new(cx, 22.4, cz)
			local ringPt = Vector3.new(vipCenter.X + math.sin(ang) * 14.5, 29.5, vipCenter.Z + math.cos(ang) * 14.5)
			local ribMid = (colTop + ringPt) * 0.5
			local ribLen = (ringPt - colTop).Magnitude
			makePart({
				Name = "VipDomeRib_" .. ci,
				Size = Vector3.new(1.15, 1.15, ribLen),
				CFrame = CFrame.lookAt(ribMid, ringPt),
				Color = Color3.fromRGB(255, 202, 56),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = vipWorld,
			})
		end

		-- 3) Overhead Royal Golden Skylight Halo & Breakable Starlight Glass Dome (Atap Kristal Jebol!)
		local skyRing = Instance.new("Part")
		skyRing.Name = "VipSkylightRing"
		skyRing.Shape = Enum.PartType.Cylinder
		skyRing.Size = Vector3.new(1.3, 30.4, 30.4)
		skyRing.CFrame = CFrame.new(vipCenter.X, 29.5, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		skyRing.Color = Color3.fromRGB(255, 208, 62)
		skyRing.Material = Enum.Material.Neon
		skyRing.Transparency = 0.25
		skyRing.Anchored = true
		skyRing.CanCollide = false
		skyRing.Parent = vipWorld

		local vipBreakRoof = Instance.new("Part")
		vipBreakRoof.Name = "VipBreakableRoof"
		vipBreakRoof.Shape = Enum.PartType.Cylinder
		vipBreakRoof.Size = Vector3.new(0.45, 28.5, 28.5)
		vipBreakRoof.CFrame = CFrame.new(vipCenter.X, 29.5, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		vipBreakRoof.Color = Color3.fromRGB(130, 232, 255)
		vipBreakRoof.Material = Enum.Material.Glass
		vipBreakRoof.Transparency = 0.35
		vipBreakRoof.Anchored = true
		vipBreakRoof.CanCollide = false
		vipBreakRoof.Parent = vipWorld

		-- 4) Majestic North Sultan Throne Arch & 3D Golden Palace Banner (Behind Bed, visible on Launch!)
		local northZ = vipCenter.Z - 24
		makePart({
			Name = "VipThroneBackdropWall",
			Size = Vector3.new(26, 16, 1.8),
			CFrame = CFrame.new(vipCenter.X, 6.2, northZ),
			Color = Color3.fromRGB(30, 18, 64),
			Material = Enum.Material.Marble,
			Parent = vipWorld,
		})
		makePart({
			Name = "VipThroneGoldFrame",
			Size = Vector3.new(27.6, 17.4, 1.2),
			CFrame = CFrame.new(vipCenter.X, 6.2, northZ - 0.3),
			Color = Color3.fromRGB(255, 202, 54),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = vipWorld,
		})
		-- Twin Glowing Starlight Waterfalls flanking the Throne Wall
		for _, wx in ipairs({ -10.5, 10.5 }) do
			local wf = makePart({
				Name = "VipLightWaterfall",
				Size = Vector3.new(3.2, 14.5, 0.5),
				CFrame = CFrame.new(vipCenter.X + wx, 6.0, northZ + 0.9),
				Color = Color3.fromRGB(82, 238, 255),
				Material = Enum.Material.Neon,
				Transparency = 0.25,
				CanCollide = false,
				Parent = vipWorld,
			})
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = Color3.fromRGB(150, 250, 255)
			sp.Parent = wf
		end
		-- Giant 3D Golden Crown Crest atop the North Palace Arch!
		makePart({
			Name = "VipCrownBase",
			Size = Vector3.new(8.2, 1.6, 1.6),
			CFrame = CFrame.new(vipCenter.X, 15.8, northZ + 0.4),
			Color = Color3.fromRGB(255, 208, 48),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = vipWorld,
		})
		for _, cSpec in ipairs({ { X = -3.0, H = 3.2 }, { X = 0, H = 4.6 }, { X = 3.0, H = 3.2 } }) do
			makePart({
				Name = "VipCrownSpike",
				Size = Vector3.new(1.5, cSpec.H, 1.4),
				CFrame = CFrame.new(vipCenter.X + cSpec.X, 16.5 + cSpec.H * 0.5, northZ + 0.4),
				Color = Color3.fromRGB(255, 218, 68),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = vipWorld,
			})
		end
		-- Crisp 3D SurfaceGui Royal Sign directly embedded into the North Palace Arch (NO ugly floating box!)
		local vipSignPanel = makePart({
			Name = "VipPalaceSignPanel",
			Size = Vector3.new(17.2, 6.4, 0.35),
			CFrame = CFrame.new(vipCenter.X, 8.6, northZ + 1.05),
			Color = Color3.fromRGB(22, 12, 50),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = vipWorld,
		})
		local vipSurf = Instance.new("SurfaceGui")
		vipSurf.Face = Enum.NormalId.Back
		vipSurf.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		vipSurf.PixelsPerStud = 36
		vipSurf.LightInfluence = 0
		vipSurf.Parent = vipSignPanel
		local vipSignBg = Instance.new("Frame")
		vipSignBg.Size = UDim2.fromScale(1, 1)
		vipSignBg.BackgroundColor3 = Color3.fromRGB(24, 14, 54)
		vipSignBg.BorderSizePixel = 0
		vipSignBg.Parent = vipSurf
		local vsCorner = Instance.new("UICorner")
		vsCorner.CornerRadius = UDim.new(0.12, 0)
		vsCorner.Parent = vipSignBg
		local vsStroke = Instance.new("UIStroke")
		vsStroke.Color = Color3.fromRGB(255, 208, 56)
		vsStroke.Thickness = 6
		vsStroke.Parent = vipSignBg
		local vipSignTitle = Instance.new("TextLabel")
		vipSignTitle.BackgroundTransparency = 1
		vipSignTitle.Position = UDim2.fromScale(0.04, 0.08)
		vipSignTitle.Size = UDim2.fromScale(0.92, 0.48)
		vipSignTitle.Font = Enum.Font.GothamBlack
		vipSignTitle.Text = "👑 VIP SULTAN PALACE 👑"
		vipSignTitle.TextColor3 = Color3.fromRGB(255, 224, 72)
		vipSignTitle.TextScaled = true
		vipSignTitle.Parent = vipSignBg
		local vipSignSub = Instance.new("TextLabel")
		vipSignSub.BackgroundTransparency = 1
		vipSignSub.Position = UDim2.fromScale(0.04, 0.58)
		vipSignSub.Size = UDim2.fromScale(0.92, 0.34)
		vipSignSub.Font = Enum.Font.GothamBold
		vipSignSub.Text = "💰 KOIN x3  •  ⚡ POWER x1.5  •  🔥 SEASON XP x2!"
		vipSignSub.TextColor3 = Color3.fromRGB(130, 248, 255)
		vipSignSub.TextScaled = true
		vipSignSub.Parent = vipSignBg

		-- 5) Luxury Side Wing Props (West: Sultan Gold Vault & Crystal Fountain | East: Velvet Penthouse Lounge & Galaxy Globe!)
		-- West Wing: Stacked Gleaming Gold Bullion & Giant Diamond Pedestal
		local westPos = Vector3.new(vipCenter.X - 20, -1.6, vipCenter.Z - 4)
		makePart({
			Name = "VipVaultPedestal",
			Size = Vector3.new(9.5, 1.4, 9.5),
			CFrame = CFrame.new(westPos.X, -1.1, westPos.Z),
			Color = Color3.fromRGB(242, 236, 224),
			Material = Enum.Material.Marble,
			Parent = vipWorld,
		})
		for row = 0, 2 do
			for col = 0, 2 - row do
				makePart({
					Name = "VipGoldBar_" .. row .. "_" .. col,
					Size = Vector3.new(2.2, 1.0, 4.4),
					CFrame = CFrame.new(westPos.X - 2.4 + col * 2.4 + row * 1.2, 0.1 + row * 1.05, westPos.Z),
					Color = Color3.fromRGB(255, 206, 48),
					Material = Enum.Material.Metal,
					Parent = vipWorld,
				})
			end
		end
		local bigDiamond = Instance.new("Part")
		bigDiamond.Name = "VipSultanDiamond"
		bigDiamond.Size = Vector3.new(3.2, 3.2, 3.2)
		bigDiamond.CFrame = CFrame.new(westPos.X, 4.9, westPos.Z) * CFrame.Angles(math.rad(45), math.rad(35), math.rad(45))
		bigDiamond.Color = Color3.fromRGB(92, 245, 255)
		bigDiamond.Material = Enum.Material.Neon
		bigDiamond.Anchored = true
		bigDiamond.CanCollide = false
		bigDiamond.Parent = vipWorld
		local dSpk = Instance.new("Sparkles")
		dSpk.SparkleColor = Color3.fromRGB(130, 250, 255)
		dSpk.Parent = bigDiamond

		-- East Wing: Sultan Velvet Penthouse Lounge + Glowing Holographic Galaxy Globe
		local eastPos = Vector3.new(vipCenter.X + 20, -1.6, vipCenter.Z - 4)
		makePart({
			Name = "VipLoungeRug",
			Size = Vector3.new(10.5, 0.2, 10.5),
			CFrame = CFrame.new(eastPos.X, -1.65, eastPos.Z),
			Color = Color3.fromRGB(168, 28, 72),
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = vipWorld,
		})
		makePart({
			Name = "VipSofaSeat",
			Size = Vector3.new(3.6, 1.8, 8.6),
			CFrame = CFrame.new(eastPos.X + 2.6, -0.7, eastPos.Z),
			Color = Color3.fromRGB(186, 32, 76),
			Material = Enum.Material.Fabric,
			Parent = vipWorld,
		})
		makePart({
			Name = "VipSofaBack",
			Size = Vector3.new(1.2, 3.6, 8.6),
			CFrame = CFrame.new(eastPos.X + 4.0, 0.8, eastPos.Z),
			Color = Color3.fromRGB(255, 202, 54),
			Material = Enum.Material.Metal,
			Parent = vipWorld,
		})
		makePart({
			Name = "VipHoloPedestal",
			Size = Vector3.new(3.0, 2.4, 3.0),
			CFrame = CFrame.new(eastPos.X - 2.0, -0.4, eastPos.Z),
			Color = Color3.fromRGB(36, 22, 74),
			Material = Enum.Material.Marble,
			Parent = vipWorld,
		})
		local holoGlobe = Instance.new("Part")
		holoGlobe.Name = "VipHoloGalaxyGlobe"
		holoGlobe.Shape = Enum.PartType.Ball
		holoGlobe.Size = Vector3.new(3.6, 3.6, 3.6)
		holoGlobe.CFrame = CFrame.new(eastPos.X - 2.0, 3.2, eastPos.Z)
		holoGlobe.Color = Color3.fromRGB(158, 78, 255)
		holoGlobe.Material = Enum.Material.Neon
		holoGlobe.Transparency = 0.18
		holoGlobe.Anchored = true
		holoGlobe.CanCollide = false
		holoGlobe.Parent = vipWorld
		local holoRing = Instance.new("Part")
		holoRing.Name = "VipHoloRing"
		holoRing.Shape = Enum.PartType.Cylinder
		holoRing.Size = Vector3.new(0.2, 6.2, 6.2)
		holoRing.CFrame = CFrame.new(eastPos.X - 2.0, 3.2, eastPos.Z) * CFrame.Angles(math.rad(20), 0, math.rad(72))
		holoRing.Color = Color3.fromRGB(255, 214, 62)
		holoRing.Material = Enum.Material.Neon
		holoRing.Anchored = true
		holoRing.CanCollide = false
		holoRing.Parent = vipWorld

		-- 6) CENTERPIECE: Stepped Royal Gold Dais & Sculpted 4-Poster Sultan Cosmic Bed!
		--    Top Mattress Surface aligned to Y ≈ 1.4 so bounce height matches Normal Arena smoothly!
		local dais1 = Instance.new("Part")
		dais1.Name = "VipDaisStep1"
		dais1.Shape = Enum.PartType.Cylinder
		dais1.Size = Vector3.new(0.8, 21.5, 21.5)
		dais1.CFrame = CFrame.new(vipCenter.X, -1.45, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		dais1.Color = Color3.fromRGB(246, 240, 228)
		dais1.Material = Enum.Material.Marble
		dais1.Anchored = true
		dais1.Parent = vipWorld
		local daisRim = Instance.new("Part")
		daisRim.Name = "VipDaisGoldRim"
		daisRim.Shape = Enum.PartType.Cylinder
		daisRim.Size = Vector3.new(0.9, 22.1, 22.1)
		daisRim.CFrame = CFrame.new(vipCenter.X, -1.5, vipCenter.Z) * CFrame.Angles(0, 0, math.rad(90))
		daisRim.Color = Color3.fromRGB(255, 204, 52)
		daisRim.Material = Enum.Material.Neon
		daisRim.Anchored = true
		daisRim.CanCollide = false
		daisRim.Parent = vipWorld

		-- Ornate Royal Gold & Deep Mahogany Luxury Bed Frame
		makePart({
			Name = "VipBedFrame",
			Size = Vector3.new(13.6, 1.5, 16.4),
			CFrame = CFrame.new(vipCenter.X, -0.3, vipCenter.Z),
			Color = Color3.fromRGB(255, 198, 48),
			Material = Enum.Material.Metal,
			Parent = vipWorld,
		})
		-- Plush Quilted Royal-Purple & Gold Sultan Bounce Mattress (Squashes elastically on every bounce!)
		local vipBedPad = makePart({
			Name = "VipBounceBedPad",
			Size = Vector3.new(12.2, 1.55, 15.0),
			CFrame = CFrame.new(vipCenter.X, 0.95, vipCenter.Z),
			Color = Color3.fromRGB(132, 52, 238),
			Material = Enum.Material.Fabric,
			Parent = vipWorld,
		})
		local vipBedGlowTrim = makePart({
			Name = "VipBedGlowTrim",
			Size = Vector3.new(12.6, 0.35, 15.4),
			CFrame = CFrame.new(vipCenter.X, 0.45, vipCenter.Z),
			Color = Color3.fromRGB(255, 214, 62),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = vipWorld,
		})
		local vipBedSpk = Instance.new("Sparkles")
		vipBedSpk.SparkleColor = Color3.fromRGB(255, 226, 86)
		vipBedSpk.Parent = vipBedGlowTrim

		-- Royal Tufted Gold-Framed Headboard + Twin Velvet Pillows + 4 Ornate Corner Finial Posts!
		makePart({
			Name = "VipHeadboardGold",
			Size = Vector3.new(14.0, 6.2, 1.3),
			CFrame = CFrame.new(vipCenter.X, 2.9, vipCenter.Z - 7.9),
			Color = Color3.fromRGB(255, 202, 52),
			Material = Enum.Material.Metal,
			Parent = vipWorld,
		})
		makePart({
			Name = "VipHeadboardVelvet",
			Size = Vector3.new(12.2, 4.6, 1.45),
			CFrame = CFrame.new(vipCenter.X, 3.0, vipCenter.Z - 7.82),
			Color = Color3.fromRGB(182, 28, 74),
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = vipWorld,
		})
		for _, pOff in ipairs({ -3.1, 3.1 }) do
			makePart({
				Name = "VipSilkPillow",
				Size = Vector3.new(4.4, 1.0, 2.6),
				CFrame = CFrame.new(vipCenter.X + pOff, 2.05, vipCenter.Z - 5.4) * CFrame.Angles(math.rad(14), 0, 0),
				Color = Color3.fromRGB(255, 246, 224),
				Material = Enum.Material.Fabric,
				CanCollide = false,
				Parent = vipWorld,
			})
		end
		for _, cp in ipairs({
			Vector3.new(-6.6, 0, -8.0),
			Vector3.new(6.6, 0, -8.0),
			Vector3.new(-6.6, 0, 8.0),
			Vector3.new(6.6, 0, 8.0),
		}) do
			local postH = if cp.Z < 0 then 7.6 else 4.6
			makePart({
				Name = "VipBedPost",
				Size = Vector3.new(0.95, postH, 0.95),
				CFrame = CFrame.new(vipCenter.X + cp.X, -0.5 + postH * 0.5, vipCenter.Z + cp.Z),
				Color = Color3.fromRGB(255, 204, 58),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = vipWorld,
			})
			local fin = Instance.new("Part")
			fin.Name = "VipBedFinial"
			fin.Shape = Enum.PartType.Ball
			fin.Size = Vector3.new(1.5, 1.5, 1.5)
			fin.CFrame = CFrame.new(vipCenter.X + cp.X, -0.2 + postH, vipCenter.Z + cp.Z)
			fin.Color = Color3.fromRGB(115, 245, 255)
			fin.Material = Enum.Material.Neon
			fin.Anchored = true
			fin.CanCollide = false
			fin.Parent = vipWorld
		end

		-- Return Portal from VIP Sultan Palace -> Back to Grand Lobby Plaza!
		makePortalArch(
			"PortalFromVipToLobby",
			"🏠 KEMBALI KE LOBBY",
			Vector3.new(vipCenter.X, -1.6, vipCenter.Z + 33),
			vipCenter,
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
				npcBB.Size = UDim2.new(6.8, 0, 1.15, 0)
				npcBB.StudsOffset = Vector3.new(0, 2.1, 0)
				npcBB.MaxDistance = 20
				npcBB.AlwaysOnTop = false
				npcBB.LightInfluence = 0
				npcBB.Parent = npcHead
				local npcLbl = Instance.new("TextLabel")
				npcLbl.Size = UDim2.fromScale(1, 1)
				npcLbl.BackgroundColor3 = Color3.fromRGB(255, 248, 232)
				npcLbl.BackgroundTransparency = 0.04
				npcLbl.Font = Enum.Font.GothamBold
				npcLbl.Text = theme.Greeting
				npcLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
				npcLbl.TextScaled = true
				npcLbl.Parent = npcBB
				local npcCr = Instance.new("UICorner")
				npcCr.CornerRadius = UDim.new(0.28, 0)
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
			bb.Size = UDim2.new(9.2, 0, 2.0, 0)
			bb.MaxDistance = 36
			bb.AlwaysOnTop = false
			bb.LightInfluence = 0
			bb.Parent = signPart

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
			lbl.BackgroundTransparency = 0.08
			lbl.Font = Enum.Font.GothamBlack
			lbl.Text = cfg.Title
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.TextScaled = true
			lbl.TextStrokeColor3 = Color3.fromRGB(10, 8, 22)
			lbl.TextStrokeTransparency = 0.1
			lbl.Parent = bb
			local sPad = Instance.new("UIPadding")
			sPad.PaddingLeft = UDim.new(0.08, 0)
			sPad.PaddingRight = UDim.new(0.08, 0)
			sPad.PaddingTop = UDim.new(0.14, 0)
			sPad.PaddingBottom = UDim.new(0.14, 0)
			sPad.Parent = lbl
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0.28, 0)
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
					if d.Name ~= "PivotRoot" then
						d.Parent = dispModel
					end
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
				dec.Texture = "rbxassetid://116443460439014"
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
			Title = "✨ TOKO SAYAP",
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

		local eggStandPos = Vector3.new(lobbyCenter.X - 54, 0, lobbyCenter.Z + 26)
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
		-- Crisp 3D Mounted Marquee Sign on Back Wall (NEVER floats over Egg Prize Boards!)
		local eggMarquee = makePart({
			Name = "EggStandMarquee",
			Size = Vector3.new(22.0, 2.8, 1.0),
			CFrame = eggCF * CFrame.new(0, 9.2, 4.8),
			Color = Color3.fromRGB(24, 20, 48),
			Material = Enum.Material.SmoothPlastic,
			Parent = eggStandFolder,
		})
		makePart({
			Name = "EggStandMarqueeTrim",
			Size = Vector3.new(22.6, 3.2, 0.7),
			CFrame = eggCF * CFrame.new(0, 9.2, 4.95),
			Color = Color3.fromRGB(255, 205, 65),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = eggStandFolder,
		})
		local eggHeadGui = Instance.new("SurfaceGui")
		eggHeadGui.Face = Enum.NormalId.Front
		eggHeadGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		eggHeadGui.PixelsPerStud = 38
		eggHeadGui.LightInfluence = 0
		eggHeadGui.Parent = eggMarquee
		local eggHeadLbl = Instance.new("TextLabel")
		eggHeadLbl.Size = UDim2.fromScale(1, 1)
		eggHeadLbl.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
		eggHeadLbl.BorderSizePixel = 0
		eggHeadLbl.Font = Enum.Font.GothamBlack
		eggHeadLbl.Text = "🥚 KANDANG TELUR PET"
		eggHeadLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		eggHeadLbl.TextScaled = true
		eggHeadLbl.Parent = eggHeadGui
		local eggHeadPad = Instance.new("UIPadding")
		eggHeadPad.PaddingLeft = UDim.new(0.05, 0)
		eggHeadPad.PaddingRight = UDim.new(0.05, 0)
		eggHeadPad.PaddingTop = UDim.new(0.12, 0)
		eggHeadPad.PaddingBottom = UDim.new(0.12, 0)
		eggHeadPad.Parent = eggHeadLbl

		-- Shared Builder for Sculpted 3D Eggs + Pet-Sim-Style Floating Prize & % Drop-Rate Display!
		local propModelsFolder = ReplicatedStorage:FindFirstChild("PropModels")
		local RARITY_COLORS: { [string]: Color3 } = {
			COMMON = Color3.fromRGB(215, 224, 240),
			RARE = Color3.fromRGB(82, 184, 255),
			EPIC = Color3.fromRGB(185, 102, 255),
			LEGENDARY = Color3.fromRGB(255, 206, 52),
			MYTHIC = Color3.fromRGB(255, 92, 195),
		}

		local function spawn3DEggPedestal(parentFolder: Instance, pedCF: CFrame, eggDef: BounceConfig.EggTierDef): ()
			local isRobuxEgg = (eggDef.RobuxPrice ~= nil and eggDef.RobuxPrice > 0)
			local isGodly = (eggDef.Id == "Egg_Godly_Robux")
			local isVip = (eggDef.Id == "Egg_VIP_Robux")

			local ped = Instance.new("Part")
			ped.Name = "EggPedestal_" .. eggDef.Id
			ped.Shape = Enum.PartType.Cylinder
			ped.Size = Vector3.new(2.2, 5.8, 5.8)
			ped.CFrame = pedCF * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90))
			ped.Color = if isRobuxEgg then Color3.fromRGB(48, 24, 86) else Color3.fromRGB(36, 32, 68)
			ped.Material = Enum.Material.SmoothPlastic
			ped.Anchored = true
			ped.Parent = parentFolder

			local pedRing = Instance.new("Part")
			pedRing.Name = "EggPedRing_" .. eggDef.Id
			pedRing.Shape = Enum.PartType.Cylinder
			pedRing.Size = Vector3.new(0.36, 6.2, 6.2)
			pedRing.CFrame = pedCF * CFrame.new(0, 1.32, 0) * CFrame.Angles(0, 0, math.rad(90))
			pedRing.Color = eggDef.AccentColor
			pedRing.Material = Enum.Material.Neon
			pedRing.Anchored = true
			pedRing.CanCollide = false
			pedRing.Parent = parentFolder

			-- Extra glowing upper aura ring for premium Robux Eggs!
			if isRobuxEgg then
				local haloRing = Instance.new("Part")
				haloRing.Name = "EggAuraRing_" .. eggDef.Id
				haloRing.Shape = Enum.PartType.Cylinder
				haloRing.Size = Vector3.new(0.22, 5.4, 5.4)
				haloRing.CFrame = pedCF * CFrame.new(0, 3.8, 0) * CFrame.Angles(math.rad(18), 0, math.rad(90))
				haloRing.Color = if isGodly then Color3.fromRGB(255, 224, 68) else eggDef.AccentColor
				haloRing.Material = Enum.Material.Neon
				haloRing.Transparency = 0.25
				haloRing.Anchored = true
				haloRing.CanCollide = false
				haloRing.Parent = parentFolder
			end

			-- Solid Collider + Prompt Anchor Part (invisible when sculpted Blender 3D Egg is mounted!)
			local eggPart = Instance.new("Part")
			eggPart.Name = "EggModel_" .. eggDef.Id
			eggPart.Shape = Enum.PartType.Ball
			eggPart.Size = Vector3.new(4.4, 5.4, 4.4)
			eggPart.CFrame = pedCF * CFrame.new(0, 3.85, 0)
			eggPart.Color = eggDef.ShellColor
			eggPart.Material = Enum.Material.SmoothPlastic
			eggPart.Anchored = true
			eggPart.CanCollide = true
			eggPart:SetAttribute("EggId", eggDef.Id)
			eggPart.Parent = parentFolder

			local meshName = eggDef.ModelName
			local eggTpl = if propModelsFolder and meshName then propModelsFolder:FindFirstChild(meshName) else nil
			if eggTpl and eggTpl:IsA("Model") then
				eggPart.Transparency = 1
				local sculptedEgg = eggTpl:Clone()
				sculptedEgg.Name = "SculptedEgg_" .. eggDef.Id
				local sc = if isGodly then 1.06 else 0.94
				-- NOTE: Model:ScaleTo() in Roblox already scales SpecialMesh.Scale automatically!
				sculptedEgg:ScaleTo(sc)
				for _, d in ipairs(sculptedEgg:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
						if isGodly then
							-- Keep sculpted Egg texture intact! Tint via VertexColor (SpecialMesh) or Color (MeshPart)!
							local sm = d:FindFirstChildOfClass("SpecialMesh")
							if sm then
								sm.VertexColor = Vector3.new(1.55, 0.62, 1.38)
							elseif d:IsA("MeshPart") then
								d.Color = Color3.fromRGB(255, 145, 245)
							end
							d.Material = Enum.Material.SmoothPlastic
						elseif isVip then
							local sm = d:FindFirstChildOfClass("SpecialMesh")
							if sm then
								sm.VertexColor = Vector3.new(0.45, 1.32, 1.68)
							elseif d:IsA("MeshPart") then
								d.Color = Color3.fromRGB(130, 228, 255)
							end
							d.Material = Enum.Material.SmoothPlastic
						end
					end
				end
				sculptedEgg:PivotTo(pedCF * CFrame.new(0, 1.38, 0))
				sculptedEgg.Parent = parentFolder
			else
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
					spot.Parent = parentFolder
				end
			end

			local spk = Instance.new("Sparkles")
			spk.SparkleColor = eggDef.AccentColor
			spk.Parent = eggPart

			local priceStr = if isRobuxEgg then string.format("R$ %d Robux", eggDef.RobuxPrice :: number) else string.format("%d Coins", eggDef.Cost)

			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "HatchPrompt_" .. eggDef.Id
			prompt.ActionText = string.format("Tetaskan %s (%s)", eggDef.Name, priceStr)
			prompt.ObjectText = if isRobuxEgg then "💎 GACHA TELUR ROBUX" else "🥚 Kandang Telur"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("EggId", eggDef.Id)
			prompt.Parent = eggPart

			-- PET-SIM-99 STYLE 3D WORLD-SCALE PRIZE & DROP-RATE BOARD ABOVE EVERY EGG!
			-- Uses Studs-based Size (7.2 x 5.8 studs) so boards scale naturally in 3D perspective
			-- and NEVER overlap adjacent eggs spaced 11.2 studs apart!
			local prizes = BounceConfig.GetEggPrizeTable(eggDef.Id)
			local rowCount = math.max(1, #prizes)
			local boardHeightStuds = 2.0 + rowCount * 0.78

			local eBB = Instance.new("BillboardGui")
			eBB.Name = "EggPrizeDisplay_" .. eggDef.Id
			eBB.Size = UDim2.new(7.0, 0, boardHeightStuds, 0)
			eBB.StudsOffset = Vector3.new(0, 5.4, 0)
			eBB.MaxDistance = 30
			eBB.AlwaysOnTop = false
			eBB.LightInfluence = 0
			eBB.Parent = eggPart

			local eBg = Instance.new("Frame")
			eBg.Size = UDim2.fromScale(1, 1)
			eBg.BackgroundColor3 = if isRobuxEgg then Color3.fromRGB(28, 16, 56) else Color3.fromRGB(22, 22, 46)
			eBg.BackgroundTransparency = 0.05
			eBg.Parent = eBB
			local ec2 = Instance.new("UICorner")
			ec2.CornerRadius = UDim.new(0.08, 0)
			ec2.Parent = eBg
			local es2 = Instance.new("UIStroke")
			es2.Color = eggDef.AccentColor
			es2.Thickness = 2.2
			es2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			es2.Parent = eBg

			local eTitle = Instance.new("TextLabel")
			eTitle.BackgroundTransparency = 1
			eTitle.Position = UDim2.fromScale(0.04, 0.03)
			eTitle.Size = UDim2.fromScale(0.92, 0.14)
			eTitle.Font = Enum.Font.GothamBlack
			eTitle.Text = if isGodly then ("🌈 " .. eggDef.Name) elseif isRobuxEgg then ("💎 " .. eggDef.Name) else ("🥚 " .. eggDef.Name)
			eTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
			eTitle.TextScaled = true
			eTitle.Parent = eBg

			local pricePill = Instance.new("TextLabel")
			pricePill.Position = UDim2.fromScale(0.08, 0.18)
			pricePill.Size = UDim2.fromScale(0.84, 0.13)
			pricePill.BackgroundColor3 = if isRobuxEgg then Color3.fromRGB(255, 198, 48) else Color3.fromRGB(46, 54, 96)
			pricePill.Font = Enum.Font.GothamBlack
			pricePill.Text = if isRobuxEgg then string.format("💎 R$ %d ROBUX", eggDef.RobuxPrice :: number) else string.format("💰 %d COINS", eggDef.Cost)
			pricePill.TextColor3 = if isRobuxEgg then Color3.fromRGB(28, 18, 48) else Color3.fromRGB(255, 224, 85)
			pricePill.TextScaled = true
			pricePill.Parent = eBg
			local pCor = Instance.new("UICorner")
			pCor.CornerRadius = UDim.new(0.28, 0)
			pCor.Parent = pricePill
			local pPad = Instance.new("UIPadding")
			pPad.PaddingTop = UDim.new(0.12, 0)
			pPad.PaddingBottom = UDim.new(0.12, 0)
			pPad.PaddingLeft = UDim.new(0.06, 0)
			pPad.PaddingRight = UDim.new(0.06, 0)
			pPad.Parent = pricePill

			-- Render EVERY prize inside this Egg with its Icon, Name, Rarity Color & exact % Drop Rate!
			local listAreaY = 0.34
			local listAreaH = 0.62
			local rowStep = listAreaH / rowCount
			local rowH = rowStep * 0.86

			for pi, prize in ipairs(prizes) do
				local rowY = listAreaY + (pi - 1) * rowStep
				local rCol = if prize.Evolve >= 2
					then Color3.fromRGB(255, 112, 225)
					elseif prize.Evolve == 1 then Color3.fromRGB(255, 218, 68)
					else (RARITY_COLORS[prize.Rarity] or Color3.fromRGB(220, 225, 240))

				local rowBg = Instance.new("Frame")
				rowBg.Name = "PrizeRow_" .. tostring(pi)
				rowBg.Position = UDim2.fromScale(0.04, rowY)
				rowBg.Size = UDim2.fromScale(0.92, rowH)
				rowBg.BackgroundColor3 = Color3.fromRGB(16, 14, 34)
				rowBg.BackgroundTransparency = 0.25
				rowBg.Parent = eBg
				local rc = Instance.new("UICorner")
				rc.CornerRadius = UDim.new(0.22, 0)
				rc.Parent = rowBg

				local nmLbl = Instance.new("TextLabel")
				nmLbl.Name = "NameLabel"
				nmLbl.BackgroundTransparency = 1
				nmLbl.Position = UDim2.fromScale(0.03, 0.08)
				nmLbl.Size = UDim2.fromScale(0.66, 0.84)
				nmLbl.Font = Enum.Font.GothamBold
				nmLbl.Text = string.format("%s %s", prize.Icon, prize.Name)
				nmLbl.TextColor3 = rCol
				nmLbl.TextScaled = true
				nmLbl.TextXAlignment = Enum.TextXAlignment.Left
				nmLbl.Parent = rowBg

				local pctLbl = Instance.new("TextLabel")
				pctLbl.Name = "PctLabel"
				pctLbl.BackgroundTransparency = 1
				pctLbl.Position = UDim2.fromScale(0.70, 0.08)
				pctLbl.Size = UDim2.fromScale(0.27, 0.84)
				pctLbl.Font = Enum.Font.GothamBlack
				pctLbl.Text = if prize.Percent < 1
					then string.format("%.2f%%", prize.Percent)
					elseif prize.Percent < 10 then string.format("%.1f%%", prize.Percent)
					else string.format("%.0f%%", prize.Percent)
				pctLbl.TextColor3 = if prize.Percent <= 0.1 then Color3.fromRGB(255, 112, 225) else Color3.fromRGB(255, 255, 255)
				pctLbl.TextScaled = true
				pctLbl.TextXAlignment = Enum.TextXAlignment.Right
				pctLbl.Parent = rowBg
			end
		end

		-- Mount the 2 Coin Eggs cleanly on the West Egg Stand (11.4 studs apart — zero overlapping boards!)
		local coinEggs: { BounceConfig.EggTierDef } = {}
		local robuxEggs: { BounceConfig.EggTierDef } = {}
		for _, eggDef in ipairs(BounceConfig.EGG_TIERS) do
			if eggDef.RobuxPrice and eggDef.RobuxPrice > 0 then
				table.insert(robuxEggs, eggDef)
			else
				table.insert(coinEggs, eggDef)
			end
		end

		for idx, eggDef in ipairs(coinEggs) do
			local xOff = (idx - (#coinEggs + 1) * 0.5) * 11.4
			spawn3DEggPedestal(eggStandFolder, eggCF * CFrame.new(xOff, 0, -0.6), eggDef)
		end

		eggStandFolder.Parent = lobby

		-- =====================================================================
		-- 💎 GRAND 3D ROBUX EGG GACHA PAVILION (South-East Corner — Clear of AFK Gym Road!)
		--    3 Exclusive Robux 3D Eggs (R$ 49 VIP, R$ 99 Mythic, R$ 249 Godly Rainbow!)
		--    East Road to AFK Training Place (Z = +18) is now 100% WIDE OPEN!
		-- =====================================================================
		local robuxEggFolder = Instance.new("Folder")
		robuxEggFolder.Name = "RobuxEggStand"
		robuxEggFolder.Parent = lobby

		local rEggPos = Vector3.new(lobbyCenter.X + 44, 0, lobbyCenter.Z + 54)
		local rEggCF = CFrame.lookAt(rEggPos, Vector3.new(lobbyCenter.X + 18, 0, lobbyCenter.Z))
		makeWalkway(Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z), rEggPos)

		-- Royal Purple & Gold VIP Pavilion Stage (36 studs wide — generous 11.2-stud egg spacing!)
		makePart({
			Name = "RobuxEggDeck",
			Size = Vector3.new(36.0, 1.2, 13.0),
			CFrame = rEggCF * CFrame.new(0, -1.4, 0),
			Color = Color3.fromRGB(40, 20, 78),
			Material = Enum.Material.SmoothPlastic,
			Parent = robuxEggFolder,
		})
		makePart({
			Name = "RobuxEggRim",
			Size = Vector3.new(36.6, 0.38, 13.6),
			CFrame = rEggCF * CFrame.new(0, -0.75, 0),
			Color = Color3.fromRGB(255, 206, 52),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = robuxEggFolder,
		})
		makePart({
			Name = "RobuxEggBackWall",
			Size = Vector3.new(35.0, 8.6, 1.2),
			CFrame = rEggCF * CFrame.new(0, 3.6, 5.2),
			Color = Color3.fromRGB(30, 16, 62),
			Material = Enum.Material.SmoothPlastic,
			Parent = robuxEggFolder,
		})
		makePart({
			Name = "RobuxEggBackGlow",
			Size = Vector3.new(35.4, 0.45, 1.4),
			CFrame = rEggCF * CFrame.new(0, 8.0, 5.2),
			Color = Color3.fromRGB(255, 86, 185),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = robuxEggFolder,
		})

		-- Crisp 3D Mounted Pavilion Marquee Sign on Back Wall (zero floating overlap!)
		local rMarquee = makePart({
			Name = "RobuxEggMarquee",
			Size = Vector3.new(32.0, 3.2, 1.0),
			CFrame = rEggCF * CFrame.new(0, 9.8, 5.2),
			Color = Color3.fromRGB(36, 16, 72),
			Material = Enum.Material.SmoothPlastic,
			Parent = robuxEggFolder,
		})
		makePart({
			Name = "RobuxEggMarqueeTrim",
			Size = Vector3.new(32.6, 3.6, 0.7),
			CFrame = rEggCF * CFrame.new(0, 9.8, 5.35),
			Color = Color3.fromRGB(255, 92, 195),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = robuxEggFolder,
		})
		local rHeadGui = Instance.new("SurfaceGui")
		rHeadGui.Face = Enum.NormalId.Front
		rHeadGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		rHeadGui.PixelsPerStud = 38
		rHeadGui.LightInfluence = 0
		rHeadGui.Parent = rMarquee
		local rHLbl = Instance.new("TextLabel")
		rHLbl.Size = UDim2.fromScale(1, 1)
		rHLbl.BackgroundColor3 = Color3.fromRGB(36, 16, 72)
		rHLbl.BorderSizePixel = 0
		rHLbl.Font = Enum.Font.GothamBlack
		rHLbl.Text = "💎 GACHA TELUR ROBUX SULTAN 💎"
		rHLbl.TextColor3 = Color3.fromRGB(255, 224, 72)
		rHLbl.TextScaled = true
		rHLbl.Parent = rHeadGui
		local rHPad = Instance.new("UIPadding")
		rHPad.PaddingLeft = UDim.new(0.05, 0)
		rHPad.PaddingRight = UDim.new(0.05, 0)
		rHPad.PaddingTop = UDim.new(0.12, 0)
		rHPad.PaddingBottom = UDim.new(0.12, 0)
		rHPad.Parent = rHLbl

		for idx, eggDef in ipairs(robuxEggs) do
			local xOff = (idx - (#robuxEggs + 1) * 0.5) * 11.2
			spawn3DEggPedestal(robuxEggFolder, rEggCF * CFrame.new(xOff, 0, -0.6), eggDef)
		end

		-- =====================================================================
		-- 🎡 PHYSICAL 3D DAILY SPIN WHEEL BOOTH (South-West Lobby Plaza!)
		-- =====================================================================
		local wheelStand = Instance.new("Folder")
		wheelStand.Name = "DailyWheelStand"
		wheelStand.Parent = lobby

		local wheelPos = Vector3.new(lobbyCenter.X - 34, 0, lobbyCenter.Z + 52)
		local wheelCF = CFrame.lookAt(wheelPos, Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z))
		makeWalkway(Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z), wheelPos)

		makePart({
			Name = "WheelDeck",
			Size = Vector3.new(14.5, 1.2, 11.5),
			CFrame = wheelCF * CFrame.new(0, -1.4, 0),
			Color = Color3.fromRGB(48, 28, 92),
			Material = Enum.Material.SmoothPlastic,
			Parent = wheelStand,
		})
		makePart({
			Name = "WheelDeckRim",
			Size = Vector3.new(15.0, 0.36, 12.0),
			CFrame = wheelCF * CFrame.new(0, -0.76, 0),
			Color = Color3.fromRGB(255, 206, 52),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = wheelStand,
		})
		-- Twin pillars & golden base supporting the 3D Wheel
		for _, sx in ipairs({ -4.8, 4.8 }) do
			makePart({
				Name = "WheelPillar",
				Size = Vector3.new(1.1, 8.8, 1.1),
				CFrame = wheelCF * CFrame.new(sx, 3.6, 1.8),
				Color = Color3.fromRGB(36, 26, 68),
				Material = Enum.Material.Metal,
				Parent = wheelStand,
			})
		end
		local wheelRotor = Instance.new("Part")
		wheelRotor.Name = "DailyWheelRotor"
		wheelRotor.Shape = Enum.PartType.Cylinder
		wheelRotor.Size = Vector3.new(0.9, 8.4, 8.4)
		wheelRotor.CFrame = wheelCF * CFrame.new(0, 6.2, 1.2) * CFrame.Angles(0, math.rad(90), 0)
		wheelRotor.Color = Color3.fromRGB(255, 212, 54)
		wheelRotor.Material = Enum.Material.SmoothPlastic
		wheelRotor.Anchored = true
		wheelRotor.CanCollide = false
		wheelRotor.Parent = wheelStand

		-- 8 Colored Wedge Bulbs around the 3D Wheel Rim
		for wi, wSlot in ipairs(BounceConfig.DAILY_WHEEL_SLOTS) do
			local ang = (wi - 1) * (math.pi * 2 / #BounceConfig.DAILY_WHEEL_SLOTS)
			local peg = Instance.new("Part")
			peg.Name = "WheelPeg_" .. tostring(wi)
			peg.Shape = Enum.PartType.Ball
			peg.Size = Vector3.new(1.35, 1.35, 1.35)
			peg.CFrame = wheelCF * CFrame.new(math.cos(ang) * 3.4, 6.2 + math.sin(ang) * 3.4, 0.72)
			peg.Color = wSlot.Color
			peg.Material = Enum.Material.Neon
			peg.Anchored = true
			peg.CanCollide = false
			peg.Parent = wheelStand
		end
		-- Top Red Pointer Arrow
		makePart({
			Name = "WheelPointer",
			Size = Vector3.new(1.1, 1.8, 0.8),
			CFrame = wheelCF * CFrame.new(0, 10.6, 0.65),
			Color = Color3.fromRGB(255, 62, 86),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = wheelStand,
		})
		local wHub = Instance.new("Part")
		wHub.Name = "WheelHub"
		wHub.Shape = Enum.PartType.Ball
		wHub.Size = Vector3.new(2.2, 2.2, 2.2)
		wHub.CFrame = wheelCF * CFrame.new(0, 6.2, 0.65)
		wHub.Color = Color3.fromRGB(255, 232, 92)
		wHub.Material = Enum.Material.Neon
		wHub.Anchored = true
		wHub.CanCollide = false
		wHub.Parent = wheelStand
		local wSpk = Instance.new("Sparkles")
		wSpk.SparkleColor = Color3.fromRGB(255, 224, 72)
		wSpk.Parent = wHub

		local wheelPad = makePart({
			Name = "DailyWheelPad",
			Size = Vector3.new(8.2, 0.45, 4.8),
			CFrame = wheelCF * CFrame.new(0, -0.55, -2.8),
			Color = Color3.fromRGB(255, 206, 52),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = wheelStand,
		})
		wheelPad.Transparency = 0.25

		local wheelPrompt = Instance.new("ProximityPrompt")
		wheelPrompt.Name = "DailyWheelPrompt"
		wheelPrompt.ActionText = "Putar Roda Harian!"
		wheelPrompt.ObjectText = "🎡 DAILY SPIN WHEEL (GRATIS 1x/HARI!)"
		wheelPrompt.HoldDuration = 0
		wheelPrompt.MaxActivationDistance = 16
		wheelPrompt.RequiresLineOfSight = false
		wheelPrompt.Parent = wheelRotor

		local wBB = Instance.new("BillboardGui")
		wBB.Size = UDim2.new(7.8, 0, 2.1, 0)
		wBB.StudsOffset = Vector3.new(0, 6.2, 0)
		wBB.MaxDistance = 34
		wBB.AlwaysOnTop = false
		wBB.LightInfluence = 0
		wBB.Parent = wheelRotor
		local wLbl = Instance.new("TextLabel")
		wLbl.Size = UDim2.fromScale(1, 1)
		wLbl.BackgroundColor3 = Color3.fromRGB(28, 18, 58)
		wLbl.Font = Enum.Font.GothamBlack
		wLbl.Text = "🎡 DAILY SPIN WHEEL!\n🎁 GRATIS 1x/HARI • GOLDEN PET!"
		wLbl.TextColor3 = Color3.fromRGB(255, 228, 86)
		wLbl.TextScaled = true
		wLbl.Parent = wBB
		local wCor = Instance.new("UICorner")
		wCor.CornerRadius = UDim.new(0.22, 0)
		wCor.Parent = wLbl
		local wStr = Instance.new("UIStroke")
		wStr.Color = Color3.fromRGB(255, 206, 52)
		wStr.Thickness = 2.4
		wStr.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		wStr.Parent = wLbl

		-- =====================================================================
		-- 🏆 GRAND HALL OF FAME: TOP 3 PLAYER STATUES PODIUM + LEADERBOARD!
		-- =====================================================================
		local lbPos = Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z + 52)
		local lbCF = CFrame.lookAt(lbPos, Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z))
		makeWalkway(Vector3.new(lobbyCenter.X, 0, lobbyCenter.Z), lbPos)

		local hallFolder = Instance.new("Folder")
		hallFolder.Name = "TopPlayerStatuesPodium"
		hallFolder.Parent = lobby

		-- Elevated Leaderboard Backdrop behind the 3 Champion Statues
		local lbBoard = makePart({
			Name = "Leaderboard3D",
			Size = Vector3.new(16, 10, 1.2),
			CFrame = lbCF * CFrame.new(0, 10.6, 5.4),
			Color = Color3.fromRGB(28, 34, 54),
			Material = Enum.Material.SmoothPlastic,
			Parent = hallFolder,
		})
		makePart({
			Name = "LeaderboardFrame",
			Size = Vector3.new(16.7, 10.7, 0.8),
			CFrame = lbCF * CFrame.new(0, 10.6, 5.4),
			Color = Color3.fromRGB(255, 184, 48),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = hallFolder,
		})
		-- Twin support pillars holding up the Leaderboard Backdrop
		for _, px in ipairs({ -6.8, 6.8 }) do
			makePart({
				Name = "LeaderboardPillar",
				Size = Vector3.new(1.1, 6.2, 1.1),
				CFrame = lbCF * CFrame.new(px, 2.8, 5.4),
				Color = Color3.fromRGB(48, 42, 86),
				Material = Enum.Material.SmoothPlastic,
				Parent = hallFolder,
			})
		end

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
		lbBody.Position = UDim2.fromOffset(18, 76)
		lbBody.Size = UDim2.new(1, -36, 1, -88)
		lbBody.BackgroundTransparency = 1
		lbBody.Font = Enum.Font.GothamBold
		lbBody.Text = "Belum ada rekor..."
		lbBody.TextColor3 = Color3.fromRGB(255, 245, 228)
		lbBody.TextSize = 22
		lbBody.TextXAlignment = Enum.TextXAlignment.Left
		lbBody.TextYAlignment = Enum.TextYAlignment.Top
		lbBody.Parent = lbGui

		-- Grand Stepped Base Stage for the 3 Champion Statues
		makePart({
			Name = "PodiumStageDeck",
			Size = Vector3.new(22.4, 1.2, 8.6),
			CFrame = lbCF * CFrame.new(0, -1.4, 0.2),
			Color = Color3.fromRGB(248, 242, 228),
			Material = Enum.Material.Marble,
			Parent = hallFolder,
		})
		makePart({
			Name = "PodiumStageTrim",
			Size = Vector3.new(23.0, 0.35, 9.2),
			CFrame = lbCF * CFrame.new(0, -0.78, 0.2),
			Color = Color3.fromRGB(255, 198, 52),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = hallFolder,
		})

		type PodiumConfig = {
			Rank: number,
			XOffset: number,
			Height: number,
			Scale: number,
			Medal: string,
			Accent: Color3,
			BodyCol: Color3,
			DummyCol: Color3,
		}
		local PODIUM_CONFIGS: { PodiumConfig } = {
			{
				Rank = 1,
				XOffset = 0.0,
				Height = 4.2,
				Scale = 1.22,
				Medal = "🥇 #1",
				Accent = Color3.fromRGB(255, 206, 54),
				BodyCol = Color3.fromRGB(58, 46, 98),
				DummyCol = Color3.fromRGB(255, 212, 72),
			},
			{
				Rank = 2,
				XOffset = -6.8,
				Height = 3.0,
				Scale = 1.10,
				Medal = "🥈 #2",
				Accent = Color3.fromRGB(190, 220, 255),
				BodyCol = Color3.fromRGB(48, 48, 86),
				DummyCol = Color3.fromRGB(205, 218, 238),
			},
			{
				Rank = 3,
				XOffset = 6.8,
				Height = 2.1,
				Scale = 1.04,
				Medal = "🥉 #3",
				Accent = Color3.fromRGB(255, 152, 82),
				BodyCol = Color3.fromRGB(56, 42, 74),
				DummyCol = Color3.fromRGB(218, 136, 78),
			},
		}

		type PodiumSlotRuntime = {
			Cfg: PodiumConfig,
			TopCF: CFrame,
			NameLabel: TextLabel,
			StatLabel: TextLabel,
			StatueModel: Model?,
			LastUserId: number?,
		}
		local podiumSlots: { PodiumSlotRuntime } = {}

		for _, pcfg in ipairs(PODIUM_CONFIGS) do
			local baseY = -0.8
			local pedY = baseY + pcfg.Height * 0.5
			local pedCF = lbCF * CFrame.new(pcfg.XOffset, pedY, -0.2)
			local topCF = lbCF * CFrame.new(pcfg.XOffset, baseY + pcfg.Height + 0.16, -0.2)

			local pedBlock = makePart({
				Name = "ChampionPodium_" .. tostring(pcfg.Rank),
				Size = Vector3.new(5.6, pcfg.Height, 5.2),
				CFrame = pedCF,
				Color = pcfg.BodyCol,
				Material = Enum.Material.SmoothPlastic,
				Parent = hallFolder,
			})
			makePart({
				Name = "ChampionPodiumTop_" .. tostring(pcfg.Rank),
				Size = Vector3.new(6.0, 0.32, 5.6),
				CFrame = topCF * CFrame.new(0, -0.16, 0),
				Color = pcfg.Accent,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = hallFolder,
			})

			-- Crisp Front Rank Plaque on Podium (🥇 #1 / 🥈 #2 / 🥉 #3)
			local rankGui = Instance.new("SurfaceGui")
			rankGui.Face = Enum.NormalId.Front
			rankGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			rankGui.PixelsPerStud = 42
			rankGui.LightInfluence = 0
			rankGui.Parent = pedBlock

			local rankLbl = Instance.new("TextLabel")
			rankLbl.BackgroundTransparency = 1
			rankLbl.Size = UDim2.fromScale(1, 1)
			rankLbl.Font = Enum.Font.GothamBlack
			rankLbl.Text = pcfg.Medal
			rankLbl.TextColor3 = pcfg.Accent
			rankLbl.TextStrokeColor3 = Color3.fromRGB(20, 16, 42)
			rankLbl.TextStrokeTransparency = 0
			rankLbl.TextScaled = true
			rankLbl.Parent = rankGui

			-- Subtle Sparkles & Spotlight on each podium
			local spkAnchor = makePart({
				Name = "StatueAnchor_" .. tostring(pcfg.Rank),
				Size = Vector3.new(1, 1, 1),
				CFrame = topCF * CFrame.new(0, 3.2 * pcfg.Scale, 0),
				Color = pcfg.Accent,
				CanCollide = false,
				Parent = hallFolder,
			})
			spkAnchor.Transparency = 1
			spkAnchor.CastShadow = false

			local spk = Instance.new("Sparkles")
			spk.SparkleColor = pcfg.Accent
			spk.Parent = spkAnchor

			if pcfg.Rank == 1 then
				local spot = Instance.new("PointLight")
				spot.Color = Color3.fromRGB(255, 224, 120)
				spot.Brightness = 1.6
				spot.Range = 18
				spot.Parent = spkAnchor
			end

			-- Crisp Floating Name + Height Badge above each Statue!
			local sBB = Instance.new("BillboardGui")
			sBB.Size = UDim2.new(6.2, 0, 1.85, 0)
			sBB.StudsOffset = Vector3.new(0, 4.3 * pcfg.Scale, 0)
			sBB.MaxDistance = 34
			sBB.AlwaysOnTop = false
			sBB.LightInfluence = 0
			sBB.Parent = spkAnchor

			local sBg = Instance.new("Frame")
			sBg.Size = UDim2.fromScale(1, 1)
			sBg.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
			sBg.BackgroundTransparency = 0.08
			sBg.Parent = sBB
			local sc1 = Instance.new("UICorner")
			sc1.CornerRadius = UDim.new(0.24, 0)
			sc1.Parent = sBg
			local ss1 = Instance.new("UIStroke")
			ss1.Color = pcfg.Accent
			ss1.Thickness = 2.6
			ss1.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			ss1.Parent = sBg

			local sName = Instance.new("TextLabel")
			sName.BackgroundTransparency = 1
			sName.Position = UDim2.fromScale(0.06, 0.08)
			sName.Size = UDim2.fromScale(0.88, 0.44)
			sName.Font = Enum.Font.GothamBlack
			sName.Text = pcfg.Medal .. " KOSONG"
			sName.TextColor3 = Color3.fromRGB(255, 255, 255)
			sName.TextScaled = true
			sName.Parent = sBg

			local sStat = Instance.new("TextLabel")
			sStat.BackgroundTransparency = 1
			sStat.Position = UDim2.fromScale(0.06, 0.54)
			sStat.Size = UDim2.fromScale(0.88, 0.38)
			sStat.Font = Enum.Font.GothamBlack
			sStat.Text = "Ayo Rebut Posisi!"
			sStat.TextColor3 = pcfg.Accent
			sStat.TextScaled = true
			sStat.Parent = sBg

			podiumSlots[pcfg.Rank] = {
				Cfg = pcfg,
				TopCF = topCF,
				NameLabel = sName,
				StatLabel = sStat,
				StatueModel = nil,
				LastUserId = -999,
			}
		end

		local function buildFallbackChampionDummy(cfg: PodiumConfig): Model
			local m = Instance.new("Model")
			m.Name = "ChampionDummy_" .. tostring(cfg.Rank)
			local sc = cfg.Scale
			local mat = Enum.Material.Metal
			local col = cfg.DummyCol

			local torso = Instance.new("Part")
			torso.Name = "Torso"
			torso.Size = Vector3.new(2.0, 2.0, 1.0) * sc
			torso.CFrame = CFrame.new(0, 3.0 * sc, 0)
			torso.Color = col
			torso.Material = mat
			torso.Anchored = true
			torso.CanCollide = false
			torso.Parent = m

			local head = Instance.new("Part")
			head.Name = "Head"
			head.Shape = Enum.PartType.Ball
			head.Size = Vector3.new(1.35, 1.35, 1.35) * sc
			head.CFrame = CFrame.new(0, 4.7 * sc, 0)
			head.Color = col
			head.Material = mat
			head.Anchored = true
			head.CanCollide = false
			head.Parent = m

			for _, sx in ipairs({ -0.52, 0.52 }) do
				local leg = Instance.new("Part")
				leg.Name = "Leg"
				leg.Size = Vector3.new(0.92, 2.0, 0.95) * sc
				leg.CFrame = CFrame.new(sx * sc, 1.0 * sc, 0)
				leg.Color = col
				leg.Material = mat
				leg.Anchored = true
				leg.CanCollide = false
				leg.Parent = m
			end
			for _, sx in ipairs({ -1.48, 1.48 }) do
				local arm = Instance.new("Part")
				arm.Name = "Arm"
				arm.Size = Vector3.new(0.88, 1.95, 0.88) * sc
				-- Celebratory raised arms for #1, heroic stance for #2/#3!
				local armAngle = if cfg.Rank == 1 then math.rad(sx * -142) else math.rad(sx * -18)
				local armY = if cfg.Rank == 1 then 3.85 * sc else 2.95 * sc
				arm.CFrame = CFrame.new(sx * sc, armY, 0) * CFrame.Angles(0, 0, armAngle)
				arm.Color = col
				arm.Material = mat
				arm.Anchored = true
				arm.CanCollide = false
				arm.Parent = m
			end

			m.WorldPivot = CFrame.new(0, 0, 0)
			return m
		end

		local function spawnStatueOnPodium(slot: PodiumSlotRuntime, userId: number?): ()
			if slot.StatueModel then
				slot.StatueModel:Destroy()
				slot.StatueModel = nil
			end

			local cfg = slot.Cfg
			local statue: Model? = nil

			if userId and userId > 0 then
				local okRig, rig = pcall(function()
					return Players:CreateHumanoidModelFromUserId(userId)
				end)
				if okRig and rig and rig:IsA("Model") then
					statue = rig
					for _, desc in ipairs(rig:GetDescendants()) do
						if desc:IsA("Script") or desc:IsA("LocalScript") or desc:IsA("Tool") then
							desc:Destroy()
						elseif desc:IsA("Humanoid") then
							desc.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
							desc.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
							desc.PlatformStand = true
						elseif desc:IsA("BasePart") then
							desc.Anchored = true
							desc.CanCollide = false
						end
					end
					pcall(function()
						rig:ScaleTo(cfg.Scale)
					end)
					-- Position feet cleanly on top of the podium!
					local bbCF, bbSize = rig:GetBoundingBox()
					local bottomOffsetY = bbCF.Position.Y - (bbSize.Y * 0.5)
					local curPivotY = rig:GetPivot().Position.Y
					local footToPivotY = curPivotY - bottomOffsetY
					rig:PivotTo(slot.TopCF * CFrame.new(0, footToPivotY, 0))
				end
			end

			if not statue then
				local dummy = buildFallbackChampionDummy(cfg)
				dummy:PivotTo(slot.TopCF)
				statue = dummy
			end

			-- Add gleaming 3D Golden Champion Crown hovering above Rank #1!
			if statue and cfg.Rank == 1 then
				local bbCF, bbSize = statue:GetBoundingBox()
				local crownPos = Vector3.new(slot.TopCF.Position.X, bbCF.Position.Y + bbSize.Y * 0.5 + 0.85, slot.TopCF.Position.Z)
				local crownCF = CFrame.new(crownPos) * (slot.TopCF - slot.TopCF.Position)
				local crownBase = Instance.new("Part")
				crownBase.Name = "ChampionCrownRing"
				crownBase.Shape = Enum.PartType.Cylinder
				crownBase.Size = Vector3.new(0.42, 1.85, 1.85)
				crownBase.CFrame = crownCF * CFrame.Angles(0, 0, math.rad(90))
				crownBase.Color = Color3.fromRGB(255, 212, 54)
				crownBase.Material = Enum.Material.Neon
				crownBase.Anchored = true
				crownBase.CanCollide = false
				crownBase.Parent = statue

				for pt = 1, 5 do
					local ang = (pt - 1) * (math.pi * 2 / 5)
					local spike = Instance.new("Part")
					spike.Name = "CrownSpike"
					spike.Size = Vector3.new(0.32, 0.72, 0.32)
					spike.CFrame = crownCF * CFrame.new(math.cos(ang) * 0.72, 0.42, math.sin(ang) * 0.72)
					spike.Color = Color3.fromRGB(255, 232, 92)
					spike.Material = Enum.Material.Neon
					spike.Anchored = true
					spike.CanCollide = false
					spike.Parent = statue
				end
			end

			if statue then
				statue.Name = "TopPlayerStatue_" .. tostring(cfg.Rank)
				statue.Parent = hallFolder
				slot.StatueModel = statue
			end
		end

		-- Live 3D Leaderboard + Top 3 Champion Statues auto-updater every 3 seconds!
		task.spawn(function()
			while lbBoard.Parent do
				local rows: { { UserId: number, Name: string, DisplayName: string, Height: number, Coins: number } } = {}
				for plr, prof in pairs(playerProfiles) do
					table.insert(rows, {
						UserId = plr.UserId,
						Name = plr.Name,
						DisplayName = plr.DisplayName,
						Height = prof.BestHeight,
						Coins = prof.Coins,
					})
				end
				table.sort(rows, function(a, b)
					if a.Height ~= b.Height then
						return a.Height > b.Height
					end
					return a.Coins > b.Coins
				end)

				local lines: { string } = {}
				for idx = 1, math.min(6, #rows) do
					local r = rows[idx]
					table.insert(lines, string.format("#%d  %s — %dm (%d C)", idx, r.DisplayName, r.Height, r.Coins))
				end
				lbBody.Text = if #lines > 0 then table.concat(lines, "\n") else "Ayo loncat duluan!"

				-- Update all 3 Champion Statue Podiums!
				for rank = 1, 3 do
					local slot = podiumSlots[rank]
					local r = rows[rank]
					if r then
						slot.NameLabel.Text = string.format("%s %s", slot.Cfg.Medal, r.DisplayName)
						slot.StatLabel.Text = string.format("🚀 %dm • 💰 %d C", r.Height, r.Coins)
						if slot.LastUserId ~= r.UserId then
							slot.LastUserId = r.UserId
							task.spawn(spawnStatueOnPodium, slot, r.UserId)
						end
					else
						slot.NameLabel.Text = slot.Cfg.Medal .. " KOSONG"
						slot.StatLabel.Text = "Ayo Rebut Posisi!"
						if slot.LastUserId ~= 0 then
							slot.LastUserId = 0
							task.spawn(spawnStatueOnPodium, slot, nil)
						end
					end
				end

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
		buildZoneBoundary("AfkGym", afkCenter, 24, 38, Color3.fromRGB(165, 220, 140), Color3.fromRGB(56, 217, 108), "W", afkRoadZ)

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

		-- 360-DEGREE ENCLOSED VALLEY AROUND GRAND LOBBY & AFK GYM STADIUM
		if terrain then
			for i = 1, 16 do
				local ang = (i - 1) * (math.pi * 2 / 16)
				-- Push East hills further out so they frame the OUTSIDE of the AFK Gym Stadium!
				local eastPush = if math.cos(ang) > 0.35 then 56 else 0
				local hx = lobbyCenter.X + math.cos(ang) * (138 + eastPush)
				local hz = lobbyCenter.Z + math.sin(ang) * 132
				terrain:FillBall(Vector3.new(hx, -4 + (i % 3) * 4, hz), 42 + (i % 2) * 8, Enum.Material.Grass)
				if i % 2 == 0 then
					local mx = lobbyCenter.X + math.cos(ang) * (212 + eastPush)
					local mz = lobbyCenter.Z + math.sin(ang) * 212
					terrain:FillBall(Vector3.new(mx, 22, mz), 72, Enum.Material.Rock)
					terrain:FillBall(Vector3.new(mx, 68, mz), 34, Enum.Material.Snow)
				end
			end
			-- Clear Terrain Air deep below floor (-8 studs!) across Lobby, Side Road & AFK Gym so ZERO grass ever pokes through!
			terrain:FillBlock(CFrame.new(lobbyCenter.X, 10, lobbyCenter.Z), Vector3.new(172, 36, 164), Enum.Material.Air)
			terrain:FillBlock(CFrame.new(lobbyCenter.X + 82, 10, afkRoadZ), Vector3.new(44, 36, 30), Enum.Material.Air)
			terrain:FillBlock(CFrame.new(afkCenter.X, 10, afkCenter.Z), Vector3.new(68, 36, 94), Enum.Material.Air)
		end

		-- Flanking the Twin North Portals cleanly (zero collision with Robux Eggs, Coin Eggs, or AFK Gym!)
		local leftAdPos = Vector3.new(lobbyCenter.X - 31, -2.0, lobbyCenter.Z - 58)
		local rightAdPos = Vector3.new(lobbyCenter.X + 31, -2.0, lobbyCenter.Z - 58)

		-- Scenic 360-degree ring of Blender 3D Trees cleanly OUTSIDE the Grand Lobby fence!
		local keepClearPoints = {
			leftAdPos,
			rightAdPos,
			eggStandPos,
			rEggPos,
			wheelPos,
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

		-- Cozy 3D Storybook Townhouses around the Grand Lobby village hills (strictly clear of AFK Gym & Road!)
		if houseTemplate and houseTemplate:IsA("Model") then
			for i = 1, 6 do
				local ang = math.rad(30 + (i - 1) * 60)
				local hx = lobbyCenter.X + math.cos(ang) * 108
				local hz = lobbyCenter.Z + math.sin(ang) * 104
				local hPos = Vector3.new(hx, -2.0, hz)
				-- Never spawn a house inside or clipping into the AFK Gym Courtyard or connecting road!
				if (hPos - afkCenter).Magnitude < 64 or (hPos - Vector3.new(lobbyCenter.X + 82, -2.0, afkRoadZ)).Magnitude < 36 then
					continue
				end
				local hClone = houseTemplate:Clone()
				hClone.Name = "LobbyVillageHouse_" .. tostring(i)
				hClone:ScaleTo(1.25)
				for _, d in ipairs(hClone:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				hClone:PivotTo(CFrame.lookAt(hPos, Vector3.new(lobbyCenter.X, -2.0, lobbyCenter.Z)) * CFrame.Angles(0, math.pi, 0))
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
		gateBB.Size = UDim2.new(14.5, 0, 2.3, 0)
		gateBB.StudsOffset = Vector3.new(0, 2.7, 0)
		gateBB.MaxDistance = 46
		gateBB.AlwaysOnTop = false
		gateBB.LightInfluence = 0
		gateBB.Parent = gateBeam
		local gateLbl = Instance.new("TextLabel")
		gateLbl.Size = UDim2.fromScale(1, 1)
		gateLbl.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
		gateLbl.BackgroundTransparency = 0.08
		gateLbl.Font = Enum.Font.GothamBlack
		gateLbl.Text = "🏋️ BOING! GYM STADIUM — AFK SKILL →"
		gateLbl.TextColor3 = Color3.fromRGB(100, 255, 155)
		gateLbl.TextScaled = true
		gateLbl.Parent = gateBB
		local glc = Instance.new("UICorner")
		glc.CornerRadius = UDim.new(0.28, 0)
		glc.Parent = gateLbl
		local gls = Instance.new("UIStroke")
		gls.Color = Color3.fromRGB(56, 217, 108)
		gls.Thickness = 2.6
		gls.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		gls.Parent = gateLbl

		-- 3) Dedicated Sports Court Courtyard Deck (Warm Cream Stone + Blue/Red Athletic Track Walkway!)
		makePart({
			Name = "AfkGymDeck",
			Size = Vector3.new(46, 0.7, 74),
			CFrame = CFrame.new(afkCenter.X, -1.65, afkCenter.Z),
			Color = Color3.fromRGB(238, 232, 218),
			Material = Enum.Material.SmoothPlastic,
			Parent = afkFolder,
		})
		-- North-South Sports Track Walkway in front of the 6 Jump-Rope Bays
		makePart({
			Name = "GymWalkwayTrack",
			Size = Vector3.new(8.5, 0.1, 66),
			CFrame = CFrame.new(afkCenter.X - 5.2, deckY + 0.02, afkCenter.Z),
			Color = Color3.fromRGB(68, 152, 235),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = afkFolder,
		})
		for _, wx in ipairs({ -9.2, -1.2 }) do
			makePart({
				Name = "GymWalkwayTrim",
				Size = Vector3.new(0.35, 0.12, 66),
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
			cBB.Size = UDim2.new(7.4, 0, 1.75, 0)
			cBB.StudsOffset = Vector3.new(0, 2.3, 0)
			cBB.MaxDistance = 28
			cBB.AlwaysOnTop = false
			cBB.LightInfluence = 0
			cBB.Parent = coachHead
			local cLbl = Instance.new("TextLabel")
			cLbl.Size = UDim2.fromScale(1, 1)
			cLbl.BackgroundColor3 = Color3.fromRGB(255, 250, 240)
			cLbl.Font = Enum.Font.GothamBold
			cLbl.Text = "🏋️ COACH BOING:\nLompat terus = STREAK s/d x2.0 SKILL!"
			cLbl.TextColor3 = Color3.fromRGB(30, 27, 58)
			cLbl.TextScaled = true
			cLbl.Parent = cBB
			local cc = Instance.new("UICorner")
			cc.CornerRadius = UDim.new(0.24, 0)
			cc.Parent = cLbl
			local cs = Instance.new("UIStroke")
			cs.Color = Color3.fromRGB(30, 27, 58)
			cs.Thickness = 2.2
			cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			cs.Parent = cLbl
		end

		-- Scenic Blender 3D Trees surrounding the outside of the AFK Gym Stadium (clean open courtyard!)
		if treeTemplate and treeTemplate:IsA("Model") then
			local gymTreeSpots = {
				Vector3.new(afkCenter.X + 30, -2.0, afkCenter.Z - 34),
				Vector3.new(afkCenter.X + 32, -2.0, afkCenter.Z - 12),
				Vector3.new(afkCenter.X + 32, -2.0, afkCenter.Z + 12),
				Vector3.new(afkCenter.X + 30, -2.0, afkCenter.Z + 34),
				Vector3.new(afkCenter.X - 6, -2.0, afkCenter.Z - 46),
				Vector3.new(afkCenter.X + 14, -2.0, afkCenter.Z - 46),
				Vector3.new(afkCenter.X - 6, -2.0, afkCenter.Z + 46),
				Vector3.new(afkCenter.X + 14, -2.0, afkCenter.Z + 46),
			}
			for ti, tPos in ipairs(gymTreeSpots) do
				local tc = treeTemplate:Clone()
				tc.Name = "GymScenicTree_" .. tostring(ti)
				local sc = 0.92 + (ti % 3) * 0.16
				tc:ScaleTo(sc)
				for _, d in ipairs(tc:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				tc:PivotTo(CFrame.new(tPos) * CFrame.Angles(0, ti * 1.1, 0))
				tc.Parent = afkFolder
			end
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
			CFrame = CFrame.new(afkCenter.X + 6, 11.4, afkCenter.Z),
			Color = Color3.fromRGB(255, 184, 48),
			CanCollide = false,
			Parent = afkFolder,
		})
		afkBannerPart.Transparency = 1
		local afkZoneBB = Instance.new("BillboardGui")
		afkZoneBB.Size = UDim2.new(18.0, 0, 2.4, 0)
		afkZoneBB.MaxDistance = 44
		afkZoneBB.AlwaysOnTop = false
		afkZoneBB.LightInfluence = 0
		afkZoneBB.Parent = afkBannerPart
		local afkZoneLbl = Instance.new("TextLabel")
		afkZoneLbl.Size = UDim2.fromScale(1, 1)
		afkZoneLbl.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
		afkZoneLbl.BackgroundTransparency = 0.08
		afkZoneLbl.Font = Enum.Font.GothamBlack
		afkZoneLbl.Text = "🏋️ 6 ALAT LATIHAN AFK • TALI • TRAMPOLIN • BARBEL • TREADMILL • TINJU • MEDITASI!"
		afkZoneLbl.TextColor3 = Color3.fromRGB(255, 224, 95)
		afkZoneLbl.TextScaled = true
		afkZoneLbl.Parent = afkZoneBB
		local azc = Instance.new("UICorner")
		azc.CornerRadius = UDim.new(0.28, 0)
		azc.Parent = afkZoneLbl
		local azs = Instance.new("UIStroke")
		azs.Color = Color3.fromRGB(255, 184, 48)
		azs.Thickness = 2.8
		azs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		azs.Parent = afkZoneLbl

		-- =====================================================================
		-- 5) 6 Separated & Distinct Themed Mini-Arena Bays (Tier 1..6 Dewa Petir!)
		-- =====================================================================
		local bayThemes = {
			{ FloorCol = Color3.fromRGB(82, 168, 86), FloorMat = Enum.Material.Grass, WallCol = Color3.fromRGB(165, 112, 64), WallMat = Enum.Material.Wood },
			{ FloorCol = Color3.fromRGB(58, 128, 212), FloorMat = Enum.Material.SmoothPlastic, WallCol = Color3.fromRGB(220, 234, 250), WallMat = Enum.Material.Metal },
			{ FloorCol = Color3.fromRGB(54, 58, 82), FloorMat = Enum.Material.DiamondPlate, WallCol = Color3.fromRGB(255, 184, 48), WallMat = Enum.Material.Metal },
			{ FloorCol = Color3.fromRGB(38, 30, 42), FloorMat = Enum.Material.Slate, WallCol = Color3.fromRGB(255, 87, 87), WallMat = Enum.Material.Metal },
			{ FloorCol = Color3.fromRGB(24, 18, 52), FloorMat = Enum.Material.SmoothPlastic, WallCol = Color3.fromRGB(145, 85, 255), WallMat = Enum.Material.Neon },
			{ FloorCol = Color3.fromRGB(36, 26, 68), FloorMat = Enum.Material.Marble, WallCol = Color3.fromRGB(255, 212, 62), WallMat = Enum.Material.Neon },
		}

		for idx, tier in ipairs(BounceConfig.AFK_TRAINERS) do
			local sx = afkCenter.X + 7
			local sz = afkCenter.Z + (idx - 3.5) * 10.8
			local basePos = Vector3.new(sx, -1.3, sz)
			local theme = bayThemes[idx] or bayThemes[1]
			local pillarH = 4.6 + idx * 0.45

			-- Distinct Individual Mini-Arena Floor Bay (14.5x9.6 studs, separated cleanly from neighbors!)
			makePart({
				Name = tier.Id .. "_BayFloor",
				Size = Vector3.new(14.5, 0.35, 9.4),
				CFrame = CFrame.new(basePos.X, basePos.Y + 0.15, basePos.Z),
				Color = theme.FloorCol,
				Material = theme.FloorMat,
				Parent = afkFolder,
			})

			-- Side Divider Low Walls + Back Accent Wall + 4 Tier Corner Pillars + Overhead Entry Arch!
			for _, dz in ipairs({ -4.8, 4.8 }) do
				makePart({
					Name = tier.Id .. "_Divider",
					Size = Vector3.new(14.5, 1.4, 0.42),
					CFrame = CFrame.new(basePos.X, basePos.Y + 0.85, basePos.Z + dz),
					Color = theme.WallCol,
					Material = theme.WallMat,
					CanCollide = false,
					Parent = afkFolder,
				})
			end
			makePart({
				Name = tier.Id .. "_BackPanel",
				Size = Vector3.new(0.6, 4.8, 9.8),
				CFrame = CFrame.new(basePos.X + 7.2, basePos.Y + 2.4, basePos.Z),
				Color = theme.WallCol,
				Material = theme.WallMat,
				CanCollide = false,
				Parent = afkFolder,
			})
			-- Glowing Tier Stripe along the Back Panel
			makePart({
				Name = tier.Id .. "_BackGlow",
				Size = Vector3.new(0.75, 0.45, 8.8),
				CFrame = CFrame.new(basePos.X + 7.15, basePos.Y + 4.3, basePos.Z),
				Color = tier.AccentColor,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = afkFolder,
			})
			for _, px in ipairs({ -7.0, 7.0 }) do
				for _, pz in ipairs({ -4.7, 4.7 }) do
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
				Size = Vector3.new(0.9, 0.7, 9.8),
				CFrame = CFrame.new(basePos.X - 7.0, basePos.Y + pillarH - 0.2, basePos.Z),
				Color = theme.WallCol,
				Material = theme.WallMat,
				CanCollide = false,
				Parent = afkFolder,
			})
			makePart({
				Name = tier.Id .. "_ArchNeon",
				Size = Vector3.new(1.0, 0.28, 8.6),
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
				elseif idx == 6 then
					-- Tier 6 Endgame: Golden-Cyan Divine Lightning Pylons!
					makePart({
						Name = "Bay6Pylon",
						Size = Vector3.new(1.2, 3.2, 1.2),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 1.8, basePos.Z + cz),
						Color = Color3.fromRGB(255, 212, 62),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = afkFolder,
					})
					local orb = makePart({
						Name = "Bay6Orb",
						Size = Vector3.new(1.3, 1.3, 1.3),
						CFrame = CFrame.new(basePos.X + 5.6, basePos.Y + 4.1, basePos.Z + cz),
						Color = Color3.fromRGB(72, 248, 255),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = afkFolder,
					})
					orb.Shape = Enum.PartType.Ball
					local sp6 = Instance.new("Sparkles")
					sp6.SparkleColor = Color3.fromRGB(255, 224, 72)
					sp6.Parent = orb
				end
			end

			-- Tier 5 & 6 Overhead Rotating Neon Halo Rings!
			if idx >= 5 then
				local halo = Instance.new("Part")
				halo.Name = "BayHalo_" .. tostring(idx)
				halo.Shape = Enum.PartType.Cylinder
				halo.Size = Vector3.new(0.32, 8.8, 8.8)
				halo.CFrame = CFrame.new(basePos.X, basePos.Y + 8.6, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
				halo.Color = if idx == 6 then Color3.fromRGB(255, 212, 62) else Color3.fromRGB(165, 85, 255)
				halo.Material = Enum.Material.Neon
				halo.Transparency = 0.22
				halo.Anchored = true
				halo.CanCollide = false
				halo.Parent = afkFolder
				if idx == 6 then
					local innerH = halo:Clone()
					innerH.Name = "BayHaloInner_6"
					innerH.Size = Vector3.new(0.28, 6.2, 6.2)
					innerH.CFrame = CFrame.new(basePos.X, basePos.Y + 9.4, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
					innerH.Color = Color3.fromRGB(72, 248, 255)
					innerH.Parent = afkFolder
				end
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

			-- Interactive Workout Pad / Station Equipment (Unique 3D Apparatus per Activity!)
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
			tPad:SetAttribute("Activity", tier.Activity)
			tPad:SetAttribute("MinSkill", tier.MinSkill)
			tPad:SetAttribute("SkillPerSec", tier.SkillPerSec)
			tPad.Parent = afkFolder

			-- Physical 3D Gym Apparatus Props matching each Station's Workout Activity!
			if tier.Activity == "Trampoline" then
				-- Raised Blue Elastic Trampoline Frame + 6 Metallic Coil Spring Legs!
				for si = 1, 6 do
					local ang = (si - 1) * (math.pi * 2 / 6)
					makePart({
						Name = "TrampLeg_" .. si,
						Size = Vector3.new(0.32, 1.35, 0.32),
						CFrame = CFrame.new(basePos.X + math.cos(ang) * 3.1, basePos.Y + 0.85, basePos.Z + math.sin(ang) * 3.1),
						Color = Color3.fromRGB(220, 232, 248),
						Material = Enum.Material.Metal,
						CanCollide = false,
						Parent = afkFolder,
					})
				end
				tPad.CFrame = CFrame.new(basePos.X, basePos.Y + 1.48, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
				tRim.CFrame = CFrame.new(basePos.X, basePos.Y + 1.42, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
			elseif tier.Activity == "Barbell" then
				-- Golden Squat / Barbell Safety Rack framing both sides of the lifting mat!
				for _, rz in ipairs({ -3.3, 3.3 }) do
					makePart({
						Name = "SquatRackPost",
						Size = Vector3.new(0.55, 5.2, 0.55),
						CFrame = CFrame.new(basePos.X + 2.2, basePos.Y + 2.6, basePos.Z + rz),
						Color = Color3.fromRGB(36, 40, 62),
						Material = Enum.Material.Metal,
						CanCollide = false,
						Parent = afkFolder,
					})
					makePart({
						Name = "SquatRackHook",
						Size = Vector3.new(1.1, 0.35, 0.55),
						CFrame = CFrame.new(basePos.X + 1.65, basePos.Y + 3.8, basePos.Z + rz),
						Color = Color3.fromRGB(255, 195, 48),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = afkFolder,
					})
				end
			elseif tier.Activity == "Treadmill" then
				-- Full 3D Fiery Turbo Treadmill (Running Belt Deck + Front Speed Console + Handrails!)
				makePart({
					Name = "TreadmillDeck",
					Size = Vector3.new(6.8, 0.55, 3.8),
					CFrame = CFrame.new(basePos.X, basePos.Y + 1.05, basePos.Z),
					Color = Color3.fromRGB(28, 22, 34),
					Material = Enum.Material.DiamondPlate,
					CanCollide = false,
					Parent = afkFolder,
				})
				for strip = -2, 2 do
					makePart({
						Name = "TreadmillBeltStripe",
						Size = Vector3.new(0.32, 0.10, 3.2),
						CFrame = CFrame.new(basePos.X + strip * 1.15, basePos.Y + 1.34, basePos.Z),
						Color = Color3.fromRGB(255, 92, 48),
						Material = Enum.Material.Neon,
						CanCollide = false,
						Parent = afkFolder,
					})
				end
				-- Front inclined Speed Dashboard Console + Side Handrails
				makePart({
					Name = "TreadmillConsolePost",
					Size = Vector3.new(0.55, 3.8, 3.4),
					CFrame = CFrame.new(basePos.X + 3.2, basePos.Y + 2.8, basePos.Z) * CFrame.Angles(0, 0, math.rad(-14)),
					Color = Color3.fromRGB(40, 32, 52),
					Material = Enum.Material.Metal,
					CanCollide = false,
					Parent = afkFolder,
				})
				makePart({
					Name = "TreadmillScreen",
					Size = Vector3.new(0.28, 1.35, 2.8),
					CFrame = CFrame.new(basePos.X + 2.85, basePos.Y + 4.45, basePos.Z) * CFrame.Angles(0, 0, math.rad(-32)),
					Color = Color3.fromRGB(255, 118, 42),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = afkFolder,
				})
				for _, hz in ipairs({ -1.9, 1.9 }) do
					makePart({
						Name = "TreadmillRail",
						Size = Vector3.new(3.2, 0.24, 0.24),
						CFrame = CFrame.new(basePos.X + 1.5, basePos.Y + 3.7, basePos.Z + hz),
						Color = Color3.fromRGB(255, 87, 87),
						Material = Enum.Material.Metal,
						CanCollide = false,
						Parent = afkFolder,
					})
				end
			elseif tier.Activity == "PunchingBag" then
				-- Hanging Glowing Cosmic Heavy Punching Bag right in front of the pad!
				makePart({
					Name = "CosmicBagArm",
					Size = Vector3.new(4.2, 0.45, 0.45),
					CFrame = CFrame.new(basePos.X + 5.0, basePos.Y + 7.2, basePos.Z),
					Color = Color3.fromRGB(165, 95, 255),
					Material = Enum.Material.Metal,
					CanCollide = false,
					Parent = afkFolder,
				})
				makePart({
					Name = "CosmicBagChain",
					Size = Vector3.new(0.18, 1.6, 0.18),
					CFrame = CFrame.new(basePos.X + 3.3, basePos.Y + 6.3, basePos.Z),
					Color = Color3.fromRGB(230, 220, 255),
					Material = Enum.Material.Metal,
					CanCollide = false,
					Parent = afkFolder,
				})
				local cBag = Instance.new("Part")
				cBag.Name = "Trainer5_CosmicBag"
				cBag.Shape = Enum.PartType.Cylinder
				cBag.Size = Vector3.new(4.2, 2.0, 2.0)
				cBag.CFrame = CFrame.new(basePos.X + 3.3, basePos.Y + 3.6, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
				cBag.Color = Color3.fromRGB(145, 72, 255)
				cBag.Material = Enum.Material.Neon
				cBag.Anchored = true
				cBag.CanCollide = false
				cBag.Parent = afkFolder
				local bSpk = Instance.new("Sparkles")
				bSpk.SparkleColor = Color3.fromRGB(92, 245, 255)
				bSpk.Parent = cBag
			elseif tier.Activity == "Meditation" then
				-- Raised Golden Celestial Meditation Rune Altar!
				local altar = Instance.new("Part")
				altar.Name = "DivineMeditationRune"
				altar.Shape = Enum.PartType.Cylinder
				altar.Size = Vector3.new(0.24, 4.4, 4.4)
				altar.CFrame = CFrame.new(basePos.X, basePos.Y + 1.24, basePos.Z) * CFrame.Angles(0, 0, math.rad(90))
				altar.Color = Color3.fromRGB(72, 248, 255)
				altar.Material = Enum.Material.Neon
				altar.Anchored = true
				altar.CanCollide = false
				altar.Parent = afkFolder
			end

			local padLight = Instance.new("PointLight")
			padLight.Color = tier.AccentColor
			padLight.Brightness = 0.55
			padLight.Range = 12
			padLight.Shadows = false
			padLight.Parent = tPad

			-- Clean 3D Arch Signboard mounted right on top of each Bay's Front Arch (ZERO overlapping Billboards!)
			local signBoard = makePart({
				Name = tier.Id .. "_ArchSign",
				Size = Vector3.new(0.45, 2.3, 8.8),
				CFrame = CFrame.new(basePos.X - 7.0, basePos.Y + pillarH + 1.15, basePos.Z),
				Color = Color3.fromRGB(22, 24, 46),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = afkFolder,
			})
			makePart({
				Name = tier.Id .. "_ArchSignFrame",
				Size = Vector3.new(0.32, 2.6, 9.1),
				CFrame = CFrame.new(basePos.X - 7.0, basePos.Y + pillarH + 1.15, basePos.Z),
				Color = tier.AccentColor,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = afkFolder,
			})

			local sGui = Instance.new("SurfaceGui")
			sGui.Face = Enum.NormalId.Left
			sGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sGui.PixelsPerStud = 42
			sGui.LightInfluence = 0
			sGui.Parent = signBoard

			local nameL = Instance.new("TextLabel")
			nameL.BackgroundTransparency = 1
			nameL.Size = UDim2.new(1, -12, 0.44, 0)
			nameL.Position = UDim2.fromOffset(6, 4)
			nameL.Font = Enum.Font.GothamBlack
			nameL.Text = tier.Name
			nameL.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameL.TextScaled = true
			nameL.Parent = sGui

			local rateL = Instance.new("TextLabel")
			rateL.BackgroundTransparency = 1
			rateL.Size = UDim2.new(1, -12, 0.30, 0)
			rateL.Position = UDim2.new(0, 6, 0.45, 0)
			rateL.Font = Enum.Font.GothamBlack
			rateL.Text = string.format("⚡ +%d Skill/detik  •  %s", tier.SkillPerSec, if tier.MinSkill == 0 then "GRATIS" else string.format("Min %d Skill", tier.MinSkill))
			rateL.TextColor3 = tier.AccentColor
			rateL.TextScaled = true
			rateL.Parent = sGui

			local reqL = Instance.new("TextLabel")
			reqL.BackgroundTransparency = 1
			reqL.Size = UDim2.new(1, -12, 0.22, 0)
			reqL.Position = UDim2.new(0, 6, 0.75, 0)
			reqL.Font = Enum.Font.GothamBold
			reqL.Text = "Berdiri di pad untuk latihan AFK!"
			reqL.TextColor3 = Color3.fromRGB(205, 214, 240)
			reqL.TextScaled = true
			reqL.Parent = sGui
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

		if type(saved.PetInventory) == "table" then
			for _, entry in ipairs(saved.PetInventory) do
				if type(entry) == "table" and type(entry.PetId) == "string" and BounceConfig.GetPetDef(entry.PetId) ~= nil then
					local uid = if type(entry.Uid) == "string" and entry.Uid ~= "" then entry.Uid else nextPetUid()
					local ev = if type(entry.Evolve) == "number" then math.clamp(math.floor(entry.Evolve), 0, BounceConfig.PET_MAX_EVOLVE) else 0
					local ench = if type(entry.Enchant) == "string" and BounceConfig.GetPetEnchant(entry.Enchant) ~= nil then entry.Enchant else nil
					table.insert(profile.PetInventory, { Uid = uid, PetId = entry.PetId, Evolve = ev, Enchant = ench })
				end
			end
		elseif type(saved.OwnedPets) == "table" then
			-- Migrate legacy OwnedPets/PetEvolves saves seamlessly into individual PetInventory instances!
			local oldEvolves = if type(saved.PetEvolves) == "table" then saved.PetEvolves else {}
			for id, val in pairs(saved.OwnedPets) do
				if type(id) == "string" and BounceConfig.GetPetDef(id) ~= nil then
					local cnt = if type(val) == "number" then math.floor(val) elseif val == true then 1 else 0
					local ev = if type(oldEvolves[id]) == "number" then math.clamp(math.floor(oldEvolves[id]), 0, BounceConfig.PET_MAX_EVOLVE) else 0
					for _ = 1, math.min(cnt, 50) do
						table.insert(profile.PetInventory, { Uid = nextPetUid(), PetId = id, Evolve = ev })
					end
				end
			end
		end

		if type(saved.HasExtraPetSlots) == "boolean" then
			profile.HasExtraPetSlots = saved.HasExtraPetSlots
		end
		if type(saved.HasLuckyPass) == "boolean" then
			profile.HasLuckyPass = saved.HasLuckyPass
		end
		if type(saved.HasSuperLuckyPass) == "boolean" then
			profile.HasSuperLuckyPass = saved.HasSuperLuckyPass
		end
		if type(saved.LuckPotionMult) == "number" then
			profile.LuckPotionMult = math.clamp(saved.LuckPotionMult, 1.0, 25.0)
		end
		if type(saved.LuckPotionEndsAt) == "number" then
			profile.LuckPotionEndsAt = math.max(0, math.floor(saved.LuckPotionEndsAt))
		end
		if type(saved.GachaPity) == "number" then
			profile.GachaPity = math.clamp(math.floor(saved.GachaPity), 0, BounceConfig.GACHA_PITY_MAX)
		end
		if type(saved.GachaTickets) == "number" then
			profile.GachaTickets = math.max(0, math.floor(saved.GachaTickets))
		end
		if type(saved.FreeGachaNextTime) == "number" then
			profile.FreeGachaNextTime = math.max(0, math.floor(saved.FreeGachaNextTime))
		end
		if type(saved.RedeemedCodes) == "table" then
			for k, v in pairs(saved.RedeemedCodes) do
				if type(k) == "string" and v == true then
					profile.RedeemedCodes[k] = true
				end
			end
		end
		if type(saved.DiscoveredPets) == "table" then
			for k, v in pairs(saved.DiscoveredPets) do
				if type(k) == "string" and v == true then
					profile.DiscoveredPets[k] = true
				end
			end
		end
		for _, inst in ipairs(profile.PetInventory) do
			profile.DiscoveredPets[inst.PetId] = true
		end
		if type(saved.LastDailyWheelDay) == "number" then
			profile.LastDailyWheelDay = math.max(0, math.floor(saved.LastDailyWheelDay))
		end
		if type(saved.WheelSpins) == "number" then
			profile.WheelSpins = math.max(0, math.floor(saved.WheelSpins))
		end
		if type(saved.SeasonXP) == "number" then
			profile.SeasonXP = math.max(0, math.floor(saved.SeasonXP))
		end
		if type(saved.HasSeasonPremium) == "boolean" then
			profile.HasSeasonPremium = saved.HasSeasonPremium
		end
		if type(saved.ClaimedSeasonFree) == "table" then
			for k, v in pairs(saved.ClaimedSeasonFree) do
				if type(k) == "string" and v == true then
					profile.ClaimedSeasonFree[k] = true
				end
			end
		end
		if type(saved.ClaimedSeasonPrem) == "table" then
			for k, v in pairs(saved.ClaimedSeasonPrem) do
				if type(k) == "string" and v == true then
					profile.ClaimedSeasonPrem[k] = true
				end
			end
		end
		if type(saved.HasTripleHatch) == "boolean" then
			profile.HasTripleHatch = saved.HasTripleHatch
		end
		if type(saved.HasAutoHatch) == "boolean" then
			profile.HasAutoHatch = saved.HasAutoHatch
		end
		if type(saved.HasVipArena) == "boolean" then
			profile.HasVipArena = saved.HasVipArena
		end
		if type(saved.OwnedTrails) == "table" then
			for k, v in pairs(saved.OwnedTrails) do
				if type(k) == "string" and v == true then
					profile.OwnedTrails[k] = true
				end
			end
		end
		profile.OwnedTrails.Trail_None = true
		if type(saved.EquippedTrail) == "string" and profile.OwnedTrails[saved.EquippedTrail] then
			profile.EquippedTrail = saved.EquippedTrail
		end
		if type(saved.TutorialCompleted) == "boolean" then
			profile.TutorialCompleted = saved.TutorialCompleted
		end

		if type(saved.EquippedPetUids) == "table" then
			local validUids: { [string]: boolean } = {}
			for _, inst in ipairs(profile.PetInventory) do
				validUids[inst.Uid] = true
			end
			local maxSlots = getMaxPetSlots(profile)
			for _, uid in ipairs(saved.EquippedPetUids) do
				if type(uid) == "string" and validUids[uid] and #profile.EquippedPetUids < maxSlots then
					table.insert(profile.EquippedPetUids, uid)
				end
			end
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
	if BounceConfig.MONETIZATION.ExtraPetSlotsPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.ExtraPetSlotsPassId)
		end)
		if okPass and owns then
			profile.HasExtraPetSlots = true
		end
	end
	if BounceConfig.MONETIZATION.LuckyPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.LuckyPassId)
		end)
		if okPass and owns then
			profile.HasLuckyPass = true
		end
	end
	if BounceConfig.MONETIZATION.SuperLuckyPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.SuperLuckyPassId)
		end)
		if okPass and owns then
			profile.HasSuperLuckyPass = true
		end
	end
	if BounceConfig.MONETIZATION.SeasonPremiumPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.SeasonPremiumPassId)
		end)
		if okPass and owns then
			profile.HasSeasonPremium = true
		end
	end
	if BounceConfig.MONETIZATION.TripleHatchPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.TripleHatchPassId)
		end)
		if okPass and owns then
			profile.HasTripleHatch = true
		end
	end
	if BounceConfig.MONETIZATION.AutoHatchPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.AutoHatchPassId)
		end)
		if okPass and owns then
			profile.HasAutoHatch = true
		end
	end
	if BounceConfig.MONETIZATION.VipArenaPassId > 0 then
		local okPass, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, BounceConfig.MONETIZATION.VipArenaPassId)
		end)
		if okPass and owns then
			profile.HasVipArena = true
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
local updateStatsRemote, setBouncingRemote, unlockEndingRemote, afkTrainRemote, monetizationEvent, getProfileFunc, finishRunFunc, buyOrEquipBedFunc, rebirthFunc, adminActionFunc, claimDailyLoginFunc, claimDailyMissionFunc, requestMonetizationFunc, hatchEggFunc, equipPetFunc, evolvePetFunc, gachaSpinFunc = ensureRemotes()
local bounceBed = ensureBounceBed()
-- Signal clients immediately that Lobby + Arenas are ready so Loading Screen closes right away!
Workspace:SetAttribute("BoingMapReady", true)

local function refreshOverheadTitle(player: Player, profile: PlayerSaveData): ()
	local char = player.Character
	if not char then
		return
	end
	local head = char:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local hasRainbow = false
	for _, inst in ipairs(profile.PetInventory) do
		if inst.Evolve >= 2 then
			hasRainbow = true
			break
		end
	end
	local titleText, titleCol = BounceConfig.GetOverheadTitle(profile.BestHeight, profile.Rebirths, profile.HasVIP, hasRainbow)

	local bb = head:FindFirstChild("OverheadRankTag")
	if not bb or not bb:IsA("BillboardGui") then
		local newBB = Instance.new("BillboardGui")
		newBB.Name = "OverheadRankTag"
		newBB.Size = UDim2.new(5.2, 0, 1.45, 0)
		newBB.StudsOffset = Vector3.new(0, 2.35, 0)
		newBB.MaxDistance = 36
		newBB.AlwaysOnTop = false
		newBB.LightInfluence = 0
		newBB.Parent = head

		local bg = Instance.new("Frame")
		bg.Name = "Bg"
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(22, 18, 46)
		bg.BackgroundTransparency = 0.14
		bg.Parent = newBB
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0.28, 0)
		cr.Parent = bg
		local st = Instance.new("UIStroke")
		st.Name = "Border"
		st.Color = titleCol
		st.Thickness = 2.0
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = bg

		local tLbl = Instance.new("TextLabel")
		tLbl.Name = "TitleLabel"
		tLbl.BackgroundTransparency = 1
		tLbl.Position = UDim2.fromScale(0.05, 0.06)
		tLbl.Size = UDim2.fromScale(0.90, 0.50)
		tLbl.Font = Enum.Font.GothamBlack
		tLbl.TextScaled = true
		tLbl.Parent = bg

		local sLbl = Instance.new("TextLabel")
		sLbl.Name = "StatLabel"
		sLbl.BackgroundTransparency = 1
		sLbl.Position = UDim2.fromScale(0.05, 0.54)
		sLbl.Size = UDim2.fromScale(0.90, 0.40)
		sLbl.Font = Enum.Font.GothamBold
		sLbl.TextColor3 = Color3.fromRGB(235, 240, 255)
		sLbl.TextScaled = true
		sLbl.Parent = bg
		bb = newBB
	end

	local bg = bb:FindFirstChild("Bg")
	if bg then
		local tLbl = bg:FindFirstChild("TitleLabel")
		local sLbl = bg:FindFirstChild("StatLabel")
		local st = bg:FindFirstChild("Border")
		if tLbl and tLbl:IsA("TextLabel") then
			tLbl.Text = titleText
			tLbl.TextColor3 = titleCol
		end
		if sLbl and sLbl:IsA("TextLabel") then
			sLbl.Text = string.format("🚀 %dm  •  %s", math.floor(profile.BestHeight), player.DisplayName)
		end
		if st and st:IsA("UIStroke") then
			st.Color = titleCol
		end
	end
end

local function refreshAllFriendCounts(): ()
	local allPlayers = Players:GetPlayers()
	for _, p in ipairs(allPlayers) do
		local cnt = 0
		for _, other in ipairs(allPlayers) do
			if other ~= p then
				local ok, isFr = pcall(function()
					return p:IsFriendsWith(other.UserId)
				end)
				if ok and isFr then
					cnt += 1
				end
			end
		end
		playerFriendCounts[p] = math.min(cnt, BounceConfig.FRIEND_BOOST_MAX_FRIENDS)
		if retentionEventRemote then
			retentionEventRemote:FireClient(p, "FriendBoost", playerFriendCounts[p])
		end
	end
end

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
	refreshOverheadTitle(player, profile)
end

local function onPlayerAdded(player: Player): ()
	-- Lock camera zoom so players can NEVER zoom out past the valley hills/map perimeter!
	player.CameraMaxZoomDistance = 24
	player.CameraMinZoomDistance = 4
	pcall(function()
		player.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Zoom
	end)

	local profile = loadProfile(player)
	playerProfiles[player] = profile
	playerSessionStart[player] = os.time()
	playerPlaytimeBonusSec[player] = 0
	playerClaimedPlaytime[player] = {}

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
				refreshOverheadTitle(player, profile)
			end
		end
	end

	player.CharacterAdded:Connect(placeAtLobbySpawn)
	if player.Character then
		task.spawn(placeAtLobbySpawn, player.Character)
	end
	task.spawn(refreshAllFriendCounts)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	saveProfile(player)
	playerProfiles[player] = nil
	playerFriendCounts[player] = nil
	playerSessionStart[player] = nil
	playerPlaytimeBonusSec[player] = nil
	playerClaimedPlaytime[player] = nil
	merchantBoughtByPlayer[player] = nil
	tournamentScores[player] = nil
	lastFinishTime[player] = nil
	activeAfkTrainer[player] = nil
	task.spawn(refreshAllFriendCounts)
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

local afkStreakSeconds: { [Player]: number } = {}

task.spawn(function()
	while true do
		task.wait(1.0)
		local lobbyWorld = Workspace:FindFirstChild("LobbyWorld")
		local afkFolder = if lobbyWorld then lobbyWorld:FindFirstChild("AfkTrainingStations") else nil
		if not afkFolder then
			continue
		end

		for plr in pairs(afkStreakSeconds) do
			if not activeAfkTrainer[plr] then
				afkStreakSeconds[plr] = nil
			end
		end

		for player, trainerId in pairs(activeAfkTrainer) do
			local profile = playerProfiles[player]
			local tier = BounceConfig.GetAfkTrainer(trainerId)
			local char = player.Character
			local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
			local pad = afkFolder:FindFirstChild(trainerId)

			if not profile or not tier or not hrp or not hrp:IsA("BasePart") or not pad or not pad:IsA("BasePart") then
				activeAfkTrainer[player] = nil
				afkStreakSeconds[player] = nil
				continue
			end

			local dist = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(pad.Position.X, 0, pad.Position.Z)).Magnitude
			if dist > 9.5 or profile.JumpSkill < tier.MinSkill then
				activeAfkTrainer[player] = nil
				afkStreakSeconds[player] = nil
				continue
			end

			local streakSec = (afkStreakSeconds[player] or 0) + 1
			afkStreakSeconds[player] = streakSec
			local streakMult = if streakSec >= 50 then 2.0 elseif streakSec >= 25 then 1.5 elseif streakSec >= 10 then 1.25 else 1.0
			local vipMult = if profile.HasVIP then 1.15 else 1.0
			local gainedSkill = math.max(1, math.ceil(tier.SkillPerSec * streakMult * vipMult))
			profile.JumpSkill += gainedSkill
			updateLeaderstats(player, profile)
			afkTrainRemote:FireClient(player, profile.JumpSkill, gainedSkill, tier.Name, streakMult, streakSec)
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
	if tournamentActive and clampedBest > (tournamentScores[player] or 0) then
		tournamentScores[player] = clampedBest
	end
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
	elseif action == "AddGachaTickets" then
		profile.GachaTickets += 5
		profile.FreeGachaNextTime = 0
		msg = "+5 Tiket Gacha Gratis + Cooldown Direset!"
	elseif action == "MegaLuckBoost" then
		profile.LuckPotionMult = 10.0
		profile.LuckPotionEndsAt = os.time() + 300
		msg = "🍀 MEGA LUCK x10 AKTIF (5 Menit)!"
	elseif action == "AddPlaytime15m" then
		playerPlaytimeBonusSec[player] = (playerPlaytimeBonusSec[player] or 0) + 900
		msg = "⏱️ +15 Menit Playtime ditambahkan (Cek Hadiah Playtime!)"
	elseif action == "TriggerServerEvent" then
		serverEventCycleIdx = (serverEventCycleIdx % #BounceConfig.SERVER_EVENTS) + 1
		activeServerEvent = BounceConfig.SERVER_EVENTS[serverEventCycleIdx]
		serverEventEndsAt = os.time() + BounceConfig.SERVER_EVENT_DURATION_SEC
		nextServerEventAt = serverEventEndsAt + BounceConfig.SERVER_EVENT_INTERVAL_SEC
		if retentionEventRemote and activeServerEvent then
			retentionEventRemote:FireAllClients("ServerEvent", {
				Active = true,
				Id = activeServerEvent.Id,
				Name = activeServerEvent.Name,
				Banner = activeServerEvent.Banner,
				Color = activeServerEvent.Color,
				CoinMult = activeServerEvent.CoinMult,
				LuckMult = activeServerEvent.LuckMult,
				PowerMult = activeServerEvent.PowerMult,
				EndsAt = serverEventEndsAt,
				NextAt = nextServerEventAt,
			})
		end
		msg = "⚡ Event Server: " .. (if activeServerEvent then activeServerEvent.Name else "AKTIF!")
	elseif action == "AddSeasonXP" then
		profile.SeasonXP += 1500
		msg = "🎫 +1.500 Season Pass XP ditambahkan!"
	elseif action == "TestGlobalFlex" then
		broadcastGlobalFlex(player.DisplayName, "🔥 " .. player.DisplayName .. " BARU SAJA DAPAT 🌈 RAINBOW DEWA KASUR (0.01%)!!", Color3.fromRGB(255, 86, 215))
		msg = "📢 Global Flex dikirim ke seluruh server!"
	elseif action == "SpawnMerchant" then
		if triggerMerchantNowFn then
			triggerMerchantNowFn()
		end
		msg = "🔮 Pedagang Misterius muncul di Lobby!"
	elseif action == "StartTournament" then
		if triggerTournamentNowFn then
			triggerTournamentNowFn()
		end
		msg = "🏁 BOING TOURNAMENT 60 Detik dimulai!"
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
			for _ = 1, 3 do
				table.insert(profile.PetInventory, { Uid = nextPetUid(), PetId = p.Id, Evolve = 0 })
			end
		end
		msg = "Semua Kasur, Sepatu, Sayap & 3x Pet terbuka!"
	elseif action == "GivePetCopies" then
		for _, p in ipairs(BounceConfig.PETS) do
			for _ = 1, 3 do
				table.insert(profile.PetInventory, { Uid = nextPetUid(), PetId = p.Id, Evolve = 0 })
			end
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
	fireSurviveSec: unknown,
	inVipArenaArg: unknown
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

	if tournamentActive and safeAlt > (tournamentScores[player] or 0) then
		tournamentScores[player] = safeAlt
	end
	if safeAlt > profile.BestHeight then
		profile.BestHeight = safeAlt
		if globalHeightStore then
			task.spawn(function()
				pcall(function()
					globalHeightStore:SetAsync(tostring(player.UserId) .. "|" .. player.DisplayName, math.floor(safeAlt))
				end)
			end)
		end
	end

	-- Grant Season Pass XP on every jump run! (2x Season XP in VIP Cosmic Arena!)
	local isVipRun = (inVipArenaArg == true and profile.HasVipArena == true)
	local gainedSeasonXP = math.max(15, math.floor(safeAlt / 12) + safePerfects * 12) * (if isVipRun then 2 else 1)
	profile.SeasonXP += gainedSeasonXP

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
	local _, petCoinMult = getEquippedPetBonuses(profile)
	local rebirthMult = 1.0 + (profile.Rebirths * 0.25)
	local passMult = if profile.HasDoubleCoins then 2.0 else 1.0
	local vipMult = if profile.HasVIP then 1.2 else 1.0
	local _, _, indexCoinBonus = computeIndexBonuses(profile)
	local friendCoinBonus = math.min(playerFriendCounts[player] or 0, BounceConfig.FRIEND_BOOST_MAX_FRIENDS) * BounceConfig.FRIEND_BOOST_COIN_PER_FRIEND
	local evCoinMult = if activeServerEvent and os.time() < serverEventEndsAt then activeServerEvent.CoinMult else 1.0
	local vipArenaCoinMult = if isVipRun then BounceConfig.VIP_ARENA_COIN_MULT else 1.0
	local starterBonus = if safeAlt >= 15 then 15 else 0
	local baseCoins = math.floor(safeAlt / 8) + math.floor(safeCombo * 2.2) + math.floor(safeSkyCoins * 0.85) + starterBonus
	local finalCoins = math.floor(baseCoins * bedTier.CoinMultiplier * wingTier.CoinMult * petCoinMult * rebirthMult * passMult * vipMult * (1.0 + indexCoinBonus + friendCoinBonus) * evCoinMult * vipArenaCoinMult + 0.5)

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
	elseif productKey == "ExtraPetSlots" then
		if profile.HasExtraPetSlots then
			return true, "+2 Slot Pet sudah aktif! (Maks 5 Pet)", profile
		end
		if mon.ExtraPetSlotsPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.ExtraPetSlotsPassId)
			return false, "Membuka jendela pembelian +2 Slot Pet...", profile
		elseif RunService:IsStudio() then
			profile.HasExtraPetSlots = true
			return true, "🐾 [Studio Test] +2 Slot Pet AKTIF! (Sekarang bisa pakai 5 Pet!)", profile
		end
		return false, "Set ExtraPetSlotsPassId di BounceConfig sebelum publish!", profile
	elseif productKey == "LuckyPass" then
		if profile.HasLuckyPass then
			return true, "🍀 Lucky Pass x2 Permanen sudah aktif!", profile
		end
		if mon.LuckyPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.LuckyPassId)
			return false, "Membuka jendela pembelian Lucky Pass...", profile
		elseif RunService:IsStudio() then
			profile.HasLuckyPass = true
			return true, "🍀 [Studio Test] LUCKY PASS x2 PERMANEN AKTIF!", profile
		end
		return false, "Set LuckyPassId di BounceConfig sebelum publish!", profile
	elseif productKey == "SuperLuckyPass" then
		if profile.HasSuperLuckyPass then
			return true, "🌟 Super Lucky Pass x4 Permanen sudah aktif!", profile
		end
		if mon.SuperLuckyPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.SuperLuckyPassId)
			return false, "Membuka jendela pembelian Super Lucky Pass...", profile
		elseif RunService:IsStudio() then
			profile.HasSuperLuckyPass = true
			return true, "🌟 [Studio Test] SUPER LUCKY PASS x4 PERMANEN AKTIF!", profile
		end
		return false, "Set SuperLuckyPassId di BounceConfig sebelum publish!", profile
	elseif productKey == "LuckPotionCoin" then
		if profile.Coins < mon.CoinLuckPotionCost then
			return false, string.format("Koin kurang! Butuh %d Coins.", mon.CoinLuckPotionCost), profile
		end
		profile.Coins -= mon.CoinLuckPotionCost
		local now = os.time()
		local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
		profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, 2.0)
		profile.LuckPotionEndsAt = baseEnd + mon.LuckPotionDurationSec
		updateLeaderstats(player, profile)
		return true, "🍀 Ramuan Luck x2 aktif (+10 Menit)!", profile
	elseif productKey == "MegaLuckPotion" then
		if mon.MegaLuckPotionProductId > 0 then
			MarketplaceService:PromptProductPurchase(player, mon.MegaLuckPotionProductId)
			return false, "Membuka jendela pembelian Mega Luck x5 (R$ 39)...", profile
		elseif RunService:IsStudio() then
			local now = os.time()
			local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
			profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, 5.0)
			profile.LuckPotionEndsAt = baseEnd + mon.LuckPotionDurationSec
			return true, "🍀 [Studio Test] MEGA LUCK x5 AKTIF (+10 Menit)!", profile
		end
		return false, "Set MegaLuckPotionProductId di BounceConfig sebelum publish!", profile
	elseif productKey == "TripleHatch" then
		if profile.HasTripleHatch then
			return true, "🥚 Triple-Hatch (3x Telur) sudah aktif!", profile
		end
		if mon.TripleHatchPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.TripleHatchPassId)
			return false, "Membuka pembelian Triple-Hatch Pass...", profile
		elseif RunService:IsStudio() then
			profile.HasTripleHatch = true
			return true, "🔥 [Studio Test] TRIPLE-HATCH (3x TELUR) AKTIF!", profile
		end
		return false, "Set TripleHatchPassId di BounceConfig sebelum publish!", profile
	elseif productKey == "AutoHatch" then
		if profile.HasAutoHatch then
			return true, "🤖 Auto-Hatch sudah aktif!", profile
		end
		if mon.AutoHatchPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.AutoHatchPassId)
			return false, "Membuka pembelian Auto-Hatch Pass...", profile
		elseif RunService:IsStudio() then
			profile.HasAutoHatch = true
			return true, "🤖 [Studio Test] AUTO-HATCH PERMANEN AKTIF!", profile
		end
		return false, "Set AutoHatchPassId di BounceConfig sebelum publish!", profile
	elseif productKey == "VipArena" then
		if profile.HasVipArena then
			return true, "💎 Arena Sultan VIP sudah terbuka!", profile
		end
		if mon.VipArenaPassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, mon.VipArenaPassId)
			return false, "Membuka pembelian Akses Arena Sultan VIP (R$ 299)...", profile
		elseif RunService:IsStudio() then
			profile.HasVipArena = true
			return true, "💎 [Studio Test] ARENA SULTAN VIP TERBUKA! (Koin x3 & Power x1.5!)", profile
		end
		return false, "Set VipArenaPassId di BounceConfig sebelum publish!", profile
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
	elseif passId == BounceConfig.MONETIZATION.ExtraPetSlotsPassId then
		profile.HasExtraPetSlots = true
		monetizationEvent:FireClient(player, "PassGranted", profile)
	elseif passId == BounceConfig.MONETIZATION.LuckyPassId then
		profile.HasLuckyPass = true
		monetizationEvent:FireClient(player, "PassGranted", profile)
	elseif passId == BounceConfig.MONETIZATION.SuperLuckyPassId then
		profile.HasSuperLuckyPass = true
		monetizationEvent:FireClient(player, "PassGranted", profile)
	elseif passId == BounceConfig.MONETIZATION.SeasonPremiumPassId then
		profile.HasSeasonPremium = true
		monetizationEvent:FireClient(player, "PassGranted", profile)
	elseif passId == BounceConfig.MONETIZATION.TripleHatchPassId then
		profile.HasTripleHatch = true
		monetizationEvent:FireClient(player, "PassGranted", profile)
	elseif passId == BounceConfig.MONETIZATION.AutoHatchPassId then
		profile.HasAutoHatch = true
		monetizationEvent:FireClient(player, "PassGranted", profile)
	elseif passId == BounceConfig.MONETIZATION.VipArenaPassId then
		profile.HasVipArena = true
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

-- Server-validated Permanent Gear Shop (Handles Beds, Shoes & Wings — STRICT SEQUENTIAL ORDER!)
local function getPrevRequiredTier(tiers: { { Id: string, Name: string } }, itemId: string): { Id: string, Name: string }?
	for i, t in ipairs(tiers) do
		if t.Id == itemId then
			if i > 1 then
				return tiers[i - 1]
			end
			return nil
		end
	end
	return nil
end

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
		local prevShoe = getPrevRequiredTier(BounceConfig.SHOE_TIERS :: any, itemId)
		if prevShoe and not profile.OwnedShoes[prevShoe.Id] then
			return false, string.format("🔒 Beli %s dulu secara urut!", prevShoe.Name), profile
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
		local prevWing = getPrevRequiredTier(BounceConfig.WING_TIERS :: any, itemId)
		if prevWing and not profile.OwnedWings[prevWing.Id] then
			return false, string.format("🔒 Beli %s dulu secara urut!", prevWing.Name), profile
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

	local prevBed = getPrevRequiredTier(BounceConfig.BED_TIERS :: any, itemId)
	if prevBed and not profile.OwnedBeds[prevBed.Id] then
		return false, string.format("🔒 Beli %s dulu secara urut!", prevBed.Name), profile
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

local function rollAndGrantEggPet(player: Player, profile: PlayerSaveData, eggId: string, autoDeleteCommon: boolean?): (BounceConfig.PetDef?, boolean, number, boolean)
	local luckMult = getPlayerLuckMultiplier(profile)
	local prizes = BounceConfig.GetEggPrizeTable(eggId, luckMult)
	local totalWeight = 0
	for _, entry in ipairs(prizes) do
		totalWeight += entry.Weight
	end
	if #prizes == 0 or totalWeight <= 0 then
		return nil, false, 0, false
	end

	local roll = eggRng:NextNumber(0, totalWeight)
	local acc = 0
	local chosenEntry = prizes[#prizes]
	for _, entry in ipairs(prizes) do
		acc += entry.Weight
		if roll <= acc then
			chosenEntry = entry
			break
		end
	end

	local chosen = BounceConfig.GetPetDef(chosenEntry.PetId)
	if not chosen then
		return nil, false, 0, false
	end

	profile.DiscoveredPets[chosen.Id] = true

	-- Auto-Delete COMMON / RARE (only if Normal Evolve == 0) -> instant +35 Coins refund!
	if autoDeleteCommon == true and chosenEntry.Evolve == 0 and (chosen.Rarity == "COMMON" or chosen.Rarity == "RARE") then
		profile.Coins += 35
		updateLeaderstats(player, profile)
		return chosen, true, 0, true
	end

	local hasBefore = false
	for _, inst in ipairs(profile.PetInventory) do
		if inst.PetId == chosen.Id and inst.Evolve == chosenEntry.Evolve then
			hasBefore = true
			break
		end
	end
	local newInst: PetInstance = { Uid = nextPetUid(), PetId = chosen.Id, Evolve = chosenEntry.Evolve }
	table.insert(profile.PetInventory, newInst)

	-- Auto-equip if there's an open pet slot!
	if #profile.EquippedPetUids < getMaxPetSlots(profile) then
		table.insert(profile.EquippedPetUids, newInst.Uid)
	end
	updateLeaderstats(player, profile)

	-- 📢 GLOBAL SERVER FLEX ANNOUNCEMENT for LEGENDARY / MYTHIC / GOLDEN / RAINBOW hatches!
	if chosenEntry.Evolve >= 2 or chosenEntry.Evolve == 1 or chosen.Rarity == "MYTHIC" or chosen.Rarity == "LEGENDARY" then
		local evTag = BounceConfig.GetPetEvolveLabel(chosenEntry.Evolve)
		local pLabel = if evTag ~= "" then (evTag .. " " .. chosen.Name) else chosen.Name
		local pctTag = if chosenEntry.Percent < 1 then string.format(" (%.2f%%!)", chosenEntry.Percent) else ""
		local fCol = if chosenEntry.Evolve >= 2
			then Color3.fromRGB(255, 82, 225)
			elseif chosen.Rarity == "MYTHIC" then Color3.fromRGB(255, 68, 188)
			else Color3.fromRGB(255, 206, 52)
		broadcastGlobalFlex(
			player.DisplayName,
			string.format("🔥 %s BARU SAJA DAPAT %s %s%s!!", player.DisplayName, chosen.Icon, pLabel, pctTag),
			fCol
		)
	end
	return chosen, hasBefore, chosenEntry.Evolve, false
end

-- =============================================================================
-- 🎰 GACHA SULTAN ENGINE (Lucky Spin + Pity 10/10 + Robux DevProduct Support!)
-- =============================================================================
local function getGachaPackageById(pkgId: string)
	for _, pkg in ipairs(BounceConfig.GACHA_PACKAGES) do
		if pkg.Id == pkgId then
			return pkg
		end
	end
	return nil
end

local function rollOneGachaReward(profile: PlayerSaveData, luckMult: number, forceHigh: boolean): BounceConfig.GachaRewardDef
	local hitPity = forceHigh or (profile.GachaPity >= BounceConfig.GACHA_PITY_MAX - 1)
	local pool: { BounceConfig.GachaRewardDef } = {}
	local totalW = 0
	for _, rw in ipairs(BounceConfig.GACHA_REWARDS) do
		local isHigh = (rw.Rarity == "LEGENDARY" or rw.Rarity == "MYTHIC" or rw.Rarity == "SECRET")
		if (not hitPity) or isHigh then
			local w = rw.Weight
			if rw.Rarity == "RARE" then
				w *= (1 + (luckMult - 1) * 0.45)
			elseif rw.Rarity == "EPIC" then
				w *= (1 + (luckMult - 1) * 0.85)
			elseif rw.Rarity == "LEGENDARY" then
				w *= (1 + (luckMult - 1) * 1.45)
			elseif rw.Rarity == "MYTHIC" or rw.Rarity == "SECRET" then
				w *= (1 + (luckMult - 1) * 2.15)
			end
			table.insert(pool, rw)
			totalW += w
		end
	end

	local pick = math.random() * math.max(totalW, 0.001)
	local acc = 0
	local chosen = pool[#pool] or BounceConfig.GACHA_REWARDS[1]
	for _, rw in ipairs(pool) do
		local w = rw.Weight
		if rw.Rarity == "RARE" then
			w *= (1 + (luckMult - 1) * 0.45)
		elseif rw.Rarity == "EPIC" then
			w *= (1 + (luckMult - 1) * 0.85)
		elseif rw.Rarity == "LEGENDARY" then
			w *= (1 + (luckMult - 1) * 1.45)
		elseif rw.Rarity == "MYTHIC" or rw.Rarity == "SECRET" then
			w *= (1 + (luckMult - 1) * 2.15)
		end
		acc += w
		if pick <= acc then
			chosen = rw
			break
		end
	end

	-- Update Pity counter (resets on LEGENDARY / MYTHIC / SECRET!)
	if chosen.Rarity == "LEGENDARY" or chosen.Rarity == "MYTHIC" or chosen.Rarity == "SECRET" then
		profile.GachaPity = 0
	else
		profile.GachaPity = math.min(BounceConfig.GACHA_PITY_MAX, profile.GachaPity + 1)
	end

	-- Grant the rolled reward!
	if chosen.Kind == "Coins" then
		profile.Coins += (chosen.Amount or 500)
	elseif chosen.Kind == "Skill" then
		profile.JumpSkill += (chosen.Amount or 150)
	elseif chosen.Kind == "Pet" and chosen.PetId then
		local newInst: PetInstance = {
			Uid = nextPetUid(),
			PetId = chosen.PetId,
			Evolve = chosen.PetEvolve or 0,
		}
		table.insert(profile.PetInventory, newInst)
		if #profile.EquippedPetUids < getMaxPetSlots(profile) then
			table.insert(profile.EquippedPetUids, newInst.Uid)
		end
	end

	return chosen
end

local function executeGachaSpins(player: Player, profile: PlayerSaveData, pkgId: string): { string }
	local pkg = getGachaPackageById(pkgId)
	if not pkg then
		return {}
	end
	local rewardIds: { string } = {}
	local hasHighYet = false
	for i = 1, pkg.Spins do
		local forceHigh = (pkg.GuaranteedHigh and i == pkg.Spins and not hasHighYet)
		local rw = rollOneGachaReward(profile, pkg.LuckMult, forceHigh)
		if rw.Rarity == "LEGENDARY" or rw.Rarity == "MYTHIC" or rw.Rarity == "SECRET" then
			hasHighYet = true
		end
		table.insert(rewardIds, rw.Id)
	end
	updateLeaderstats(player, profile)
	return rewardIds
end

-- Unified ProcessReceipt handling Revive, Robux Mythic Egg, AND ALL 3 Robux Gacha Spin Bundles!
MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local mon = BounceConfig.MONETIZATION
	if receiptInfo.ProductId == mon.ReviveProductId and mon.ReviveProductId > 0 then
		monetizationEvent:FireClient(player, "ReviveGranted", playerProfiles[player])
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local profile = playerProfiles[player]
	if profile then
		if mon.MegaLuckPotionProductId > 0 and receiptInfo.ProductId == mon.MegaLuckPotionProductId then
			local now = os.time()
			local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
			profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, 5.0)
			profile.LuckPotionEndsAt = baseEnd + mon.LuckPotionDurationSec
			monetizationEvent:FireClient(player, "PassGranted", profile)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		if mon.WheelSpin1xProductId > 0 and receiptInfo.ProductId == mon.WheelSpin1xProductId then
			profile.WheelSpins += 1
			monetizationEvent:FireClient(player, "PassGranted", profile)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		for _, egg in ipairs(BounceConfig.EGG_TIERS) do
			if egg.ProductId and egg.ProductId > 0 and receiptInfo.ProductId == egg.ProductId then
				local chosen, isDup, evLvl = rollAndGrantEggPet(player, profile, egg.Id)
				if chosen then
					monetizationEvent:FireClient(player, "RobuxEggGranted", profile, chosen.Id, isDup, egg.Id, evLvl)
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
			end
		end

		local gachaProductMap: { [number]: string } = {}
		if mon.GachaSpin1xProductId > 0 then
			gachaProductMap[mon.GachaSpin1xProductId] = "Robux1x"
		end
		if mon.GachaSpin3xProductId > 0 then
			gachaProductMap[mon.GachaSpin3xProductId] = "Robux3x"
		end
		if mon.GachaSpin10xProductId > 0 then
			gachaProductMap[mon.GachaSpin10xProductId] = "Robux10x"
		end
		local matchedPkg = gachaProductMap[receiptInfo.ProductId]
		if matchedPkg then
			local rewardIds = executeGachaSpins(player, profile, matchedPkg)
			monetizationEvent:FireClient(player, "RobuxGachaGranted", profile, rewardIds, matchedPkg)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

gachaSpinFunc.OnServerInvoke = function(player: Player, pkgId: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(pkgId) ~= "string" then
		return false, "Paket Gacha tidak valid.", {}, profile
	end
	local pkg = getGachaPackageById(pkgId)
	if not pkg then
		return false, "Paket Gacha tidak ditemukan.", {}, profile
	end

	-- 1) Free Spin (Uses Free Ticket first, else 5-minute cooldown!)
	if pkg.Id == "Free" then
		local now = os.time()
		if profile.GachaTickets > 0 then
			profile.GachaTickets -= 1
		elseif now >= profile.FreeGachaNextTime then
			profile.FreeGachaNextTime = now + BounceConfig.GACHA_FREE_COOLDOWN_SEC
		else
			local rem = math.max(1, profile.FreeGachaNextTime - now)
			return false, string.format("Spin Gratis cooldown %dm %ds! Pakai Robux R$29 untuk langsung spin 2x LUCK!", math.floor(rem / 60), rem % 60), {}, profile
		end
		local rws = executeGachaSpins(player, profile, "Free")
		return true, "🎟️ Spin Gratis berhasil!", rws, profile
	end

	-- 2) Coin Spin (1,500 Coins)
	if pkg.Id == "Coins1x" then
		if profile.Coins < pkg.CoinCost then
			return false, string.format("Koin kurang! Butuh %d Coins (atau pakai Spin Robux R$29!).", pkg.CoinCost), {}, profile
		end
		profile.Coins -= pkg.CoinCost
		local rws = executeGachaSpins(player, profile, "Coins1x")
		return true, "💰 Spin Koin berhasil!", rws, profile
	end

	-- 3) Robux Spin Packages (R$ 29 / R$ 79 / R$ 249!)
	local mon = BounceConfig.MONETIZATION
	local prodId = if pkg.Id == "Robux1x" then mon.GachaSpin1xProductId
		elseif pkg.Id == "Robux3x" then mon.GachaSpin3xProductId
		else mon.GachaSpin10xProductId

	if prodId and prodId > 0 then
		MarketplaceService:PromptProductPurchase(player, prodId)
		return false, string.format("💎 Membuka pembayaran Robux (R$ %d)...", pkg.RobuxPrice), {}, profile
	elseif not RunService:IsStudio() then
		return false, "Set DevProduct ID Gacha di BounceConfig.MONETIZATION sebelum publish!", {}, profile
	end

	-- Studio QA free test mode so developer can immediately test Robux Gacha spins & animations!
	local rws = executeGachaSpins(player, profile, pkg.Id)
	return true, string.format("💎 [Studio Robux Test R$ %d] %dx Spin sukses!", pkg.RobuxPrice, pkg.Spins), rws, profile
end

hatchEggFunc.OnServerInvoke = function(player: Player, eggId: unknown, countArg: unknown, autoDelArg: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(eggId) ~= "string" then
		return false, "Telur tidak valid.", nil, false, profile, 0
	end
	local eggDef = BounceConfig.GetEggDef(eggId)
	if not eggDef then
		return false, "Telur tidak ditemukan.", nil, false, profile, 0
	end

	local hatchCount = if typeof(countArg) == "number" and math.floor(countArg) >= 3 then 3 else 1
	local autoDel = (autoDelArg == true)
	if hatchCount > 1 and not profile.HasTripleHatch then
		return false, "🔒 Beli Triple-Hatch Pass (R$ 199) di menu PASS & VIP dulu!", nil, false, profile, 0
	end

	-- Robux Exclusive Egg Flow!
	if eggDef.RobuxPrice and eggDef.RobuxPrice > 0 then
		if eggDef.ProductId and eggDef.ProductId > 0 then
			MarketplaceService:PromptProductPurchase(player, eggDef.ProductId)
			return false, "Membuka jendela pembelian Robux...", nil, false, profile, 0
		elseif not RunService:IsStudio() then
			return false, "Set ProductId Telur Robux di BounceConfig sebelum publish!", nil, false, profile, 0
		end
	else
		local totalCost = eggDef.Cost * hatchCount
		if profile.Coins < totalCost then
			return false, string.format("Koin kurang! Butuh %d Coins untuk %dx telur.", totalCost, hatchCount), nil, false, profile, 0
		end
		profile.Coins -= totalCost
	end

	local rankMap: { [string]: number } = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHIC = 5 }
	local heroDef: BounceConfig.PetDef? = nil
	local heroDup = false
	local heroEv = 0
	local heroScore = -1
	local batchNames: { string } = {}
	local refundedCount = 0

	for _ = 1, hatchCount do
		local chosen, isDup, evLvl, wasAutoDeleted = rollAndGrantEggPet(player, profile, eggId, autoDel)
		if chosen then
			local score = (rankMap[chosen.Rarity] or 1) * 10 + evLvl * 15
			if score >= heroScore then
				heroScore = score
				heroDef = chosen
				heroDup = isDup
				heroEv = evLvl
			end
			if wasAutoDeleted then
				refundedCount += 1
				table.insert(batchNames, chosen.Icon .. " +35C")
			else
				local evTag = BounceConfig.GetPetEvolveLabel(evLvl)
				table.insert(batchNames, chosen.Icon .. " " .. (if evTag ~= "" then (evTag .. " ") else "") .. chosen.Name)
			end
		end
	end

	if not heroDef then
		return false, "Isi telur kosong.", nil, false, profile, 0
	end

	local msg = if hatchCount > 1
		then string.format("🔥 %dx HASIL: %s", hatchCount, table.concat(batchNames, "  |  "))
		elseif refundedCount > 0 then string.format("🗑️ Auto-Hapus %s (+35 Coins!)", heroDef.Name)
		else string.format("🎉 Dapat %s (%s)!", heroDef.Name, heroDef.Rarity)
	return true, msg, heroDef.Id, heroDup, profile, heroEv, batchNames
end

equipPetFunc.OnServerInvoke = function(player: Player, petUid: unknown, extraPayload: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(petUid) ~= "string" then
		return false, "Pet tidak valid.", profile
	end

	-- Action 1: Auto-Equip Best Pets into all available slots!
	if petUid == "__EQUIP_BEST__" then
		if #profile.PetInventory == 0 then
			return false, "Tas Pet masih kosong! Tetaskan telur di Lobby dulu.", profile
		end
		local sorted: { PetInstance } = table.clone(profile.PetInventory)
		table.sort(sorted, function(a, b)
			local aDef = BounceConfig.GetPetDef(a.PetId)
			local bDef = BounceConfig.GetPetDef(b.PetId)
			local aEv = BounceConfig.GetPetEvolveMultiplier(a.Evolve)
			local bEv = BounceConfig.GetPetEvolveMultiplier(b.Evolve)
			local aPow = (if aDef then aDef.PowerMult else 1) * aEv
			local bPow = (if bDef then bDef.PowerMult else 1) * bEv
			if math.abs(aPow - bPow) > 0.0001 then
				return aPow > bPow
			end
			local aCoin = (if aDef then aDef.CoinMult else 1) * aEv
			local bCoin = (if bDef then bDef.CoinMult else 1) * bEv
			if math.abs(aCoin - bCoin) > 0.0001 then
				return aCoin > bCoin
			end
			return a.Uid < b.Uid
		end)
		local maxSlots = getMaxPetSlots(profile)
		local nextEquipped: { string } = {}
		for i = 1, math.min(maxSlots, #sorted) do
			table.insert(nextEquipped, sorted[i].Uid)
		end
		profile.EquippedPetUids = nextEquipped
		updateLeaderstats(player, profile)
		return true, string.format("⚡ %d Pet terbaik otomatis terpasang!", #nextEquipped), profile
	end

	-- Action 2: Multi-Select Delete Pets!
	if petUid == "__DELETE_PETS__" then
		if typeof(extraPayload) ~= "table" then
			return false, "Pilih minimal 1 pet untuk dihapus.", profile
		end
		local deleteSet: { [string]: boolean } = {}
		local reqCount = 0
		for _, v in ipairs(extraPayload :: { unknown }) do
			if typeof(v) == "string" and not deleteSet[v] then
				deleteSet[v] = true
				reqCount += 1
			end
		end
		if reqCount == 0 then
			return false, "Pilih minimal 1 pet untuk dihapus.", profile
		end
		local nextInv: { PetInstance } = {}
		local removed = 0
		for _, inst in ipairs(profile.PetInventory) do
			if deleteSet[inst.Uid] then
				removed += 1
			else
				table.insert(nextInv, inst)
			end
		end
		if removed == 0 then
			return false, "Pet yang dipilih tidak ditemukan.", profile
		end
		local nextEq: { string } = {}
		for _, eqUid in ipairs(profile.EquippedPetUids) do
			if not deleteSet[eqUid] then
				table.insert(nextEq, eqUid)
			end
		end
		profile.PetInventory = nextInv
		profile.EquippedPetUids = nextEq
		updateLeaderstats(player, profile)
		return true, string.format("🗑️ %d Pet berhasil dihapus dari tas!", removed), profile
	end

	-- Action 3: Toggle single Pet equip / unequip
	for i, eqUid in ipairs(profile.EquippedPetUids) do
		if eqUid == petUid then
			table.remove(profile.EquippedPetUids, i)
			updateLeaderstats(player, profile)
			return true, "Pet dilepas dari slot.", profile
		end
	end

	-- Find target instance in inventory
	local target: PetInstance? = nil
	for _, inst in ipairs(profile.PetInventory) do
		if inst.Uid == petUid then
			target = inst
			break
		end
	end
	if not target then
		return false, "Pet tidak ditemukan di tas!", profile
	end

	local maxSlots = getMaxPetSlots(profile)
	if #profile.EquippedPetUids >= maxSlots then
		return false, string.format("Slot Pet penuh (%d/%d)! Lepas 1 pet atau beli +2 Slot!", #profile.EquippedPetUids, maxSlots), profile
	end

	table.insert(profile.EquippedPetUids, target.Uid)
	updateLeaderstats(player, profile)
	local petDef = BounceConfig.GetPetDef(target.PetId)
	local pName = if petDef then petDef.Name else "Pet"
	return true, string.format("🐾 %s dipasang! (%d/%d Slot)", pName, #profile.EquippedPetUids, maxSlots), profile
end

evolvePetFunc.OnServerInvoke = function(player: Player, targetUid: unknown)
	local profile = playerProfiles[player]
	if not profile or typeof(targetUid) ~= "string" then
		return false, "Pet tidak valid.", 0, profile
	end

	local target: PetInstance? = nil
	for _, inst in ipairs(profile.PetInventory) do
		if inst.Uid == targetUid then
			target = inst
			break
		end
	end
	if not target then
		return false, "Pet tidak ditemukan!", 0, profile
	end

	local petDef = BounceConfig.GetPetDef(target.PetId)
	if not petDef then
		return false, "Definisi pet tidak ditemukan.", 0, profile
	end
	if target.Evolve >= BounceConfig.PET_MAX_EVOLVE then
		return false, "Pet sudah di level Evolve maksimal (🌈 RAINBOW)!", target.Evolve, profile
	end

	-- Find 2 other matching copies with same PetId & same Evolve level (prefer unequipped!)
	local equippedSet: { [string]: boolean } = {}
	for _, uid in ipairs(profile.EquippedPetUids) do
		equippedSet[uid] = true
	end

	local unequippedMatches: { PetInstance } = {}
	local equippedMatches: { PetInstance } = {}
	for _, inst in ipairs(profile.PetInventory) do
		if inst.Uid ~= target.Uid and inst.PetId == target.PetId and inst.Evolve == target.Evolve then
			if equippedSet[inst.Uid] then
				table.insert(equippedMatches, inst)
			else
				table.insert(unequippedMatches, inst)
			end
		end
	end

	local needed = BounceConfig.PET_EVOLVE_REQUIRED - 1 -- need 2 others (+ target = 3)
	if (#unequippedMatches + #equippedMatches) < needed then
		return false, string.format("Butuh 3x %s dengan tier sama untuk Evolve!", petDef.Name), target.Evolve, profile
	end

	local toConsume: { [string]: boolean } = {}
	local consumed = 0
	for _, inst in ipairs(unequippedMatches) do
		if consumed >= needed then
			break
		end
		toConsume[inst.Uid] = true
		consumed += 1
	end
	for _, inst in ipairs(equippedMatches) do
		if consumed >= needed then
			break
		end
		toConsume[inst.Uid] = true
		consumed += 1
	end

	-- Remove consumed copies from inventory & equipped list
	local nextInv: { PetInstance } = {}
	for _, inst in ipairs(profile.PetInventory) do
		if not toConsume[inst.Uid] then
			table.insert(nextInv, inst)
		end
	end
	profile.PetInventory = nextInv

	local nextEq: { string } = {}
	for _, uid in ipairs(profile.EquippedPetUids) do
		if not toConsume[uid] then
			table.insert(nextEq, uid)
		end
	end
	profile.EquippedPetUids = nextEq

	-- Upgrade target pet!
	target.Evolve += 1
	if not equippedSet[target.Uid] and #profile.EquippedPetUids < getMaxPetSlots(profile) then
		table.insert(profile.EquippedPetUids, target.Uid)
	end

	local tierName = BounceConfig.GetPetEvolveLabel(target.Evolve)
	local mult = BounceConfig.GetPetEvolveMultiplier(target.Evolve)
	return true, string.format("⚡ EVOLVE BERHASIL! %s %s (Bonus x%.2f!)", tierName, petDef.Name, mult), target.Evolve, profile
end

-- =============================================================================
-- ⏱️ SERVER-AUTHORITATIVE PLAYTIME REWARDS REMOTE (1 Min -> 60 Min Free Mythic Egg!)
-- =============================================================================
do
	local remFolder = ReplicatedStorage:WaitForChild(REMOTES_FOLDER_NAME)
	local claimPlaytimeFunc = remFolder:FindFirstChild("ClaimPlaytimeReward")
	if not claimPlaytimeFunc or not claimPlaytimeFunc:IsA("RemoteFunction") then
		local rf = Instance.new("RemoteFunction")
		rf.Name = "ClaimPlaytimeReward"
		rf.Parent = remFolder
		claimPlaytimeFunc = rf
	end

	local function getSessionElapsed(player: Player): number
		local startT = playerSessionStart[player] or os.time()
		local bonus = playerPlaytimeBonusSec[player] or 0
		return math.max(0, (os.time() - startT) + bonus)
	end

	(claimPlaytimeFunc :: RemoteFunction).OnServerInvoke = function(player: Player, rewardId: unknown)
		local profile = playerProfiles[player]
		if not profile then
			return false, "Profil belum dimuat.", 0, {}, nil
		end
		local claimed = playerClaimedPlaytime[player]
		if not claimed then
			claimed = {}
			playerClaimedPlaytime[player] = claimed
		end
		local elapsed = getSessionElapsed(player)

		if rewardId == "__GET_STATE__" then
			return true, "OK", elapsed, claimed, profile
		end
		if typeof(rewardId) ~= "string" then
			return false, "Hadiah tidak valid.", elapsed, claimed, profile
		end

		local def: BounceConfig.PlaytimeRewardDef? = nil
		for _, r in ipairs(BounceConfig.PLAYTIME_REWARDS) do
			if r.Id == rewardId then
				def = r
				break
			end
		end
		if not def then
			return false, "Hadiah tidak ditemukan.", elapsed, claimed, profile
		end
		if claimed[def.Id] then
			return false, "Hadiah ini sudah diklaim!", elapsed, claimed, profile
		end
		if elapsed < def.RequiredSeconds then
			local rem = math.ceil(def.RequiredSeconds - elapsed)
			return false, string.format("Tunggu %d:%02d lagi ya!", math.floor(rem / 60), rem % 60), elapsed, claimed, profile
		end

		claimed[def.Id] = true
		local msg = "🎁 Hadiah Playtime diklaim!"
		local hatchedPetId: string? = nil
		local isDup = false
		local hatchedEggId: string? = nil
		local evLvl = 0

		if def.Kind == "Coins" then
			local amt = (def.Amount or 250) * (if profile.HasDoubleCoins then 2 else 1)
			profile.Coins += amt
			msg = string.format("🎁 Playtime %s: +%d Coins!", def.TimeLabel, amt)
		elseif def.Kind == "Skill" then
			local amt = def.Amount or 150
			profile.JumpSkill += amt
			msg = string.format("⚡ Playtime %s: +%d Jump Skill!", def.TimeLabel, amt)
		elseif def.Kind == "LuckPotion" then
			local now = os.time()
			local pMult = def.PotionMult or 2.0
			local pDur = def.PotionDurationSec or 300
			local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
			profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, pMult)
			profile.LuckPotionEndsAt = baseEnd + pDur
			msg = string.format("🍀 Playtime %s: %s AKTIF!", def.TimeLabel, def.Title)
		elseif def.Kind == "FreeEgg" and def.EggId then
			local chosen, dup, ev = rollAndGrantEggPet(player, profile, def.EggId)
			if chosen then
				hatchedPetId = chosen.Id
				isDup = dup
				hatchedEggId = def.EggId
				evLvl = ev
				msg = string.format("🌟 Playtime %s: GRATIS %s!", def.TimeLabel, def.Title)
			end
		end

		updateLeaderstats(player, profile)
		return true, msg, elapsed, claimed, profile, hatchedPetId, isDup, hatchedEggId, evLvl
	end
end

-- =============================================================================
-- 🚀 TOP 5 RETENTION ENGINE: CODES, INDEX, SERVER EVENTS, DAILY WHEEL, TRADE,
--    GLOBAL LEADERBOARD & SEASON PASS (Lv 1-30)!
-- =============================================================================
do
	local remFolder = ReplicatedStorage:WaitForChild(REMOTES_FOLDER_NAME)
	local retFunc = remFolder:FindFirstChild("RetentionAction")
	if not retFunc or not retFunc:IsA("RemoteFunction") then
		local rf = Instance.new("RemoteFunction")
		rf.Name = "RetentionAction"
		rf.Parent = remFolder
		retFunc = rf
	end
	local retEv = remFolder:FindFirstChild("RetentionEvent")
	if not retEv or not retEv:IsA("RemoteEvent") then
		local re = Instance.new("RemoteEvent")
		re.Name = "RetentionEvent"
		re.Parent = remFolder
		retEv = re
	end
	retentionEventRemote = retEv :: RemoteEvent

	local function getServerEventPayload(): { [string]: any }
		local now = os.time()
		if activeServerEvent and now < serverEventEndsAt then
			return {
				Active = true,
				Id = activeServerEvent.Id,
				Name = activeServerEvent.Name,
				Banner = activeServerEvent.Banner,
				Color = activeServerEvent.Color,
				CoinMult = activeServerEvent.CoinMult,
				LuckMult = activeServerEvent.LuckMult,
				PowerMult = activeServerEvent.PowerMult,
				EndsAt = serverEventEndsAt,
				NextAt = nextServerEventAt,
			}
		end
		return {
			Active = false,
			EndsAt = 0,
			NextAt = nextServerEventAt,
		}
	end

	-- Automatic Server-Wide Event Scheduler Loop!
	task.spawn(function()
		while true do
			task.wait(2)
			local now = os.time()
			if activeServerEvent and now >= serverEventEndsAt then
				activeServerEvent = nil
				if retentionEventRemote then
					retentionEventRemote:FireAllClients("ServerEvent", getServerEventPayload())
				end
			elseif not activeServerEvent and now >= nextServerEventAt then
				serverEventCycleIdx = (serverEventCycleIdx % #BounceConfig.SERVER_EVENTS) + 1
				activeServerEvent = BounceConfig.SERVER_EVENTS[serverEventCycleIdx]
				serverEventEndsAt = now + BounceConfig.SERVER_EVENT_DURATION_SEC
				nextServerEventAt = serverEventEndsAt + BounceConfig.SERVER_EVENT_INTERVAL_SEC
				if retentionEventRemote then
					retentionEventRemote:FireAllClients("ServerEvent", getServerEventPayload())
				end
			end
		end
	end)

	-- Global All-Time Leaderboard refresher (OrderedDataStore + Live Server Merge!)
	local function buildGlobalLeaderboardRows(): { { Name: string, Height: number } }
		local byName: { [string]: number } = {}
		if globalHeightStore then
			local ok, pages = pcall(function()
				return globalHeightStore:GetSortedAsync(false, 15)
			end)
			if ok and pages then
				local okPage, entries = pcall(function()
					return pages:GetCurrentPage()
				end)
				if okPage and type(entries) == "table" then
					for _, e in ipairs(entries) do
						local keyStr = tostring(e.key or "")
						local sep = string.find(keyStr, "|", 1, true)
						local disp = if sep then string.sub(keyStr, sep + 1) else ("Player_" .. keyStr)
						local h = tonumber(e.value) or 0
						if h > (byName[disp] or 0) then
							byName[disp] = h
						end
					end
				end
			end
		end
		-- Always merge current online server players so Studio QA immediately shows live ranks!
		for plr, prof in pairs(playerProfiles) do
			if prof.BestHeight > (byName[plr.DisplayName] or 0) then
				byName[plr.DisplayName] = prof.BestHeight
			end
		end
		local list: { { Name: string, Height: number } } = {}
		for nm, h in pairs(byName) do
			table.insert(list, { Name = nm, Height = h })
		end
		table.sort(list, function(a, b)
			return a.Height > b.Height
		end)
		while #list > 15 do
			table.remove(list)
		end
		globalBoardCache = list
		return list
	end

	-- Active Player-to-Player Pet Trade Sessions
	type TradeSession = {
		PlayerA: Player,
		PlayerB: Player,
		OffersA: { [string]: boolean },
		OffersB: { [string]: boolean },
		ReadyA: boolean,
		ReadyB: boolean,
	}
	local activeTradeByPlayer: { [Player]: TradeSession } = {}
	local pendingTradeInvite: { [Player]: Player } = {} -- target -> sender

	local function buildTradeSnapshot(sess: TradeSession, viewer: Player): { [string]: any }
		local isA = (viewer == sess.PlayerA)
		local partner = if isA then sess.PlayerB else sess.PlayerA
		local myOfferMap = if isA then sess.OffersA else sess.OffersB
		local theirOfferMap = if isA then sess.OffersB else sess.OffersA
		local partnerProf = playerProfiles[partner]
		local theirPets: { { Uid: string, PetId: string, Evolve: number } } = {}
		if partnerProf then
			for _, inst in ipairs(partnerProf.PetInventory) do
				if theirOfferMap[inst.Uid] then
					table.insert(theirPets, { Uid = inst.Uid, PetId = inst.PetId, Evolve = inst.Evolve })
				end
			end
		end
		local myUids: { string } = {}
		for uid, sel in pairs(myOfferMap) do
			if sel then
				table.insert(myUids, uid)
			end
		end
		return {
			Active = true,
			PartnerName = partner.DisplayName,
			PartnerUserId = partner.UserId,
			MyOfferUids = myUids,
			TheirOffers = theirPets,
			MyReady = if isA then sess.ReadyA else sess.ReadyB,
			TheirReady = if isA then sess.ReadyB else sess.ReadyA,
		}
	end

	local function pushTradeState(sess: TradeSession, notice: string?): ()
		if retentionEventRemote then
			retentionEventRemote:FireClient(sess.PlayerA, "TradeUpdate", buildTradeSnapshot(sess, sess.PlayerA), notice)
			retentionEventRemote:FireClient(sess.PlayerB, "TradeUpdate", buildTradeSnapshot(sess, sess.PlayerB), notice)
		end
	end

	local function cancelTradeFor(plr: Player, reason: string): ()
		local sess = activeTradeByPlayer[plr]
		if not sess then
			return
		end
		activeTradeByPlayer[sess.PlayerA] = nil
		activeTradeByPlayer[sess.PlayerB] = nil
		if retentionEventRemote then
			retentionEventRemote:FireClient(sess.PlayerA, "TradeUpdate", { Active = false }, reason)
			retentionEventRemote:FireClient(sess.PlayerB, "TradeUpdate", { Active = false }, reason)
		end
	end

	Players.PlayerRemoving:Connect(function(plr: Player)
		cancelTradeFor(plr, "Partner keluar dari server.")
		pendingTradeInvite[plr] = nil
	end)

	local wheelRng = Random.new()
	local function grantSeasonItem(player: Player, profile: PlayerSaveData, item: BounceConfig.SeasonRewardItem): (string, string?, boolean, string?, number)
		if item.Kind == "Coins" then
			local amt = (item.Amount or 500) * (if profile.HasDoubleCoins then 2 else 1)
			profile.Coins += amt
			return string.format("💰 +%d Coins!", amt), nil, false, nil, 0
		elseif item.Kind == "Skill" then
			local amt = item.Amount or 200
			profile.JumpSkill += amt
			return string.format("⚡ +%d Jump Skill!", amt), nil, false, nil, 0
		elseif item.Kind == "WheelSpins" then
			local amt = item.Amount or 1
			profile.WheelSpins += amt
			return string.format("🎡 +%d Tiket Daily Spin!", amt), nil, false, nil, 0
		elseif item.Kind == "LuckPotion" then
			local now = os.time()
			local pM = item.PotionMult or 2.0
			local pD = item.PotionDurationSec or 600
			local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
			profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, pM)
			profile.LuckPotionEndsAt = baseEnd + pD
			return string.format("🍀 %s AKTIF!", item.Label), nil, false, nil, 0
		elseif item.Kind == "FreeEgg" and item.EggId then
			local ch, dup, ev = rollAndGrantEggPet(player, profile, item.EggId)
			if ch then
				return string.format("🥚 %s dibuka!", item.Label), ch.Id, dup, item.EggId, ev
			end
		elseif item.Kind == "Pet" and item.PetId then
			local pDef = BounceConfig.GetPetDef(item.PetId)
			local ev = item.PetEvolve or 0
			if pDef then
				local newInst: PetInstance = { Uid = nextPetUid(), PetId = pDef.Id, Evolve = ev }
				table.insert(profile.PetInventory, newInst)
				profile.DiscoveredPets[pDef.Id] = true
				if #profile.EquippedPetUids < getMaxPetSlots(profile) then
					table.insert(profile.EquippedPetUids, newInst.Uid)
				end
				return string.format("🌟 Dapat %s!", item.Label), pDef.Id, false, "Egg_Mythic", ev
			end
		end
		return "🎁 Hadiah diklaim!", nil, false, nil, 0
	end

	(retFunc :: RemoteFunction).OnServerInvoke = function(player: Player, action: unknown, argA: unknown, argB: unknown)
		local profile = playerProfiles[player]
		if not profile or typeof(action) ~= "string" then
			return false, "Profil belum dimuat."
		end

		-- 1) Fetch initial server event + global leaderboard + online players
		if action == "GetState" then
			local onlineNames: { { UserId: number, Name: string } } = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					table.insert(onlineNames, { UserId = p.UserId, Name = p.DisplayName })
				end
			end
			return true, "OK", {
				Profile = profile,
				ServerEvent = getServerEventPayload(),
				GlobalLeaderboard = buildGlobalLeaderboardRows(),
				OnlinePlayers = onlineNames,
				TodayUtc = getCurrentUtcDay(),
				FriendCount = playerFriendCounts[player] or 0,
				Merchant = {
					Active = merchantActive and os.time() < merchantEndsAt,
					EndsAt = merchantEndsAt,
					NextAt = merchantNextAt,
					OfferIds = merchantOfferIds,
					Bought = merchantBoughtByPlayer[player] or {},
				},
				Tournament = {
					Active = tournamentActive and os.time() < tournamentEndsAt,
					EndsAt = tournamentEndsAt,
					NextAt = tournamentNextAt,
					Top = {},
				},
			}
		end

		-- 10) 🔮 Buy Limited-Stock Item from Traveling Merchant!
		if action == "BuyMerchantItem" and typeof(argA) == "string" then
			if not merchantActive or os.time() >= merchantEndsAt then
				return false, "Pedagang Misterius sudah pergi! Tunggu kedatangan berikutnya.", profile
			end
			local inStock = false
			for _, oid in ipairs(merchantOfferIds) do
				if oid == argA then
					inStock = true
					break
				end
			end
			local offer: BounceConfig.MerchantOfferDef? = nil
			for _, o in ipairs(BounceConfig.MERCHANT_OFFERS) do
				if o.Id == argA then
					offer = o
					break
				end
			end
			if not inStock or not offer then
				return false, "Barang tidak tersedia pada kunjungan ini.", profile
			end
			local pBought = merchantBoughtByPlayer[player]
			if not pBought then
				pBought = {}
				merchantBoughtByPlayer[player] = pBought
			end
			local usedCnt = pBought[offer.Id] or 0
			if usedCnt >= offer.MaxStock then
				return false, "Stok barang ini sudah habis kamu borong!", profile
			end
			if profile.Coins < offer.CoinCost then
				return false, string.format("Koin kurang! Butuh %d Coins.", offer.CoinCost), profile
			end
			profile.Coins -= offer.CoinCost
			pBought[offer.Id] = usedCnt + 1

			local hatchedPetId: string? = nil
			local isDup = false
			local hatchedEggId: string? = nil
			local evLvl = 0
			if offer.Kind == "LuckPotion" then
				local now = os.time()
				local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
				profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, offer.PotionMult or 5.0)
				profile.LuckPotionEndsAt = baseEnd + (offer.PotionDurationSec or 600)
			elseif offer.Kind == "WheelSpins" then
				profile.WheelSpins += (offer.Amount or 2)
			elseif offer.Kind == "Skill" then
				profile.JumpSkill += (offer.Amount or 2500)
			elseif offer.Kind == "FreeEgg" and offer.EggId then
				local ch, dup, ev = rollAndGrantEggPet(player, profile, offer.EggId)
				if ch then
					hatchedPetId = ch.Id
					isDup = dup
					hatchedEggId = offer.EggId
					evLvl = ev
				end
			end
			updateLeaderstats(player, profile)
			return true, "🔮 Berhasil beli " .. offer.Title .. "!", {
				Profile = profile,
				Bought = pBought,
				Offer = offer,
				HatchedPetId = hatchedPetId,
				IsDup = isDup,
				HatchedEggId = hatchedEggId,
				EvolveLvl = evLvl,
			}
		end

		-- 2) Redeem Promo Code!
		if action == "RedeemCode" and typeof(argA) == "string" then
			local clean = string.upper((string.gsub(argA, "%s+", "")))
			local codeDef = BounceConfig.REDEEM_CODES[clean]
			if not codeDef then
				return false, "Kode tidak valid atau sudah kadaluarsa!", profile
			end
			if profile.RedeemedCodes[clean] then
				return false, "Kode " .. clean .. " sudah pernah kamu klaim!", profile
			end
			profile.RedeemedCodes[clean] = true
			if codeDef.Coins then
				profile.Coins += codeDef.Coins
			end
			if codeDef.Skill then
				profile.JumpSkill += codeDef.Skill
			end
			if codeDef.WheelSpins then
				profile.WheelSpins += codeDef.WheelSpins
			end
			if codeDef.LuckMult and codeDef.LuckDurationSec then
				local now = os.time()
				local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
				profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, codeDef.LuckMult)
				profile.LuckPotionEndsAt = baseEnd + codeDef.LuckDurationSec
			end
			updateLeaderstats(player, profile)
			return true, "🎁 Kode " .. clean .. " sukses! " .. codeDef.Title, profile
		end

		-- 3) Spin 3D Daily Wheel (Free 1x/day, Ticket, or R$ 29 Robux!)
		if action == "SpinWheel" then
			local mode = if typeof(argA) == "string" then argA else "Free"
			local today = getCurrentUtcDay()
			local hasDailyFree = (profile.LastDailyWheelDay ~= today)
			if mode == "Free" then
				if hasDailyFree then
					profile.LastDailyWheelDay = today
				elseif profile.WheelSpins > 0 then
					profile.WheelSpins -= 1
				else
					return false, "Spin gratis hari ini sudah dipakai! Kembali besok atau pakai R$ 29.", profile
				end
			elseif mode == "Robux" then
				local prodId = BounceConfig.MONETIZATION.WheelSpin1xProductId
				if prodId > 0 then
					MarketplaceService:PromptProductPurchase(player, prodId)
					return false, "Membuka pembelian 1x Spin (R$ 29)...", profile
				elseif not RunService:IsStudio() then
					return false, "Set WheelSpin1xProductId di BounceConfig!", profile
				end
			end

			local totalW = 0
			for _, s in ipairs(BounceConfig.DAILY_WHEEL_SLOTS) do
				totalW += s.Weight
			end
			local roll = wheelRng:NextNumber(0, totalW)
			local acc = 0
			local chosenIdx = 1
			for idx, s in ipairs(BounceConfig.DAILY_WHEEL_SLOTS) do
				acc += s.Weight
				if roll <= acc then
					chosenIdx = idx
					break
				end
			end
			local slot = BounceConfig.DAILY_WHEEL_SLOTS[chosenIdx]
			local hatchedPetId: string? = nil
			local isDup = false
			local hatchedEggId: string? = nil
			local evLvl = 0

			if slot.Kind == "Coins" then
				profile.Coins += (slot.Amount or 1500) * (if profile.HasDoubleCoins then 2 else 1)
			elseif slot.Kind == "Skill" then
				profile.JumpSkill += (slot.Amount or 600)
			elseif slot.Kind == "LuckPotion" then
				local now = os.time()
				local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
				profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, slot.PotionMult or 2.0)
				profile.LuckPotionEndsAt = baseEnd + (slot.PotionDurationSec or 600)
			elseif slot.Kind == "FreeEgg" and slot.EggId then
				local ch, dup, ev = rollAndGrantEggPet(player, profile, slot.EggId)
				if ch then
					hatchedPetId = ch.Id
					isDup = dup
					hatchedEggId = slot.EggId
					evLvl = ev
				end
			elseif slot.Kind == "GoldenPet" and slot.PetId then
				local pDef = BounceConfig.GetPetDef(slot.PetId)
				if pDef then
					local ev = slot.PetEvolve or 1
					local newInst: PetInstance = { Uid = nextPetUid(), PetId = pDef.Id, Evolve = ev }
					table.insert(profile.PetInventory, newInst)
					profile.DiscoveredPets[pDef.Id] = true
					if #profile.EquippedPetUids < getMaxPetSlots(profile) then
						table.insert(profile.EquippedPetUids, newInst.Uid)
					end
					hatchedPetId = pDef.Id
					hatchedEggId = "Egg_Mythic"
					evLvl = ev
				end
			end

			if slot.IsJackpot then
				broadcastGlobalFlex(
					player.DisplayName,
					string.format("🎡 JACKPOT! %s MENANG %s %s DI DAILY WHEEL!!", player.DisplayName, slot.Icon, slot.Label),
					slot.Color
				)
			end
			updateLeaderstats(player, profile)
			return true, string.format("🎡 Dapat %s %s!", slot.Icon, slot.Label), {
				Profile = profile,
				SlotIndex = chosenIdx,
				Slot = slot,
				TodayUtc = today,
				HatchedPetId = hatchedPetId,
				IsDup = isDup,
				HatchedEggId = hatchedEggId,
				EvolveLvl = evLvl,
			}
		end

		-- 4) Season Pass: Buy Premium (R$ 299) or Claim Tier (Free / Premium)!
		if action == "BuySeasonPremium" then
			if profile.HasSeasonPremium then
				return true, "👑 Season Pass Premium sudah aktif!", profile
			end
			local passId = BounceConfig.MONETIZATION.SeasonPremiumPassId
			if passId > 0 then
				MarketplaceService:PromptGamePassPurchase(player, passId)
				return false, "Membuka pembelian Season Pass Premium...", profile
			elseif RunService:IsStudio() then
				profile.HasSeasonPremium = true
				return true, "👑 [Studio Test] SEASON PASS PREMIUM AKTIF!", profile
			end
			return false, "Set SeasonPremiumPassId di BounceConfig!", profile
		end

		if action == "ClaimSeasonTier" and typeof(argA) == "number" and typeof(argB) == "string" then
			local lv = math.floor(argA)
			local track = argB -- "Free" or "Premium"
			local tier = BounceConfig.SEASON_PASS_TIERS[lv]
			if not tier then
				return false, "Level Season tidak valid.", profile
			end
			if profile.SeasonXP < tier.RequiredXP then
				return false, "XP Season belum cukup untuk Level " .. tostring(lv) .. "!", profile
			end
			local key = tostring(lv)
			if track == "Premium" then
				if not profile.HasSeasonPremium then
					return false, "Buka Season Pass Premium (R$ 299) dulu!", profile
				end
				if profile.ClaimedSeasonPrem[key] then
					return false, "Hadiah Premium Lv." .. key .. " sudah diklaim!", profile
				end
				profile.ClaimedSeasonPrem[key] = true
				local rMsg, hPet, hDup, hEgg, hEv = grantSeasonItem(player, profile, tier.Premium)
				updateLeaderstats(player, profile)
				return true, "👑 Lv." .. key .. " Premium: " .. rMsg, {
					Profile = profile,
					HatchedPetId = hPet,
					IsDup = hDup,
					HatchedEggId = hEgg,
					EvolveLvl = hEv,
				}
			else
				if profile.ClaimedSeasonFree[key] then
					return false, "Hadiah Gratis Lv." .. key .. " sudah diklaim!", profile
				end
				profile.ClaimedSeasonFree[key] = true
				local rMsg, hPet, hDup, hEgg, hEv = grantSeasonItem(player, profile, tier.Free)
				updateLeaderstats(player, profile)
				return true, "🎫 Lv." .. key .. ": " .. rMsg, {
					Profile = profile,
					HatchedPetId = hPet,
					IsDup = hDup,
					HatchedEggId = hEgg,
					EvolveLvl = hEv,
				}
			end
		end

		-- 5) Player-to-Player Pet Trading!
		if action == "SendTrade" and typeof(argA) == "number" then
			local target = Players:GetPlayerByUserId(argA)
			if not target or target == player then
				return false, "Pemain tidak ditemukan di server ini."
			end
			if activeTradeByPlayer[player] or activeTradeByPlayer[target] then
				return false, "Salah satu pemain sedang dalam sesi trade lain."
			end
			pendingTradeInvite[target] = player
			if retentionEventRemote then
				retentionEventRemote:FireClient(target, "TradeInvite", {
					FromUserId = player.UserId,
					FromName = player.DisplayName,
				})
			end
			return true, "🤝 Permintaan Trade dikirim ke " .. target.DisplayName .. "!"
		end

		if action == "RespondTrade" and typeof(argA) == "boolean" then
			local sender = pendingTradeInvite[player]
			pendingTradeInvite[player] = nil
			if not sender or not sender.Parent then
				return false, "Permintaan trade sudah kadaluarsa."
			end
			if not argA then
				if retentionEventRemote then
					retentionEventRemote:FireClient(sender, "TradeUpdate", { Active = false }, player.DisplayName .. " menolak trade.")
				end
				return true, "Trade ditolak."
			end
			local sess: TradeSession = {
				PlayerA = sender,
				PlayerB = player,
				OffersA = {},
				OffersB = {},
				ReadyA = false,
				ReadyB = false,
			}
			activeTradeByPlayer[sender] = sess
			activeTradeByPlayer[player] = sess
			pushTradeState(sess, "🤝 Trade dimulai! Pilih pet lalu klik SIAP TRADE.")
			return true, "Trade dimulai!"
		end

		if action == "ToggleTradePet" and typeof(argA) == "string" then
			local sess = activeTradeByPlayer[player]
			if not sess then
				return false, "Tidak sedang trade."
			end
			local owned = false
			for _, inst in ipairs(profile.PetInventory) do
				if inst.Uid == argA then
					owned = true
					break
				end
			end
			if not owned then
				return false, "Pet tidak ditemukan."
			end
			local myMap = if player == sess.PlayerA then sess.OffersA else sess.OffersB
			myMap[argA] = if myMap[argA] then nil else true
			-- Any offer change resets both ready checks for scam safety!
			sess.ReadyA = false
			sess.ReadyB = false
			pushTradeState(sess)
			return true, "OK"
		end

		if action == "ConfirmTrade" then
			local sess = activeTradeByPlayer[player]
			if not sess then
				return false, "Tidak sedang trade."
			end
			if player == sess.PlayerA then
				sess.ReadyA = not sess.ReadyA
			else
				sess.ReadyB = not sess.ReadyB
			end
			if sess.ReadyA and sess.ReadyB then
				-- Atomic swap!
				local pA = playerProfiles[sess.PlayerA]
				local pB = playerProfiles[sess.PlayerB]
				if pA and pB then
					local moveToB: { PetInstance } = {}
					local keepA: { PetInstance } = {}
					for _, inst in ipairs(pA.PetInventory) do
						if sess.OffersA[inst.Uid] then
							table.insert(moveToB, inst)
						else
							table.insert(keepA, inst)
						end
					end
					local moveToA: { PetInstance } = {}
					local keepB: { PetInstance } = {}
					for _, inst in ipairs(pB.PetInventory) do
						if sess.OffersB[inst.Uid] then
							table.insert(moveToA, inst)
						else
							table.insert(keepB, inst)
						end
					end
					for _, inst in ipairs(moveToA) do
						table.insert(keepA, inst)
						pA.DiscoveredPets[inst.PetId] = true
					end
					for _, inst in ipairs(moveToB) do
						table.insert(keepB, inst)
						pB.DiscoveredPets[inst.PetId] = true
					end
					pA.PetInventory = keepA
					pB.PetInventory = keepB
					-- Clean equipped UIDs that were traded away
					local eqA: { string } = {}
					for _, u in ipairs(pA.EquippedPetUids) do
						if not sess.OffersA[u] then
							table.insert(eqA, u)
						end
					end
					pA.EquippedPetUids = eqA
					local eqB: { string } = {}
					for _, u in ipairs(pB.EquippedPetUids) do
						if not sess.OffersB[u] then
							table.insert(eqB, u)
						end
					end
					pB.EquippedPetUids = eqB
					updateLeaderstats(sess.PlayerA, pA)
					updateLeaderstats(sess.PlayerB, pB)
					activeTradeByPlayer[sess.PlayerA] = nil
					activeTradeByPlayer[sess.PlayerB] = nil
					if retentionEventRemote then
						retentionEventRemote:FireClient(sess.PlayerA, "TradeComplete", pA, "🤝 TRADE BERHASIL!")
						retentionEventRemote:FireClient(sess.PlayerB, "TradeComplete", pB, "🤝 TRADE BERHASIL!")
					end
					return true, "🤝 Trade berhasil!"
				end
			end
			pushTradeState(sess)
			return true, "Menunggu konfirmasi partner..."
		end

		if action == "CancelTrade" then
			cancelTradeFor(player, "Trade dibatalkan.")
			return true, "Trade dibatalkan."
		end

		-- 6) ✨ Buy or Equip Foot Trail!
		if action == "BuyOrEquipTrail" and typeof(argA) == "string" then
			local tDef = BounceConfig.GetTrailTier(argA)
			if tDef.Id ~= argA then
				return false, "Trail tidak ditemukan.", profile
			end
			if profile.OwnedTrails[argA] then
				profile.EquippedTrail = argA
				return true, string.format("✨ %s dipasang!", tDef.Name), profile
			end
			if profile.Coins < tDef.Cost then
				return false, string.format("Koin kurang! Butuh %d Coins.", tDef.Cost), profile
			end
			profile.Coins -= tDef.Cost
			profile.OwnedTrails[argA] = true
			profile.EquippedTrail = argA
			updateLeaderstats(player, profile)
			return true, string.format("✨ Berhasil beli & pakai %s!", tDef.Name), profile
		end

		-- 7) 🔮 Enchant Pet (Endgame Coin Sink — 1.500 Coins per roll!)
		if action == "EnchantPet" and typeof(argA) == "string" then
			local targetInst: PetInstance? = nil
			for _, inst in ipairs(profile.PetInventory) do
				if inst.Uid == argA then
					targetInst = inst
					break
				end
			end
			if not targetInst then
				return false, "Pet tidak ditemukan di tas!", profile
			end
			local cost = BounceConfig.PET_ENCHANT_COST
			if profile.Coins < cost then
				return false, string.format("Koin kurang! Butuh %d Coins untuk Enchant.", cost), profile
			end
			profile.Coins -= cost
			local totalW = 0
			for _, e in ipairs(BounceConfig.PET_ENCHANTS) do
				totalW += e.Weight
			end
			local r = wheelRng:NextNumber(0, totalW)
			local acc = 0
			local rolled = BounceConfig.PET_ENCHANTS[1]
			for _, e in ipairs(BounceConfig.PET_ENCHANTS) do
				acc += e.Weight
				if r <= acc then
					rolled = e
					break
				end
			end
			targetInst.Enchant = rolled.Id
			updateLeaderstats(player, profile)
			local pDef = BounceConfig.GetPetDef(targetInst.PetId)
			local pNm = if pDef then pDef.Name else "Pet"
			if rolled.Id == "GodlyIII" then
				broadcastGlobalFlex(
					player.DisplayName,
					string.format("👑 %s DAPAT ENCHANT GODLY DI PET %s!!", player.DisplayName, pNm),
					rolled.Color
				)
			end
			return true, string.format("🔮 %s dapat Enchant: %s %s!", pNm, rolled.Icon, rolled.Name), {
				Profile = profile,
				Enchant = rolled,
			}
		end

		-- 8) 📍 Complete Onboarding Tutorial (+500 Coins!)
		if action == "CompleteTutorial" then
			if profile.TutorialCompleted then
				return true, "Tutorial sudah selesai.", profile
			end
			profile.TutorialCompleted = true
			profile.Coins += 500
			updateLeaderstats(player, profile)
			return true, "📍 TUTORIAL SELESAI! Hadiah +500 Coins!", profile
		end

		-- 9) 👾 Sky Boss Piñata Smashed in Flight!
		if action == "SkyBossDefeated" and typeof(argA) == "number" then
			local alt = math.clamp(math.floor(argA), 100, 50000)
			local coinReward = math.floor(350 + alt * 0.35) * (if profile.HasDoubleCoins then 2 else 1)
			profile.Coins += coinReward
			profile.SeasonXP += 120
			local now = os.time()
			local baseEnd = if profile.LuckPotionEndsAt > now then profile.LuckPotionEndsAt else now
			profile.LuckPotionMult = math.max(if profile.LuckPotionEndsAt > now then profile.LuckPotionMult else 1.0, 2.0)
			profile.LuckPotionEndsAt = baseEnd + 120 -- +2 min free Luck x2!
			updateLeaderstats(player, profile)
			return true, string.format("👾 SKY BOSS PECAH! +%d Coins & +2m Luck x2!", coinReward), profile
		end

		return false, "Aksi tidak dikenal."
	end

	-- =========================================================================
	-- 🔮 3D TRAVELING MERCHANT BOOTH SPAWNER & 🏁 60s BOING TOURNAMENT ENGINE!
	-- =========================================================================
	local function despawnMerchantBooth(): ()
		local lw = Workspace:FindFirstChild("LobbyWorld")
		local old = if lw then lw:FindFirstChild("TravelingMerchantStand") else nil
		if old then
			old:Destroy()
		end
	end

	local function spawnMerchantBooth(): ()
		despawnMerchantBooth()
		local lw = Workspace:FindFirstChild("LobbyWorld")
		if not lw then return end

		local mFolder = Instance.new("Folder")
		mFolder.Name = "TravelingMerchantStand"
		mFolder.Parent = lw

		-- Clean open spot in Lobby Plaza (zero booth, zero bench clipping — just the Mysterious NPC!)
		local lobbyCenter = Vector3.new(BounceConfig.BED_CENTER.X + 700, 0, BounceConfig.BED_CENTER.Z + 700)
		local mPos = Vector3.new(lobbyCenter.X - 12, -0.75, lobbyCenter.Z + 22)
		local mCF = CFrame.lookAt(mPos, Vector3.new(lobbyCenter.X, -0.75, lobbyCenter.Z))

		-- Sleek thin glowing arcane rune disc flat on the cobblestones beneath his feet!
		local runeDisc = Instance.new("Part")
		runeDisc.Name = "MerchantRuneCircle"
		runeDisc.Shape = Enum.PartType.Cylinder
		runeDisc.Size = Vector3.new(0.14, 6.2, 6.2)
		runeDisc.CFrame = mCF * CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.rad(90))
		runeDisc.Color = Color3.fromRGB(178, 72, 255)
		runeDisc.Material = Enum.Material.Neon
		runeDisc.Transparency = 0.45
		runeDisc.Anchored = true
		runeDisc.CanCollide = false
		runeDisc.Parent = mFolder

		-- Spawn REAL R15 Roblox Humanoid NPC Avatar (like our Shopkeepers & Coach Boing!)
		local anchorPart: BasePart? = nil
		local headPart: BasePart? = nil
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = Color3.fromRGB(238, 198, 168)
		desc.TorsoColor = Color3.fromRGB(48, 22, 92)
		desc.LeftArmColor = Color3.fromRGB(62, 30, 118)
		desc.RightArmColor = Color3.fromRGB(62, 30, 118)
		desc.LeftLegColor = Color3.fromRGB(28, 20, 52)
		desc.RightLegColor = Color3.fromRGB(28, 20, 52)

		local okRig, rig = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if okRig and rig and rig:IsA("Model") then
			rig.Name = "TravelingMerchantNPC"
			local hum = rig:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				hum.PlatformStand = true
			end
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CanCollide = false
					d.Massless = true
				end
			end
			local hrp = rig:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				hrp.Anchored = true
				anchorPart = hrp
			end
			rig:PivotTo(mCF * CFrame.new(0, 2.9, 0))
			rig.Parent = mFolder

			local hd = rig:FindFirstChild("Head")
			if hd and hd:IsA("BasePart") then
				headPart = hd
				-- Pointed Mysterious Wizard Brim & Cone Hat welded cleanly to Head!
				local brim = Instance.new("Part")
				brim.Name = "WizardBrim"
				brim.Shape = Enum.PartType.Cylinder
				brim.Size = Vector3.new(0.22, 2.8, 2.8)
				brim.CFrame = hd.CFrame * CFrame.new(0, 0.72, 0) * CFrame.Angles(0, 0, math.rad(90))
				brim.Color = Color3.fromRGB(48, 20, 96)
				brim.Material = Enum.Material.SmoothPlastic
				brim.CanCollide = false
				brim.Massless = true
				brim.Parent = rig
				local w1 = Instance.new("WeldConstraint")
				w1.Part0 = hd
				w1.Part1 = brim
				w1.Parent = brim

				local hatBand = Instance.new("Part")
				hatBand.Name = "WizardBand"
				hatBand.Shape = Enum.PartType.Cylinder
				hatBand.Size = Vector3.new(0.28, 1.55, 1.55)
				hatBand.CFrame = hd.CFrame * CFrame.new(0, 0.94, 0) * CFrame.Angles(0, 0, math.rad(90))
				hatBand.Color = Color3.fromRGB(255, 206, 52)
				hatBand.Material = Enum.Material.Neon
				hatBand.CanCollide = false
				hatBand.Massless = true
				hatBand.Parent = rig
				local w2 = Instance.new("WeldConstraint")
				w2.Part0 = hd
				w2.Part1 = hatBand
				w2.Parent = hatBand

				local cone = Instance.new("Part")
				cone.Name = "WizardTip"
				cone.Size = Vector3.new(1.1, 1.45, 1.1)
				cone.CFrame = hd.CFrame * CFrame.new(0, 1.65, 0.12) * CFrame.Angles(math.rad(-14), 0, 0)
				cone.Color = Color3.fromRGB(58, 24, 114)
				cone.Material = Enum.Material.SmoothPlastic
				cone.CanCollide = false
				cone.Massless = true
				cone.Parent = rig
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.FileMesh
				mesh.MeshId = "rbxassetid://1033714"
				mesh.Scale = Vector3.new(0.85, 1.7, 0.85)
				mesh.Parent = cone
				local w3 = Instance.new("WeldConstraint")
				w3.Part0 = hd
				w3.Part1 = cone
				w3.Parent = cone
			end

			-- Glowing Merchant Treasure Backpack welded to UpperTorso!
			local uTorso = rig:FindFirstChild("UpperTorso")
			if uTorso and uTorso:IsA("BasePart") then
				local pack = Instance.new("Part")
				pack.Name = "MerchantTreasurePack"
				pack.Size = Vector3.new(1.7, 2.0, 1.1)
				pack.CFrame = uTorso.CFrame * CFrame.new(0, 0.15, 0.95)
				pack.Color = Color3.fromRGB(142, 78, 36)
				pack.Material = Enum.Material.WoodPlanks
				pack.CanCollide = false
				pack.Massless = true
				pack.Parent = rig
				local wp = Instance.new("WeldConstraint")
				wp.Part0 = uTorso
				wp.Part1 = pack
				wp.Parent = pack

				local orb = Instance.new("Part")
				orb.Name = "MerchantLanternOrb"
				orb.Shape = Enum.PartType.Ball
				orb.Size = Vector3.new(0.75, 0.75, 0.75)
				orb.CFrame = uTorso.CFrame * CFrame.new(0, 1.45, 0.95)
				orb.Color = Color3.fromRGB(255, 224, 82)
				orb.Material = Enum.Material.Neon
				orb.CanCollide = false
				orb.Massless = true
				orb.Parent = rig
				local wo = Instance.new("WeldConstraint")
				wo.Part0 = uTorso
				wo.Part1 = orb
				wo.Parent = orb
			end

			-- Inviting waving hand animation!
			local rArm = rig:FindFirstChild("RightUpperArm")
			local rSh = if rArm then rArm:FindFirstChild("RightShoulder") else nil
			if rSh and rSh:IsA("Motor6D") then
				local baseC0 = rSh.C0
				task.spawn(function()
					local ph = 0
					while rig.Parent do
						ph += 0.08
						rSh.C0 = baseC0 * CFrame.Angles(math.rad(-22), 0, math.rad(122 + math.sin(ph * 2.4) * 18))
						task.wait(0.035)
					end
				end)
			end
		end

		if not anchorPart then
			anchorPart = runeDisc
		end
		if not headPart then
			headPart = anchorPart
		end

		local spk = Instance.new("Sparkles")
		spk.SparkleColor = Color3.fromRGB(255, 212, 62)
		spk.Parent = anchorPart

		local pr = Instance.new("ProximityPrompt")
		pr.Name = "MerchantPrompt"
		pr.ActionText = "Buka Toko Diskon Langka!"
		pr.ObjectText = "🔮 PEDAGANG MISTERIUS (STOK TERBATAS!)"
		pr.HoldDuration = 0
		pr.MaxActivationDistance = 15
		pr.RequiresLineOfSight = false
		pr.Parent = anchorPart

		local mBB = Instance.new("BillboardGui")
		mBB.Size = UDim2.new(7.0, 0, 2.0, 0)
		mBB.StudsOffset = Vector3.new(0, 3.3, 0)
		mBB.MaxDistance = 34
		mBB.AlwaysOnTop = false
		mBB.LightInfluence = 0
		mBB.Parent = headPart
		local mLbl = Instance.new("TextLabel")
		mLbl.Size = UDim2.fromScale(1, 1)
		mLbl.BackgroundColor3 = Color3.fromRGB(36, 16, 72)
		mLbl.Font = Enum.Font.GothamBlack
		mLbl.Text = "🔮 PEDAGANG MISTERIUS!\n💎 ITEM LANGKA PAKAI KOIN!"
		mLbl.TextColor3 = Color3.fromRGB(255, 228, 92)
		mLbl.TextScaled = true
		mLbl.Parent = mBB
		local mCor = Instance.new("UICorner")
		mCor.CornerRadius = UDim.new(0.24, 0)
		mCor.Parent = mLbl
		local mStr = Instance.new("UIStroke")
		mStr.Color = Color3.fromRGB(255, 92, 215)
		mStr.Thickness = 2.4
		mStr.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		mStr.Parent = mLbl
	end

	local function activateMerchantVisit(): ()
		local pool = table.clone(BounceConfig.MERCHANT_OFFERS)
		merchantOfferIds = {}
		for _ = 1, math.min(3, #pool) do
			local pickIdx = math.random(1, #pool)
			table.insert(merchantOfferIds, pool[pickIdx].Id)
			table.remove(pool, pickIdx)
		end
		table.clear(merchantBoughtByPlayer)
		merchantActive = true
		merchantEndsAt = os.time() + BounceConfig.MERCHANT_DURATION_SEC
		merchantNextAt = merchantEndsAt + BounceConfig.MERCHANT_INTERVAL_SEC
		spawnMerchantBooth()
		broadcastGlobalFlex("Server", "🔮 PEDAGANG MISTERIUS MUNCUL DI LOBBY! Item Langka Pakai Koin (2,5 Menit)!!", Color3.fromRGB(185, 86, 255))
		if retentionEventRemote then
			retentionEventRemote:FireAllClients("MerchantUpdate", {
				Active = true,
				EndsAt = merchantEndsAt,
				NextAt = merchantNextAt,
				OfferIds = merchantOfferIds,
				Bought = {},
			})
		end
	end
	triggerMerchantNowFn = activateMerchantVisit

	local function buildTournamentTop(): { { Name: string, Height: number, Player: Player } }
		local rows: { { Name: string, Height: number, Player: Player } } = {}
		for plr, sc in pairs(tournamentScores) do
			if plr.Parent and sc > 0 then
				table.insert(rows, { Name = plr.DisplayName, Height = sc, Player = plr })
			end
		end
		table.sort(rows, function(a, b) return a.Height > b.Height end)
		return rows
	end

	local function serializeTop(rows: { { Name: string, Height: number, Player: Player } }): { { Name: string, Height: number } }
		local out: { { Name: string, Height: number } } = {}
		for i = 1, math.min(3, #rows) do
			table.insert(out, { Name = rows[i].Name, Height = rows[i].Height })
		end
		return out
	end

	local function startTournamentNow(): ()
		table.clear(tournamentScores)
		tournamentActive = true
		tournamentEndsAt = os.time() + BounceConfig.TOURNAMENT_DURATION_SEC
		tournamentNextAt = tournamentEndsAt + BounceConfig.TOURNAMENT_INTERVAL_SEC
		broadcastGlobalFlex("Server", "🏁 BOING TOURNAMENT 60 DETIK DIMULAI!! Loncat setinggi mungkin buat Juara #1!", Color3.fromRGB(255, 198, 48))
		if retentionEventRemote then
			retentionEventRemote:FireAllClients("TournamentUpdate", {
				Active = true,
				EndsAt = tournamentEndsAt,
				NextAt = tournamentNextAt,
				Top = {},
			})
		end
	end
	triggerTournamentNowFn = startTournamentNow

	-- Scheduler for both Traveling Merchant & 60s BOING TOURNAMENT!
	task.spawn(function()
		while true do
			task.wait(2)
			local now = os.time()

			-- Merchant lifecycle
			if merchantActive and now >= merchantEndsAt then
				merchantActive = false
				despawnMerchantBooth()
				if retentionEventRemote then
					retentionEventRemote:FireAllClients("MerchantUpdate", { Active = false, EndsAt = 0, NextAt = merchantNextAt, OfferIds = {}, Bought = {} })
				end
			elseif not merchantActive and now >= merchantNextAt then
				activateMerchantVisit()
			end

			-- Tournament lifecycle
			if tournamentActive then
				local rows = buildTournamentTop()
				if now >= tournamentEndsAt then
					tournamentActive = false
					for rank = 1, math.min(3, #rows) do
						local w = rows[rank]
						local prize = BounceConfig.TOURNAMENT_PRIZES[rank]
						local prof = playerProfiles[w.Player]
						if prize and prof then
							prof.Coins += prize.Coins
							prof.WheelSpins += prize.WheelSpins
							updateLeaderstats(w.Player, prof)
							if retentionEventRemote then
								retentionEventRemote:FireClient(w.Player, "TournamentWon", {
									Rank = rank,
									Label = prize.Label,
									Height = w.Height,
									Profile = prof,
								})
							end
						end
					end
					if #rows > 0 then
						broadcastGlobalFlex(
							rows[1].Name,
							string.format("🏆 JUARA #1 TURNAMEN BOING: %s (%dm)!!", rows[1].Name, rows[1].Height),
							Color3.fromRGB(255, 212, 54)
						)
					end
					if retentionEventRemote then
						retentionEventRemote:FireAllClients("TournamentUpdate", { Active = false, EndsAt = 0, NextAt = tournamentNextAt, Top = {} })
					end
				elseif retentionEventRemote then
					retentionEventRemote:FireAllClients("TournamentUpdate", {
						Active = true,
						EndsAt = tournamentEndsAt,
						NextAt = tournamentNextAt,
						Top = serializeTop(rows),
					})
				end
			elseif now >= tournamentNextAt then
				startTournamentNow()
			end
		end
	end)
end

-- Tell clients the whole world (lobby, shops, arenas, remotes) is built so the loading screen can close.
Workspace:SetAttribute("BoingMapReady", true)
