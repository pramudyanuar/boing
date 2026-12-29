--!strict

export type UpgradeCardDef = {
	Id: string,
	Title: string,
	ShortName: string,
	Icon: string,
	Description: string,
	Rarity: "COMMON" | "RARE" | "EPIC" | "CURSED",
	AccentColor: Color3,
	MaxStacks: number?,
}

-- Semua 12 Kartu Roguelike sesuai GDD BOING! Bounce to Space
local UpgradeCards: { UpgradeCardDef } = {
	{
		Id = "PerEkstra",
		Title = "Per Ekstra",
		ShortName = "Per",
		Icon = "🌀",
		Description = "Pantulan +35% pada kekuatan kasur per tumpukan. Tanpa risiko!",
		Rarity = "COMMON",
		AccentColor = Color3.fromRGB(80, 245, 150),
	},
	{
		Id = "BakarKasur",
		Title = "Bakar Kasur",
		ShortName = "Api 3x",
		Icon = "🔥",
		Description = "Skor & XP x3! TAPI sekali MISS tanpa tameng langsung gosong & GAME OVER!",
		Rarity = "CURSED",
		AccentColor = Color3.fromRGB(255, 95, 50),
		MaxStacks = 1,
	},
	{
		Id = "TumpukKasur",
		Title = "Tumpuk Kasur",
		ShortName = "Tameng",
		Icon = "🛡️",
		Description = "Tameng untuk menahan 1x MISS (termasuk Bakar Kasur). Habis setelah dipakai.",
		Rarity = "RARE",
		AccentColor = Color3.fromRGB(100, 195, 255),
	},
	{
		Id = "BantalRoket",
		Title = "Bantal Roket",
		ShortName = "Roket",
		Icon = "🚀",
		Description = "Tahan tombol di udara untuk naik lebih tinggi! Bahan bakar terisi ulang di kasur.",
		Rarity = "EPIC",
		AccentColor = Color3.fromRGB(255, 130, 215),
	},
	{
		Id = "OverclockPegas",
		Title = "Overclock Pegas",
		ShortName = "Overclock",
		Icon = "⚡",
		Description = "Kecepatan x1,4 & Skor +50%, tapi zona PERFECT jadi lebih sempit.",
		Rarity = "RARE",
		AccentColor = Color3.fromRGB(255, 215, 65),
		MaxStacks = 3,
	},
	{
		Id = "HokiBintang",
		Title = "Hoki Bintang",
		ShortName = "Crit",
		Icon = "⭐",
		Description = "Peluang Critical +15% (Skor x5 + efek teks warna pelangi!).",
		Rarity = "EPIC",
		AccentColor = Color3.fromRGB(190, 125, 255),
		MaxStacks = 5,
	},
	{
		Id = "SepatuLengket",
		Title = "Sepatu Lengket",
		ShortName = "Lengket",
		Icon = "👟",
		Description = "Zona PERFECT +25% lebih lebar, tapi Skor -10% per tumpukan.",
		Rarity = "COMMON",
		AccentColor = Color3.fromRGB(115, 235, 210),
		MaxStacks = 4,
	},
	{
		Id = "KasurKembar",
		Title = "Kasur Kembar",
		ShortName = "Kembar",
		Icon = "🛏️",
		Description = "PERFECT dihitung +2 poin combo! TAPI GOOD menjadi 0 poin combo.",
		Rarity = "EPIC",
		AccentColor = Color3.fromRGB(125, 185, 255),
		MaxStacks = 1,
	},
	{
		Id = "BalonUlangTahun",
		Title = "Balon Ulang Tahun",
		ShortName = "Balon",
		Icon = "🎈",
		Description = "Jatuh melambat agar ada waktu bernapas, tapi XP -20%.",
		Rarity = "COMMON",
		AccentColor = Color3.fromRGB(255, 140, 175),
		MaxStacks = 2,
	},
	{
		Id = "MagnetKoin",
		Title = "Magnet Koin",
		ShortName = "Magnet",
		Icon = "🧲",
		Description = "Menarik koin yang melayang di langit lebih luas (+50% bonus koin langit).",
		Rarity = "COMMON",
		AccentColor = Color3.fromRGB(255, 210, 70),
		MaxStacks = 3,
	},
	{
		Id = "JamWeker",
		Title = "Jam Weker",
		ShortName = "Weker",
		Icon = "⏰",
		Description = "Gerak lambat selama 5 detik setiap kali Level Up! (Maksimal 1 tumpukan).",
		Rarity = "RARE",
		AccentColor = Color3.fromRGB(165, 235, 120),
		MaxStacks = 1,
	},
	{
		Id = "MimpiBuruk",
		Title = "Mimpi Buruk",
		ShortName = "Mimpi x4",
		Icon = "👁️",
		Description = "Skor x4! TAPI layar gelap berkabut & penanda timing sesekali hilang!",
		Rarity = "CURSED",
		AccentColor = Color3.fromRGB(175, 70, 255),
		MaxStacks = 1,
	},
}

local UpgradeCardsModule = {}
UpgradeCardsModule.List = UpgradeCards

function UpgradeCardsModule.GetById(cardId: string): UpgradeCardDef?
	for _, card in ipairs(UpgradeCards) do
		if card.Id == cardId then
			return card
		end
	end
	return nil
end

function UpgradeCardsModule.RollRandom(count: number, currentStacks: { [string]: number }): { UpgradeCardDef }
	local pool: { UpgradeCardDef } = {}
	for _, card in ipairs(UpgradeCards) do
		local owned = currentStacks[card.Id] or 0
		if card.MaxStacks == nil or owned < card.MaxStacks then
			table.insert(pool, card)
		end
	end

	if #pool == 0 then
		pool = table.clone(UpgradeCards)
	end

	local rng = Random.new()
	local chosen: { UpgradeCardDef } = {}
	for _ = 1, math.min(count, #pool) do
		local idx = rng:NextInteger(1, #pool)
		table.insert(chosen, pool[idx])
		table.remove(pool, idx)
	end
	return chosen
end

return UpgradeCardsModule
