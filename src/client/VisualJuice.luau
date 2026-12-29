--!strict

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

export type FootStyle = "Normal" | "Combo" | "Fire" | "Rainbow"

export type VisualJuiceHandle = {
	AttachToCharacter: (self: VisualJuiceHandle, hrp: BasePart) -> (),
	Update: (
		self: VisualJuiceHandle,
		dt: number,
		hrp: BasePart,
		altitudeMeters: number,
		verticalDir: number,
		combo: number,
		hasFireCard: boolean,
		hasRainbowCard: boolean
	) -> (),
	BurstFoot: (self: VisualJuiceHandle, count: number, style: FootStyle) -> (),
	AddShake: (self: VisualJuiceHandle, trauma: number) -> (),
	GetShakeOffset: (self: VisualJuiceHandle, dt: number) -> Vector3,
	ResetToDaytime: (self: VisualJuiceHandle) -> (),
}

type ZoneLightingPreset = {
	MinMeters: number,
	ClockTime: number,
	Brightness: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	Density: number,
	Haze: number,
	Color: Color3,
	Decay: Color3,
}

local PRESETS: { ZoneLightingPreset } = {
	-- 1. 0m - 500m: Zona Langit Cerah (Warm Golden Afternoon — crisp diagonal 3D shadows!)
	{
		MinMeters = 0,
		ClockTime = 16.2,
		Brightness = 1.65,
		Ambient = Color3.fromRGB(98, 102, 126),
		OutdoorAmbient = Color3.fromRGB(132, 134, 152),
		Density = 0.22,
		Haze = 0.45,
		Color = Color3.fromRGB(215, 224, 245),
		Decay = Color3.fromRGB(145, 168, 225),
	},
	-- 2. 500m - 2.500m: Zona Awan & Pesawat
	{
		MinMeters = 500,
		ClockTime = 14.5,
		Brightness = 1.55,
		Ambient = Color3.fromRGB(108, 124, 145),
		OutdoorAmbient = Color3.fromRGB(135, 152, 172),
		Density = 0.26,
		Haze = 1.1,
		Color = Color3.fromRGB(195, 224, 255),
		Decay = Color3.fromRGB(135, 180, 230),
	},
	-- 3. 2.500m - 10.000m: Zona Stratosfer
	{
		MinMeters = 2500,
		ClockTime = 19.4,
		Brightness = 1.45,
		Ambient = Color3.fromRGB(40, 56, 110),
		OutdoorAmbient = Color3.fromRGB(48, 68, 128),
		Density = 0.28,
		Haze = 1.6,
		Color = Color3.fromRGB(28, 56, 135),
		Decay = Color3.fromRGB(10, 22, 68),
	},
	-- 4. 10.000m - 50.000m: Zona Luar Angkasa
	{
		MinMeters = 10000,
		ClockTime = 0.0,
		Brightness = 0.9,
		Ambient = Color3.fromRGB(28, 30, 52),
		OutdoorAmbient = Color3.fromRGB(32, 36, 62),
		Density = 0.04,
		Haze = 0.0,
		Color = Color3.fromRGB(8, 10, 22),
		Decay = Color3.fromRGB(4, 5, 12),
	},
	-- 5. 50.000m+: Zona Galaksi / True Ending
	{
		MinMeters = 50000,
		ClockTime = 0.0,
		Brightness = 1.15,
		Ambient = Color3.fromRGB(68, 40, 105),
		OutdoorAmbient = Color3.fromRGB(85, 55, 135),
		Density = 0.08,
		Haze = 0.7,
		Color = Color3.fromRGB(105, 52, 175),
		Decay = Color3.fromRGB(42, 16, 88),
	},
}

local VisualJuice = {}

local function getPresetIndex(altitudeMeters: number): number
	local idx = 1
	for i, preset in ipairs(PRESETS) do
		if altitudeMeters >= preset.MinMeters then
			idx = i
		else
			break
		end
	end
	return idx
end

