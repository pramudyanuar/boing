--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))

export type MusicMood = "Lobby" | "Bounce" | "Space" | "Fever"
export type JudgmentGrade = "PERFECT" | "GOOD" | "MISS" | "SHIELDED"

export type AudioManagerHandle = {
	SetMusicEnabled: (self: AudioManagerHandle, enabled: boolean) -> (),
	SetSfxEnabled: (self: AudioManagerHandle, enabled: boolean) -> (),
	IsMusicEnabled: (self: AudioManagerHandle) -> boolean,
	IsSfxEnabled: (self: AudioManagerHandle) -> boolean,
	SetDucked: (self: AudioManagerHandle, ducked: boolean) -> (),
	Update: (self: AudioManagerHandle, dt: number, isBouncing: boolean, altitudeMeters: number, isFever: boolean, isRocketThrusting: boolean) -> (),
	PlayBounce: (self: AudioManagerHandle, grade: JudgmentGrade, comboCount: number, isCritical: boolean) -> (),
	PlayCoin: (self: AudioManagerHandle, comboBoost: number?) -> (),
	PlayMilestone: (self: AudioManagerHandle) -> (),
	PlayLevelUp: (self: AudioManagerHandle) -> (),
	PlayGameOver: (self: AudioManagerHandle) -> (),
	PlayUIClick: (self: AudioManagerHandle) -> (),
	PlayShopBuy: (self: AudioManagerHandle) -> (),
	PlayShopError: (self: AudioManagerHandle) -> (),
	PlayCardPick: (self: AudioManagerHandle) -> (),
	PlayAirStunt: (self: AudioManagerHandle) -> (),
	PlayHatchTick: (self: AudioManagerHandle, progress01: number) -> (),
	PlayHatchReveal: (self: AudioManagerHandle, rarity: string) -> (),
	PlayImpactDrop: (self: AudioManagerHandle) -> (),
}

local AudioManager = {}

-- Sparkling 10-step ascending C-Major Pentatonic scale (Do-Re-Mi-Sol-La-Do'-Re'-Mi'-Sol'-Do''!)
local PENTATONIC_SCALE = { 1.0, 1.122, 1.260, 1.498, 1.682, 2.0, 2.12, 2.24, 2.38, 2.52 }

local function getOrCreateSoundGroup(name: string): SoundGroup
	local existing = SoundService:FindFirstChild(name)
	if existing and existing:IsA("SoundGroup") then
		return existing
	end
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Volume = 1.0
	group.Parent = SoundService
	return group
end

local function makeSound(name: string, soundId: string, volume: number, group: SoundGroup, looped: boolean?): Sound
	local old = SoundService:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = soundId
	sound.Volume = volume
	sound.Looped = looped == true
	sound.SoundGroup = group
	sound.Parent = SoundService
	return sound
end

