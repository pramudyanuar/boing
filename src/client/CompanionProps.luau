--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local BounceConfig = require(ReplicatedStorage:WaitForChild("BounceConfig"))

export type CompanionPropsHandle = {
	UpdateAlarmCompanion: (self: CompanionPropsHandle, dt: number, hrp: BasePart, altitudeMeters: number, visible: boolean) -> (),
	SetRocketBackpack: (self: CompanionPropsHandle, character: Model?, enabled: boolean) -> (),
	SetPlayerWings: (self: CompanionPropsHandle, character: Model?, hasWings: boolean, color: Color3?, material: Enum.Material?, wingId: string?) -> (),
	SetPlayerShoes: (self: CompanionPropsHandle, character: Model?, shoeId: string, accentColor: Color3?) -> (),
	SetActivePet: (self: CompanionPropsHandle, petId: string, evolveLevel: number?) -> (),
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
			local sc = 0.92
			cl:ScaleTo(sc)
			for _, d in ipairs(cl:GetDescendants()) do
				if d:IsA("SpecialMesh") then
					d.Scale = d.Scale * sc
				elseif d:IsA("BasePart") then
					d.Anchored = false
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.Massless = true
				end
			end
			local baseTorsoCF = torso.CFrame * CFrame.new(0, 0.15, 0.82)
			cl:PivotTo(baseTorsoCF)

			local wingLJoint: Weld? = nil
			local wingRJoint: Weld? = nil
			local wingLBaseC0: CFrame? = nil
			local wingRBaseC0: CFrame? = nil

			for _, d in ipairs(cl:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Parent = wm
					if d.Name == "Wing_Left" or d.Name == "Wing_Right" then
						local w = Instance.new("Weld")
						w.Part0 = torso
						w.Part1 = d
						w.C0 = torso.CFrame:ToObjectSpace(d.CFrame)
						w.Parent = d
						if d.Name == "Wing_Left" then
							wingLJoint = w
							wingLBaseC0 = w.C0
						else
							wingRJoint = w
							wingRBaseC0 = w.C0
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

			-- Live smooth flapping loop on Wing_Left & Wing_Right!
			if wingLJoint and wingRJoint and wingLBaseC0 and wingRBaseC0 then
				task.spawn(function()
					local t = 0
					while wm.Parent ~= nil and wingLJoint.Parent ~= nil and wingRJoint.Parent ~= nil do
						local dt = task.wait(1 / 30)
						t += dt * 6.5
						local flap = math.sin(t) * math.rad(16)
						wingLJoint.C0 = wingLBaseC0 * CFrame.Angles(0, flap, 0)
						wingRJoint.C0 = wingRBaseC0 * CFrame.Angles(0, -flap, 0)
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
		local isCosmic = (shoeId == "SepatuKosmik")
		local isRocket = (shoeId == "SepatuRoket")
		local isSpring = (shoeId == "SepatuPer")
		local isSandal = (shoeId == "SandalJepit")

		local propModels = ReplicatedStorage:FindFirstChild("PropModels")
		local tierShoeName = BounceConfig.SHOE_MODEL_NAMES[shoeId]
		local tierShoeTpl = if propModels and tierShoeName then propModels:FindFirstChild(tierShoeName) else nil
		local shoeLeftTpl = if propModels then propModels:FindFirstChild("Shoe_Left") else nil
		local shoeRightTpl = if propModels then propModels:FindFirstChild("Shoe_Right") else nil

		for _, foot in ipairs(feet) do
			local isLeft = (foot == leftFoot)
			local chosenTpl = tierShoeTpl or (if isLeft then shoeLeftTpl else shoeRightTpl)
			if chosenTpl and chosenTpl:IsA("Model") then
				local cl = chosenTpl:Clone()
				local sc = 0.42
				cl:ScaleTo(sc)
				for _, d in ipairs(cl:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.Scale = d.Scale * sc
					elseif d:IsA("BasePart") then
						d.Anchored = false
						d.CanCollide = false
						d.CanTouch = false
						d.CanQuery = false
						d.Massless = true
					end
				end
				cl:PivotTo(foot.CFrame * CFrame.new(0, footBottomY - 0.14, -0.08))
				for _, d in ipairs(cl:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Parent = sm
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = foot
						weld.Part1 = d
						weld.Parent = d
					end
				end
				cl:Destroy()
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
	-- 5. FLOATING 3D PET COMPANION (Follows player smoothly in Lobby & Space!)
	-- =========================================================================
	local petModel: Model? = nil
	local petRoot: Part? = nil
	local petNameLabel: TextLabel? = nil
	local petSparkle: Sparkles? = nil
	local currentPetId = ""
	local currentPetEvolve = 0
	local petBobTime = 0
	local petCurrentPos: Vector3? = nil

	local function destroyPet(): ()
		if petModel then
			petModel:Destroy()
			petModel = nil
			petRoot = nil
			petNameLabel = nil
			petSparkle = nil
		end
	end

	function handle:SetActivePet(petId: string, evolveLevel: number?)
		local evLvl = evolveLevel or 0
		if petId == currentPetId and evLvl == currentPetEvolve then
			return
		end
		currentPetId = petId
		currentPetEvolve = evLvl
		destroyPet()
		if petId == "" then
			return
		end

		local def = BounceConfig.GetPetDef(petId)
		if not def then
			return
		end

		local existingPet = Workspace:FindFirstChild("EquippedPetCompanion")
		if existingPet then
			existingPet:Destroy()
		end

		local pm = Instance.new("Model")
		pm.Name = "EquippedPetCompanion"
		pm.Parent = Workspace
		petModel = pm

		local evScale = if evLvl >= 2 then 1.22 elseif evLvl == 1 then 1.12 else 1.0
		local baseSize = if def.Style == "Pillow" then Vector3.new(2.0, 1.4, 1.2) else Vector3.new(1.85, 1.85, 1.85)
		local bodyCol = if evLvl == 1 then Color3.fromRGB(255, 206, 58) else def.BodyColor
		local bodyMat = if evLvl >= 2 or def.Rarity == "LEGENDARY" or def.Rarity == "MYTHIC" or def.Style == "Comet"
			then Enum.Material.Neon
			elseif evLvl == 1 then Enum.Material.Metal
			else Enum.Material.SmoothPlastic

		local body = makePropPart({
			Name = "PetBody",
			Shape = if def.Style == "Pillow" then Enum.PartType.Block else Enum.PartType.Ball,
			Size = baseSize * evScale,
			Color = bodyCol,
			Material = bodyMat,
			Anchored = true,
			Parent = pm,
		})
		pm.PrimaryPart = body
		petRoot = body

		local function attachPart(p: Part, localCF: CFrame): ()
			p.Anchored = false
			p.CFrame = body.CFrame * localCF
			local w = Instance.new("WeldConstraint")
			w.Part0 = body
			w.Part1 = p
			w.Parent = p
		end

		-- Cute glossy eyes facing forward (-Z)
		for _, ex in ipairs({ -0.36, 0.36 }) do
			local eye = makePropPart({
				Name = "Eye",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.28, 0.32, 0.18),
				Color = Color3.fromRGB(22, 20, 38),
				Anchored = false,
				Parent = pm,
			})
			attachPart(eye, CFrame.new(ex, 0.16, -0.82))
		end

		-- Unique 3D style accessories per Pet!
		if def.Style == "Duck" then
			local beak = makePropPart({ Name = "Beak", Size = Vector3.new(0.55, 0.28, 0.55), Color = def.AccentColor, Anchored = false, Parent = pm })
			attachPart(beak, CFrame.new(0, -0.05, -0.95))
		elseif def.Style == "Cat" or def.Style == "AstroCat" then
			for _, sx in ipairs({ -0.55, 0.55 }) do
				local ear = makePropPart({ Name = "Ear", Size = Vector3.new(0.42, 0.55, 0.32), Color = def.AccentColor, Anchored = false, Parent = pm })
				attachPart(ear, CFrame.new(sx, 0.85, 0) * CFrame.Angles(0, 0, math.rad(if sx < 0 then 18 else -18)))
			end
			if def.Style == "AstroCat" then
				local helmet = makePropPart({
					Name = "SpaceHelmet",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(2.35, 2.35, 2.35),
					Color = def.AccentColor,
					Material = Enum.Material.Glass,
					Anchored = false,
					Parent = pm,
				})
				helmet.Transparency = 0.62
				attachPart(helmet, CFrame.new(0, 0, 0))
			end
		elseif def.Style == "Alien" then
			for _, sx in ipairs({ -0.45, 0.45 }) do
				local ant = makePropPart({ Name = "Antenna", Size = Vector3.new(0.14, 0.7, 0.14), Color = def.BodyColor, Anchored = false, Parent = pm })
				attachPart(ant, CFrame.new(sx, 1.05, 0) * CFrame.Angles(0, 0, math.rad(if sx < 0 then 16 else -16)))
				local tip = makePropPart({ Name = "Tip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.32, 0.32, 0.32), Color = def.AccentColor, Material = Enum.Material.Neon, Anchored = false, Parent = pm })
				attachPart(tip, CFrame.new(sx * 1.25, 1.42, 0))
			end
		elseif def.Style == "Dragon" then
			for _, sx in ipairs({ -1, 1 }) do
				local wing = makePropPart({ Name = "MiniWing", Size = Vector3.new(1.15, 0.72, 0.18), Color = def.AccentColor, Material = Enum.Material.Neon, Anchored = false, Parent = pm })
				attachPart(wing, CFrame.new(sx * 1.25, 0.25, 0.25) * CFrame.Angles(0, 0, math.rad(sx * 24)))
			end
		elseif def.Style == "GalaxyKing" then
			local ring = makePropPart({
				Name = "PetSaturnRing",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.14, 3.3, 3.3),
				Color = def.AccentColor,
				Material = Enum.Material.Neon,
				Anchored = false,
				Parent = pm,
			})
			ring.Transparency = 0.25
			attachPart(ring, CFrame.Angles(math.rad(22), 0, math.rad(90)))
			local crown = makePropPart({ Name = "PetCrown", Size = Vector3.new(0.95, 0.55, 0.95), Color = def.AccentColor, Material = Enum.Material.Neon, Anchored = false, Parent = pm })
			attachPart(crown, CFrame.new(0, 1.15, 0) * CFrame.Angles(0, math.rad(45), 0))
		end

		if evLvl >= 1 or def.Rarity == "EPIC" or def.Rarity == "LEGENDARY" or def.Rarity == "MYTHIC" then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = if evLvl == 1 then Color3.fromRGB(255, 215, 65) else def.AccentColor
			sp.Parent = body
			petSparkle = sp
		end

		local evTag = BounceConfig.GetPetEvolveLabel(evLvl)
		local displayName = if evTag ~= "" then (evTag .. " " .. def.Name) else (def.Icon .. " " .. def.Name)

		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(185, 28)
		bb.StudsOffset = Vector3.new(0, 1.9, 0)
		bb.MaxDistance = 46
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
		lbl.TextSize = 13
		lbl.Parent = bb
		petNameLabel = lbl
	end

	function handle:UpdateActivePet(dt: number, hrp: BasePart)
		if not petModel or not petRoot then
			return
		end
		petBobTime += dt * 3.4
		if currentPetEvolve >= 2 then
			local hue = (petBobTime * 0.18) % 1
			local rb = Color3.fromHSV(hue, 0.85, 1)
			petRoot.Color = rb
			if petSparkle then
				petSparkle.SparkleColor = Color3.fromHSV((hue + 0.35) % 1, 0.9, 1)
			end
			if petNameLabel then
				petNameLabel.TextColor3 = Color3.fromHSV((hue + 0.12) % 1, 0.65, 1)
			end
		end
		local bobY = math.sin(petBobTime) * 0.42
		local targetPos = (hrp.CFrame * CFrame.new(-3.1, 1.35 + bobY, 1.1)).Position
		if not petCurrentPos or (petCurrentPos - targetPos).Magnitude > 35 then
			petCurrentPos = targetPos
		else
			petCurrentPos = petCurrentPos:Lerp(targetPos, math.min(dt * 8.5, 1))
		end
		local lookDir = hrp.CFrame.LookVector
		local flatLook = Vector3.new(lookDir.X, 0, lookDir.Z)
		if flatLook.Magnitude < 0.01 then
			flatLook = Vector3.new(0, 0, -1)
		end
		petRoot.CFrame = CFrame.lookAt(petCurrentPos, petCurrentPos + flatLook)
			* CFrame.Angles(math.sin(petBobTime * 0.8) * 0.08, 0, math.cos(petBobTime) * 0.06)
	end

	function handle:Destroy()
		destroyBackpack()
		destroyWings()
		destroyShoes()
		destroyPet()
		clockModel:Destroy()
	end

	return handle
end

return CompanionProps