local function ensureAtmosphereAndSky(): (Atmosphere, Sky, BloomEffect, SunRaysEffect, ColorCorrectionEffect, DepthOfFieldEffect?)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atm then
		atm = Instance.new("Atmosphere")
		atm.Offset = 0.25
		atm.Parent = Lighting
	end

	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		sky = Instance.new("Sky")
		sky.StarCount = 5000
		sky.CelestialBodiesShown = true
		sky.Parent = Lighting
	end

	Lighting.GeographicLatitude = 32

	-- Balanced Cinematic Post-Processing (Warm Golden Grading + Soft Distant DOF!)
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Parent = Lighting
	end
	bloom.Intensity = 0.18
	bloom.Size = 14
	bloom.Threshold = 2.0

	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if not sunRays then
		sunRays = Instance.new("SunRaysEffect")
		sunRays.Parent = Lighting
	end
	sunRays.Intensity = 0.07
	sunRays.Spread = 0.68

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Parent = Lighting
	end
	cc.Contrast = 0.09
	cc.Saturation = 0.14
	cc.Brightness = 0.02
	cc.TintColor = Color3.fromRGB(255, 249, 240)

	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if not dof then
		dof = Instance.new("DepthOfFieldEffect")
		dof.Parent = Lighting
	end
	dof.Enabled = true
	dof.FocusDistance = 44
	dof.InFocusRadius = 74
	dof.FarIntensity = 0.16
	dof.NearIntensity = 0

	return atm, sky, bloom, sunRays, cc, dof
end

local function getFootColorSequence(style: FootStyle): ColorSequence
	if style == "Fire" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 230, 95)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 115, 35)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 35, 25)),
		})
	elseif style == "Rainbow" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 140)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 80)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 245, 175)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(145, 115, 255)),
		})
	elseif style == "Combo" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 135)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(95, 255, 175)),
		})
	else
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(220, 248, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 205, 255)),
		})
	end
end

