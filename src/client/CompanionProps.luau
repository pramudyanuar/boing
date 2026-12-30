--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))

export type ActivePetEntry = {
	Uid: string,
	PetId: string,
	Evolve: number,
}

export type CompanionPropsHandle = {
	UpdateAlarmCompanion: (self: CompanionPropsHandle, dt: number, hrp: BasePart, altitudeMeters: number, visible: boolean) -> (),
	SetRocketBackpack: (self: CompanionPropsHandle, character: Model?, enabled: boolean) -> (),
	SetPlayerWings: (self: CompanionPropsHandle, character: Model?, hasWings: boolean, color: Color3?, material: Enum.Material?, wingId: string?) -> (),
	SetPlayerShoes: (self: CompanionPropsHandle, character: Model?, shoeId: string, accentColor: Color3?) -> (),
	SetPlayerTrail: (self: CompanionPropsHandle, character: Model?, trailId: string) -> (),
	SetActivePets: (self: CompanionPropsHandle, pets: { ActivePetEntry }) -> (),
	UpdateActivePet: (self: CompanionPropsHandle, dt: number, hrp: BasePart) -> (),
	Destroy: (self: CompanionPropsHandle) -> (),
}

local CompanionProps = {}

-- Exact Moodboard Palette
local CORAL_RED = Color3.fromRGB(255, 87, 87) -- #FF5757
local WARM_GOLD = Color3.fromRGB(255, 184, 48) -- #FFB830
local WARM_CREAM = Color3.fromRGB(255, 245, 228) -- #FFF5E4
local SKY_BLUE = Color3.fromRGB(77, 166, 255) -- #4DA6FF

local function makePropPart(props: {
	Name: string,
	Shape: Enum.PartType?,
	Size: Vector3,
	Color: Color3,
	Material: Enum.Material?,
	Anchored: boolean?,
	Parent: Instance,
}): Part
	local part = Instance.new("Part")
	part.Name = props.Name
	if props.Shape then
		part.Shape = props.Shape
	end
	part.Size = props.Size
	part.Color = props.Color
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Anchored = if props.Anchored ~= nil then props.Anchored else true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = props.Parent
	return part
end

