--!strict

export type AltitudeZone = {
	MinMeters: number,
	Name: string,
	AccentColor: Color3,
}

export type BedTier = {
	Id: string,
	Name: string,
	Cost: number,
	BasePower: number,
	PerfectWindowBonus: number,
	CoinMultiplier: number,
	Description: string,
	MattressColor: Color3,
	MattressMaterial: Enum.Material,
	TopTexture: string,
	PadColor: Color3,
	FrameColor: Color3,
	SpecialEffect: "None" | "Lightning" | "GravityPortal",
}

export type ShoeTier = {
	Id: string,
	Name: string,
	Cost: number,
	PowerMult: number,
	PerfectBonus: number,
	Description: string,
	AccentColor: Color3,
}

export type WingTier = {
	Id: string,
	Name: string,
	Cost: number,
	PowerMult: number,
	CoinMult: number,
	Description: string,
	WingColor: Color3,
	WingMaterial: Enum.Material,
	HasWings: boolean,
}

local BounceConfig = {}

-- Unit conversion & Deeper Grinding Curve:
-- Tinggi (m) = 5 * TotalPower(Kasur * Sepatu * Sayap) * (1 + C / 8)^1.65
BounceConfig.STUDS_PER_METER = 3.5
BounceConfig.BASE_HEIGHT_METERS = 5
BounceConfig.MAX_HEIGHT_METERS = 250000
BounceConfig.STARTING_LIVES = 3

-- Parabolic arc timing
BounceConfig.MIN_FLIGHT_DURATION = 1.15
BounceConfig.MAX_FLIGHT_DURATION = 4.25

-- Tighter Skill Timing Windows
BounceConfig.TIMING_WINDOW_SHOW_START = 0.50
BounceConfig.TIMING_ACTIVE_LEAD_SEC = 0.60
BounceConfig.PERFECT_WINDOW_SEC = 0.072
BounceConfig.GOOD_WINDOW_SEC = 0.165
BounceConfig.LATE_GRACE_SEC = 0.17

-- GDD XP & Score: PERFECT = 10 XP, GOOD = 5 XP; Level 1 needs 30 XP (+20 per level)
BounceConfig.XP_PERFECT_BASE = 10
BounceConfig.XP_GOOD_BASE = 5
BounceConfig.SCORE_PERFECT_BASE = 100
BounceConfig.SCORE_GOOD_BASE = 45
BounceConfig.FEVER_PERFECT_STREAK = 10 -- 10 PERFECT beruntun -> Fever Mode (Pelangi + Koin x3)
BounceConfig.REBIRTH_MIN_HEIGHT = 10000 -- Rebirth "Tidur Lagi" terbuka di 10.000m
BounceConfig.ROCKET_FUEL_DRAIN_PER_SEC = 0.90
BounceConfig.ROCKET_BOOST_METERS_FACTOR = 0.30

-- Default BounceBed placement
BounceConfig.BED_CENTER = Vector3.new(0, 0, 0)
BounceConfig.MATTRESS_SIZE = Vector3.new(12, 2.2, 16)
BounceConfig.BED_BASE_HEIGHT = 1.4

-- Mapping Bed Tier ID -> Blender 3D .FBX Model name inside ReplicatedStorage/BedModels
BounceConfig.BED_MODEL_NAMES = {
	KasurKapuk = "Bed_T1_Kapuk",
	Springbed = "Bed_T2_Springbed",
	TrampolinSirkus = "Bed_T3_Sirkus",
	PegasHidrolik = "Bed_T4_Hidrolik",
	KasurAwanPetir = "Bed_T5_AwanPetir",
	PortalGravitasi = "Bed_T6_PortalGravitasi",
} :: { [string]: string }

-- Mapping Shoe & Wing Tier IDs -> unique Blender 3D Model names inside ReplicatedStorage/PropModels
BounceConfig.SHOE_MODEL_NAMES = {
	SandalJepit = "Shoe_T1_SandalJepit",
	SepatuOlahraga = "Shoe_T2_SepatuOlahraga",
	SepatuPer = "Shoe_T3_SepatuPer",
	SepatuRoket = "Shoe_T4_SepatuRoket",
	SepatuKosmik = "Shoe_T5_SepatuKosmik",
} :: { [string]: string }

BounceConfig.WING_MODEL_NAMES = {
	SayapKertas = "Wing_T2_SayapKertas",
	SayapMalaikat = "Wing_T3_SayapMalaikat",
	SayapNaga = "Wing_T4_SayapNaga",
	SayapGalaksi = "Wing_T5_SayapGalaksi",
} :: { [string]: string }

