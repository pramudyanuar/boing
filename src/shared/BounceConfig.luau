--!strict

export type AltitudeZone = {
	MinMeters: number,
	Name: string,
	AccentColor: Color3,
}

export type GravityZone = {
	MinMeters: number,
	GravityG: number,
	Label: string,
	ShortLabel: string,
	Icon: string,
	AccentColor: Color3,
	SlamBonus: number,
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
BounceConfig.MIN_FLIGHT_DURATION = 1.20
BounceConfig.MAX_FLIGHT_DURATION = 5.40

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
	SepatuPetir = "Shoe_T5_SepatuPetir",
	SepatuNaga = "Shoe_T6_SepatuNaga",
	SepatuKosmik = "Shoe_T7_SepatuKosmik",
	SepatuDewa = "Shoe_T8_SepatuDewa",
} :: { [string]: string }

BounceConfig.WING_MODEL_NAMES = {
	SayapKertas = "Wing_T2_SayapKertas",
	SayapKupu = "Wing_T3_SayapKupu",
	SayapMalaikat = "Wing_T4_SayapMalaikat",
	SayapJet = "Wing_T5_SayapJet",
	SayapNaga = "Wing_T6_SayapNaga",
	SayapGalaksi = "Wing_T7_SayapGalaksi",
	SayapDewa = "Wing_T8_SayapDewa",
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
	HudSkill = "rbxasset://textures/boing/hud_skill.png",
	HudPower = "rbxasset://textures/boing/hud_power.png",
	HudLuck = "rbxasset://textures/boing/hud_luck.png",
	HudXPStar = "rbxassetid://71958064448356",
	HudTrophy = "rbxasset://textures/boing/hud_trophy.png",

	ShopBedIcons = {
		KasurKapuk = "rbxasset://textures/boing/icon_bed_kapuk.png",
		Springbed = "rbxasset://textures/boing/icon_bed_springbed.png",
		TrampolinSirkus = "rbxasset://textures/boing/icon_bed_sirkus.png",
		PegasHidrolik = "rbxasset://textures/boing/icon_bed_hidrolik.png",
		KasurAwanPetir = "rbxasset://textures/boing/icon_bed_awanpetir.png",
		PortalGravitasi = "rbxasset://textures/boing/icon_bed_portalgravitasi.png",
	} :: { [string]: string },

	ShopShoeIcons = {
		SandalJepit = "rbxasset://textures/boing/icon_shoe_sandaljepit.png",
		SepatuOlahraga = "rbxasset://textures/boing/icon_shoe_olahraga.png",
		SepatuPer = "rbxasset://textures/boing/icon_shoe_per.png",
		SepatuRoket = "rbxasset://textures/boing/icon_shoe_roket.png",
		SepatuPetir = "rbxasset://textures/boing/icon_shoe_petir.png",
		SepatuNaga = "rbxasset://textures/boing/icon_shoe_naga.png",
		SepatuKosmik = "rbxasset://textures/boing/icon_shoe_kosmik.png",
		SepatuDewa = "rbxasset://textures/boing/icon_shoe_dewa.png",
	} :: { [string]: string },

	ShopWingIcons = {
		TanpaSayap = "rbxassetid://117621401450764",
		SayapKertas = "rbxasset://textures/boing/icon_wing_kertas.png",
		SayapKupu = "rbxasset://textures/boing/icon_wing_kupu.png",
		SayapMalaikat = "rbxasset://textures/boing/icon_wing_malaikat.png",
		SayapJet = "rbxasset://textures/boing/icon_wing_jet.png",
		SayapNaga = "rbxasset://textures/boing/icon_wing_naga.png",
		SayapGalaksi = "rbxasset://textures/boing/icon_wing_galaksi.png",
		SayapDewa = "rbxasset://textures/boing/icon_wing_dewa.png",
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

-- Custom studio-synthesized BGM & crisp SFX (loaded from Studio content/sounds/boing/)
BounceConfig.SOUNDS = {
	BgmLobby = "rbxasset://sounds/boing/bgm_lobby.ogg",
	BgmBounce = "rbxasset://sounds/boing/bgm_bounce.ogg",
	BgmSpace = "rbxasset://sounds/boing/bgm_space.ogg",
	Bounce = "rbxasset://sounds/action_jump.mp3",
	PerfectChime = "rbxasset://sounds/boing/sfx_perfect.ogg",
	UIClick = "rbxasset://sounds/boing/sfx_ui_click.ogg",
	MissThud = "rbxasset://sounds/action_jump_land.mp3",
	CoinPickup = "rbxasset://sounds/boing/sfx_coin.ogg",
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

-- Dynamic Gravity Zones (Real Physics: lower G = longer floaty apex, Slam 2.65x fast-drop + Bonus Power!)
BounceConfig.GRAVITY_SLAM_SPEED_MULT = 2.65
BounceConfig.ANTIGRAV_GLIDE_SPEED_MULT = 0.54
BounceConfig.ZERO_G_WELL_DURATION = 3.2

BounceConfig.GRAVITY_ZONES = {
	{ MinMeters = 0, GravityG = 1.00, Label = "BUMI • 1.00G", ShortLabel = "1.00G NORMAL", Icon = "🌍", AccentColor = Color3.fromRGB(95, 205, 255), SlamBonus = 0.14 },
	{ MinMeters = 500, GravityG = 0.82, Label = "ATMOSFER • 0.82G", ShortLabel = "0.82G RINGAN", Icon = "☁️", AccentColor = Color3.fromRGB(165, 235, 255), SlamBonus = 0.16 },
	{ MinMeters = 2500, GravityG = 0.60, Label = "STRATOSFER • 0.60G", ShortLabel = "0.60G LOW-G", Icon = "🛰️", AccentColor = Color3.fromRGB(125, 165, 255), SlamBonus = 0.19 },
	{ MinMeters = 10000, GravityG = 0.38, Label = "ORBIT BULAN • 0.38G", ShortLabel = "0.38G BULAN", Icon = "🌙", AccentColor = Color3.fromRGB(195, 130, 255), SlamBonus = 0.23 },
	{ MinMeters = 50000, GravityG = 0.16, Label = "ZERO-G GALAKSI • 0.16G", ShortLabel = "0.16G ZERO-G", Icon = "🪐", AccentColor = Color3.fromRGB(255, 215, 85), SlamBonus = 0.28 },
} :: { GravityZone }

-- GDD 6 Permanent Bed Tiers (Viral Indo & Pop-Culture Designs!)
BounceConfig.BED_TIERS = {
	{
		Id = "KasurKapuk",
		Name = "Kasur Kostan Tipis",
		Cost = 0,
		BasePower = 1.0,
		PerfectWindowBonus = 0,
		CoinMultiplier = 1.0,
		Description = "Starter • Power x1,0 • Lengkap sama guling legend!",
		MattressColor = Color3.fromRGB(255, 245, 228),
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxasset://textures/boing/mattress_kapuk.png",
		PadColor = Color3.fromRGB(77, 166, 255),
		FrameColor = Color3.fromRGB(168, 112, 68),
		SpecialEffect = "None",
	},
	{
		Id = "Springbed",
		Name = "Kasur Sultan Inoac",
		Cost = 320,
		BasePower = 1.55,
		PerfectWindowBonus = 0.03,
		CoinMultiplier = 1.1,
		Description = "Power x1,55 • Koin +10% • Empuk anti kempes + per emas!",
		MattressColor = Color3.fromRGB(255, 245, 228),
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxassetid://124538884524329",
		PadColor = Color3.fromRGB(255, 184, 48),
		FrameColor = Color3.fromRGB(255, 184, 48),
		SpecialEffect = "None",
	},
	{
		Id = "TrampolinSirkus",
		Name = "Trampolin Pasar Malam",
		Cost = 2000,
		BasePower = 2.3,
		PerfectWindowBonus = 0.30,
		CoinMultiplier = 1.25,
		Description = "Power x2,3 • PERFECT +30% • Koin +25% • Lampu kelap-kelip!",
		MattressColor = Color3.fromRGB(255, 87, 87),
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxassetid://76562127748150",
		PadColor = Color3.fromRGB(255, 184, 48),
		FrameColor = Color3.fromRGB(255, 184, 48),
		SpecialEffect = "None",
	},
	{
		Id = "PegasHidrolik",
		Name = "Kasur Hidrolik F1",
		Cost = 9000,
		BasePower = 3.6,
		PerfectWindowBonus = 0.08,
		CoinMultiplier = 1.5,
		Description = "Power x3,6 • Koin x1,5 • Karbon balap + DRS spoiler F1!",
		MattressColor = Color3.fromRGB(108, 120, 138),
		MattressMaterial = Enum.Material.Metal,
		TopTexture = "rbxasset://textures/boing/mattress_hidrolik.png",
		PadColor = Color3.fromRGB(255, 184, 48),
		FrameColor = Color3.fromRGB(48, 52, 64),
		SpecialEffect = "None",
	},
	{
		Id = "KasurAwanPetir",
		Name = "Awan Kinton Nimbus",
		Cost = 50000,
		BasePower = 5.5,
		PerfectWindowBonus = 0.10,
		CoinMultiplier = 2.0,
		Description = "Power x5,5 • Koin x2 • Awan emas legendaris anti-gravitasi!",
		MattressColor = Color3.fromRGB(255, 224, 92),
		MattressMaterial = Enum.Material.SmoothPlastic,
		TopTexture = "rbxassetid://119338489284839",
		PadColor = Color3.fromRGB(77, 226, 255),
		FrameColor = Color3.fromRGB(255, 184, 48),
		SpecialEffect = "Lightning",
	},
	{
		Id = "PortalGravitasi",
		Name = "Black Hole Sigma",
		Cost = 250000,
		BasePower = 10.0,
		PerfectWindowBonus = 0.20,
		CoinMultiplier = 2.5,
		Description = "Power x10 • Koin x2,5 • Event horizon Gargantua + aura gravitasi!",
		MattressColor = Color3.fromRGB(255, 118, 36),
		MattressMaterial = Enum.Material.Neon,
		TopTexture = "rbxassetid://126856971702476",
		PadColor = Color3.fromRGB(255, 150, 52),
		FrameColor = Color3.fromRGB(24, 16, 42),
		SpecialEffect = "GravityPortal",
	},
} :: { BedTier }

-- 8 Permanent Shoe Tiers (Viral Streetwear, Meme & Anime Kicks — Harus beli urut!)
BounceConfig.SHOE_TIERS = {
	{
		Id = "SandalJepit",
		Name = "Swallow Legend",
		Cost = 0,
		PowerMult = 1.0,
		PerfectBonus = 0,
		Description = "Starter • Power x1,0 • Sandal hijau putih kebanggaan warga!",
		AccentColor = Color3.fromRGB(24, 184, 88),
	},
	{
		Id = "SepatuOlahraga",
		Name = "Crocs Mode Sport",
		Cost = 200,
		PowerMult = 1.35,
		PerfectBonus = 0.05,
		Description = "Power x1,35 • PERFECT +5% • Tali belakang dikunci mode ngebut!",
		AccentColor = Color3.fromRGB(58, 232, 124),
	},
	{
		Id = "SepatuPer",
		Name = "Sneaker Hypebeast",
		Cost = 1200,
		PowerMult = 1.80,
		PerfectBonus = 0.10,
		Description = "Power x1,8 • PERFECT +10% • High-top merah-putih drip maksimal!",
		AccentColor = Color3.fromRGB(232, 44, 60),
	},
	{
		Id = "SepatuRoket",
		Name = "Sepatu Astro Boy",
		Cost = 6500,
		PowerMult = 2.45,
		PerfectBonus = 0.14,
		Description = "Power x2,45 • PERFECT +14% • Big Red Boots + roket tumit!",
		AccentColor = Color3.fromRGB(255, 62, 72),
	},
	{
		Id = "SepatuPetir",
		Name = "Sepatu Sonic Turbo",
		Cost = 22000,
		PowerMult = 3.30,
		PerfectBonus = 0.17,
		Description = "Power x3,3 • PERFECT +17% • Lari & loncat secepat kilat biru!",
		AccentColor = Color3.fromRGB(48, 240, 255),
	},
	{
		Id = "SepatuNaga",
		Name = "Sepatu Cyber Mecha",
		Cost = 65000,
		PowerMult = 4.40,
		PerfectBonus = 0.20,
		Description = "Power x4,4 • PERFECT +20% • Armor Gundam + booster plasma!",
		AccentColor = Color3.fromRGB(62, 155, 255),
	},
	{
		Id = "SepatuKosmik",
		Name = "Sepatu Hollow Purple",
		Cost = 180000,
		PowerMult = 6.00,
		PerfectBonus = 0.23,
		Description = "Power x6,0 • PERFECT +23% • Bola Merah + Biru -> Energi Ungu!",
		AccentColor = Color3.fromRGB(140, 68, 255),
	},
	{
		Id = "SepatuDewa",
		Name = "Sepatu Aura +9999",
		Cost = 500000,
		PowerMult = 8.50,
		PerfectBonus = 0.28,
		Description = "Power x8,5 • PERFECT +28% • Sol berlian + halo & sayap mini!",
		AccentColor = Color3.fromRGB(255, 212, 66),
	},
} :: { ShoeTier }

-- 8 Permanent Wing Tiers (Viral Meme & Anime Back Gear — Anti-Grav Glide saat tahan SPACE!)
BounceConfig.WING_TIERS = {
	{
		Id = "TanpaSayap",
		Name = "Polosan (No Aura)",
		Cost = 0,
		PowerMult = 1.0,
		CoinMult = 1.0,
		Description = "Starter • Power x1,0 • Belum ada sayap anti-gravitasi",
		WingColor = Color3.fromRGB(220, 220, 220),
		WingMaterial = Enum.Material.SmoothPlastic,
		HasWings = false,
	},
	{
		Id = "SayapKertas",
		Name = "Sayap Kardus DIY",
		Cost = 400,
		PowerMult = 1.30,
		CoinMult = 1.15,
		Description = "Power x1,3 • Koin +15% • Kardus dilakban, bisa Anti-Grav Glide!",
		WingColor = Color3.fromRGB(205, 154, 98),
		WingMaterial = Enum.Material.SmoothPlastic,
		HasWings = true,
	},
	{
		Id = "SayapKupu",
		Name = "Jetpack Galon Biru",
		Cost = 1800,
		PowerMult = 1.70,
		CoinMult = 1.35,
		Description = "Power x1,7 • Koin +35% • 2 Galon 19L tenaga semburan air!",
		WingColor = Color3.fromRGB(56, 189, 248),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
	{
		Id = "SayapMalaikat",
		Name = "Sayap Kupu Y2K",
		Cost = 8500,
		PowerMult = 2.30,
		CoinMult = 1.60,
		Description = "Power x2,3 • Koin +60% • Estetik hologram pink-cyan krom!",
		WingColor = Color3.fromRGB(255, 92, 188),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
	{
		Id = "SayapJet",
		Name = "Sayap Gundam Zero",
		Cost = 28000,
		PowerMult = 3.10,
		CoinMult = 1.95,
		Description = "Power x3,1 • Koin +95% • 10 bilah vernier mecha Wing Zero!",
		WingColor = Color3.fromRGB(50, 244, 255),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
	{
		Id = "SayapNaga",
		Name = "Sayap Kaiju Api",
		Cost = 85000,
		PowerMult = 4.20,
		CoinMult = 2.40,
		Description = "Power x4,2 • Koin x2,4 • Sayap monster obsidian + urat magma!",
		WingColor = Color3.fromRGB(255, 82, 42),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
	{
		Id = "SayapGalaksi",
		Name = "Sayap Domain Infinity",
		Cost = 240000,
		PowerMult = 5.80,
		CoinMult = 3.10,
		Description = "Power x5,8 • Koin x3,1 • Kristal void melayang + cincin tak terbatas!",
		WingColor = Color3.fromRGB(140, 62, 255),
		WingMaterial = Enum.Material.Neon,
		HasWings = true,
	},
	{
		Id = "SayapDewa",
		Name = "Sayap Aura +9999",
		Cost = 650000,
		PowerMult = 8.20,
		CoinMult = 4.20,
		Description = "Power x8,2 • Koin x4,2 • 6 Sayap Seraphim + Double Halo Emas!",
		WingColor = Color3.fromRGB(255, 212, 66),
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

	ExtraPetSlotsPassId = 0,   -- Game Pass (199 Robux, +2 Slot Pet -> Maksimal 5 Pet Sekaligus!)
	ExtraPetSlotsPriceRobux = 199,

	-- 🍀 LUCK GAME PASSES & TIMED LUCK POTIONS (Boost Peluang Gacha Telur!)
	LuckyPassId = 0,           -- Game Pass (149 Robux, x2 LUCK Permanen untuk semua Telur!)
	LuckyPriceRobux = 149,

	SuperLuckyPassId = 0,      -- Game Pass (349 Robux, x4 LUCK Permanen — stack sama Lucky Pass -> x8!)
	SuperLuckyPriceRobux = 349,

	MegaLuckPotionProductId = 0, -- Dev Product (39 Robux, Ramuan Mega Luck x5 selama 10 Menit!)
	MegaLuckPotionPriceRobux = 39,
	CoinLuckPotionCost = 2500, -- Ramuan Luck x2 selama 10 Menit (beli pakai Koin!)
	LuckPotionDurationSec = 600,

	-- 🎡 Daily Wheel & 🎫 Season Pass Monetization IDs
	WheelSpin1xProductId = 0,
	WheelSpin1xPriceRobux = 29,
	SeasonPremiumPassId = 0,
	SeasonPremiumPriceRobux = 299,

	-- 🥚 Triple-Hatch & Auto-Hatch Game Passes
	TripleHatchPassId = 0,
	TripleHatchPriceRobux = 199,
	AutoHatchPassId = 0,
	AutoHatchPriceRobux = 149,

	-- 💎 VIP Cosmic Arena (Exclusive 2nd Arena: Koin x3 • Power x1.5 • Season XP x2!)
	VipArenaPassId = 0,
	VipArenaPriceRobux = 299,

	-- Gacha Robux Spin Developer Products (isi ID DevProduct asli dari Creator Hub saat publish!)
	GachaSpin1xProductId = 0,  -- 1x Robux Luck Spin (29 Robux • 2x Luck)
	GachaSpin3xProductId = 0,  -- 3x Robux Bundle Spin (79 Robux • 3x Luck)
	GachaSpin10xProductId = 0, -- 10x Mega Sultan Spin (249 Robux • Dijamin Legendary+ & 5x Luck!)
}

export type GachaRewardKind = "Coins" | "Skill" | "Pet"

export type GachaRewardDef = {
	Id: string,
	Name: string,
	Rarity: "COMMON" | "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC" | "SECRET",
	Weight: number,
	Kind: GachaRewardKind,
	Amount: number?,
	PetId: string?,
	PetEvolve: number?,
	Icon: string,
	Color: Color3,
}

BounceConfig.GACHA_FREE_COOLDOWN_SEC = 300 -- 1x Spin Gratis setiap 5 menit!
BounceConfig.GACHA_COIN_COST = 1500
BounceConfig.GACHA_PITY_MAX = 10

BounceConfig.GACHA_PACKAGES = {
	{ Id = "Free", Label = "🎟️ SPIN GRATIS", Sub = "1x Tiap 5 Menit", RobuxPrice = 0, CoinCost = 0, Spins = 1, LuckMult = 1.0, GuaranteedHigh = false },
	{ Id = "Coins1x", Label = "💰 1x SPIN KOIN", Sub = "1.500 Coins", RobuxPrice = 0, CoinCost = 1500, Spins = 1, LuckMult = 1.0, GuaranteedHigh = false },
	{ Id = "Robux1x", Label = "💎 1x LUCKY SPIN", Sub = "R$ 29 • 2x LUCK", RobuxPrice = 29, CoinCost = 0, Spins = 1, LuckMult = 2.0, GuaranteedHigh = false },
	{ Id = "Robux3x", Label = "🔥 3x BUNDLE SPIN", Sub = "R$ 79 • 3x LUCK", RobuxPrice = 79, CoinCost = 0, Spins = 3, LuckMult = 3.0, GuaranteedHigh = false },
	{ Id = "Robux10x", Label = "👑 10x MEGA SULTAN", Sub = "R$ 249 • DIJAMIN LEGEND+!", RobuxPrice = 249, CoinCost = 0, Spins = 10, LuckMult = 5.0, GuaranteedHigh = true },
}

BounceConfig.GACHA_REWARDS = {
	{ Id = "G_Coins500",    Name = "+650 Coins",           Rarity = "COMMON",    Weight = 45.0,  Kind = "Coins", Amount = 650,   Icon = "💰", Color = Color3.fromRGB(165, 195, 225) },
	{ Id = "G_Skill180",    Name = "+180 Jump Skill",      Rarity = "COMMON",    Weight = 30.0,  Kind = "Skill", Amount = 180,   Icon = "⚡", Color = Color3.fromRGB(115, 210, 255) },
	{ Id = "G_Coins3500",   Name = "+3.500 Coins",         Rarity = "RARE",      Weight = 15.0,  Kind = "Coins", Amount = 3500,  Icon = "💰", Color = Color3.fromRGB(72, 168, 255) },
	{ Id = "G_Skill1200",   Name = "+1.200 Jump Skill",    Rarity = "RARE",      Weight = 6.5,   Kind = "Skill", Amount = 1200,  Icon = "🔥", Color = Color3.fromRGB(56, 224, 150) },
	{ Id = "G_PetNagaMini", Name = "Pet: Naga Api Mini",   Rarity = "EPIC",      Weight = 2.5,   Kind = "Pet",   PetId = "NagaMini",   PetEvolve = 0, Icon = "🐉", Color = Color3.fromRGB(182, 92, 255) },
	{ Id = "G_Coins35000",  Name = "+35.000 Coins SULTAN", Rarity = "LEGENDARY", Weight = 0.89,  Kind = "Coins", Amount = 35000, Icon = "💎", Color = Color3.fromRGB(255, 196, 48) },
	{ Id = "G_GoldNaga",    Name = "✨ GOLDEN Naga Kosmik", Rarity = "MYTHIC",    Weight = 0.10,  Kind = "Pet",   PetId = "NagaKosmik", PetEvolve = 1, Icon = "🌟", Color = Color3.fromRGB(255, 112, 52) },
	{ Id = "G_RainDewa",    Name = "🌈 RAINBOW Dewa Kasur", Rarity = "SECRET",    Weight = 0.01,  Kind = "Pet",   PetId = "DewaKasur",  PetEvolve = 2, Icon = "👑", Color = Color3.fromRGB(255, 62, 185) },
} :: { GachaRewardDef }

-- =============================================================================
-- ⏱️ PLAYTIME REWARDS (9 Escalating Session Gift Boxes — 1 Min to 60 Min!)
-- =============================================================================
export type PlaytimeRewardKind = "Coins" | "Skill" | "LuckPotion" | "FreeEgg"

export type PlaytimeRewardDef = {
	Id: string,
	Order: number,
	RequiredSeconds: number,
	TimeLabel: string,
	Title: string,
	Icon: string,
	Kind: PlaytimeRewardKind,
	Amount: number?,
	PotionMult: number?,
	PotionDurationSec: number?,
	EggId: string?,
	Color: Color3,
}

BounceConfig.PLAYTIME_REWARDS = {
	{
		Id = "PT_1m",
		Order = 1,
		RequiredSeconds = 60,
		TimeLabel = "1 Menit",
		Title = "+250 Coins",
		Icon = "💰",
		Kind = "Coins",
		Amount = 250,
		Color = Color3.fromRGB(78, 212, 128),
	},
	{
		Id = "PT_3m",
		Order = 2,
		RequiredSeconds = 180,
		TimeLabel = "3 Menit",
		Title = "+150 Skill",
		Icon = "⚡",
		Kind = "Skill",
		Amount = 150,
		Color = Color3.fromRGB(68, 178, 255),
	},
	{
		Id = "PT_5m",
		Order = 3,
		RequiredSeconds = 300,
		TimeLabel = "5 Menit",
		Title = "Luck x2 (5m)",
		Icon = "🍀",
		Kind = "LuckPotion",
		PotionMult = 2.0,
		PotionDurationSec = 300,
		Color = Color3.fromRGB(46, 224, 152),
	},
	{
		Id = "PT_10m",
		Order = 4,
		RequiredSeconds = 600,
		TimeLabel = "10 Menit",
		Title = "+1.500 Coins",
		Icon = "💰",
		Kind = "Coins",
		Amount = 1500,
		Color = Color3.fromRGB(255, 196, 48),
	},
	{
		Id = "PT_15m",
		Order = 5,
		RequiredSeconds = 900,
		TimeLabel = "15 Menit",
		Title = "Gratis Telur Awan!",
		Icon = "🥚",
		Kind = "FreeEgg",
		EggId = "Egg_Awan",
		Color = Color3.fromRGB(102, 192, 255),
	},
	{
		Id = "PT_25m",
		Order = 6,
		RequiredSeconds = 1500,
		TimeLabel = "25 Menit",
		Title = "+1.200 Skill",
		Icon = "🔥",
		Kind = "Skill",
		Amount = 1200,
		Color = Color3.fromRGB(255, 118, 68),
	},
	{
		Id = "PT_35m",
		Order = 7,
		RequiredSeconds = 2100,
		TimeLabel = "35 Menit",
		Title = "Mega Luck x5 (8m)",
		Icon = "🍀",
		Kind = "LuckPotion",
		PotionMult = 5.0,
		PotionDurationSec = 480,
		Color = Color3.fromRGB(255, 86, 195),
	},
	{
		Id = "PT_45m",
		Order = 8,
		RequiredSeconds = 2700,
		TimeLabel = "45 Menit",
		Title = "+12.000 Coins",
		Icon = "💎",
		Kind = "Coins",
		Amount = 12000,
		Color = Color3.fromRGB(165, 92, 255),
	},
	{
		Id = "PT_60m",
		Order = 9,
		RequiredSeconds = 3600,
		TimeLabel = "60 Menit",
		Title = "TELUR MYTHIC GRATIS!",
		Icon = "🌟",
		Kind = "FreeEgg",
		EggId = "Egg_Mythic",
		Color = Color3.fromRGB(255, 212, 48),
	},
} :: { PlaytimeRewardDef }

-- =============================================================================
-- 🎁 1. PROMO REDEEM CODES & 📖 PET/GEAR INDEX MILESTONES
-- =============================================================================
export type RedeemCodeDef = {
	Code: string,
	Title: string,
	Coins: number?,
	Skill: number?,
	LuckMult: number?,
	LuckDurationSec: number?,
	WheelSpins: number?,
}

BounceConfig.REDEEM_CODES = {
	BOING2026 = { Code = "BOING2026", Title = "+1.500 Coins & 1x Wheel Spin!", Coins = 1500, WheelSpins = 1 },
	SULTAN = { Code = "SULTAN", Title = "+3.500 Coins & Luck x2 (10m)!", Coins = 3500, LuckMult = 2.0, LuckDurationSec = 600 },
	LUCKY777 = { Code = "LUCKY777", Title = "Mega Luck x5 (5 Menit)!", LuckMult = 5.0, LuckDurationSec = 300 },
	SPACEBOING = { Code = "SPACEBOING", Title = "+750 Jump Skill & +1.000 Coins!", Skill = 750, Coins = 1000 },
	GRATIS = { Code = "GRATIS", Title = "+500 Coins & 2x Wheel Spin!", Coins = 500, WheelSpins = 2 },
} :: { [string]: RedeemCodeDef }

export type IndexMilestoneDef = {
	Percent: number,
	Label: string,
	Desc: string,
	CoinBonus: number,
	PowerBonus: number,
	LuckBonus: number,
	ExtraPetSlot: number,
}

BounceConfig.INDEX_MILESTONES = {
	{ Percent = 25, Label = "25% Koleksi", Desc = "+10% Koin Permanen", CoinBonus = 0.10, PowerBonus = 0, LuckBonus = 0, ExtraPetSlot = 0 },
	{ Percent = 50, Label = "50% Koleksi", Desc = "+15% Power Permanen", CoinBonus = 0, PowerBonus = 0.15, LuckBonus = 0, ExtraPetSlot = 0 },
	{ Percent = 75, Label = "75% Koleksi", Desc = "+0.50x Luck Permanen", CoinBonus = 0, PowerBonus = 0, LuckBonus = 0.50, ExtraPetSlot = 0 },
	{ Percent = 100, Label = "100% KOMPLIT!", Desc = "+1 Slot Pet GRATIS Permanen!", CoinBonus = 0.15, PowerBonus = 0.15, LuckBonus = 0.50, ExtraPetSlot = 1 },
} :: { IndexMilestoneDef }

-- =============================================================================
-- ⚡ 2. SERVER-WIDE AUTOMATIC EVENTS (Every 12 Minutes for 3 Minutes!)
-- =============================================================================
export type ServerEventDef = {
	Id: string,
	Name: string,
	Banner: string,
	Color: Color3,
	CoinMult: number,
	LuckMult: number,
	SkillMult: number,
	PowerMult: number,
}

BounceConfig.SERVER_EVENT_INTERVAL_SEC = 720 -- Every 12 minutes
BounceConfig.SERVER_EVENT_DURATION_SEC = 180 -- Lasts 3 full minutes!

BounceConfig.SERVER_EVENTS = {
	{
		Id = "MeteorShower",
		Name = "☄️ METEOR SHOWER",
		Banner = "☄️ METEOR SHOWER AKTIF! Koin x3 • Luck Gacha x2!",
		Color = Color3.fromRGB(255, 118, 52),
		CoinMult = 3.0,
		LuckMult = 2.0,
		SkillMult = 1.0,
		PowerMult = 1.0,
	},
	{
		Id = "SuperLuckHour",
		Name = "🍀 SUPER LUCK FEVER",
		Banner = "🍀 SUPER LUCK FEVER! Peluang Mythic x3 • Skill AFK x1.5!",
		Color = Color3.fromRGB(52, 226, 128),
		CoinMult = 1.25,
		LuckMult = 3.0,
		SkillMult = 1.5,
		PowerMult = 1.0,
	},
	{
		Id = "GoldenSky",
		Name = "🌟 GOLDEN SKY",
		Banner = "🌟 GOLDEN SKY EVENT! Koin x4 • Skill AFK x2!",
		Color = Color3.fromRGB(255, 206, 48),
		CoinMult = 4.0,
		LuckMult = 1.25,
		SkillMult = 2.0,
		PowerMult = 1.0,
	},
	{
		Id = "CosmicSurge",
		Name = "🌌 COSMIC SURGE",
		Banner = "🌌 COSMIC SURGE! Power Loncat +35% • Koin x2 • Luck x2!",
		Color = Color3.fromRGB(165, 92, 255),
		CoinMult = 2.0,
		LuckMult = 2.0,
		SkillMult = 1.5,
		PowerMult = 1.35,
	},
} :: { ServerEventDef }

-- =============================================================================
-- 🎡 3. DAILY 3D SPIN WHEEL REWARDS (1x Free/Day + R$ 29 Extra Spins!)
-- =============================================================================
export type WheelSlotDef = {
	Id: string,
	Label: string,
	Icon: string,
	Weight: number,
	Color: Color3,
	Kind: "Coins" | "Skill" | "LuckPotion" | "FreeEgg" | "GoldenPet",
	Amount: number?,
	PotionMult: number?,
	PotionDurationSec: number?,
	EggId: string?,
	PetId: string?,
	PetEvolve: number?,
	IsJackpot: boolean?,
}

BounceConfig.DAILY_WHEEL_SLOTS = {
	{ Id = "W_Coins1500",  Label = "+1.500 Coins",     Icon = "💰", Weight = 32,   Color = Color3.fromRGB(78, 196, 255),  Kind = "Coins",      Amount = 1500 },
	{ Id = "W_Skill600",   Label = "+600 Skill",       Icon = "⚡", Weight = 25,   Color = Color3.fromRGB(72, 224, 132),  Kind = "Skill",      Amount = 600 },
	{ Id = "W_Luck2x",     Label = "Luck x2 (10m)",    Icon = "🍀", Weight = 18,   Color = Color3.fromRGB(46, 212, 178),  Kind = "LuckPotion", PotionMult = 2.0, PotionDurationSec = 600 },
	{ Id = "W_Coins8k",    Label = "+8.000 Coins",     Icon = "💰", Weight = 12,   Color = Color3.fromRGB(255, 196, 48),  Kind = "Coins",      Amount = 8000 },
	{ Id = "W_MegaLuck5x", Label = "Mega Luck x5",     Icon = "🍀", Weight = 7.5,  Color = Color3.fromRGB(255, 92, 195),  Kind = "LuckPotion", PotionMult = 5.0, PotionDurationSec = 600 },
	{ Id = "W_EggGalaksi", Label = "Telur Galaksi!",   Icon = "🥚", Weight = 4.0,  Color = Color3.fromRGB(165, 92, 255),  Kind = "FreeEgg",    EggId = "Egg_Galaksi" },
	{ Id = "W_Coins30k",   Label = "+30.000 Coins!",   Icon = "💎", Weight = 1.4,  Color = Color3.fromRGB(255, 128, 48),  Kind = "Coins",      Amount = 30000, IsJackpot = true },
	{ Id = "W_GoldNaga",   Label = "GOLDEN Naga!",     Icon = "🌟", Weight = 0.10, Color = Color3.fromRGB(255, 218, 62),  Kind = "GoldenPet",  PetId = "NagaKosmik", PetEvolve = 1, IsJackpot = true },
} :: { WheelSlotDef }

-- =============================================================================
-- 🎫 5. SEASON PASS / BATTLE PASS (Season 1: Space Dreamer — Levels 1 to 30!)
-- =============================================================================
export type SeasonRewardItem = {
	Label: string,
	Icon: string,
	Kind: "Coins" | "Skill" | "LuckPotion" | "WheelSpins" | "FreeEgg" | "Pet",
	Amount: number?,
	PotionMult: number?,
	PotionDurationSec: number?,
	EggId: string?,
	PetId: string?,
	PetEvolve: number?,
}

export type SeasonTierDef = {
	Level: number,
	RequiredXP: number,
	Free: SeasonRewardItem,
	Premium: SeasonRewardItem,
}

BounceConfig.SEASON_PASS_NAME = "SEASON 1: SPACE DREAMER 🚀"
BounceConfig.SEASON_MAX_LEVEL = 30

local seasonTiers: { SeasonTierDef } = {}
for lv = 1, 30 do
	local reqXP = lv * 120 + (lv - 1) * (lv - 1) * 18
	local freeItem: SeasonRewardItem
	local premItem: SeasonRewardItem

	if lv == 30 then
		freeItem = { Label = "Telur Mythic!", Icon = "🌟", Kind = "FreeEgg", EggId = "Egg_Mythic" }
		premItem = { Label = "🌈 RAINBOW Dewa Kasur!", Icon = "👑", Kind = "Pet", PetId = "DewaKasur", PetEvolve = 2 }
	elseif lv == 20 then
		freeItem = { Label = "Mega Luck x5 (10m)", Icon = "🍀", Kind = "LuckPotion", PotionMult = 5.0, PotionDurationSec = 600 }
		premItem = { Label = "✨ GOLDEN Naga Kosmik!", Icon = "🐲", Kind = "Pet", PetId = "NagaKosmik", PetEvolve = 1 }
	elseif lv == 10 then
		freeItem = { Label = "Telur Galaksi!", Icon = "🥚", Kind = "FreeEgg", EggId = "Egg_Galaksi" }
		premItem = { Label = "✨ GOLDEN Raja Galaksi!", Icon = "👑", Kind = "Pet", PetId = "RajaGalaksi", PetEvolve = 1 }
	elseif lv % 5 == 0 then
		freeItem = { Label = string.format("+%d Wheel Spin", 2), Icon = "🎡", Kind = "WheelSpins", Amount = 2 }
		premItem = { Label = "Telur Godly VIP!", Icon = "💎", Kind = "FreeEgg", EggId = "Egg_VIP_Robux" }
	elseif lv % 3 == 0 then
		freeItem = { Label = "Luck x2 (10m)", Icon = "🍀", Kind = "LuckPotion", PotionMult = 2.0, PotionDurationSec = 600 }
		premItem = { Label = "Mega Luck x5 (10m)", Icon = "🍀", Kind = "LuckPotion", PotionMult = 5.0, PotionDurationSec = 600 }
	elseif lv % 2 == 0 then
		local sk = lv * 140
		freeItem = { Label = string.format("+%d Skill", sk), Icon = "⚡", Kind = "Skill", Amount = sk }
		premItem = { Label = string.format("+%d Skill", sk * 3), Icon = "🔥", Kind = "Skill", Amount = sk * 3 }
	else
		local cn = lv * 450
		freeItem = { Label = string.format("+%d Coins", cn), Icon = "💰", Kind = "Coins", Amount = cn }
		premItem = { Label = string.format("+%d Coins", cn * 3), Icon = "💰", Kind = "Coins", Amount = cn * 3 }
	end

	table.insert(seasonTiers, {
		Level = lv,
		RequiredXP = reqXP,
		Free = freeItem,
		Premium = premItem,
	})
end
BounceConfig.SEASON_PASS_TIERS = seasonTiers

function BounceConfig.GetSeasonLevelFromXP(xp: number): number
	local lvl = 0
	for _, t in ipairs(BounceConfig.SEASON_PASS_TIERS) do
		if xp >= t.RequiredXP then
			lvl = t.Level
		else
			break
		end
	end
	return lvl
end

-- =============================================================================
-- ✨ TRAIL KAKI & 🔮 PET ENCHANT SYSTEM (Endgame Coin Sink!)
-- =============================================================================
export type TrailTier = {
	Id: string,
	Name: string,
	Cost: number,
	PowerBonus: number,
	LuckBonus: number,
	ColorA: Color3,
	ColorB: Color3,
	IsRainbow: boolean?,
	Icon: string,
	Desc: string,
}

BounceConfig.TRAIL_TIERS = {
	{
		Id = "Trail_None",
		Name = "Tanpa Trail",
		Cost = 0,
		PowerBonus = 0,
		LuckBonus = 0,
		ColorA = Color3.fromRGB(200, 200, 200),
		ColorB = Color3.fromRGB(200, 200, 200),
		Icon = "💨",
		Desc = "Polosan tanpa efek jejak.",
	},
	{
		Id = "Trail_Api",
		Name = "Trail Api Turbo",
		Cost = 2500,
		PowerBonus = 0.08,
		LuckBonus = 0.05,
		ColorA = Color3.fromRGB(255, 198, 48),
		ColorB = Color3.fromRGB(255, 58, 38),
		Icon = "🔥",
		Desc = "+8% Power • +0.05x Luck • Jejak api membara!",
	},
	{
		Id = "Trail_Petir",
		Name = "Trail Petir Cyan",
		Cost = 12000,
		PowerBonus = 0.16,
		LuckBonus = 0.12,
		ColorA = Color3.fromRGB(72, 245, 255),
		ColorB = Color3.fromRGB(48, 112, 255),
		Icon = "⚡",
		Desc = "+16% Power • +0.12x Luck • Kilatan listrik neon!",
	},
	{
		Id = "Trail_Sakura",
		Name = "Trail Sakura Y2K",
		Cost = 45000,
		PowerBonus = 0.28,
		LuckBonus = 0.22,
		ColorA = Color3.fromRGB(255, 142, 215),
		ColorB = Color3.fromRGB(255, 224, 245),
		Icon = "🌸",
		Desc = "+28% Power • +0.22x Luck • Aura pink estetik!",
	},
	{
		Id = "Trail_Void",
		Name = "Trail Void Infinity",
		Cost = 150000,
		PowerBonus = 0.45,
		LuckBonus = 0.40,
		ColorA = Color3.fromRGB(165, 68, 255),
		ColorB = Color3.fromRGB(42, 16, 98),
		Icon = "🌌",
		Desc = "+45% Power • +0.40x Luck • Jejak galaksi ungu!",
	},
	{
		Id = "Trail_Rainbow",
		Name = "Trail Pelangi Dewa",
		Cost = 450000,
		PowerBonus = 0.75,
		LuckBonus = 0.75,
		ColorA = Color3.fromRGB(255, 82, 195),
		ColorB = Color3.fromRGB(72, 245, 255),
		IsRainbow = true,
		Icon = "🌈",
		Desc = "+75% Power • +0.75x Luck • Pelangi neon sultan!",
	},
} :: { TrailTier }

function BounceConfig.GetTrailTier(trailId: string): TrailTier
	for _, t in ipairs(BounceConfig.TRAIL_TIERS) do
		if t.Id == trailId then
			return t
		end
	end
	return BounceConfig.TRAIL_TIERS[1]
end

export type PetEnchantDef = {
	Id: string,
	Name: string,
	Icon: string,
	Weight: number,
	PowerBonus: number,
	CoinBonus: number,
	LuckBonus: number,
	Color: Color3,
}

BounceConfig.PET_ENCHANT_COST = 1500
BounceConfig.PET_ENCHANTS = {
	{ Id = "PowerI",   Name = "Power I (+20% Power)",      Icon = "⚡", Weight = 36, PowerBonus = 0.20, CoinBonus = 0.00, LuckBonus = 0.00, Color = Color3.fromRGB(82, 195, 255) },
	{ Id = "GreedI",   Name = "Koin I (+25% Koin)",        Icon = "💰", Weight = 30, PowerBonus = 0.00, CoinBonus = 0.25, LuckBonus = 0.00, Color = Color3.fromRGB(255, 196, 48) },
	{ Id = "LuckyI",   Name = "Hoki I (+0.25x Luck)",      Icon = "🍀", Weight = 18, PowerBonus = 0.05, CoinBonus = 0.05, LuckBonus = 0.25, Color = Color3.fromRGB(56, 224, 128) },
	{ Id = "TitanII",  Name = "TITAN II (+45% Power)",     Icon = "🔥", Weight = 12, PowerBonus = 0.45, CoinBonus = 0.15, LuckBonus = 0.10, Color = Color3.fromRGB(182, 86, 255) },
	{ Id = "GodlyIII", Name = "GODLY (+65% Pow & +0.5x Luck)", Icon = "👑", Weight = 4, PowerBonus = 0.65, CoinBonus = 0.40, LuckBonus = 0.50, Color = Color3.fromRGB(255, 78, 195) },
} :: { PetEnchantDef }

function BounceConfig.GetPetEnchant(enchantId: string?): PetEnchantDef?
	if type(enchantId) ~= "string" then
		return nil
	end
	for _, e in ipairs(BounceConfig.PET_ENCHANTS) do
		if e.Id == enchantId then
			return e
		end
	end
	return nil
end

-- 👾 SKY BOSS PIÑATA ALTITUDES (Hit or Gravity Slam for x5 Coins & Bonus Luck!)
BounceConfig.SKY_BOSS_ALTITUDES = { 280, 750, 1800, 4500, 9500, 18000, 35000 }
BounceConfig.VIP_ARENA_CENTER = Vector3.new(-700, 0, 0)
BounceConfig.VIP_ARENA_COIN_MULT = 3.0
BounceConfig.VIP_ARENA_POWER_MULT = 1.50

-- =============================================================================
-- 👑 OVERHEAD 3D RANK TITLES + 👥 FRIEND BOOST + 🔮 TRAVELING MERCHANT + 🏁 TOURNAMENT
-- =============================================================================
BounceConfig.FRIEND_BOOST_COIN_PER_FRIEND = 0.10 -- +10% Coins per friend in server!
BounceConfig.FRIEND_BOOST_LUCK_PER_FRIEND = 0.25 -- +0.25x Luck per friend in server!
BounceConfig.FRIEND_BOOST_MAX_FRIENDS = 5

function BounceConfig.GetOverheadTitle(bestHeight: number, rebirths: number, hasVIP: boolean, hasRainbowPet: boolean): (string, Color3)
	if hasRainbowPet then
		return "🌈 RAINBOW EMPEROR", Color3.fromRGB(255, 86, 225)
	elseif rebirths >= 3 then
		return string.format("🌙 DREAM LORD #%d", rebirths), Color3.fromRGB(195, 112, 255)
	elseif bestHeight >= 50000 then
		return "🌌 PENEMBUS SEMESTA", Color3.fromRGB(82, 245, 255)
	elseif hasVIP then
		return "👑 VIP SULTAN", Color3.fromRGB(255, 212, 54)
	elseif rebirths >= 1 then
		return string.format("🌀 REBIRTH #%d", rebirths), Color3.fromRGB(178, 128, 255)
	elseif bestHeight >= 10000 then
		return "🛸 TETANGGA ALIEN", Color3.fromRGB(72, 232, 165)
	elseif bestHeight >= 1000 then
		return "🚀 SKY JUMPER", Color3.fromRGB(78, 186, 255)
	end
	return "🛏️ BOING ROOKIE", Color3.fromRGB(220, 228, 248)
end

export type MerchantOfferDef = {
	Id: string,
	Title: string,
	Desc: string,
	Icon: string,
	CoinCost: number,
	MaxStock: number,
	Kind: "LuckPotion" | "WheelSpins" | "Skill" | "FreeEgg",
	Amount: number?,
	PotionMult: number?,
	PotionDurationSec: number?,
	EggId: string?,
	Color: Color3,
}

BounceConfig.MERCHANT_INTERVAL_SEC = 420 -- Appears every 7 minutes
BounceConfig.MERCHANT_DURATION_SEC = 150 -- Stays for 2.5 minutes!

BounceConfig.MERCHANT_OFFERS = {
	{
		Id = "M_MegaLuck",
		Title = "🍀 Mega Luck x5 (10m)",
		Desc = "Diskon Koin! Biasanya R$ 39, di sini pakai Koin!",
		Icon = "🍀",
		CoinCost = 4500,
		MaxStock = 2,
		Kind = "LuckPotion",
		PotionMult = 5.0,
		PotionDurationSec = 600,
		Color = Color3.fromRGB(255, 86, 195),
	},
	{
		Id = "M_WheelSpins",
		Title = "🎡 2x Tiket Daily Wheel",
		Desc = "Langsung dapat 2x putaran Roda Keberuntungan!",
		Icon = "🎡",
		CoinCost = 3000,
		MaxStock = 3,
		Kind = "WheelSpins",
		Amount = 2,
		Color = Color3.fromRGB(255, 198, 52),
	},
	{
		Id = "M_SkillPack",
		Title = "🔥 +2.500 Jump Skill",
		Desc = "Boost instan skill loncat tanpa tunggu AFK!",
		Icon = "🔥",
		CoinCost = 6000,
		MaxStock = 2,
		Kind = "Skill",
		Amount = 2500,
		Color = Color3.fromRGB(72, 196, 255),
	},
	{
		Id = "M_VipEgg",
		Title = "💎 Telur Cyber VIP (KOIN!)",
		Desc = "LANGKA! Telur Robux R$ 49 bisa dibeli pakai Koin!",
		Icon = "💎",
		CoinCost = 18000,
		MaxStock = 1,
		Kind = "FreeEgg",
		EggId = "Egg_VIP_Robux",
		Color = Color3.fromRGB(56, 226, 255),
	},
	{
		Id = "M_MythicEgg",
		Title = "🌟 Telur Mythic (KOIN!)",
		Desc = "SUPER LANGKA! Telur R$ 99 stok cuma 1 per kunjungan!",
		Icon = "🌟",
		CoinCost = 45000,
		MaxStock = 1,
		Kind = "FreeEgg",
		EggId = "Egg_Mythic",
		Color = Color3.fromRGB(255, 212, 48),
	},
} :: { MerchantOfferDef }

BounceConfig.TOURNAMENT_INTERVAL_SEC = 360 -- Every 6 minutes
BounceConfig.TOURNAMENT_DURATION_SEC = 60  -- 60-second sprint!
BounceConfig.TOURNAMENT_PRIZES = {
	[1] = { Coins = 6000, WheelSpins = 2, Label = "🥇 JUARA #1: +6.000 Coins & 2x Wheel Spin!" },
	[2] = { Coins = 3000, WheelSpins = 1, Label = "🥈 JUARA #2: +3.000 Coins & 1x Wheel Spin!" },
	[3] = { Coins = 1500, WheelSpins = 1, Label = "🥉 JUARA #3: +1.500 Coins & 1x Wheel Spin!" },
}

export type AfkWorkoutActivity = "JumpRope" | "Trampoline" | "Barbell" | "Treadmill" | "PunchingBag" | "Meditation"

export type AfkTrainerTier = {
	Id: string,
	Name: string,
	Activity: AfkWorkoutActivity,
	MinSkill: number,
	SkillPerSec: number,
	AccentColor: Color3,
	PadMaterial: Enum.Material,
}

BounceConfig.AFK_TRAINERS = {
	{
		Id = "Trainer1_Tali",
		Name = "➰ Lompat Tali Pemula",
		Activity = "JumpRope",
		MinSkill = 0,
		SkillPerSec = 1,
		AccentColor = Color3.fromRGB(56, 217, 108),
		PadMaterial = Enum.Material.SmoothPlastic,
	},
	{
		Id = "Trainer2_MiniTramp",
		Name = "🟦 Trampolin Super",
		Activity = "Trampoline",
		MinSkill = 50,
		SkillPerSec = 4,
		AccentColor = Color3.fromRGB(77, 166, 255),
		PadMaterial = Enum.Material.SmoothPlastic,
	},
	{
		Id = "Trainer3_GymPegas",
		Name = "🏋️ Angkat Barbel Emas",
		Activity = "Barbell",
		MinSkill = 250,
		SkillPerSec = 15,
		AccentColor = Color3.fromRGB(255, 184, 48),
		PadMaterial = Enum.Material.Metal,
	},
	{
		Id = "Trainer4_Gravitasi",
		Name = "🏃 Treadmill Api Turbo",
		Activity = "Treadmill",
		MinSkill = 1000,
		SkillPerSec = 60,
		AccentColor = Color3.fromRGB(255, 87, 87),
		PadMaterial = Enum.Material.Neon,
	},
	{
		Id = "Trainer5_Kosmik",
		Name = "🥊 Samsak Tinju Kosmik",
		Activity = "PunchingBag",
		MinSkill = 5000,
		SkillPerSec = 250,
		AccentColor = Color3.fromRGB(165, 85, 255),
		PadMaterial = Enum.Material.Neon,
	},
	{
		Id = "Trainer6_Dewa",
		Name = "🧘 Meditasi Dewa Petir",
		Activity = "Meditation",
		MinSkill = 20000,
		SkillPerSec = 900,
		AccentColor = Color3.fromRGB(255, 212, 62),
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

export type EggPrizeEntry = {
	PetId: string,
	Name: string,
	Icon: string,
	Rarity: "COMMON" | "RARE" | "EPIC" | "LEGENDARY" | "MYTHIC",
	Weight: number,
	Evolve: number,
	Percent: number,
}

export type EggTierDef = {
	Id: string,
	Name: string,
	Cost: number,
	RobuxPrice: number?,
	ProductId: number?,
	ModelName: string?,
	CustomPool: { { PetId: string, Weight: number, Evolve: number } }?,
	ShellColor: Color3,
	SpotColor: Color3,
	AccentColor: Color3,
	Description: string,
}

BounceConfig.BASE_PET_SLOTS = 3
BounceConfig.EXTRA_PET_SLOTS_BONUS = 2 -- Game Pass adds +2 -> 5 pets equipped at once!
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
		ModelName = "Egg_T1_Awan",
		CustomPool = {
			{ PetId = "BantalImut", Weight = 62.0, Evolve = 0 },
			{ PetId = "BebekKaret", Weight = 28.0, Evolve = 0 },
			{ PetId = "KucingAwan", Weight = 8.5, Evolve = 0 },
			{ PetId = "KucingAstronot", Weight = 1.49, Evolve = 0 },
			{ PetId = "DewaKasur", Weight = 0.01, Evolve = 0 }, -- 0.01% SECRET CHASE!
		},
		ShellColor = Color3.fromRGB(255, 248, 232),
		SpotColor = Color3.fromRGB(77, 166, 255),
		AccentColor = Color3.fromRGB(77, 166, 255),
		Description = "Pet pemula lucu + peluang 0,01% SECRET Dewa Kasur!",
	},
	{
		Id = "Egg_Galaksi",
		Name = "Telur Galaksi",
		Cost = 3500,
		ModelName = "Egg_T2_Galaksi",
		CustomPool = {
			{ PetId = "AlienHijau", Weight = 64.0, Evolve = 0 },
			{ PetId = "NagaMini", Weight = 27.0, Evolve = 0 },
			{ PetId = "BintangKomet", Weight = 7.5, Evolve = 0 },
			{ PetId = "RajaGalaksi", Weight = 1.49, Evolve = 0 },
			{ PetId = "NagaKosmik", Weight = 0.01, Evolve = 0 }, -- 0.01% SECRET CHASE!
		},
		ShellColor = Color3.fromRGB(82, 34, 158),
		SpotColor = Color3.fromRGB(255, 205, 65),
		AccentColor = Color3.fromRGB(195, 105, 255),
		Description = "Pet kosmik langka + peluang 0,01% Naga Kosmik!",
	},
	{
		Id = "Egg_VIP_Robux",
		Name = "Telur Cyber VIP",
		Cost = 0,
		RobuxPrice = 49,
		ProductId = 0, -- Isi DevProduct ID R$49 dari Creator Hub saat publish (0 = gratis tes Studio!)
		ModelName = "Egg_T2_Galaksi",
		CustomPool = {
			{ PetId = "NagaMini", Weight = 60.0, Evolve = 0 },
			{ PetId = "BintangKomet", Weight = 30.0, Evolve = 0 },
			{ PetId = "RajaGalaksi", Weight = 8.95, Evolve = 0 },
			{ PetId = "NagaKosmik", Weight = 1.0, Evolve = 0 },
			{ PetId = "DewaKasur", Weight = 0.05, Evolve = 0 }, -- 0.05% MYTHIC!
		},
		ShellColor = Color3.fromRGB(48, 224, 255),
		SpotColor = Color3.fromRGB(255, 92, 188),
		AccentColor = Color3.fromRGB(56, 232, 255),
		Description = "💎 Robux VIP! Dijamin EPIC+ & peluang 0,05% Dewa Kasur!",
	},
	{
		Id = "Egg_Mythic",
		Name = "Telur Mythic Sultan",
		Cost = 0,
		RobuxPrice = 99,
		ProductId = 0, -- Isi DevProduct ID R$99 dari Creator Hub saat publish (0 = gratis tes Studio!)
		ModelName = "Egg_T3_Mythic",
		CustomPool = {
			{ PetId = "RajaGalaksi", Weight = 68.0, Evolve = 0 },
			{ PetId = "NagaKosmik", Weight = 28.9, Evolve = 0 },
			{ PetId = "DewaKasur", Weight = 3.0, Evolve = 0 },
			{ PetId = "DewaKasur", Weight = 0.10, Evolve = 1 }, -- 0.10% GOLDEN DEWA!
		},
		ShellColor = Color3.fromRGB(255, 205, 58),
		SpotColor = Color3.fromRGB(0, 240, 255),
		AccentColor = Color3.fromRGB(255, 192, 48),
		Description = "👑 Eksklusif Robux! Dijamin LEGENDARY+ & 0,10% GOLDEN Dewa!",
	},
	{
		Id = "Egg_Godly_Robux",
		Name = "Telur Godly Aura",
		Cost = 0,
		RobuxPrice = 249,
		ProductId = 0, -- Isi DevProduct ID R$249 dari Creator Hub saat publish (0 = gratis tes Studio!)
		ModelName = "Egg_T3_Mythic",
		CustomPool = {
			{ PetId = "RajaGalaksi", Weight = 64.0, Evolve = 1 }, -- ✨ GOLDEN x7.5!
			{ PetId = "NagaKosmik", Weight = 31.5, Evolve = 1 },  -- ✨ GOLDEN x10.5!
			{ PetId = "DewaKasur", Weight = 4.49, Evolve = 1 },   -- ✨ GOLDEN x15.0!
			{ PetId = "DewaKasur", Weight = 0.01, Evolve = 2 },   -- 🌈 0.01% RAINBOW DEWA x22.5!!
		},
		ShellColor = Color3.fromRGB(255, 86, 185),
		SpotColor = Color3.fromRGB(255, 224, 72),
		AccentColor = Color3.fromRGB(255, 92, 210),
		Description = "🌈 AUTO GOLDEN! Kejar 0,01% 🌈 RAINBOW Dewa Kasur (x22,5)!",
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

-- 🍀 TOTAL LUCK MULTIPLIER (Stacks VIP, Rebirths, Lucky Passes & Active Luck Potions!)
function BounceConfig.ComputeTotalLuckMultiplier(
	hasLuckyPass: boolean,
	hasSuperLuckyPass: boolean,
	hasVIP: boolean,
	rebirths: number,
	activePotionMult: number?
): number
	local base = 1.0
	if hasVIP == true then
		base += 0.50 -- VIP gives +50% base Luck!
	end
	local safeRebirths = if type(rebirths) == "number" then math.max(rebirths, 0) else 0
	base += safeRebirths * 0.25 -- Every Rebirth gives +25% permanent Luck!
	if hasLuckyPass then
		base *= 2.0
	end
	if hasSuperLuckyPass then
		base *= 4.0
	end
	local pot = if type(activePotionMult) == "number" and activePotionMult > 1.0 then activePotionMult else 1.0
	return base * pot
end

function BounceConfig.GetEggPrizeTable(eggId: string, luckMult: number?): { EggPrizeEntry }
	local egg = BounceConfig.GetEggDef(eggId)
	local raw: { { PetDef: PetDef, Weight: number, Evolve: number } } = {}
	local totalW = 0
	local effLuck = if type(luckMult) == "number" and luckMult > 1.0 then luckMult else 1.0

	local function applyLuckWeight(baseW: number, rarity: string, evolve: number): number
		if effLuck <= 1.001 then
			return baseW
		end
		if evolve >= 2 or rarity == "MYTHIC" then
			return baseW * (effLuck ^ 1.08)
		elseif evolve == 1 or rarity == "LEGENDARY" then
			return baseW * (effLuck ^ 0.95)
		elseif rarity == "EPIC" then
			return baseW * (1 + (effLuck - 1) * 0.70)
		elseif rarity == "RARE" then
			return baseW * (1 + (effLuck - 1) * 0.35)
		end
		return baseW
	end

	if egg and egg.CustomPool then
		for _, entry in ipairs(egg.CustomPool) do
			local pDef = BounceConfig.GetPetDef(entry.PetId)
			if pDef then
				local w = applyLuckWeight(entry.Weight, pDef.Rarity, entry.Evolve)
				table.insert(raw, { PetDef = pDef, Weight = w, Evolve = entry.Evolve })
				totalW += w
			end
		end
	else
		for _, pDef in ipairs(BounceConfig.PETS) do
			if pDef.EggId == eggId then
				local w = applyLuckWeight(pDef.Weight, pDef.Rarity, 0)
				table.insert(raw, { PetDef = pDef, Weight = w, Evolve = 0 })
				totalW += w
			end
		end
	end

	local out: { EggPrizeEntry } = {}
	for _, item in ipairs(raw) do
		local evTag = BounceConfig.GetPetEvolveLabel(item.Evolve)
		local displayName = if evTag ~= "" then (evTag .. " " .. item.PetDef.Name) else item.PetDef.Name
		table.insert(out, {
			PetId = item.PetDef.Id,
			Name = displayName,
			Icon = item.PetDef.Icon,
			Rarity = item.PetDef.Rarity,
			Weight = item.Weight,
			Evolve = item.Evolve,
			Percent = (item.Weight / math.max(totalW, 0.0001)) * 100,
		})
	end
	return out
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

function BounceConfig.GetGravityForMeters(meters: number): GravityZone
	local current: GravityZone = BounceConfig.GRAVITY_ZONES[1]
	for _, gz in ipairs(BounceConfig.GRAVITY_ZONES) do
		if meters >= gz.MinMeters then
			current = gz
		else
			break
		end
	end
	return current
end

function BounceConfig.GetFlightDuration(apexMeters: number): number
	local scaled = BounceConfig.MIN_FLIGHT_DURATION + math.log10(1 + math.max(apexMeters, 1)) * 0.68
	return math.clamp(scaled, BounceConfig.MIN_FLIGHT_DURATION, BounceConfig.MAX_FLIGHT_DURATION)
end

-- Smooth high-altitude visual compression:
-- Linear 0..500m (exact 3.0 studs/m for Bedroom Roof & early sky), smooth sublinear compression above 500m
-- so 50,000m sits cleanly at ~13,340 studs instead of 175,000+ studs (ZERO float jitter or streaming stalls!)
function BounceConfig.MetersToStuds(meters: number): number
	local m = math.max(0, meters)
	if m <= 500 then
		return m * 3.0
	end
	return 1500 + ((m - 500) ^ 0.62) * 14.5
end

return BounceConfig
