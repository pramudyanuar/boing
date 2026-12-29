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
}

local AudioManager = {}

-- Musical C-Major Pentatonic pitch ratios (clean, joyful arcade feel)
local PENTATONIC_SCALE = { 1.0, 1.122, 1.26, 1.498, 1.682, 2.0, 2.245, 2.52 }

-- Procedural cozy arpeggio patterns (indices into PENTATONIC_SCALE; 0 = rest)
local PATTERNS: { [MusicMood]: { Bpm: number, Notes: { number }, BasePitch: number, Vol: number } } = {
	Lobby = {
		Bpm = 94,
		Notes = { 1, 0, 3, 0, 4, 0, 3, 2, 1, 0, 5, 0, 4, 0, 3, 0 },
		BasePitch = 0.78,
		Vol = 0.11,
	},
	Bounce = {
		Bpm = 124,
		Notes = { 1, 3, 4, 5, 6, 5, 4, 3, 2, 4, 5, 6, 8, 6, 5, 4 },
		BasePitch = 0.92,
		Vol = 0.13,
	},
	Space = {
		Bpm = 108,
		Notes = { 5, 0, 6, 8, 0, 6, 5, 0, 4, 0, 6, 7, 0, 8, 6, 0 },
		BasePitch = 1.05,
		Vol = 0.12,
	},
	Fever = {
		Bpm = 148,
		Notes = { 1, 4, 5, 6, 8, 6, 5, 4, 3, 5, 6, 8, 7, 8, 6, 5 },
		BasePitch = 1.0,
		Vol = 0.15,
	},
}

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

	-- Core SFX instances
	local bounceSound = makeSound("BounceJumpSFX", BounceConfig.SOUNDS.Bounce, 0.72, sfxGroup)
	local perfectSound = makeSound("PerfectChimeSFX", BounceConfig.SOUNDS.PerfectChime, 0.62, sfxGroup)
	local perfectSparkle = makeSound("PerfectSparkleSFX", BounceConfig.SOUNDS.PerfectChime, 0.35, sfxGroup)
	local missSound = makeSound("MissThudSFX", BounceConfig.SOUNDS.MissThud, 0.72, sfxGroup)
	local coinSound = makeSound("CoinPickupSFX", BounceConfig.SOUNDS.CoinPickup, 0.42, sfxGroup)
	local milestoneSound = makeSound("MilestoneSFX", BounceConfig.SOUNDS.Milestone, 0.65, sfxGroup)
	local shieldSound = makeSound("ShieldBreakSFX", BounceConfig.SOUNDS.ShieldBreak, 0.75, sfxGroup)
	local levelUpSound = makeSound("LevelUpSFX", BounceConfig.SOUNDS.LevelUp, 0.72, sfxGroup)
	local gameOverSound = makeSound("GameOverSFX", BounceConfig.SOUNDS.GameOver, 0.80, sfxGroup)
	local uiClickSound = makeSound("UIClickSFX", BounceConfig.SOUNDS.PerfectChime, 0.28, sfxGroup)
	local shopBuySound = makeSound("ShopBuySFX", BounceConfig.SOUNDS.LevelUp, 0.58, sfxGroup)
	local airStuntSound = makeSound("AirStuntSFX", BounceConfig.SOUNDS.Bounce, 0.65, sfxGroup)

	-- Looping wind/rocket ambience layers
	local windLoop = makeSound("SkyWindLoop", BounceConfig.SOUNDS.ShieldBreak, 0, bgmGroup, true)
	windLoop.PlaybackSpeed = 0.55

	local rocketLoop = makeSound("RocketThrustLoop", BounceConfig.SOUNDS.Milestone, 0, sfxGroup, true)
	rocketLoop.PlaybackSpeed = 1.65

	-- Procedural BGM voice pool (2 alternating chime voices so notes never clip abruptly)
	local bgmVoices = {
		makeSound("BGMVoiceA", BounceConfig.SOUNDS.PerfectChime, 0.11, bgmGroup),
		makeSound("BGMVoiceB", BounceConfig.SOUNDS.PerfectChime, 0.11, bgmGroup),
	}
	local voiceIdx = 1
	local stepIndex = 0
	local stepAccum = 0
	local currentMood: MusicMood = "Lobby"

	local function refreshGroupVolumes(): ()
		local targetBgm = if not musicEnabled then 0 elseif isDucked then 0.42 else 1.0
		local targetSfx = if sfxEnabled then 1.0 else 0
		TweenService:Create(bgmGroup, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Volume = targetBgm,
		}):Play()
		sfxGroup.Volume = targetSfx
	end

	local handle = {} :: AudioManagerHandle

	function handle:SetMusicEnabled(enabled: boolean)
		musicEnabled = enabled
		refreshGroupVolumes()
		if not enabled then
			windLoop:Stop()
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
		-- 1. Select dynamic BGM mood
		local nextMood: MusicMood = "Lobby"
		if isBouncing then
			if isFever then
				nextMood = "Fever"
			elseif altitudeMeters >= 10000 then
				nextMood = "Space"
			else
				nextMood = "Bounce"
			end
		end
		if nextMood ~= currentMood then
			currentMood = nextMood
			stepIndex = 0
			stepAccum = 0
		end

		-- 2. Procedural subtle pentatonic arpeggio BGM
		if musicEnabled then
			local pat = PATTERNS[currentMood]
			local stepSec = 60 / (pat.Bpm * 2) -- eighth-note pulse
			stepAccum += dt
			if stepAccum >= stepSec then
				stepAccum -= stepSec
				stepIndex = (stepIndex % #pat.Notes) + 1
				local noteIdx = pat.Notes[stepIndex]
				if noteIdx > 0 then
					local ratio = PENTATONIC_SCALE[noteIdx] or 1.0
					local voice = bgmVoices[voiceIdx]
					voiceIdx = (voiceIdx % #bgmVoices) + 1
					voice.PlaybackSpeed = math.clamp(pat.BasePitch * ratio, 0.5, 2.6)
					-- Soft accent on downbeats (step 1, 5, 9, 13)
					local accent = if ((stepIndex - 1) % 4 == 0) then 1.18 else 0.85
					voice.Volume = pat.Vol * accent
					voice:Play()
				end
			end

			-- 3. Subtle altitude wind ambience (fades in above 300m, deepens in space)
			local windIntensity = if isBouncing and altitudeMeters > 300
				then math.clamp((altitudeMeters - 300) / 3000, 0, 1)
				else 0
			if windIntensity > 0.02 then
				if not windLoop.IsPlaying then
					windLoop:Play()
				end
				local targetPitch = if altitudeMeters >= 10000 then 0.35 else (0.50 + windIntensity * 0.45)
				local targetVol = if altitudeMeters >= 10000 then 0.06 else (windIntensity * 0.12)
				windLoop.PlaybackSpeed += (targetPitch - windLoop.PlaybackSpeed) * math.min(dt * 4, 1)
				windLoop.Volume += (targetVol - windLoop.Volume) * math.min(dt * 4, 1)
			elseif windLoop.IsPlaying then
				windLoop.Volume = math.max(0, windLoop.Volume - dt * 0.4)
				if windLoop.Volume <= 0.005 then
					windLoop:Stop()
				end
			end
		end

		-- 4. Rocket Pillow continuous thrust loop
		if isRocketThrusting and sfxEnabled then
			if not rocketLoop.IsPlaying then
				rocketLoop:Play()
			end
			rocketLoop.Volume += (0.26 - rocketLoop.Volume) * math.min(dt * 10, 1)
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
			bounceSound.PlaybackSpeed = math.clamp(0.95 + math.min(comboCount, 20) * 0.04, 0.95, 1.9)
			bounceSound:Play()
			perfectSound.PlaybackSpeed = math.clamp(notePitch * (if isCritical then 1.15 else 1.0), 0.9, 2.6)
			perfectSound:Play()
			if isCritical then
				task.delay(0.06, function()
					perfectSparkle.PlaybackSpeed = math.clamp(notePitch * 1.5, 1.2, 2.8)
					perfectSparkle:Play()
				end)
			end
		elseif grade == "GOOD" then
			bounceSound.PlaybackSpeed = math.clamp(0.92 + math.min(comboCount, 20) * 0.03, 0.92, 1.75)
			bounceSound:Play()
			if isCritical then
				perfectSound.PlaybackSpeed = notePitch * 1.1
				perfectSound:Play()
			end
		elseif grade == "SHIELDED" then
			shieldSound.PlaybackSpeed = 1.25
			shieldSound:Play()
			bounceSound.PlaybackSpeed = 1.05
			bounceSound:Play()
		else
			missSound.PlaybackSpeed = 0.72
			missSound:Play()
		end
	end

	function handle:PlayCoin(comboBoost: number?)
		local boost = math.clamp((comboBoost or 0) * 0.04, 0, 0.5)
		coinSound.PlaybackSpeed = 1.35 + boost
		coinSound:Play()
	end

	function handle:PlayMilestone()
		milestoneSound.PlaybackSpeed = 1.2
		milestoneSound:Play()
		task.delay(0.08, function()
			perfectSparkle.PlaybackSpeed = 2.0
			perfectSparkle:Play()
		end)
	end

	function handle:PlayLevelUp()
		levelUpSound.PlaybackSpeed = 1.15
		levelUpSound:Play()
		task.delay(0.1, function()
			perfectSound.PlaybackSpeed = 1.68
			perfectSound:Play()
		end)
	end

	function handle:PlayGameOver()
		gameOverSound.PlaybackSpeed = 1.0
		gameOverSound:Play()
	end

	function handle:PlayUIClick()
		uiClickSound.PlaybackSpeed = 1.75
		uiClickSound:Play()
	end

	function handle:PlayShopBuy()
		shopBuySound.PlaybackSpeed = 1.22
		shopBuySound:Play()
		task.delay(0.09, function()
			perfectSparkle.PlaybackSpeed = 2.24
			perfectSparkle:Play()
		end)
	end

	function handle:PlayShopError()
		missSound.PlaybackSpeed = 0.85
		missSound:Play()
	end

	function handle:PlayCardPick()
		perfectSound.PlaybackSpeed = 1.45
		perfectSound:Play()
		task.delay(0.07, function()
			perfectSparkle.PlaybackSpeed = 2.0
			perfectSparkle:Play()
		end)
	end

	function handle:PlayAirStunt()
		airStuntSound.PlaybackSpeed = 1.55
		airStuntSound:Play()
		perfectSound.PlaybackSpeed = 1.68
		perfectSound:Play()
	end

	return handle
end

return AudioManager