-- Custom 2D Glossy Cartoon UI Assets (loaded directly from Studio content/textures/boing/)
-- Saat publish ke publik, ganti rbxasset://... menjadi rbxassetid://... dari Asset Manager.
BounceConfig.UI_ASSETS = {
	CardFrameGreen = "rbxassetid://97821605317231",
	CardFrameRed = "rbxassetid://139769090912724",
	CardFramePurple = "rbxasset://textures/boing/card_frame_purple.png",

	CardIcons = {
		PerEkstra = "rbxassetid://111940408571060",
		BakarKasur = "rbxassetid://137521642823612",
		TumpukKasur = "rbxasset://textures/boing/icon_shield.png",
		BantalRoket = "rbxasset://textures/boing/icon_rocket_pillow.png",
		OverclockPegas = "rbxassetid://92908667828872",
		HokiBintang = "rbxassetid://105967155790973",
	} :: { [string]: string },

	HudCoin = "rbxasset://textures/boing/hud_coin.png",
	HudXPStar = "rbxassetid://71958064448356",
	HudTrophy = "rbxasset://textures/boing/hud_trophy.png",

	ShopBedIcons = {
		KasurKapuk = "rbxassetid://129484133135447",
		Springbed = "rbxassetid://86523898591784",
		TrampolinSirkus = "rbxassetid://76565819668391",
		PegasHidrolik = "rbxassetid://70743922201598",
		KasurAwanPetir = "rbxassetid://83009682541127",
		PortalGravitasi = "rbxassetid://110575370426219",
	} :: { [string]: string },

	ShopShoeIcons = {
		SandalJepit = "rbxassetid://84052359801554",
		SepatuOlahraga = "rbxassetid://88777893677515",
		SepatuPer = "rbxassetid://97962823225236",
		SepatuRoket = "rbxassetid://78023086797653",
		SepatuKosmik = "rbxassetid://133571227979111",
	} :: { [string]: string },

	ShopWingIcons = {
		TanpaSayap = "rbxassetid://117621401450764",
		SayapKertas = "rbxassetid://77100044636723",
		SayapMalaikat = "rbxassetid://91219038886599",
		SayapNaga = "rbxassetid://114778188676866",
		SayapGalaksi = "rbxassetid://121641180875745",
	} :: { [string]: string },

	EndingIcons = {
		MagerTidurLagi = "rbxassetid://121007214339810",
		AyamPanggang = "rbxasset://textures/boing/ending_gosong.png",
		NabrakJadwalPenerbangan = "rbxassetid://100817597635666",
		TetanggaAlien = "rbxasset://textures/boing/ending_semesta.png",
		TembusAlamSemesta = "rbxasset://textures/boing/ending_semesta.png",
	} :: { [string]: string },

	BtnGreen = "rbxasset://textures/boing/btn_green.png",
	BtnBlue = "rbxasset://textures/boing/btn_blue.png",
	BtnGold = "rbxassetid://95493346352948",
	BtnRed = "rbxasset://textures/boing/btn_red.png",
}

-- Verified built-in Roblox Studio 0.751 sounds (zero load errors!)
BounceConfig.SOUNDS = {
	Bounce = "rbxasset://sounds/action_jump.mp3",
	PerfectChime = "rbxasset://sounds/volume_slider.ogg",
	MissThud = "rbxasset://sounds/action_jump_land.mp3",
	CoinPickup = "rbxasset://sounds/volume_slider.ogg",
	Milestone = "rbxasset://sounds/impact_explosion_03.mp3",
	ShieldBreak = "rbxasset://sounds/impact_water.mp3",
	LevelUp = "rbxasset://sounds/action_get_up.mp3",
	GameOver = "rbxasset://sounds/oof.ogg",
}

-- GDD Altitude Zones
BounceConfig.ZONES = {
	{ MinMeters = 0, Name = "ZONA LANGIT CERAH", AccentColor = Color3.fromRGB(105, 215, 255) },
	{ MinMeters = 500, Name = "ZONA AWAN & PESAWAT", AccentColor = Color3.fromRGB(215, 240, 255) },
	{ MinMeters = 2500, Name = "ZONA STRATOSFER", AccentColor = Color3.fromRGB(115, 160, 255) },
	{ MinMeters = 10000, Name = "ZONA LUAR ANGKASA", AccentColor = Color3.fromRGB(190, 130, 255) },
	{ MinMeters = 50000, Name = "ZONA GALAKSI", AccentColor = Color3.fromRGB(255, 215, 85) },
} :: { AltitudeZone }

BounceConfig.MILESTONES = {
	100,
	500,
	1000,
	2500,
	5000,
	10000,
	50000,
}

BounceConfig.MILESTONE_TITLES = {
	[100] = "ATAP JEBOL! LANGIT CERAH - 100m!",
	[500] = "MEMASUKI ZONA AWAN & PESAWAT - 500m!",
	[1000] = "MENEMBUS AWAN - 1.000m!",
	[2500] = "MEMASUKI STRATOSFER - 2.500m!",
	[5000] = "STRATOSFER ATAS - 5.000m!",
	[10000] = "MEMASUKI LUAR ANGKASA - 10.000m!",
	[50000] = "TRUE ENDING: TEMBUS ALAM SEMESTA!",
} :: { [number]: string }