function VisualJuice.Create(): VisualJuiceHandle
	local atmosphere, _, bloom, sunRays, colorCorrection, _ = ensureAtmosphereAndSky()
	local currentPresetIndex = -1

	-- Lightweight space star-streak emitter (floats above player in 10,000m+ space)
	local existingAnchor = Workspace:FindFirstChild("SpaceStarStreakAnchor")
	if existingAnchor then
		existingAnchor:Destroy()
	end

	local starAnchor = Instance.new("Part")
	starAnchor.Name = "SpaceStarStreakAnchor"
	starAnchor.Size = Vector3.new(90, 1, 90)
	starAnchor.Anchored = true
	starAnchor.CanCollide = false
	starAnchor.CanTouch = false
	starAnchor.CanQuery = false
	starAnchor.Transparency = 1
	starAnchor.CastShadow = false
	starAnchor.Parent = Workspace

	local starEmitter = Instance.new("ParticleEmitter")
	starEmitter.Name = "SpaceStarStreaks"
	starEmitter.Enabled = false
	starEmitter.Rate = 48
	starEmitter.Lifetime = NumberRange.new(0.55, 1.05)
	starEmitter.Speed = NumberRange.new(120, 210)
	starEmitter.EmissionDirection = Enum.NormalId.Bottom
	starEmitter.SpreadAngle = Vector2.new(4, 4)
	starEmitter.Squash = NumberSequence.new(-1.8) -- Stretches stars into sleek speed streaks!
	starEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	starEmitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(175, 220, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 130)),
	})
	starEmitter.LightEmission = 1
	starEmitter.Parent = starAnchor

	-- Character-attached emitters & Neon Trail (re-attached cleanly on respawn)
	local footAttachment: Attachment? = nil
	local trailTopAttachment: Attachment? = nil
	local charTrail: Trail? = nil
	local footEmitter: ParticleEmitter? = nil
	local cosmicEmitter: ParticleEmitter? = nil
	local cosmicLight: PointLight? = nil
	local currentFootStyle: FootStyle = "Normal"

	-- Camera shake state
	local shakeTrauma = 0
	local shakeSeed = 0

	local function applyPreset(idx: number, instant: boolean): ()
		if idx == currentPresetIndex then
			return
		end
		currentPresetIndex = idx
		local p = PRESETS[idx]
		local dur = if instant then 0.01 else 0.75
		local info = TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

		TweenService:Create(Lighting, info, {
			ClockTime = p.ClockTime,
			Brightness = p.Brightness,
			Ambient = p.Ambient,
			OutdoorAmbient = p.OutdoorAmbient,
		}):Play()

		TweenService:Create(atmosphere, info, {
			Density = p.Density,
			Haze = p.Haze,
			Color = p.Color,
			Decay = p.Decay,
		}):Play()

		-- Cinematic post-processing & Volumetric Clouds adaptation per zone
		local inSpace = idx >= 4
		local inGalaxy = idx >= 5
		TweenService:Create(bloom, info, {
			Intensity = if inGalaxy then 0.55 elseif inSpace then 0.40 else 0.25,
			Size = if inGalaxy then 22 else 16,
		}):Play()

		TweenService:Create(sunRays, info, {
			Intensity = if idx <= 2 then 0.06 elseif idx == 3 then 0.02 else 0,
		}):Play()

		TweenService:Create(colorCorrection, info, {
			TintColor = if inGalaxy
				then Color3.fromRGB(245, 225, 255)
				elseif inSpace then Color3.fromRGB(228, 236, 255)
				else Color3.fromRGB(255, 250, 245),
			Saturation = if inGalaxy then 0.32 else 0.2,
		}):Play()

		local clouds = Workspace.Terrain and Workspace.Terrain:FindFirstChildOfClass("Clouds")
		if clouds then
			TweenService:Create(clouds, info, {
				Cover = if idx == 2 then 0.78 elseif idx == 1 then 0.58 else 0.12,
				Density = if inSpace then 0.05 else 0.68,
			}):Play()
		end
	end

	applyPreset(1, true)

	local handle = {} :: VisualJuiceHandle

	function handle:AttachToCharacter(hrp: BasePart)
		if footAttachment and footAttachment.Parent == hrp then
			return
		end
		if footAttachment then
			footAttachment:Destroy()
		end
		if trailTopAttachment then
			trailTopAttachment:Destroy()
		end
		if charTrail then
			charTrail:Destroy()
		end
		if cosmicEmitter then
			cosmicEmitter:Destroy()
		end
		if cosmicLight then
			cosmicLight:Destroy()
		end

		local attach = Instance.new("Attachment")
		attach.Name = "FootJuiceAttachment"
		attach.Position = Vector3.new(0, -2.4, 0)
		attach.Parent = hrp
		footAttachment = attach

		local topAttach = Instance.new("Attachment")
		topAttach.Name = "TrailTopAttachment"
		topAttach.Position = Vector3.new(0, 1.8, 0)
		topAttach.Parent = hrp
		trailTopAttachment = topAttach

		-- Silky glowing Neon Ribbon Trail behind the character during flips!
		local trail = Instance.new("Trail")
		trail.Name = "BounceNeonTrail"
		trail.Attachment0 = topAttach
		trail.Attachment1 = attach
		trail.Lifetime = 0.42
		trail.MinLength = 0.1
		trail.FaceCamera = true
		trail.LightEmission = 0.9
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(1, 1.0),
		})
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		trail.Color = getFootColorSequence("Normal")
		trail.Enabled = false
		trail.Parent = hrp
		charTrail = trail

		local fEmit = Instance.new("ParticleEmitter")
		fEmit.Name = "FootJuiceParticles"
		fEmit.Enabled = false
		fEmit.Rate = 24
		fEmit.Lifetime = NumberRange.new(0.28, 0.52)
		fEmit.Speed = NumberRange.new(4, 12)
		fEmit.EmissionDirection = Enum.NormalId.Bottom
		fEmit.SpreadAngle = Vector2.new(45, 45)
		fEmit.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.65),
			NumberSequenceKeypoint.new(1, 0),
		})
		fEmit.Color = getFootColorSequence("Normal")
		fEmit.LightEmission = 0.85
		fEmit.Parent = attach
		footEmitter = fEmit
		currentFootStyle = "Normal"

		-- Cosmic Aura for 50,000m+ Galaxy Zone (True Ending!)
		local cEmit = Instance.new("ParticleEmitter")
		cEmit.Name = "CosmicGalaxyAura"
		cEmit.Enabled = false
		cEmit.Rate = 36
		cEmit.Lifetime = NumberRange.new(0.5, 1.0)
		cEmit.Speed = NumberRange.new(5, 14)
		cEmit.SpreadAngle = Vector2.new(180, 180)
		cEmit.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.1),
			NumberSequenceKeypoint.new(1, 0),
		})
		cEmit.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 225, 105)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 115, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(95, 225, 255)),
		})
		cEmit.LightEmission = 1
		cEmit.Parent = hrp
		cosmicEmitter = cEmit

		local cLight = Instance.new("PointLight")
		cLight.Name = "CosmicAuraLight"
		cLight.Color = Color3.fromRGB(225, 160, 255)
		cLight.Brightness = 2.8
		cLight.Range = 26
		cLight.Enabled = false
		cLight.Parent = hrp
		cosmicLight = cLight
	end

	function handle:Update(
		_dt: number,
		hrp: BasePart,
		altitudeMeters: number,
		verticalDir: number,
		combo: number,
		hasFireCard: boolean,
		hasRainbowCard: boolean
	)
		self:AttachToCharacter(hrp)

		-- 1. Smooth zone atmosphere & sky transition
		local targetIdx = getPresetIndex(altitudeMeters)
		applyPreset(targetIdx, false)

		-- 2. Space fast-streaking stars at 10,000m+
		if altitudeMeters >= 10000 then
			starAnchor.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y + 42, hrp.Position.Z)
			starEmitter.Enabled = true
			-- Faster streaks when rocketing upward!
			local speedBoost = if verticalDir > 0 then 180 + verticalDir * 120 else 75
			starEmitter.Speed = NumberRange.new(speedBoost * 0.75, speedBoost * 1.25)
		else
			starEmitter.Enabled = false
		end

		-- 3. Cosmic Galaxy Aura at 50,000m+
		local inGalaxy = altitudeMeters >= 50000
		if cosmicEmitter then
			cosmicEmitter.Enabled = inGalaxy
		end
		if cosmicLight then
			cosmicLight.Enabled = inGalaxy
		end

		-- 4. Foot particles style based on active cards & combo
		if footEmitter then
			local desiredStyle: FootStyle = "Normal"
			if inGalaxy or hasRainbowCard then
				desiredStyle = "Rainbow"
			elseif hasFireCard then
				desiredStyle = "Fire"
			elseif combo >= 5 then
				desiredStyle = "Combo"
			end

			if desiredStyle ~= currentFootStyle then
				currentFootStyle = desiredStyle
				local seq = getFootColorSequence(desiredStyle)
				footEmitter.Color = seq
				if charTrail then
					charTrail.Color = seq
				end
			end

			footEmitter.Enabled = (altitudeMeters > 1.5)
			footEmitter.Rate = math.clamp(16 + combo * 2.5, 16, 48)
			if charTrail then
				charTrail.Enabled = (altitudeMeters > 2.0)
			end
		end
	end

	function handle:BurstFoot(count: number, style: FootStyle)
		if not footEmitter then
			return
		end
		if style ~= currentFootStyle then
			currentFootStyle = style
			footEmitter.Color = getFootColorSequence(style)
		end
		footEmitter:Emit(math.min(count, 40))
	end

	function handle:AddShake(trauma: number)
		shakeTrauma = math.clamp(shakeTrauma + trauma, 0, 1.0)
	end

	function handle:GetShakeOffset(dt: number): Vector3
		if shakeTrauma <= 0.001 then
			shakeTrauma = 0
			return Vector3.zero
		end
		shakeSeed += dt * 42
		local intensity = (shakeTrauma * shakeTrauma) * 1.35
		shakeTrauma = math.max(0, shakeTrauma - dt * 2.8)
		return Vector3.new(
			math.sin(shakeSeed * 1.7) * intensity,
			math.cos(shakeSeed * 2.3) * intensity * 0.8,
			0
		)
	end

	function handle:ResetToDaytime()
		applyPreset(1, false)
		starEmitter.Enabled = false
		if footEmitter then
			footEmitter.Enabled = false
		end
		if charTrail then
			charTrail.Enabled = false
		end
		if cosmicEmitter then
			cosmicEmitter.Enabled = false
		end
		if cosmicLight then
			cosmicLight.Enabled = false
		end
		shakeTrauma = 0
	end

	return handle
end

return VisualJuice