function CompanionProps.Create(): CompanionPropsHandle
	-- =========================================================================
	-- 1. FLYING ALARM CLOCK COMPANION ("Jam Weker Terbang" + Live Altitude Sign!)
	-- =========================================================================
	local existingClock = Workspace:FindFirstChild("FlyingAlarmCompanion")
	if existingClock then
		existingClock:Destroy()
	end

	local clockModel = Instance.new("Model")
	clockModel.Name = "FlyingAlarmCompanion"
	clockModel.Parent = Workspace

	local clockBody = makePropPart({
		Name = "ClockBody",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.0, 2.3, 2.3),
		Color = CORAL_RED,
		Parent = clockModel,
	})

	local clockFace = makePropPart({
		Name = "ClockFace",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.16, 1.85, 1.85),
		Color = WARM_CREAM,
		Parent = clockModel,
	})

	local hourHand = makePropPart({
		Name = "HourHand",
		Size = Vector3.new(0.14, 0.55, 0.12),
		Color = Color3.fromRGB(32, 34, 48),
		Parent = clockModel,
	})

	local minHand = makePropPart({
		Name = "MinHand",
		Size = Vector3.new(0.12, 0.72, 0.12),
		Color = CORAL_RED,
		Parent = clockModel,
	})

	local bellL = makePropPart({
		Name = "BellLeft",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.85, 0.85, 0.85),
		Color = WARM_GOLD,
		Material = Enum.Material.Metal,
		Parent = clockModel,
	})

	local bellR = makePropPart({
		Name = "BellRight",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.85, 0.85, 0.85),
		Color = WARM_GOLD,
		Material = Enum.Material.Metal,
		Parent = clockModel,
	})

	local wingL = makePropPart({
		Name = "WingLeft",
		Size = Vector3.new(1.4, 0.8, 0.22),
		Color = Color3.fromRGB(248, 252, 255),
		Parent = clockModel,
	})

	local wingR = makePropPart({
		Name = "WingRight",
		Size = Vector3.new(1.4, 0.8, 0.22),
		Color = Color3.fromRGB(248, 252, 255),
		Parent = clockModel,
	})

	-- Hanging wooden altitude board with live SurfaceGui!
	local signBoard = makePropPart({
		Name = "AltitudeSignBoard",
		Size = Vector3.new(2.6, 1.05, 0.24),
		Color = Color3.fromRGB(196, 142, 88),
		Material = Enum.Material.WoodPlanks,
		Parent = clockModel,
	})

	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 65
	surfaceGui.Parent = signBoard

	local signLabel = Instance.new("TextLabel")
	signLabel.BackgroundTransparency = 1
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.Font = Enum.Font.GothamBlack
	signLabel.Text = "0 m"
	signLabel.TextColor3 = WARM_CREAM
	signLabel.TextScaled = true
	signLabel.TextStrokeColor3 = Color3.fromRGB(48, 28, 12)
	signLabel.TextStrokeTransparency = 0
	signLabel.Parent = surfaceGui

	-- Mirror sign on the back side too so it's readable from any angle
	local backGui = surfaceGui:Clone()
	backGui.Face = Enum.NormalId.Back
	backGui.Parent = signBoard
	local backLabel = backGui:FindFirstChildOfClass("TextLabel") :: TextLabel

	local flapTime = 0
	local smoothPos: Vector3? = nil

	-- =========================================================================
	-- 2. ROCKET PILLOW BACKPACK ("Bantal Roket" attached to Character Back!)
	-- =========================================================================
	local backpackModel: Model? = nil
	local wingsModel: Model? = nil
	local shoesModel: Model? = nil

	local function destroyBackpack(): ()
		if backpackModel then
			backpackModel:Destroy()
			backpackModel = nil
		end
	end

	local function destroyWings(): ()
		if wingsModel then
			wingsModel:Destroy()
			wingsModel = nil
		end
	end

	local function destroyShoes(): ()
		if shoesModel then
			shoesModel:Destroy()
			shoesModel = nil
		end
	end

	local function weldTo(base: BasePart, part: BasePart, offsetCF: CFrame): ()
		part.CFrame = base.CFrame * offsetCF
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = base
		weld.Part1 = part
		weld.Parent = part
	end

	local handle = {} :: CompanionPropsHandle

	function handle:UpdateAlarmCompanion(dt: number, hrp: BasePart, altitudeMeters: number, visible: boolean)
		for _, child in ipairs(clockModel:GetChildren()) do
			if child:IsA("BasePart") then
				child.Transparency = if visible then 0 else 1
			end
		end
		surfaceGui.Enabled = visible
		backGui.Enabled = visible
		if not visible then
			smoothPos = nil
			return
		end

		flapTime += dt * 11
		local bobY = math.sin(flapTime * 0.45) * 0.55
		local targetPos = hrp.Position + Vector3.new(6.2, 2.5 + bobY, -1.2)
		if smoothPos == nil then
			smoothPos = targetPos
		else
			smoothPos = smoothPos:Lerp(targetPos, math.min(1, dt * 10))
		end

		local baseCF = CFrame.new(smoothPos :: Vector3)
		clockBody.CFrame = baseCF * CFrame.Angles(0, math.rad(90), 0)
		clockFace.CFrame = baseCF * CFrame.Angles(0, math.rad(90), 0)
		hourHand.CFrame = baseCF * CFrame.new(0.12, 0.18, 0.62) * CFrame.Angles(0, 0, math.rad(-35))
		minHand.CFrame = baseCF * CFrame.new(-0.18, 0.22, 0.64) * CFrame.Angles(0, 0, math.rad(45))
		bellL.CFrame = baseCF * CFrame.new(-0.95, 1.05, 0)
		bellR.CFrame = baseCF * CFrame.new(0.95, 1.05, 0)

		local flapAngle = math.sin(flapTime) * math.rad(28)
		wingL.CFrame = baseCF * CFrame.new(-1.65, 0.25, 0) * CFrame.Angles(0, 0, flapAngle)
		wingR.CFrame = baseCF * CFrame.new(1.65, 0.25, 0) * CFrame.Angles(0, 0, -flapAngle)

		local signSwing = math.sin(flapTime * 0.35) * math.rad(6)
		signBoard.CFrame = baseCF * CFrame.new(0, -1.85, 0) * CFrame.Angles(0, 0, signSwing)

		local altStr = string.format("%dm", math.floor(altitudeMeters + 0.5))
		signLabel.Text = altStr
		backLabel.Text = altStr
	end

	function handle:SetRocketBackpack(character: Model?, enabled: boolean)
		if not enabled or not character then
			destroyBackpack()
			return
		end

		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if not torso or not torso:IsA("BasePart") then
			return
		end

		if backpackModel and backpackModel.Parent == character then
			return
		end
		destroyBackpack()

		-- Hot-swap with imported Blender 3D .FBX Prop_RocketPillow if present in ReplicatedStorage/PropModels
		local propModels = ReplicatedStorage:FindFirstChild("PropModels")
		local customRocket = if propModels then propModels:FindFirstChild("Prop_RocketPillow") else nil
		if customRocket and customRocket:IsA("Model") then
			local bp = customRocket:Clone()
			bp.Name = "RocketPillowBackpack"
			local rootPart: BasePart? = nil
			for _, desc in ipairs(bp:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.Anchored = false
					desc.CanCollide = false
					desc.CanTouch = false
					desc.CanQuery = false
					desc.Massless = true
					if not rootPart then
						rootPart = desc
					end
				end
			end
			bp.Parent = character
			if rootPart then
				bp:PivotTo(torso.CFrame * CFrame.new(0, 0.05, 1.05))
				for _, desc in ipairs(bp:GetDescendants()) do
					if desc:IsA("BasePart") then
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = torso
						weld.Part1 = desc
						weld.Parent = desc
					end
				end
			end
			backpackModel = bp
			return
		end

		local bp = Instance.new("Model")
		bp.Name = "RocketPillowBackpack"
		bp.Parent = character
		backpackModel = bp

		-- Puffy Warm Cream Pillow body
		local pillow = makePropPart({
			Name = "PillowPack",
			Size = Vector3.new(1.85, 2.2, 0.95),
			Color = WARM_CREAM,
			Material = Enum.Material.Fabric,
			Anchored = false,
			Parent = bp,
		})
		weldTo(torso, pillow, CFrame.new(0, 0.05, 0.95))

		-- Twin Gold Straps
		for _, sx in ipairs({ -0.65, 0.65 }) do
			local strap = makePropPart({
				Name = "Strap",
				Size = Vector3.new(0.24, 1.9, 0.65),
				Color = WARM_GOLD,
				Anchored = false,
				Parent = bp,
			})
			weldTo(torso, strap, CFrame.new(sx, 0.1, 0.45))
		end

		-- Twin Coral Red Rocket Fins
		for _, fx in ipairs({ -1.05, 1.05 }) do
			local fin = makePropPart({
				Name = "RocketFin",
				Size = Vector3.new(0.32, 0.95, 0.65),
				Color = CORAL_RED,
				Anchored = false,
				Parent = bp,
			})
			weldTo(torso, fin, CFrame.new(fx, -0.7, 1.0) * CFrame.Angles(0, 0, math.rad(if fx < 0 then 18 else -18)))
		end

		-- Twin Metallic Rocket Thruster Nozzles with glowing inner rings
		for _, nx in ipairs({ -0.48, 0.48 }) do
			local nozzle = makePropPart({
				Name = "ThrusterNozzle",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.65, 0.62, 0.62),
				Color = Color3.fromRGB(95, 108, 130),
				Material = Enum.Material.Metal,
				Anchored = false,
				Parent = bp,
			})
			weldTo(torso, nozzle, CFrame.new(nx, -1.25, 0.95) * CFrame.Angles(0, 0, math.rad(90)))

			local glow = makePropPart({
				Name = "ThrusterGlow",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.18, 0.52, 0.52),
				Color = CORAL_RED,
				Material = Enum.Material.Neon,
				Anchored = false,
				Parent = bp,
			})
			weldTo(torso, glow, CFrame.new(nx, -1.55, 0.95) * CFrame.Angles(0, 0, math.rad(90)))
		end

		-- Little Sky Blue Accent Badge on pillow
		local badge = makePropPart({
			Name = "PillowAccent",
			Size = Vector3.new(0.7, 0.4, 0.12),
			Color = SKY_BLUE,
			Anchored = false,
			Parent = bp,
		})
		weldTo(torso, badge, CFrame.new(0, 0.35, 1.44))
	end

	function handle:SetPlayerWings(character: Model?, hasWings: boolean, color: Color3?, material: Enum.Material?, wingId: string?)
		destroyWings()
		if not hasWings or not character then
			return
		end
		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if not torso or not torso:IsA("BasePart") then
			return
		end

		local wm = Instance.new("Model")
		wm.Name = "PlayerEquippedWings"
		wm.Parent = character
		wingsModel = wm

		local wCol = color or WARM_CREAM
		local wMat = material or Enum.Material.SmoothPlastic

		-- Hot-swap the EXACT 3D Wing Model for each Wing Tier (Sayap Kertas / Malaikat / Naga / Galaksi)!
		local propModels = ReplicatedStorage:FindFirstChild("PropModels")
		local tierModelName = if wingId then BounceConfig.WING_MODEL_NAMES[wingId] else nil
		local wingTpl = if propModels and tierModelName then propModels:FindFirstChild(tierModelName) else nil
		if not wingTpl and propModels then
			wingTpl = propModels:FindFirstChild("Prop_ShopWing")
		end
		if wingTpl and wingTpl:IsA("Model") then
			local cl = wingTpl:Clone()
			-- Majestic wide wingspan scaled cleanly for Roblox R15/R6 avatars!
			local sc = if wingId == "SayapDewa" then 0.86
				elseif wingId == "SayapGalaksi" or wingId == "SayapJet" then 0.84
				elseif wingId == "SayapKupu" then 0.92
				else 0.88
			-- NOTE: Model:ScaleTo() in Roblox already scales SpecialMesh.Scale automatically — NEVER double-scale!
			cl:ScaleTo(sc)
			for _, d in ipairs(cl:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = false
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.Massless = true
				end
			end
			local shoulderRel = CFrame.new(0, 0.35, 0.72)
			local baseTorsoCF = torso.CFrame * shoulderRel
			cl:PivotTo(baseTorsoCF)

			local wingLJoint: Weld? = nil
			local wingRJoint: Weld? = nil
			local wingLFromShoulder: CFrame? = nil
			local wingRFromShoulder: CFrame? = nil

			local isSparkleWing = (wingId == "SayapMalaikat" or wingId == "SayapJet" or wingId == "SayapNaga" or wingId == "SayapGalaksi" or wingId == "SayapDewa")

			for _, d in ipairs(cl:GetDescendants()) do
				if d:IsA("BasePart") and d.Name ~= "PivotRoot" then
					d.Parent = wm
					if d.Name == "Wing_Left" or d.Name == "Wing_Right" then
						-- Twinkling star-dust sparkles drifting gently off the sculpted feathers!
						if isSparkleWing then
							local emitter = Instance.new("ParticleEmitter")
							emitter.Name = "WingStarDust"
							emitter.Rate = if wingId == "SayapDewa" then 14 else 9
							emitter.Lifetime = NumberRange.new(0.55, 1.15)
							emitter.Speed = NumberRange.new(0.6, 2.2)
							emitter.SpreadAngle = Vector2.new(180, 180)
							emitter.Drag = 2.0
							emitter.LightEmission = 1.0
							emitter.Size = NumberSequence.new({
								NumberSequenceKeypoint.new(0, 0.0),
								NumberSequenceKeypoint.new(0.25, if wingId == "SayapDewa" then 0.42 else 0.34),
								NumberSequenceKeypoint.new(1, 0.0),
							})
							emitter.Transparency = NumberSequence.new({
								NumberSequenceKeypoint.new(0, 0.1),
								NumberSequenceKeypoint.new(0.7, 0.35),
								NumberSequenceKeypoint.new(1, 1.0),
							})
							emitter.Color = ColorSequence.new({
								ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 252, 225)),
								ColorSequenceKeypoint.new(0.5, wCol),
								ColorSequenceKeypoint.new(1, wCol),
							})
							emitter.Parent = d
						end

						local w = Instance.new("Weld")
						w.Part0 = torso
						w.Part1 = d
						local baseC0 = torso.CFrame:ToObjectSpace(d.CFrame)
						w.C0 = baseC0
						w.Parent = d
						if d.Name == "Wing_Left" then
							wingLJoint = w
							wingLFromShoulder = shoulderRel:ToObjectSpace(baseC0)
						else
							wingRJoint = w
							wingRFromShoulder = shoulderRel:ToObjectSpace(baseC0)
						end
					else
						local wc = Instance.new("WeldConstraint")
						wc.Part0 = torso
						wc.Part1 = d
						wc.Parent = d
					end
				end
			end
			cl:Destroy()

			-- Live anatomical shoulder-pivoted flapping loop on Wing_Left & Wing_Right!
			if wingLJoint and wingRJoint and wingLFromShoulder and wingRFromShoulder then
				local isJetpack = (wingId == "SayapKupu")
				local flapAmp = if isJetpack then math.rad(4) else math.rad(15)
				local flapFreq = if isJetpack then 8.0 else 5.2
				task.spawn(function()
					local t = 0
					while wm.Parent ~= nil and wingLJoint.Parent ~= nil and wingRJoint.Parent ~= nil do
						local dt = task.wait(1 / 30)
						t += dt * flapFreq
						local flap = math.sin(t) * flapAmp
						local sweepBack = math.rad(8) + flap
						wingLJoint.C0 = shoulderRel * CFrame.Angles(0, sweepBack, 0) * wingLFromShoulder
						wingRJoint.C0 = shoulderRel * CFrame.Angles(0, -sweepBack, 0) * wingRFromShoulder
					end
				end)
			end
			return
		end

		for _, side in ipairs({ -1, 1 }) do
			-- Upper primary feather blade
			local upper = makePropPart({
				Name = "WingUpper",
				Size = Vector3.new(2.8, 1.3, 0.22),
				Color = wCol,
				Material = wMat,
				Anchored = false,
				Parent = wm,
			})
			weldTo(
				torso,
				upper,
				CFrame.new(side * 1.9, 0.45, 0.72) * CFrame.Angles(0, math.rad(side * -22), math.rad(side * 18))
			)

			-- Lower secondary feather blade
			local lower = makePropPart({
				Name = "WingLower",
				Size = Vector3.new(2.0, 0.9, 0.2),
				Color = wCol,
				Material = wMat,
				Anchored = false,
				Parent = wm,
			})
			weldTo(
				torso,
				lower,
				CFrame.new(side * 1.55, -0.35, 0.72) * CFrame.Angles(0, math.rad(side * -18), math.rad(side * -14))
			)
		end
	end

	function handle:SetPlayerShoes(character: Model?, shoeId: string, accentColor: Color3?)
		destroyShoes()
		if not character then
			return
		end

		-- Supports both R15 (LeftFoot/RightFoot) and R6 (Left Leg/Right Leg)!
		local leftFoot = character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg")
		local rightFoot = character:FindFirstChild("RightFoot") or character:FindFirstChild("Right Leg")
		local feet: { BasePart } = {}
		if leftFoot and leftFoot:IsA("BasePart") then
			table.insert(feet, leftFoot)
		end
		if rightFoot and rightFoot:IsA("BasePart") then
			table.insert(feet, rightFoot)
		end
		if #feet == 0 then
			return
		end

		local sm = Instance.new("Model")
		sm.Name = "PlayerEquippedShoes"
		sm.Parent = character
		shoesModel = sm

		local isR6 = (leftFoot ~= nil and leftFoot.Name == "Left Leg")
		local footBottomY = if isR6 then -0.82 else -0.18
		local mainCol = accentColor or SKY_BLUE
		local isHighTierGlow = (shoeId == "SepatuRoket" or shoeId == "SepatuPetir" or shoeId == "SepatuNaga" or shoeId == "SepatuKosmik" or shoeId == "SepatuDewa")
		local isCosmic = (shoeId == "SepatuKosmik" or shoeId == "SepatuDewa")
		local isRocket = (shoeId == "SepatuRoket")
		local isSpring = (shoeId == "SepatuPer")
		local isSandal = (shoeId == "SandalJepit")

		local propModels = ReplicatedStorage:FindFirstChild("PropModels")
		local tierShoeName = BounceConfig.SHOE_MODEL_NAMES[shoeId]
		local tierShoeTpl = if propModels and tierShoeName then propModels:FindFirstChild(tierShoeName) else nil
		local shoeLeftTpl = if propModels then propModels:FindFirstChild("Shoe_Left") else nil
		local shoeRightTpl = if propModels then propModels:FindFirstChild("Shoe_Right") else nil

		local hrp = character:FindFirstChild("HumanoidRootPart")
		local hum = character:FindFirstChildOfClass("Humanoid")

		for _, foot in ipairs(feet) do
			local isLeft = (foot == leftFoot)
			local chosenTpl = tierShoeTpl or (if isLeft then shoeLeftTpl else shoeRightTpl)
			if chosenTpl and chosenTpl:IsA("Model") then
				-- Scale explicitly ONCE (NEVER combine Model:ScaleTo + SpecialMesh.Scale!)
				-- Auto-fit snugly to Roblox foot proportions (~1.12 studs wide x ~1.75 studs long — ZERO clown shoes!)
				local tplParts: { BasePart } = {}
				local maxSrcX = 2.4
				for _, d in ipairs(chosenTpl:GetDescendants()) do
					if d:IsA("BasePart") and d.Name ~= "PivotRoot" then
						table.insert(tplParts, d)
						if d.Size.X > maxSrcX then
							maxSrcX = d.Size.X
						end
					end
				end
				local targetWidth = if isSandal then 1.08 else 1.18
				local sc = math.clamp(targetWidth / math.max(maxSrcX, 1.8), 0.36, 0.46)

				-- Compute exact floor sole offset relative to this foot (works cleanly on R15, R6 & bulky armor bundles!)
				local soleOffsetY = -foot.Size.Y * 0.5 - 0.02
				if hrp and hrp:IsA("BasePart") and hum and hum.FloorMaterial ~= Enum.Material.Air then
					local floorY = if isR6 then (hrp.Position.Y - 3.0) else (hrp.Position.Y - (hum.HipHeight + hrp.Size.Y * 0.5))
					local exactDelta = floorY - foot.Position.Y
					if exactDelta < soleOffsetY and exactDelta > -2.2 then
						soleOffsetY = exactDelta - 0.01
					end
				end

				local addedSparkle = false
				for _, srcPart in ipairs(tplParts) do
					local clonedPart = srcPart:Clone()
					clonedPart.Anchored = false
					clonedPart.CanCollide = false
					clonedPart.CanTouch = false
					clonedPart.CanQuery = false
					clonedPart.CastShadow = true
					clonedPart.Massless = true

					local scaledSize = srcPart.Size * sc
					clonedPart.Size = scaledSize
					local mesh = clonedPart:FindFirstChildOfClass("SpecialMesh")
					if mesh then
						local srcMesh = srcPart:FindFirstChildOfClass("SpecialMesh")
						mesh.Scale = if srcMesh then srcMesh.Scale * sc else Vector3.new(sc, sc, sc)
					end

					-- Each single-part shoe mesh is centered around (0,0,0), so placing its center at soleOffsetY + scaledSize.Y * 0.5
					-- guarantees the shoe sole rests DEAD-FLUSH on the ground / bottom of the foot (ZERO floating!)
					local relY = soleOffsetY + scaledSize.Y * 0.5
					local yawFlip = if srcPart:IsA("MeshPart") then CFrame.Angles(0, math.pi, 0) else CFrame.identity
					clonedPart.CFrame = foot.CFrame * CFrame.new(0, relY, -0.14) * yawFlip
					clonedPart.Parent = sm

					local weld = Instance.new("WeldConstraint")
					weld.Part0 = foot
					weld.Part1 = clonedPart
					weld.Parent = clonedPart

					if isHighTierGlow and not addedSparkle then
						addedSparkle = true
						local spk = Instance.new("Sparkles")
						spk.SparkleColor = mainCol
						spk.Parent = clonedPart
					end
				end
				continue
			end

			if isSandal then
				local sole = makePropPart({
					Name = "SandalSole",
					Size = Vector3.new(1.18, 0.24, 1.55),
					Color = WARM_CREAM,
					Anchored = false,
					Parent = sm,
				})
				weldTo(foot, sole, CFrame.new(0, footBottomY, -0.15))

				local strap = makePropPart({
					Name = "SandalStrap",
					Size = Vector3.new(1.22, 0.18, 0.35),
					Color = CORAL_RED,
					Anchored = false,
					Parent = sm,
				})
				weldTo(foot, strap, CFrame.new(0, footBottomY + 0.22, -0.22))
			else
				-- Chunky Cartoon Sneaker Sole
				local sole = makePropPart({
					Name = "SneakerSole",
					Size = Vector3.new(1.25, 0.32, 1.75),
					Color = if isCosmic then WARM_GOLD else WARM_CREAM,
					Anchored = false,
					Parent = sm,
				})
				weldTo(foot, sole, CFrame.new(0, footBottomY, -0.18))

				-- Chunky Sneaker Upper Body
				local upper = makePropPart({
					Name = "SneakerUpper",
					Size = Vector3.new(1.2, 0.62, 1.55),
					Color = mainCol,
					Material = if isCosmic then Enum.Material.Neon else Enum.Material.SmoothPlastic,
					Anchored = false,
					Parent = sm,
				})
				weldTo(foot, upper, CFrame.new(0, footBottomY + 0.36, -0.12))

				-- Glowing Accent Stripe on Sneaker
				local stripe = makePropPart({
					Name = "SneakerStripe",
					Size = Vector3.new(1.26, 0.16, 1.15),
					Color = if isCosmic then Color3.fromRGB(83, 246, 200) elseif isRocket then WARM_GOLD else WARM_CREAM,
					Material = Enum.Material.Neon,
					Anchored = false,
					Parent = sm,
				})
				weldTo(foot, stripe, CFrame.new(0, footBottomY + 0.32, -0.15))

				-- Tier-specific 3D flair!
				if isSpring then
					local sp = makePropPart({
						Name = "MiniShoeSpring",
						Shape = Enum.PartType.Cylinder,
						Size = Vector3.new(0.32, 0.75, 0.75),
						Color = WARM_GOLD,
						Material = Enum.Material.Metal,
						Anchored = false,
						Parent = sm,
					})
					weldTo(foot, sp, CFrame.new(0, footBottomY - 0.24, -0.12) * CFrame.Angles(0, 0, math.rad(90)))
				elseif isRocket then
					local thruster = makePropPart({
						Name = "HeelRocket",
						Shape = Enum.PartType.Cylinder,
						Size = Vector3.new(0.45, 0.42, 0.42),
						Color = CORAL_RED,
						Material = Enum.Material.Neon,
						Anchored = false,
						Parent = sm,
					})
					weldTo(foot, thruster, CFrame.new(0, footBottomY + 0.25, 0.72) * CFrame.Angles(0, math.rad(90), 0))
				elseif isCosmic then
					local spark = Instance.new("Sparkles")
					spark.SparkleColor = Color3.fromRGB(165, 110, 255)
					spark.Parent = upper
				end
			end
		end
	end

	-- =========================================================================
	-- 5. MULTI-PET 3D FORMATION (Up to 5 Floating Pets flying in an arc!)
	-- =========================================================================
	type SpawnedPet = {
		Model: Model,
		Root: Part,
		NameLabel: TextLabel?,
		Sparkle: Sparkles?,
		Evolve: number,
		CurrentPos: Vector3?,
		Phase: number,
	}

	local PET_FORMATION_OFFSETS: { Vector3 } = {
		Vector3.new(-3.2, 1.35, 1.2),
		Vector3.new(3.2, 1.35, 1.2),
		Vector3.new(0.0, 2.55, 2.9),
		Vector3.new(-4.9, 2.25, 2.7),
		Vector3.new(4.9, 2.25, 2.7),
	}

	local spawnedPets: { SpawnedPet } = {}
	local activePetsSignature = ""
	local petBobTime = 0

	local function destroyAllPets(): ()
		for _, sp in ipairs(spawnedPets) do
			if sp.Model then
				sp.Model:Destroy()
			end
		end
		table.clear(spawnedPets)
		local oldFolder = Workspace:FindFirstChild("EquippedPetCompanions")
		if oldFolder then
			oldFolder:Destroy()
		end
		local legacyPet = Workspace:FindFirstChild("EquippedPetCompanion")
		if legacyPet then
			legacyPet:Destroy()
		end
	end

	local function buildOnePetModel(folder: Folder, entry: ActivePetEntry, slotIdx: number): SpawnedPet?
		local def = BounceConfig.GetPetDef(entry.PetId)
		if not def then
			return nil
		end
		local evLvl = entry.Evolve or 0
		local evScale = if evLvl >= 2 then 1.18 elseif evLvl == 1 then 1.09 else 1.0

		local pm: Model
		local body: BasePart

		-- Prefer sculpted Blender 3D Kawaii Chibi Pet mesh from ReplicatedStorage/PropModels!
		local propModels = ReplicatedStorage:FindFirstChild("PropModels")
		local petTpl = if propModels then propModels:FindFirstChild("Pet_" .. def.Id) else nil
		local hasVisualPart = false
		if petTpl and petTpl:IsA("Model") then
			for _, d in ipairs(petTpl:GetDescendants()) do
				if d:IsA("BasePart") and d.Name ~= "PivotRoot" then
					hasVisualPart = true
					break
				end
			end
		end

		if petTpl and petTpl:IsA("Model") and hasVisualPart then
			pm = petTpl:Clone()
			pm.Name = "Pet_" .. tostring(slotIdx) .. "_" .. def.Id
			local firstPart: BasePart? = nil
			local meshScale = 0.88 * evScale

			for _, d in ipairs(pm:GetDescendants()) do
				if d.Name == "PivotRoot" then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.CastShadow = false
					d.Massless = true
					d.Size = d.Size * meshScale

					local sm = d:FindFirstChildOfClass("SpecialMesh")
					if sm then
						sm.Scale = sm.Scale * meshScale
						if evLvl == 1 then
							sm.VertexColor = Vector3.new(1.55, 1.24, 0.42)
							d.Material = Enum.Material.SmoothPlastic
						elseif evLvl >= 2 then
							sm.VertexColor = Vector3.new(1.45, 0.65, 1.55)
							d.Material = Enum.Material.SmoothPlastic
						else
							d.Color = Color3.fromRGB(255, 255, 255)
							d.Material = Enum.Material.SmoothPlastic
						end
					elseif d:IsA("MeshPart") then
						d.Material = Enum.Material.SmoothPlastic
						if evLvl == 1 then
							d.Color = Color3.fromRGB(255, 212, 85)
						elseif evLvl >= 2 then
							d.Color = Color3.fromRGB(245, 140, 255)
						else
							d.Color = Color3.fromRGB(255, 255, 255)
						end
					end

					if not firstPart then
						firstPart = d
					end
				end
			end

			body = firstPart :: BasePart
			pm.PrimaryPart = body
			pm.Parent = folder
		else
			pm = Instance.new("Model")
			pm.Name = "Pet_" .. tostring(slotIdx) .. "_" .. def.Id
			pm.Parent = folder

			local baseSize = if def.Style == "Pillow" then Vector3.new(1.9, 1.35, 1.15) else Vector3.new(1.75, 1.75, 1.75)
			local bodyCol = if evLvl == 1 then Color3.fromRGB(255, 206, 58) else def.BodyColor
			local bodyMat = if evLvl >= 2 or def.Rarity == "LEGENDARY" or def.Rarity == "MYTHIC" or def.Style == "Comet"
				then Enum.Material.Neon
				elseif evLvl == 1 then Enum.Material.Metal
				else Enum.Material.SmoothPlastic

			body = makePropPart({
				Name = "PetBody",
				Shape = if def.Style == "Pillow" then Enum.PartType.Block else Enum.PartType.Ball,
				Size = baseSize * evScale,
				Color = bodyCol,
				Material = bodyMat,
				Anchored = true,
				Parent = pm,
			})
			pm.PrimaryPart = body

			local function attachPart(p: Part, localCF: CFrame): ()
				p.Anchored = false
				p.CFrame = body.CFrame * localCF
				local w = Instance.new("WeldConstraint")
				w.Part0 = body
				w.Part1 = p
				w.Parent = p
			end

			for _, ex in ipairs({ -0.34, 0.34 }) do
				local eye = makePropPart({
					Name = "Eye",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(0.26, 0.30, 0.16),
					Color = Color3.fromRGB(22, 20, 38),
					Anchored = false,
					Parent = pm,
				})
				attachPart(eye, CFrame.new(ex * evScale, 0.15 * evScale, -0.78 * evScale))
			end

			if def.Style == "Duck" then
				local beak = makePropPart({ Name = "Beak", Size = Vector3.new(0.52, 0.26, 0.52) * evScale, Color = def.AccentColor, Anchored = false, Parent = pm })
				attachPart(beak, CFrame.new(0, -0.05 * evScale, -0.92 * evScale))
			elseif def.Style == "Cat" or def.Style == "AstroCat" then
				for _, sx in ipairs({ -0.52, 0.52 }) do
					local ear = makePropPart({ Name = "Ear", Size = Vector3.new(0.40, 0.52, 0.30) * evScale, Color = def.AccentColor, Anchored = false, Parent = pm })
					attachPart(ear, CFrame.new(sx * evScale, 0.82 * evScale, 0) * CFrame.Angles(0, 0, math.rad(if sx < 0 then 18 else -18)))
				end
				if def.Style == "AstroCat" then
					local helmet = makePropPart({
						Name = "SpaceHelmet",
						Shape = Enum.PartType.Ball,
						Size = Vector3.new(2.25, 2.25, 2.25) * evScale,
						Color = def.AccentColor,
						Material = Enum.Material.Glass,
						Anchored = false,
						Parent = pm,
					})
					helmet.Transparency = 0.62
					attachPart(helmet, CFrame.new(0, 0, 0))
				end
			elseif def.Style == "Alien" then
				for _, sx in ipairs({ -0.42, 0.42 }) do
					local ant = makePropPart({ Name = "Antenna", Size = Vector3.new(0.13, 0.65, 0.13) * evScale, Color = def.BodyColor, Anchored = false, Parent = pm })
					attachPart(ant, CFrame.new(sx * evScale, 1.0 * evScale, 0) * CFrame.Angles(0, 0, math.rad(if sx < 0 then 16 else -16)))
					local tip = makePropPart({ Name = "Tip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.30, 0.30, 0.30) * evScale, Color = def.AccentColor, Material = Enum.Material.Neon, Anchored = false, Parent = pm })
					attachPart(tip, CFrame.new(sx * 1.2 * evScale, 1.35 * evScale, 0))
				end
			elseif def.Style == "Dragon" then
				for _, sx in ipairs({ -1, 1 }) do
					local wing = makePropPart({ Name = "MiniWing", Size = Vector3.new(1.1, 0.68, 0.16) * evScale, Color = def.AccentColor, Material = Enum.Material.Neon, Anchored = false, Parent = pm })
					attachPart(wing, CFrame.new(sx * 1.18 * evScale, 0.24 * evScale, 0.24 * evScale) * CFrame.Angles(0, 0, math.rad(sx * 24)))
				end
			elseif def.Style == "GalaxyKing" then
				local ring = makePropPart({
					Name = "PetSaturnRing",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.13, 3.1, 3.1) * evScale,
					Color = def.AccentColor,
					Material = Enum.Material.Neon,
					Anchored = false,
					Parent = pm,
				})
				ring.Transparency = 0.25
				attachPart(ring, CFrame.Angles(math.rad(22), 0, math.rad(90)))
				local crown = makePropPart({ Name = "PetCrown", Size = Vector3.new(0.90, 0.52, 0.90) * evScale, Color = def.AccentColor, Material = Enum.Material.Neon, Anchored = false, Parent = pm })
				attachPart(crown, CFrame.new(0, 1.1 * evScale, 0) * CFrame.Angles(0, math.rad(45), 0))
			end
		end

		local spk: Sparkles? = nil
		if evLvl >= 1 or def.Rarity == "EPIC" or def.Rarity == "LEGENDARY" or def.Rarity == "MYTHIC" then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = if evLvl == 1 then Color3.fromRGB(255, 215, 65) else def.AccentColor
			sp.Parent = body
			spk = sp
		end

		local evTag = BounceConfig.GetPetEvolveLabel(evLvl)
		local displayName = if evTag ~= "" then (evTag .. " " .. def.Name) else (def.Icon .. " " .. def.Name)

		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(170, 26)
		bb.StudsOffset = Vector3.new(0, 1.8 * evScale, 0)
		bb.MaxDistance = 38
		bb.LightInfluence = 0
		bb.Parent = body
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.Text = displayName
		lbl.TextColor3 = if evLvl == 1 then Color3.fromRGB(255, 224, 72) else Color3.fromRGB(255, 255, 255)
		lbl.TextStrokeColor3 = Color3.fromRGB(20, 18, 42)
		lbl.TextStrokeTransparency = 0.1
		lbl.TextSize = 12
		lbl.Parent = bb

		return {
			Model = pm,
			Root = body,
			NameLabel = lbl,
			Sparkle = spk,
			Evolve = evLvl,
			CurrentPos = nil,
			Phase = slotIdx * 1.35,
		}
	end

	function handle:SetActivePets(pets: { ActivePetEntry })
		local sigParts: { string } = {}
		for _, entry in ipairs(pets) do
			table.insert(sigParts, entry.Uid .. ":" .. entry.PetId .. ":" .. tostring(entry.Evolve))
		end
		local nextSig = table.concat(sigParts, "|")
		if nextSig == activePetsSignature then
			return
		end
		activePetsSignature = nextSig
		destroyAllPets()
		if #pets == 0 then
			return
		end

		local folder = Instance.new("Folder")
		folder.Name = "EquippedPetCompanions"
		folder.Parent = Workspace

		for idx, entry in ipairs(pets) do
			if idx > #PET_FORMATION_OFFSETS then
				break
			end
			local built = buildOnePetModel(folder, entry, idx)
			if built then
				table.insert(spawnedPets, built)
			end
		end
	end

	local activeTrailObj: Trail? = nil
	local activeTrailIsRainbow = false

	function handle:SetPlayerTrail(character: Model?, trailId: string)
		activeTrailObj = nil
		activeTrailIsRainbow = false
		if not character then
			return
		end
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp or not hrp:IsA("BasePart") then
			return
		end
		for _, oldName in ipairs({ "PlayerFootTrail", "TrailAttA", "TrailAttB" }) do
			local old = hrp:FindFirstChild(oldName)
			if old then
				old:Destroy()
			end
		end
		local tier = BounceConfig.GetTrailTier(trailId)
		if tier.Id == "Trail_None" then
			return
		end
		local attA = Instance.new("Attachment")
		attA.Name = "TrailAttA"
		attA.Position = Vector3.new(-1.1, -1.6, 0)
		attA.Parent = hrp
		local attB = Instance.new("Attachment")
		attB.Name = "TrailAttB"
		attB.Position = Vector3.new(1.1, -1.6, 0)
		attB.Parent = hrp

		local tr = Instance.new("Trail")
		tr.Name = "PlayerFootTrail"
		tr.Attachment0 = attA
		tr.Attachment1 = attB
		tr.Lifetime = 0.65
		tr.MinLength = 0.1
		tr.LightEmission = 0.85
		tr.FaceCamera = true
		tr.Color = ColorSequence.new(tier.ColorA, tier.ColorB)
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.08),
			NumberSequenceKeypoint.new(0.7, 0.35),
			NumberSequenceKeypoint.new(1, 1.0),
		})
		tr.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.15),
			NumberSequenceKeypoint.new(1, 0.15),
		})
		tr.Parent = hrp
		activeTrailObj = tr
		activeTrailIsRainbow = tier.IsRainbow == true
	end

	function handle:UpdateActivePet(dt: number, hrp: BasePart)
		if activeTrailIsRainbow and activeTrailObj and activeTrailObj.Parent then
			local h1 = (os.clock() * 0.45) % 1
			local h2 = (h1 + 0.32) % 1
			activeTrailObj.Color = ColorSequence.new(Color3.fromHSV(h1, 0.9, 1), Color3.fromHSV(h2, 0.9, 1))
		end
		if #spawnedPets == 0 then
			return
		end
		petBobTime += dt * 3.4
		local lookDir = hrp.CFrame.LookVector
		local flatLook = Vector3.new(lookDir.X, 0, lookDir.Z)
		if flatLook.Magnitude < 0.01 then
			flatLook = Vector3.new(0, 0, -1)
		end

		for idx, sp in ipairs(spawnedPets) do
			local off = PET_FORMATION_OFFSETS[idx] or PET_FORMATION_OFFSETS[1]
			local ph = petBobTime + sp.Phase
			local bobY = math.sin(ph) * 0.42
			local targetPos = (hrp.CFrame * CFrame.new(off.X, off.Y + bobY, off.Z)).Position

			if not sp.CurrentPos or (sp.CurrentPos - targetPos).Magnitude > 35 then
				sp.CurrentPos = targetPos
			else
				sp.CurrentPos = sp.CurrentPos:Lerp(targetPos, math.min(dt * 8.5, 1))
			end

			if sp.Evolve >= 2 then
				local hue = ((petBobTime + idx * 0.4) * 0.18) % 1
				local rCol = Color3.fromHSV(hue, 0.85, 1)
				local sm = sp.Root:FindFirstChildOfClass("SpecialMesh")
				if sm then
					sm.VertexColor = Vector3.new(0.55 + rCol.R * 0.95, 0.55 + rCol.G * 0.95, 0.55 + rCol.B * 0.95)
				else
					sp.Root.Color = rCol
				end
				if sp.Sparkle then
					sp.Sparkle.SparkleColor = Color3.fromHSV((hue + 0.35) % 1, 0.9, 1)
				end
				if sp.NameLabel then
					sp.NameLabel.TextColor3 = Color3.fromHSV((hue + 0.12) % 1, 0.65, 1)
				end
			end

			local petYawFlip = if sp.Root:IsA("MeshPart") then math.pi else 0
			local targetCF = CFrame.lookAt(sp.CurrentPos, sp.CurrentPos + flatLook)
				* CFrame.Angles(math.sin(ph * 0.8) * 0.08, petYawFlip, math.cos(ph) * 0.06)
			if sp.Model.PrimaryPart then
				sp.Model:PivotTo(targetCF)
			else
				sp.Root.CFrame = targetCF
			end
		end
	end

	function handle:Destroy()
		destroyBackpack()
		destroyWings()
		destroyShoes()
		destroyAllPets()
		clockModel:Destroy()
	end

	return handle
end

return CompanionProps