-- GDD 6 Permanent Bed Tiers (Styled with Exact Moodboard Palette!)
BounceConfig.BED_TIERS = {
	{
		Id = "KasurKapuk",
		Name = "Kasur Kapuk",
		Cost = 0,
		BasePower = 1.0,
		PerfectWindowBonus = 0,
		CoinMultiplier = 1.0,
		Description = "Gratis (Starter) • Kekuatan x1,0",
		MattressColor = Color3.fromRGB(255, 245, 228), -- #FFF5E4 Warm Cream
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxasset://textures/boing/mattress_kapuk.png",
		PadColor = Color3.fromRGB(77, 166, 255), -- #4DA6FF Sky Blue
		FrameColor = Color3.fromRGB(168, 112, 68),
		SpecialEffect = "None",
	},
	{
		Id = "Springbed",
		Name = "Springbed Emas",
		Cost = 320,
		BasePower = 1.55,
		PerfectWindowBonus = 0.03,
		CoinMultiplier = 1.1,
		Description = "Kasur quilting krem + pegas emas • Power x1,55 • Koin +10%",
		MattressColor = Color3.fromRGB(255, 245, 228), -- #FFF5E4 Warm Cream
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxassetid://124538884524329",
		PadColor = Color3.fromRGB(255, 184, 48), -- #FFB830 Warm Gold
		FrameColor = Color3.fromRGB(255, 184, 48),
		SpecialEffect = "None",
	},
	{
		Id = "TrampolinSirkus",
		Name = "Trampolin Sirkus",
		Cost = 2000,
		BasePower = 2.3,
		PerfectWindowBonus = 0.30,
		CoinMultiplier = 1.25,
		Description = "Merah-kuning bintang • Power x2,3 • PERFECT +30% • Koin +25%",
		MattressColor = Color3.fromRGB(255, 87, 87), -- #FF5757 Coral Red
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxassetid://76562127748150",
		PadColor = Color3.fromRGB(255, 184, 48), -- #FFB830 Warm Gold
		FrameColor = Color3.fromRGB(255, 184, 48),
		SpecialEffect = "None",
	},
	{
		Id = "PegasHidrolik",
		Name = "Pegas Hidrolik",
		Cost = 9000,
		BasePower = 3.6,
		PerfectWindowBonus = 0.08,
		CoinMultiplier = 1.5,
		Description = "Baja industri kuning-hitam • Power x3,6 • Koin x1,5",
		MattressColor = Color3.fromRGB(108, 120, 138),
		MattressMaterial = Enum.Material.Metal,
		TopTexture = "rbxasset://textures/boing/mattress_hidrolik.png",
		PadColor = Color3.fromRGB(255, 184, 48), -- #FFB830 Warm Gold
		FrameColor = Color3.fromRGB(48, 52, 64),
		SpecialEffect = "None",
	},
	{
		Id = "KasurAwanPetir",
		Name = "Kasur Awan Petir",
		Cost = 50000,
		BasePower = 5.5,
		PerfectWindowBonus = 0.10,
		CoinMultiplier = 2.0,
		Description = "Awan empuk + pegas petir • Kekuatan x5,5 • Koin x2!",
		MattressColor = Color3.fromRGB(238, 248, 255),
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxassetid://119338489284839",
		PadColor = Color3.fromRGB(77, 166, 255), -- #4DA6FF Sky Blue Neon
		FrameColor = Color3.fromRGB(77, 166, 255),
		SpecialEffect = "Lightning",
	},
	{
		Id = "PortalGravitasi",
		Name = "Portal Gravitasi",
		Cost = 250000,
		BasePower = 10.0,
		PerfectWindowBonus = 0.20,
		CoinMultiplier = 2.5,
		Description = "Pusaran galaksi ungu neon • Kekuatan x10!",
		MattressColor = Color3.fromRGB(124, 77, 255), -- #7C4DFF Cosmic Purple
		MattressMaterial = Enum.Material.Neon,
		TopTexture = "rbxassetid://126856971702476",
		PadColor = Color3.fromRGB(210, 145, 255),
		FrameColor = Color3.fromRGB(42, 24, 78),
		SpecialEffect = "GravityPortal",
	},
} :: { BedTier }

-- 5 Permanent Shoe Tiers (Sepatu: Power & Kontrol Timing)
BounceConfig.SHOE_TIERS = {
	{
		Id = "SandalJepit",
		Name = "Sandal Jepit",
		Cost = 0,
		PowerMult = 1.0,
		PerfectBonus = 0,
		Description = "Starter • Power x1,0",
		AccentColor = Color3.fromRGB(160, 195, 225),
	},
	{
		Id = "SepatuOlahraga",
		Name = "Sepatu Olahraga",
		Cost = 200,
		PowerMult = 1.35,
		PerfectBonus = 0.06,
		Description = "Power x1,35 • Zona PERFECT +6%",
		AccentColor = Color3.fromRGB(77, 166, 255),
	},
	{
		Id = "SepatuPer",
		Name = "Sepatu Per",
		Cost = 1600,
		PowerMult = 1.85,
		PerfectBonus = 0.12,
		Description = "Power x1,85 • Zona PERFECT +12%",
		AccentColor = Color3.fromRGB(255, 184, 48),
	},
	{
		Id = "SepatuRoket",
		Name = "Sepatu Roket",
		Cost = 12000,
		PowerMult = 2.8,
		PerfectBonus = 0.16,
		Description = "Power x2,8 • Zona PERFECT +16%",
		AccentColor = Color3.fromRGB(255, 87, 87),
	},
	{
		Id = "SepatuKosmik",
		Name = "Sepatu Kosmik",
		Cost = 80000,
		PowerMult = 4.5,
		PerfectBonus = 0.22,
		Description = "Power x4,5 • Zona PERFECT +22%",
		AccentColor = Color3.fromRGB(124, 77, 255),
	},
} :: { ShoeTier }