function AudioManager.Create(): AudioManagerHandle
	local bgmGroup = getOrCreateSoundGroup("BOING_BGM")
	local sfxGroup = getOrCreateSoundGroup("BOING_SFX")

	local musicEnabled = true
	local sfxEnabled = true
	local isDucked = false

	-- 3 Full Seamlessly-Looping Studio Soundtracks (Cozy Lobby, Upbeat Bounce, Dreamy Space!)
	local bgmLobby = makeSound("BGM_Lobby", BounceConfig.SOUNDS.BgmLobby, 0.34, bgmGroup, true)
	local bgmBounce = makeSound("BGM_Bounce", BounceConfig.SOUNDS.BgmBounce, 0, bgmGroup, true)
	local bgmSpace = makeSound("BGM_Space", BounceConfig.SOUNDS.BgmSpace, 0, bgmGroup, true)

	local bgmTracks: { [string]: Sound } = {
		Lobby = bgmLobby,
		Bounce = bgmBounce,
		Space = bgmSpace,
	}

	-- Start Lobby music immediately (plus verified modern Roblox built-in SFX fallback if private cloud Audio isn't authorized yet!)
	bgmLobby:Play()
	task.delay(3.5, function()
		if coinSound.TimeLength <= 0 then
			coinSound.SoundId = "rbxasset://sounds/volume_slider.ogg"
			shopBuySound.SoundId = "rbxasset://sounds/volume_slider.ogg"
		end
		if perfectSound.TimeLength <= 0 then
			perfectSound.SoundId = "rbxasset://sounds/volume_slider.ogg"
			perfectSparkle.SoundId = "rbxasset://sounds/volume_slider.ogg"
		end
		if uiClickSound.TimeLength <= 0 then
			uiClickSound.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3"
		end
	end)

	-- Core Crisp SFX instances
	local bounceSound = makeSound("BounceJumpSFX", BounceConfig.SOUNDS.Bounce, 0.58, sfxGroup)
	local perfectSound = makeSound("PerfectChimeSFX", BounceConfig.SOUNDS.PerfectChime, 0.56, sfxGroup)
	local perfectSparkle = makeSound("PerfectSparkleSFX", BounceConfig.SOUNDS.PerfectChime, 0.32, sfxGroup)
	local missSound = makeSound("MissThudSFX", BounceConfig.SOUNDS.MissThud, 0.65, sfxGroup)
	local coinSound = makeSound("CoinPickupSFX", BounceConfig.SOUNDS.CoinPickup, 0.45, sfxGroup)
	local milestoneSound = makeSound("MilestoneSFX", BounceConfig.SOUNDS.Milestone, 0.52, sfxGroup)
	local shieldSound = makeSound("ShieldBreakSFX", BounceConfig.SOUNDS.ShieldBreak, 0.65, sfxGroup)
	local levelUpSound = makeSound("LevelUpSFX", BounceConfig.SOUNDS.LevelUp, 0.62, sfxGroup)
	local gameOverSound = makeSound("GameOverSFX", BounceConfig.SOUNDS.GameOver, 0.72, sfxGroup)
	local uiClickSound = makeSound("UIClickSFX", BounceConfig.SOUNDS.UIClick, 0.42, sfxGroup)
	local shopBuySound = makeSound("ShopBuySFX", BounceConfig.SOUNDS.CoinPickup, 0.55, sfxGroup)
	local airStuntSound = makeSound("AirStuntSFX", BounceConfig.SOUNDS.Bounce, 0.58, sfxGroup)

	-- Rocket Pillow continuous wind-whoosh thrust loop (smooth jet wind, NO explosion spam!)
	local rocketLoop = makeSound("RocketThrustLoop", BounceConfig.SOUNDS.RocketWhoosh or "rbxasset://sounds/action_falling.ogg", 0, sfxGroup, true)
	rocketLoop.PlaybackSpeed = 1.45

	local function refreshGroupVolumes(): ()
		local targetBgm = if not musicEnabled then 0 elseif isDucked then 0.42 else 1.0
		local targetSfx = if sfxEnabled then 1.0 else 0
		TweenService:Create(bgmGroup, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Volume = targetBgm,
		}):Play()
		sfxGroup.Volume = targetSfx
	end

	local handle = {} :: AudioManagerHandle

	function handle:SetMusicEnabled(enabled: boolean)
		musicEnabled = enabled
		refreshGroupVolumes()
		if not enabled then
			for _, snd in pairs(bgmTracks) do
				if snd.IsPlaying then
					snd:Pause()
				end
			end
		else
			if not bgmLobby.IsPlaying and not bgmBounce.IsPlaying and not bgmSpace.IsPlaying then
				bgmLobby:Play()
			end
		end
	end

	function handle:SetSfxEnabled(enabled: boolean)
		sfxEnabled = enabled
		refreshGroupVolumes()
		if not enabled then
			rocketLoop:Stop()
		end
	end

	function handle:IsMusicEnabled(): boolean
		return musicEnabled
	end

	function handle:IsSfxEnabled(): boolean
		return sfxEnabled
	end

	function handle:SetDucked(ducked: boolean)
		if isDucked == ducked then
			return
		end
		isDucked = ducked
		refreshGroupVolumes()
	end

	function handle:Update(dt: number, isBouncing: boolean, altitudeMeters: number, isFever: boolean, isRocketThrusting: boolean)
		-- 1. Select active soundtrack & smoothly crossfade between Lobby / Bounce / Space!
		local activeKey = "Lobby"
		if isBouncing then
			if altitudeMeters >= 10000 and not isFever then
				activeKey = "Space"
			else
				activeKey = "Bounce"
			end
		end

		if musicEnabled then
			local fadeRate = math.min(dt * 2.4, 1)
			for key, snd in pairs(bgmTracks) do
				local targetVol = if key == activeKey then (if isFever then 0.40 else 0.34) else 0
				if targetVol > 0 and not snd.IsPlaying then
					snd:Play()
				end
				snd.Volume += (targetVol - snd.Volume) * fadeRate
				if targetVol == 0 and snd.Volume < 0.008 and snd.IsPlaying then
					snd.Volume = 0
					snd:Pause()
				end
			end
			-- Gentle energetic speed lift during Fever Mode!
			local targetPitch = if isFever then 1.06 else 1.0
			bgmBounce.PlaybackSpeed += (targetPitch - bgmBounce.PlaybackSpeed) * math.min(dt * 4, 1)
		end

		-- 2. Rocket Pillow continuous thrust loop
		if isRocketThrusting and sfxEnabled then
			if not rocketLoop.IsPlaying then
				rocketLoop:Play()
			end
			rocketLoop.Volume += (0.20 - rocketLoop.Volume) * math.min(dt * 10, 1)
		elseif rocketLoop.IsPlaying then
			rocketLoop.Volume = math.max(0, rocketLoop.Volume - dt * 1.6)
			if rocketLoop.Volume <= 0.01 then
				rocketLoop:Stop()
			end
		end
	end

	function handle:PlayBounce(grade: JudgmentGrade, comboCount: number, isCritical: boolean)
		local scaleIdx = ((math.max(comboCount, 1) - 1) % #PENTATONIC_SCALE) + 1
		local notePitch = PENTATONIC_SCALE[scaleIdx]

		if grade == "PERFECT" then
			bounceSound.PlaybackSpeed = math.clamp(0.96 + math.min(comboCount, 16) * 0.025, 0.96, 1.4)
			bounceSound:Play()
			perfectSound.PlaybackSpeed = math.clamp(notePitch * (if isCritical then 1.12 else 1.0), 0.95, 1.65)
			perfectSound:Play()
			if isCritical then
				task.delay(0.07, function()
					perfectSparkle.PlaybackSpeed = math.clamp(notePitch * 1.25, 1.1, 1.8)
					perfectSparkle:Play()
				end)
			end
		elseif grade == "GOOD" then
			bounceSound.PlaybackSpeed = math.clamp(0.94 + math.min(comboCount, 16) * 0.02, 0.94, 1.35)
			bounceSound:Play()
			if isCritical then
				perfectSound.PlaybackSpeed = notePitch
				perfectSound:Play()
			end
		elseif grade == "SHIELDED" then
			shieldSound.PlaybackSpeed = 1.18
			shieldSound:Play()
			bounceSound.PlaybackSpeed = 1.02
			bounceSound:Play()
		else
			missSound.PlaybackSpeed = 0.78
			missSound:Play()
		end
	end

	function handle:PlayCoin(comboBoost: number?)
		local boost = math.clamp((comboBoost or 0) * 0.03, 0, 0.35)
		coinSound.PlaybackSpeed = 1.0 + boost
		coinSound:Play()
	end

	function handle:PlayMilestone()
		levelUpSound.PlaybackSpeed = 1.18
		levelUpSound:Play()
		for i, pitch in ipairs({ 1.0, 1.26, 1.50 }) do
			task.delay((i - 1) * 0.08, function()
				perfectSound.PlaybackSpeed = pitch
				perfectSound:Play()
			end)
		end
	end

	-- Crisp punchy pop + sparkling chime for 18m Roof Shatter & Sky Boss Smash (NO loud bomb explosion!)
	function handle:PlayImpactDrop()
		bounceSound.PlaybackSpeed = 0.72
		bounceSound:Play()
		shieldSound.PlaybackSpeed = 1.45
		shieldSound:Play()
		task.delay(0.06, function()
			perfectSparkle.PlaybackSpeed = 1.45
			perfectSparkle:Play()
		end)
		task.delay(0.13, function()
			perfectSound.PlaybackSpeed = 1.68
			perfectSound:Play()
		end)
	end

	function handle:PlayLevelUp()
		levelUpSound.PlaybackSpeed = 1.12
		levelUpSound:Play()
		task.delay(0.09, function()
			perfectSound.PlaybackSpeed = 1.35
			perfectSound:Play()
		end)
	end

	function handle:PlayGameOver()
		gameOverSound.PlaybackSpeed = 1.0
		gameOverSound:Play()
	end

	function handle:PlayUIClick()
		uiClickSound.PlaybackSpeed = 1.0
		uiClickSound:Play()
	end

	function handle:PlayShopBuy()
		shopBuySound.PlaybackSpeed = 1.12
		shopBuySound:Play()
		task.delay(0.09, function()
			perfectSound.PlaybackSpeed = 1.26
			perfectSound:Play()
		end)
	end

	function handle:PlayShopError()
		missSound.PlaybackSpeed = 0.85
		missSound:Play()
	end

	function handle:PlayCardPick()
		perfectSound.PlaybackSpeed = 1.18
		perfectSound:Play()
	end

	function handle:PlayAirStunt()
		airStuntSound.PlaybackSpeed = 1.35
		airStuntSound:Play()
		perfectSound.PlaybackSpeed = 1.26
		perfectSound:Play()
	end

	function handle:PlayHatchTick(progress01: number)
		local p = math.clamp(progress01, 0, 1)
		uiClickSound.PlaybackSpeed = 0.78 + p * 0.95
		uiClickSound:Play()
		if p > 0.45 then
			bounceSound.PlaybackSpeed = 0.95 + p * 0.55
			bounceSound:Play()
		end
	end

	function handle:PlayHatchReveal(rarity: string)
		if rarity == "MYTHIC" or rarity == "LEGENDARY" then
			levelUpSound.PlaybackSpeed = 1.12
			levelUpSound:Play()
			for i, pitch in ipairs({ 1.0, 1.26, 1.50, 1.88 }) do
				task.delay((i - 1) * 0.085, function()
					perfectSound.PlaybackSpeed = pitch
					perfectSound:Play()
				end)
			end
		elseif rarity == "EPIC" or rarity == "RARE" then
			levelUpSound.PlaybackSpeed = 1.12
			levelUpSound:Play()
			perfectSound.PlaybackSpeed = 1.25
			perfectSound:Play()
			task.delay(0.11, function()
				perfectSparkle.PlaybackSpeed = 1.55
				perfectSparkle:Play()
			end)
		else
			coinSound.PlaybackSpeed = 1.1
			coinSound:Play()
			perfectSound.PlaybackSpeed = 1.05
			perfectSound:Play()
		end
	end

	return handle
end

return AudioManager