-- 5 Permanent Wing Tiers (Sayap: Air Lift Power + Bonus Koin + 3D Wings di punggung!)
BounceConfig.WING_TIERS = {
	{
		Id = "TanpaSayap",
		Name = "Tanpa Sayap",
		Cost = 0,
		PowerMult = 1.0,
		CoinMult = 1.0,
		Description = "Starter • Power x1,0",
		WingColor = Color3.fromRGB(220, 220, 220),
		WingMaterial = Enum.Material.SmoothPlastic,
		HasWings = false,
	},
	{
		Id = "SayapKertas",
		Name = "Sayap Kertas",
		Cost = 450,
		PowerMult = 1.3,
		CoinMult = 1.15,
		Description = "Power x1,3 • Koin +15% • Sayap 3D!",
		WingColor = Color3.fromRGB(255, 245, 228),
		WingMaterial = Enum.Material.SmoothPlastic,
		HasWings = true,
	},
	{
		Id = "SayapMalaikat",
		Name = "Sayap Malaikat",
		Cost = 3200,
		PowerMult = 1.8,
		CoinMult = 1.35,
		Description = "Power x1,8 • Koin +35% • Sayap Putih Emas!",
		WingColor = Color3.fromRGB(255, 252, 240),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
	{
		Id = "SayapNaga",
		Name = "Sayap Naga Api",
		Cost = 25000,
		PowerMult = 2.7,
		CoinMult = 1.75,
		Description = "Power x2,7 • Koin +75% • Sayap Merah Berapi!",
		WingColor = Color3.fromRGB(255, 87, 87),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
	{
		Id = "SayapGalaksi",
		Name = "Sayap Galaksi",
		Cost = 150000,
		PowerMult = 4.2,
		CoinMult = 2.5,
		Description = "Power x4,2 • Koin x2,5 • Sayap Ungu Kosmik!",
		WingColor = Color3.fromRGB(124, 77, 255),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
} :: { WingTier }

-- GDD 5 Core Endings (keep ENDINGS map backwards-compatible + add rich details!)
BounceConfig.ENDINGS = {
	MagerTidurLagi = "Ending: Mager Tidur Lagi!",
	AyamPanggang = "Ending: Ayam Panggang!",
	NabrakJadwalPenerbangan = "Ending: Nabrak Jadwal Penerbangan!",
	TetanggaAlien = "Ending: Tetangga Alien (10.000m)!",
	TembusAlamSemesta = "TRUE ENDING: TEMBUS ALAM SEMESTA!",
} :: { [string]: string }

export type EndingDetail = {
	Title: string,
	Flavor: string,
	Hint: string,
}

BounceConfig.ENDING_DETAILS = {
	MagerTidurLagi = {
		Title = "Ending: Mager Tidur Lagi!",
		Flavor = "Baru mulai loncat udah rebahan lagi... tarik selimut dulu deh.",
		Hint = "Syarat: MISS di lompatan pertama (0m)",
	},
	AyamPanggang = {
		Title = "Ending: Ayam Panggang!",
		Flavor = "Kasur kebakar, karakter gosong! Lain kali bawa Tumpuk Kasur ya!",
		Hint = "Syarat: Gosong karena MISS saat kartu Bakar Kasur aktif",
	},
	NabrakJadwalPenerbangan = {
		Title = "Ending: Nabrak Jadwal Penerbangan!",
		Flavor = "Pilot pesawat bingung ada anak loncat-loncat di jalur udara!",
		Hint = "Syarat: Nyawa habis di ketinggian 500m – 9.999m",
	},
	TetanggaAlien = {
		Title = "Ending: Tetangga Alien (10.000m)!",
		Flavor = "UFO lewat sambil dadah-dadah! Selamat datang di Luar Angkasa!",
		Hint = "Syarat: Mencapai ketinggian 10.000m (Luar Angkasa)",
	},
	TembusAlamSemesta = {
		Title = "TRUE ENDING: TEMBUS ALAM SEMESTA!",
		Flavor = "Kamu berhasil menembus batas Galaksi 50.000m+! Legenda kasur sejati!",
		Hint = "Syarat: Mencapai 50.000m (True Ending Galaksi!)",
	},
} :: { [string]: EndingDetail }

-- Rebirth "Tidur Lagi" Dream Worlds
BounceConfig.DREAM_WORLDS = {
	"Kamar Biasa",
	"Negeri Permen",
	"Bawah Laut",
	"Kerajaan Bantal",
}

function BounceConfig.GetBedTier(bedId: string): BedTier
	for _, tier in ipairs(BounceConfig.BED_TIERS) do
		if tier.Id == bedId then
			return tier
		end
	end
	return BounceConfig.BED_TIERS[1]
end

function BounceConfig.GetShoeTier(shoeId: string): ShoeTier
	for _, tier in ipairs(BounceConfig.SHOE_TIERS) do
		if tier.Id == shoeId then
			return tier
		end
	end
	return BounceConfig.SHOE_TIERS[1]
end

export type DailyMissionDef = {
	Id: string,
	Title: string,
	Target: number,
	RewardCoins: number,
	Icon: string,
}

BounceConfig.DAILY_MISSIONS = {
	{
		Id = "Perfect5",
		Title = "5 PERFECT dalam 1 Run",
		Target = 5,
		RewardCoins = 80,
		Icon = "✨",
	},
	{
		Id = "Reach100m",
		Title = "Jebol Atap & Capai 100m",
		Target = 100,
		RewardCoins = 120,
		Icon = "🏠",
	},
	{
		Id = "Perfect20",
		Title = "20 PERFECT dalam 1 Run",
		Target = 20,
		RewardCoins = 150,
		Icon = "🎯",
	},
	{
		Id = "Perfect75",
		Title = "75 PERFECT dalam 1 Run",
		Target = 75,
		RewardCoins = 450,
		Icon = "⚡",
	},
	{
		Id = "Reach1000m",
		Title = "Capai Ketinggian 1.000m",
		Target = 1000,
		RewardCoins = 150,
		Icon = "🚀",
	},
	{
		Id = "Reach10000m",
		Title = "Tembus Luar Angkasa (10.000m)",
		Target = 10000,
		RewardCoins = 1200,
		Icon = "🛸",
	},
	{
		Id = "Reach50000m",
		Title = "Tembus Galaksi (50.000m)",
		Target = 50000,
		RewardCoins = 5000,
		Icon = "🌌",
	},
	{
		Id = "FireSurvive30s",
		Title = "Selamat 30 Detik dengan Bakar Kasur",
		Target = 30,
		RewardCoins = 250,
		Icon = "🔥",
	},
	{
		Id = "FireSurvive90s",
		Title = "Bertahan 90 Detik dengan Bakar Kasur",
		Target = 90,
		RewardCoins = 1000,
		Icon = "🌋",
	},
	{
		Id = "Combo50",
		Title = "Capai Combo x50 dalam 1 Run",
		Target = 50,
		RewardCoins = 400,
		Icon = "💥",
	},
	{
		Id = "TotalRuns5",
		Title = "Mainkan 5 Run Hari Ini",
		Target = 5,
		RewardCoins = 200,
		Icon = "🏃",
	},
	{
		Id = "SkyCoins500",
		Title = "Kumpulkan 500 Koin Langit (1 Run)",
		Target = 500,
		RewardCoins = 350,
		Icon = "✨",
	},
} :: { DailyMissionDef }

-- Permanent Long-Term Career Quests (Never reset daily — big grind milestones!)
export type CareerQuestDef = {
	Id: string,
	Title: string,
	StatKey: "TotalRuns" | "TotalPerfects" | "JumpSkill" | "BestHeight" | "Rebirths",
	Target: number,
	RewardCoins: number,
	Icon: string,
}

BounceConfig.CAREER_QUESTS = {
	{
		Id = "CareerRuns25",
		Title = "Peloncat Pemula (25 Run Total)",
		StatKey = "TotalRuns",
		Target = 25,
		RewardCoins = 1500,
		Icon = "🏅",
	},
	{
		Id = "CareerRuns100",
		Title = "Veteran Kasur (100 Run Total)",
		StatKey = "TotalRuns",
		Target = 100,
		RewardCoins = 10000,
		Icon = "🎖️",
	},
	{
		Id = "CareerPerfects500",
		Title = "Dewa Timing (500 PERFECT Total)",
		StatKey = "TotalPerfects",
		Target = 500,
		RewardCoins = 3500,
		Icon = "⭐",
	},
	{
		Id = "CareerPerfects2500",
		Title = "Mesin Perfect (2.500 PERFECT Total)",
		StatKey = "TotalPerfects",
		Target = 2500,
		RewardCoins = 25000,
		Icon = "🌟",
	},
	{
		Id = "CareerSkill500",
		Title = "Anak Gym AFK (500 Skill Loncat)",
		StatKey = "JumpSkill",
		Target = 500,
		RewardCoins = 2000,
		Icon = "💪",
	},
	{
		Id = "CareerSkill10000",
		Title = "Legenda Lompat Tali (10.000 Skill)",
		StatKey = "JumpSkill",
		Target = 10000,
		RewardCoins = 35000,
		Icon = "👑",
	},
	{
		Id = "CareerHeight25k",
		Title = "Penjelajah Bulan (Rekor 25.000m)",
		StatKey = "BestHeight",
		Target = 25000,
		RewardCoins = 15000,
		Icon = "🌙",
	},
	{
		Id = "CareerHeight100k",
		Title = "Penguasa Kosmos (Rekor 100.000m)",
		StatKey = "BestHeight",
		Target = 100000,
		RewardCoins = 75000,
		Icon = "🪐",
	},
	{
		Id = "CareerRebirth1",
		Title = "Mimpi Pertama (1x Rebirth)",
		StatKey = "Rebirths",
		Target = 1,
		RewardCoins = 5000,
		Icon = "🌀",
	},
	{
		Id = "CareerRebirth5",
		Title = "Penguasa Dunia Mimpi (5x Rebirth)",
		StatKey = "Rebirths",
		Target = 5,
		RewardCoins = 100000,
		Icon = "💎",
	},
} :: { CareerQuestDef }

BounceConfig.DAILY_LOGIN_REWARDS = {
	100, 200, 350, 500, 750, 1200, 2500,
	3000, 4000, 5500, 7000, 9000, 12000, 15000,
}

-- Robux Monetization IDs (Ganti 0 dengan ID Game Pass / Dev Product asli dari Creator Hub saat publish!)
-- Saat ID = 0 di Roblox Studio, fitur bisa dites gratis langsung untuk QA.
BounceConfig.MONETIZATION = {
	ReviveProductId = 0,       -- Developer Product (25 Robux, max 1x per run, muncul setelah >500m)
	ReviveMinMeters = 500,
	RevivePriceRobux = 25,

	DoubleCoinsPassId = 0,     -- Game Pass (149 Robux, 2x Koin Permanen — tidak ikut reset saat Rebirth!)
	DoubleCoinsPriceRobux = 149,

	VipPassId = 0,             -- Game Pass (249 Robux, VIP Aura Emas + Trail Pelangi + Bonus +15% Skill!)
	VipPriceRobux = 249,
}

export type AfkTrainerTier = {
	Id: string,
	Name: string,
	MinSkill: number,
	SkillPerSec: number,
	AccentColor: Color3,
	PadMaterial: Enum.Material,
}

BounceConfig.AFK_TRAINERS = {
	{
		Id = "Trainer1_Tali",
		Name = "Karpet Lompat Tali",
		MinSkill = 0,
		SkillPerSec = 1,
		AccentColor = Color3.fromRGB(56, 217, 108),
		PadMaterial = Enum.Material.SmoothPlastic,
	},
	{
		Id = "Trainer2_MiniTramp",
		Name = "Trampolin Mini",
		MinSkill = 50,
		SkillPerSec = 4,
		AccentColor = Color3.fromRGB(77, 166, 255),
		PadMaterial = Enum.Material.SmoothPlastic,
	},
	{
		Id = "Trainer3_GymPegas",
		Name = "Pegas Gym Pro",
		MinSkill = 250,
		SkillPerSec = 15,
		AccentColor = Color3.fromRGB(255, 184, 48),
		PadMaterial = Enum.Material.Metal,
	},
	{
		Id = "Trainer4_Gravitasi",
		Name = "Pad Gravitasi Berat",
		MinSkill = 1000,
		SkillPerSec = 60,
		AccentColor = Color3.fromRGB(255, 87, 87),
		PadMaterial = Enum.Material.Neon,
	},
	{
		Id = "Trainer5_Kosmik",
		Name = "Ruang Latihan Kosmik",
		MinSkill = 5000,
		SkillPerSec = 250,
		AccentColor = Color3.fromRGB(165, 85, 255),
		PadMaterial = Enum.Material.Neon,
	},
} :: { AfkTrainerTier }

function BounceConfig.GetAfkTrainer(trainerId: string): AfkTrainerTier?
	for _, tier in ipairs(BounceConfig.AFK_TRAINERS) do
		if tier.Id == trainerId then
			return tier
		end
	end
	return nil
end

-- Bonus multiplier from AFK JumpSkill (makes AFK grinding genuinely rewarding!)
-- 0 Skill -> x1.00 | 100 Skill -> x1.35 | 1,000 Skill -> x1.85 | 10,000 Skill -> x2.55
function BounceConfig.GetSkillMultiplier(jumpSkill: number): number
	local s = math.max(jumpSkill, 0)
	return 1 + math.log10(1 + s / 20) * 0.52
end

-- Permanent Power bonus from Rebirth (+15% Power per Rebirth, stacks with +25% Coins!)
function BounceConfig.GetRebirthPowerMultiplier(rebirths: number): number
	return 1.0 + (math.max(rebirths, 0) * 0.15)
end

-- =============================================================================
-- 🐾 PET COMPANIONS & EGG HATCHING TIERS
-- =============================================================================
export type PetDef = {
	Id: string,
	Name: string,
	Rarity: "COMMON" | "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC",
	EggId: string,
	Weight: number,
	PowerMult: number,
	CoinMult: number,
	Icon: string,
	BodyColor: Color3,
	AccentColor: Color3,
	Style: "Pillow" | "Duck" | "Cat" | "AstroCat" | "Alien" | "Dragon" | "Comet" | "GalaxyKing",
}

export type EggTierDef = {
	Id: string,
	Name: string,
	Cost: number,
	RobuxPrice: number?,
	ProductId: number?,
	ShellColor: Color3,
	SpotColor: Color3,
	AccentColor: Color3,
	Description: string,
}

BounceConfig.PET_EVOLVE_REQUIRED = 3
BounceConfig.PET_MAX_EVOLVE = 2 -- 0 = Normal, 1 = Golden (x1.5), 2 = Rainbow (x2.25)

function BounceConfig.GetPetEvolveMultiplier(evolveLevel: number): number
	if evolveLevel >= 2 then
		return 2.25
	elseif evolveLevel == 1 then
		return 1.50
	end
	return 1.0
end

function BounceConfig.GetPetEvolveLabel(evolveLevel: number): string
	if evolveLevel >= 2 then
		return "🌈 RAINBOW"
	elseif evolveLevel == 1 then
		return "✨ GOLDEN"
	end
	return ""
end

BounceConfig.EGG_TIERS = {
	{
		Id = "Egg_Awan",
		Name = "Telur Awan",
		Cost = 250,
		ShellColor = Color3.fromRGB(255, 248, 232),
		SpotColor = Color3.fromRGB(77, 166, 255),
		AccentColor = Color3.fromRGB(77, 166, 255),
		Description = "Pet pemula lucu! Power hingga x1,85!",
	},
	{
		Id = "Egg_Galaksi",
		Name = "Telur Galaksi",
		Cost = 3500,
		ShellColor = Color3.fromRGB(82, 34, 158),
		SpotColor = Color3.fromRGB(255, 205, 65),
		AccentColor = Color3.fromRGB(195, 105, 255),
		Description = "Pet kosmik langka! Power hingga x5,0!",
	},
	{
		Id = "Egg_Mythic",
		Name = "Telur Mythic",
		Cost = 0,
		RobuxPrice = 99,
		ProductId = 0, -- Ganti dengan DevProduct ID dari Creator Hub saat publish (0 = gratis di Studio QA!)
		ShellColor = Color3.fromRGB(255, 205, 58),
		SpotColor = Color3.fromRGB(0, 240, 255),
		AccentColor = Color3.fromRGB(255, 184, 48),
		Description = "💎 Eksklusif Robux! Dijamin LEGENDARY / MYTHIC (Power hingga x10!)",
	},
} :: { EggTierDef }

BounceConfig.PETS = {
	-- Telur Awan (250 Coins)
	{
		Id = "BantalImut",
		Name = "Bantal Imut",
		Rarity = "COMMON",
		EggId = "Egg_Awan",
		Weight = 45,
		PowerMult = 1.15,
		CoinMult = 1.10,
		Icon = "☁️",
		BodyColor = Color3.fromRGB(255, 245, 228),
		AccentColor = Color3.fromRGB(105, 195, 255),
		Style = "Pillow",
	},
	{
		Id = "BebekKaret",
		Name = "Bebek Karet",
		Rarity = "COMMON",
		EggId = "Egg_Awan",
		Weight = 30,
		PowerMult = 1.25,
		CoinMult = 1.15,
		Icon = "🐥",
		BodyColor = Color3.fromRGB(255, 218, 52),
		AccentColor = Color3.fromRGB(255, 128, 38),
		Style = "Duck",
	},
	{
		Id = "KucingAwan",
		Name = "Kucing Awan",
		Rarity = "RARE",
		EggId = "Egg_Awan",
		Weight = 18,
		PowerMult = 1.45,
		CoinMult = 1.25,
		Icon = "🐱",
		BodyColor = Color3.fromRGB(250, 250, 255),
		AccentColor = Color3.fromRGB(255, 138, 185),
		Style = "Cat",
	},
	{
		Id = "KucingAstronot",
		Name = "Kucing Astronot",
		Rarity = "EPIC",
		EggId = "Egg_Awan",
		Weight = 7,
		PowerMult = 1.85,
		CoinMult = 1.40,
		Icon = "🧑‍🚀",
		BodyColor = Color3.fromRGB(238, 246, 255),
		AccentColor = Color3.fromRGB(68, 232, 255),
		Style = "AstroCat",
	},
	-- Telur Galaksi (3,500 Coins)
	{
		Id = "AlienHijau",
		Name = "Alien Mini",
		Rarity = "RARE",
		EggId = "Egg_Galaksi",
		Weight = 48,
		PowerMult = 2.10,
		CoinMult = 1.45,
		Icon = "👽",
		BodyColor = Color3.fromRGB(82, 238, 120),
		AccentColor = Color3.fromRGB(165, 92, 255),
		Style = "Alien",
	},
	{
		Id = "NagaMini",
		Name = "Naga Api Mini",
		Rarity = "EPIC",
		EggId = "Egg_Galaksi",
		Weight = 32,
		PowerMult = 2.85,
		CoinMult = 1.65,
		Icon = "🐉",
		BodyColor = Color3.fromRGB(255, 82, 74),
		AccentColor = Color3.fromRGB(255, 198, 52),
		Style = "Dragon",
	},
	{
		Id = "BintangKomet",
		Name = "Bintang Komet",
		Rarity = "EPIC",
		EggId = "Egg_Galaksi",
		Weight = 15,
		PowerMult = 3.60,
		CoinMult = 1.90,
		Icon = "☄️",
		BodyColor = Color3.fromRGB(255, 215, 68),
		AccentColor = Color3.fromRGB(95, 230, 255),
		Style = "Comet",
	},
	{
		Id = "RajaGalaksi",
		Name = "Raja Galaksi",
		Rarity = "LEGENDARY",
		EggId = "Egg_Galaksi",
		Weight = 5,
		PowerMult = 5.00,
		CoinMult = 2.50,
		Icon = "👑",
		BodyColor = Color3.fromRGB(132, 62, 255),
		AccentColor = Color3.fromRGB(255, 215, 65),
		Style = "GalaxyKing",
	},
	-- Telur Mythic (99 Robux Exclusive!)
	{
		Id = "NagaKosmik",
		Name = "Naga Kosmik",
		Rarity = "LEGENDARY",
		EggId = "Egg_Mythic",
		Weight = 72,
		PowerMult = 6.50,
		CoinMult = 3.00,
		Icon = "🐲",
		BodyColor = Color3.fromRGB(0, 225, 255),
		AccentColor = Color3.fromRGB(178, 82, 255),
		Style = "Dragon",
	},
	{
		Id = "DewaKasur",
		Name = "Dewa Kasur",
		Rarity = "MYTHIC",
		EggId = "Egg_Mythic",
		Weight = 28,
		PowerMult = 10.00,
		CoinMult = 4.50,
		Icon = "🌟",
		BodyColor = Color3.fromRGB(255, 215, 65),
		AccentColor = Color3.fromRGB(255, 85, 215),
		Style = "GalaxyKing",
	},
} :: { PetDef }

function BounceConfig.GetEggDef(eggId: string): EggTierDef?
	for _, egg in ipairs(BounceConfig.EGG_TIERS) do
		if egg.Id == eggId then
			return egg
		end
	end
	return nil
end

function BounceConfig.GetPetDef(petId: string): PetDef?
	for _, pet in ipairs(BounceConfig.PETS) do
		if pet.Id == petId then
			return pet
		end
	end
	return nil
end

-- Next Altitude Zone helper for HUD progress bar
function BounceConfig.GetNextZoneForMeters(meters: number): AltitudeZone?
	for _, zone in ipairs(BounceConfig.ZONES) do
		if meters < zone.MinMeters then
			return zone
		end
	end
	return nil
end

function BounceConfig.GetWingTier(wingId: string): WingTier
	for _, tier in ipairs(BounceConfig.WING_TIERS) do
		if tier.Id == wingId then
			return tier
		end
	end
	return BounceConfig.WING_TIERS[1]
end

-- Deeper Grinding Height Formula: Tinggi (m) = 5 * TotalPower * (1 + C / 8)^1.65
function BounceConfig.ComputeHeightMeters(effectiveTotalPower: number, comboPoints: number): number
	local factor = 1 + (math.max(comboPoints, 0) / 8)
	local h = 5 * effectiveTotalPower * (factor ^ 1.65)
	return math.clamp(h, 5, BounceConfig.MAX_HEIGHT_METERS)
end

-- Exact GDD XP Curve: 30 XP for Lv1, +20 XP each level (30, 50, 70, 90...)
function BounceConfig.GetXPRequiredForLevel(level: number): number
	return 30 + (math.max(level, 1) - 1) * 20
end

function BounceConfig.GetDreamWorldName(rebirths: number): string
	local idx = math.clamp(rebirths + 1, 1, #BounceConfig.DREAM_WORLDS)
	return BounceConfig.DREAM_WORLDS[idx]
end

function BounceConfig.GetZoneForMeters(meters: number): AltitudeZone
	local current: AltitudeZone = BounceConfig.ZONES[1]
	for _, zone in ipairs(BounceConfig.ZONES) do
		if meters >= zone.MinMeters then
			current = zone
		else
			break
		end
	end
	return current
end

function BounceConfig.GetFlightDuration(apexMeters: number): number
	local scaled = BounceConfig.MIN_FLIGHT_DURATION + math.log10(1 + math.max(apexMeters, 1)) * 0.48
	return math.clamp(scaled, BounceConfig.MIN_FLIGHT_DURATION, BounceConfig.MAX_FLIGHT_DURATION)
end

return BounceConfig
