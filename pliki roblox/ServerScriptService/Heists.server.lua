-- Script: ServerScriptService > Heists
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Wanted = nil
pcall(function()
	local wObj = SSS:FindFirstChild("Wanted")
	if wObj and wObj:IsA("ModuleScript") then
		Wanted = require(wObj)
	end
end)

local function getOrCreateRemote(name)
	local r = RS:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = RS
	end
	return r
end

local missionEvent = getOrCreateRemote("MissionStatus")
local questEvent   = getOrCreateRemote("QuestUpdate")
local wantedEvent  = getOrCreateRemote("WantedStarsUpdate")
local targetEvent  = getOrCreateRemote("MissionTargetPos")

local function notify(plr, text, duration)
	if not plr or not plr.Parent then return end
	if Wanted and type(Wanted.notify) == "function" then
		pcall(function() Wanted.notify(plr, text) end)
	end
	pcall(function() missionEvent:FireClient(plr, text, duration or 4) end)
end

local function ensureCash(plr)
	if not plr or not plr.Parent then return nil end
	local ls = plr:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = plr
	end
	local cash = ls:FindFirstChild("Cash")
	if not cash then
		cash = Instance.new("IntValue")
		cash.Name = "Cash"
		cash.Value = 1000000
		cash.Parent = ls
	end
	return cash
end

local function addCash(plr, amount)
	local cash = ensureCash(plr)
	if cash and amount ~= 0 then
		cash.Value = math.max(0, cash.Value + amount)
	end
end

local playerState = {}
local activeCops = {}

local function syncWanted(plr)
	local st = playerState[plr]
	if not st or not plr.Parent then return end
	pcall(function() wantedEvent:FireClient(plr, st.stars, st.escapeTimer) end)
	if Wanted then
		for _, fnName in ipairs({ "setWanted", "SetWanted", "add", "Add" }) do
			if type(Wanted[fnName]) == "function" then
				pcall(function() Wanted[fnName](plr, st.stars) end)
				break
			end
		end
	end
end

local function clearCopsForPlayer(plr)
	if activeCops[plr] then
		for _, obj in ipairs(activeCops[plr]) do
			if obj and obj.Parent then obj:Destroy() end
		end
		activeCops[plr] = {}
	end
end

local function addStars(plr, amount)
	local st = playerState[plr]
	if not st or st.inJail then return end
	st.stars = math.clamp(st.stars + amount, 0, 5)
	st.escapeTimer = 15
	syncWanted(plr)
end

local function attachSmoothCarDrive(carModel, seat, rootPart, maxSpeed, turnSpeed)
	seat:SetAttribute("ClientMaxSpeed", maxSpeed or 72)
	seat:SetAttribute("ClientTurnSpeed", turnSpeed or 1.85)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		local plr = occ and occ.Parent and Players:GetPlayerFromCharacter(occ.Parent)
		if plr and rootPart and rootPart.Parent then
			pcall(function() rootPart:SetNetworkOwner(plr) end)
		end
	end)
end

local function createParkedCar(name, color, maxSpeed, cf)
	local m = Instance.new("Model")
	m.Name = name

	local width, height, length = 6.6, 1.4, 15.0
	local function part(pName, size, offset, col, mat, shape, collide, transp, massless)
		local p = Instance.new("Part")
		p.Name = pName
		p.Size = size
		p.CFrame = cf * offset
		p.Color = col
		p.Material = mat or Enum.Material.Metal
		p.CanCollide = (collide == true)
		p.Massless = (massless ~= false)
		p.Anchored = false
		p.Transparency = transp or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then p.Shape = shape end
		p.Parent = m
		return p
	end

	local body = part("Body", Vector3.new(width, height, length), CFrame.new(0, 2.2, 0), color, Enum.Material.Metal, nil, true, 0, false)
	body.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.08, 0.05, 1, 1)

	local function weld(p)
		local w = Instance.new("WeldConstraint")
		w.Part0 = body; w.Part1 = p; w.Parent = p
	end

	weld(part("Roof", Vector3.new(width - 1.3, 0.28, 6.2), CFrame.new(0, 3.65, 0.8), color, Enum.Material.Metal))
	weld(part("Glass", Vector3.new(width - 1.45, 1.3, 6.0), CFrame.new(0, 3.0, 0.8), Color3.fromRGB(28, 38, 50), Enum.Material.Glass, nil, false, 0.25))
	weld(part("BumperF", Vector3.new(width + 0.25, 0.7, 0.6), CFrame.new(0, 1.75, -7.65), Color3.fromRGB(28, 30, 34), Enum.Material.SmoothPlastic))
	weld(part("BumperR", Vector3.new(width + 0.25, 0.7, 0.6), CFrame.new(0, 1.75, 7.65), Color3.fromRGB(28, 30, 34), Enum.Material.SmoothPlastic))
	weld(part("HeadL", Vector3.new(1.1, 0.4, 0.2), CFrame.new(-2.2, 2.3, -7.52), Color3.fromRGB(255, 245, 200), Enum.Material.Neon))
	weld(part("HeadR", Vector3.new(1.1, 0.4, 0.2), CFrame.new(2.2, 2.3, -7.52), Color3.fromRGB(255, 245, 200), Enum.Material.Neon))
	weld(part("TailL", Vector3.new(1.2, 0.4, 0.2), CFrame.new(-2.2, 2.3, 7.52), Color3.fromRGB(220, 30, 30), Enum.Material.Neon))
	weld(part("TailR", Vector3.new(1.2, 0.4, 0.2), CFrame.new(2.2, 2.3, 7.52), Color3.fromRGB(220, 30, 30), Enum.Material.Neon))

	for _, x in ipairs({ -3.55, 3.55 }) do
		for _, z in ipairs({ -4.8, 4.8 }) do
			weld(part("Tire", Vector3.new(1.1, 2.4, 2.4), CFrame.new(x, 1.35, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(22, 22, 25), Enum.Material.Rubber, Enum.PartType.Cylinder))
			weld(part("Rim", Vector3.new(1.18, 1.35, 1.35), CFrame.new(x, 1.35, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(190, 195, 205), Enum.Material.Metal, Enum.PartType.Cylinder))
		end
	end

	local seat = Instance.new("VehicleSeat")
	seat.Name = "VehicleSeat"
	seat.Size = Vector3.new(2.2, 0.8, 2.2)
	seat.CFrame = cf * CFrame.new(0, 3.0, 0.8)
	seat.Anchored = false
	seat.CanCollide = false
	seat.Massless = true
	seat.Parent = m
	weld(seat)

	m.PrimaryPart = body
	attachSmoothCarDrive(m, seat, body, maxSpeed, 1.8)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Wsiądź i odjedź"
	prompt.ObjectText = name
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	local stolenReported = false
	prompt.Triggered:Connect(function(plr)
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		seat:Sit(hum)
		if not stolenReported then
			stolenReported = true
			addStars(plr, 1)
			notify(plr, "Zabrano auto z parkingu („" .. name .. "”)! (+1 ★) Jedź WASD!", 4)
		end
	end)

	return m
end

local jailFolder = workspace:FindFirstChild("CityJail")
if jailFolder then jailFolder:Destroy() end
jailFolder = Instance.new("Folder")
jailFolder.Name = "CityJail"
jailFolder.Parent = workspace

local jailCenter = Vector3.new(900, 4, 900)
do
	local floor = Instance.new("Part")
	floor.Name = "JailFloor"
	floor.Size = Vector3.new(26, 1, 26)
	floor.Position = jailCenter - Vector3.new(0, 0.5, 0)
	floor.Anchored = true
	floor.Material = Enum.Material.Concrete
	floor.Color = Color3.fromRGB(68, 70, 76)
	floor.Parent = jailFolder

	local roof = floor:Clone()
	roof.Name = "JailRoof"
	roof.Position = jailCenter + Vector3.new(0, 11, 0)
	roof.Parent = jailFolder

	local walls = {
		{ size = Vector3.new(26, 11, 1), offset = Vector3.new(0, 5.5, -12.5) },
		{ size = Vector3.new(1, 11, 26), offset = Vector3.new(-12.5, 5.5, 0) },
		{ size = Vector3.new(1, 11, 26), offset = Vector3.new(12.5, 5.5, 0) },
	}
	for _, w in ipairs(walls) do
		local p = Instance.new("Part")
		p.Size = w.size; p.Position = jailCenter + w.offset
		p.Anchored = true; p.Material = Enum.Material.Brick
		p.Color = Color3.fromRGB(92, 94, 102); p.Parent = jailFolder
	end

	for x = -11, 11, 2 do
		local bar = Instance.new("Part")
		bar.Name = "JailBar"; bar.Size = Vector3.new(0.4, 11, 0.4)
		bar.Position = jailCenter + Vector3.new(x, 5.5, 12.5)
		bar.Anchored = true; bar.Material = Enum.Material.Metal
		bar.Color = Color3.fromRGB(28, 28, 34); bar.Parent = jailFolder
	end
end

local function sendToJail(plr, reason)
	local st = playerState[plr]
	if not st or st.inJail or st.stars <= 0 then return end
	st.inJail = true; st.stars = 0; st.escapeTimer = 0; st.activeDelivery = nil
	syncWanted(plr); clearCopsForPlayer(plr)

	local char = plr.Character
	if char then char:PivotTo(CFrame.new(jailCenter + Vector3.new(0, 3, 0))) end

	for sec = 15, 1, -1 do
		if not plr.Parent then break end
		local c = plr.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if hrp and (hrp.Position - jailCenter).Magnitude > 15 then
			c:PivotTo(CFrame.new(jailCenter + Vector3.new(0, 3, 0)))
		end
		notify(plr, (reason or "Złapała Cię policja!") .. " Areszt: " .. sec .. "s", 1.2)
		task.wait(1)
	end

	st.inJail = false
	if plr.Parent and plr.Character then
		local sp = workspace:FindFirstChild("CityHallSpawn") or workspace:FindFirstChildOfClass("SpawnLocation")
		if sp and sp:IsA("BasePart") then plr.Character:PivotTo(sp.CFrame + Vector3.new(0, 3, 0)) end
		notify(plr, "Wyszedłeś z aresztu!", 4)
	end
end

local function hasLineOfSight(fromPos, targetChar, copModel)
	local targetHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
	if not targetHrp then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { copModel, targetChar }
	params.IgnoreWater = true
	return workspace:Raycast(fromPos, targetHrp.Position - fromPos, params) == nil
end

local function buildPoliceCarModel(startCf, isSwat)
	local carModel = Instance.new("Model")
	carModel.Name = isSwat and "SWATVan" or "PoliceCruiser"

	local function addPart(name, size, offset, color, mat, shape)
		local p = Instance.new("Part")
		p.Name = name; p.Size = size; p.CFrame = startCf * offset
		p.Anchored = true; p.CanCollide = (name == "Body")
		p.Color = color; p.Material = mat or Enum.Material.SmoothPlastic
		if shape then p.Shape = shape end
		p.Parent = carModel
		return p
	end

	local body = addPart("Body", isSwat and Vector3.new(7.6, 1.8, 16.5) or Vector3.new(6.8, 1.4, 15.2), CFrame.new(0, 0, 0), isSwat and Color3.fromRGB(24, 27, 34) or Color3.fromRGB(18, 32, 82), Enum.Material.Metal)
	addPart("Cabin", isSwat and Vector3.new(7.2, 2.3, 12.5) or Vector3.new(6.0, 1.5, 7.4), CFrame.new(0, isSwat and 2.0 or 1.4, 0.6), isSwat and Color3.fromRGB(30, 34, 42) or Color3.fromRGB(242, 244, 248))
	local sirenL = addPart("SirenL", Vector3.new(1.8, 0.45, 0.9), CFrame.new(-1.1, isSwat and 3.35 or 2.35, 0.4), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
	local sirenR = addPart("SirenR", Vector3.new(1.8, 0.45, 0.9), CFrame.new(1.1, isSwat and 3.35 or 2.35, 0.4), Color3.fromRGB(30, 95, 255), Enum.Material.Neon)

	carModel.PrimaryPart = body
	task.spawn(function()
		local toggle = false
		while carModel.Parent do
			toggle = not toggle
			sirenL.Color = toggle and Color3.fromRGB(255, 30, 30) or Color3.fromRGB(30, 95, 255)
			sirenR.Color = toggle and Color3.fromRGB(30, 95, 255) or Color3.fromRGB(255, 30, 30)
			task.wait(0.25)
		end
	end)
	return carModel
end

local function spawnCopAt(pos, index, isSwat)
	local cop = Instance.new("Model")
	cop.Name = (isSwat and "SWAT_" or "Policjant_") .. index

	local uniformColor = isSwat and Color3.fromRGB(26, 30, 36) or Color3.fromRGB(22, 42, 105)
	local pantsColor   = isSwat and Color3.fromRGB(22, 25, 30) or Color3.fromRGB(18, 30, 75)
	local skinColor    = Color3.fromRGB(232, 192, 152)

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"; hrp.Size = Vector3.new(2, 2, 1)
	hrp.Position = pos + Vector3.new(0, 1, 0); hrp.Transparency = 1; hrp.CanCollide = false; hrp.Parent = cop

	local function limb(name, size, offset, color, mat, shape)
		local p = Instance.new("Part")
		p.Name = name; p.Size = size; p.CFrame = hrp.CFrame * offset
		p.Color = color; p.Material = mat or Enum.Material.SmoothPlastic; p.CanCollide = false
		if shape then p.Shape = shape end
		p.Parent = cop
		local w = Instance.new("WeldConstraint"); w.Part0 = hrp; w.Part1 = p; w.Parent = p
		return p
	end

	limb("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 0, 0), uniformColor)
	limb("LeftLeg", Vector3.new(0.9, 2, 0.95), CFrame.new(-0.5, -2, 0), pantsColor)
	limb("RightLeg", Vector3.new(0.9, 2, 0.95), CFrame.new(0.5, -2, 0), pantsColor)
	limb("LeftArm", Vector3.new(0.85, 1.8, 0.85), CFrame.new(-1.45, 0.25, -0.45) * CFrame.Angles(math.rad(65), 0, math.rad(-12)), uniformColor)
	limb("RightArm", Vector3.new(0.85, 1.8, 0.85), CFrame.new(1.45, 0.25, -0.55) * CFrame.Angles(math.rad(75), 0, math.rad(10)), uniformColor)
	limb("Head", Vector3.new(1.25, 1.25, 1.25), CFrame.new(0, 1.65, 0), skinColor, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	limb(isSwat and "Helmet" or "PoliceCap", Vector3.new(1.4, 0.6, 1.4), CFrame.new(0, 2.15, 0), isSwat and Color3.fromRGB(22, 25, 30) or Color3.fromRGB(18, 34, 88))
	local gunPart = limb("Weapon", isSwat and Vector3.new(0.32, 0.45, 2.4) or Vector3.new(0.28, 0.38, 1.4), CFrame.new(0.95, 0.35, -1.35), Color3.fromRGB(24, 24, 28), Enum.Material.Metal)

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = isSwat and 180 or 100; hum.Health = hum.MaxHealth
	hum.WalkSpeed = isSwat and 17.5 or 15.5; hum.HipHeight = 2.0; hum.Parent = cop

	cop.PrimaryPart = hrp; cop.Parent = workspace
	return cop, hrp, hum, gunPart
end

local function spawnPoliceSquad(plr, heistPos, starsCount)
	clearCopsForPlayer(plr)
	activeCops[plr] = {}

	task.spawn(function()
		local st = playerState[plr]
		if not st or st.stars <= 0 or st.inJail then return end
		task.wait(1.8)
		st = playerState[plr]
		if not plr.Parent or not st or st.stars <= 0 or st.inJail then return end

		local isSwat = (starsCount >= 4)
		local squadCount = (starsCount >= 4) and 4 or (starsCount >= 2 and 3 or 2)
		local stopPos = Vector3.new(heistPos.X + 18, 2.0, heistPos.Z + 12)
		local startPos = stopPos + Vector3.new(55, 0, 38)
		local driveCf = CFrame.lookAt(startPos, Vector3.new(stopPos.X, startPos.Y, stopPos.Z))
		local targetCf = CFrame.lookAt(stopPos, Vector3.new(heistPos.X, stopPos.Y, heistPos.Z))

		local carModel = buildPoliceCarModel(driveCf, isSwat)
		carModel.Parent = workspace
		table.insert(activeCops[plr], carModel)
		notify(plr, isSwat and "Jednostka SWAT wkracza!" or "Nadjeżdża policja!", 3)

		local travelTime, elapsed = 1.8, 0
		while carModel.Parent and elapsed < travelTime do
			elapsed += RunService.Heartbeat:Wait()
			local alpha = math.clamp(elapsed / travelTime, 0, 1)
			carModel:PivotTo(driveCf:Lerp(targetCf, 1 - (1 - alpha) ^ 2))
		end

		if not plr.Parent or not playerState[plr] or playerState[plr].stars <= 0 or playerState[plr].inJail then return end

		local offsets = { Vector3.new(-6, 1.5, 0), Vector3.new(6, 1.5, 1.5), Vector3.new(-6, 1.5, 4), Vector3.new(6, 1.5, -3) }
		for i = 1, squadCount do
			local cop, hrp, hum, gunPart = spawnCopAt(targetCf:PointToWorldSpace(offsets[i]), i, isSwat)
			table.insert(activeCops[plr], cop)

			hum.Died:Connect(function()
				if plr.Parent and playerState[plr] and playerState[plr].stars > 0 then
					local rewardCop = isSwat and 450 or 220
					addCash(plr, rewardCop); addStars(plr, 1)
					notify(plr, "Pokonano funkcjonariusza! +$" .. rewardCop .. " (+1 ★)", 3)
				end
			end)

			task.spawn(function()
				local lastShot = 0
				local fireRate = isSwat and 0.75 or 1.25
				local dmg = isSwat and 14 or 9
				while cop.Parent and hum.Health > 0 and plr.Parent do
					local curSt = playerState[plr]
					if not curSt or curSt.stars <= 0 or curSt.inJail then break end
					local pChar = plr.Character
					local pHrp = pChar and pChar:FindFirstChild("HumanoidRootPart")
					local pHum = pChar and pChar:FindFirstChildOfClass("Humanoid")
					if pHrp and pHum and pHum.Health > 0 then
						local dist = (pHrp.Position - hrp.Position).Magnitude
						if dist <= 5.5 then sendToJail(plr, "Policjant Cię złapał!"); break end
						hum:MoveTo(pHrp.Position)
						if dist <= 75 and (os.clock() - lastShot) >= fireRate and hasLineOfSight(gunPart.Position, pChar, cop) then
							lastShot = os.clock()
							pHum:TakeDamage(dmg)
							if pHum.Health <= 0 then sendToJail(plr, "Zostałeś postrzelony przez policję!"); break end
						end
					end
					task.wait(0.2)
				end
				if cop.Parent then Debris:AddItem(cop, 2) end
			end)
		end
	end)
end

task.spawn(function()
	while true do
		task.wait(1)
		for _, plr in ipairs(Players:GetPlayers()) do
			local st = playerState[plr]
			if st and st.stars > 0 and not st.inJail then
				local char = plr.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local minCopDist = 9999
				if hrp and activeCops[plr] then
					for _, obj in ipairs(activeCops[plr]) do
						if obj and obj.Parent and obj:FindFirstChild("HumanoidRootPart") then
							local d = (obj.HumanoidRootPart.Position - hrp.Position).Magnitude
							if d < minCopDist then minCopDist = d end
						end
					end
				end
				if minCopDist > 140 then
					st.escapeTimer -= 1
					if st.escapeTimer <= 0 then
						st.stars = 0; st.escapeTimer = 0
						clearCopsForPlayer(plr)
						notify(plr, "Zgubiłeś policję!", 4)
					end
				else
					st.escapeTimer = 15
				end
				syncWanted(plr)
			end
		end
	end
end)

local folder = workspace:FindFirstChild("HeistSpots")
if folder then folder:Destroy() end
folder = Instance.new("Folder"); folder.Name = "HeistSpots"; folder.Parent = workspace

local templates = {
	{ name = "Bankomat Północ",  kind = "ATM",  reward = 2500, robTime = 6,  cooldown = 25 },
	{ name = "Sejf Centrum",     kind = "SAFE", reward = 5500, robTime = 8,  cooldown = 35 },
	{ name = "Bankomat Port",    kind = "ATM",  reward = 3200, robTime = 6,  cooldown = 25 },
	{ name = "Skarbiec Bankowy", kind = "SAFE", reward = 9000, robTime = 10, cooldown = 45 },
}

local spotParts = {}

local function assignNextMission(plr)
	local st = playerState[plr]
	if not st then return end
	local idx = math.random(1, #templates)
	local pick = templates[idx]
	local spotObj = spotParts[idx]
	st.currentMission = pick.name
	pcall(function()
		questEvent:FireClient(plr, "MISJA: Obrabuj „" .. pick.name .. "” (+$" .. pick.reward .. ")")
		if spotObj and spotObj.part then targetEvent:FireClient(plr, pick.name, spotObj.part.Position) end
	end)
end

for _, data in ipairs(templates) do
	local part = Instance.new("Part")
	part.Name = data.name
	part.Size = data.kind == "ATM" and Vector3.new(2.6, 4.8, 1.8) or Vector3.new(3.8, 4.5, 2.5)
	part.Position = Vector3.new(140, 3, 140)
	part.Anchored = true; part.CanCollide = true; part.Material = Enum.Material.DiamondPlate
	part.Color = data.kind == "ATM" and Color3.fromRGB(35, 135, 80) or Color3.fromRGB(165, 50, 50)
	part.Parent = folder

	local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0, 200, 0, 42); bb.StudsOffset = Vector3.new(0, 3.8, 0); bb.AlwaysOnTop = true; bb.Parent = part
	local label = Instance.new("TextLabel"); label.Size = UDim2.new(1, 0, 1, 0); label.BackgroundTransparency = 0.28; label.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	label.TextColor3 = Color3.fromRGB(255, 225, 95); label.TextScaled = true; label.Font = Enum.Font.GothamBold
	label.Text = data.name .. " (+$" .. data.reward .. ")"; label.Parent = bb

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = data.kind == "ATM" and "Włam się" or "Otwórz sejf"
	prompt.ObjectText = data.name; prompt.HoldDuration = 1.2; prompt.MaxActivationDistance = 14; prompt.RequiresLineOfSight = false; prompt.Parent = part

	table.insert(spotParts, { part = part, data = data })

	local busy = false
	prompt.Triggered:Connect(function(plr)
		local st = playerState[plr]
		if st and st.inJail then return end
		if busy then notify(plr, data.name .. " jest pusty!", 3); return end
		busy = true; prompt.Enabled = false
		label.Text = "NAPAD (" .. data.robTime .. "s)"; label.TextColor3 = Color3.fromRGB(255, 85, 85)
		addStars(plr, data.kind == "SAFE" and 2 or 1)
		spawnPoliceSquad(plr, part.Position, st and st.stars or 1)

		local aborted = false
		for rem = data.robTime, 1, -1 do
			if st and st.inJail then aborted = true; break end
			label.Text = "NAPAD (" .. rem .. "s)"
			notify(plr, "Obrabiasz: " .. data.name .. " — " .. rem .. "s", 1.2)
			task.wait(1)
		end

		if not aborted and plr.Parent then
			local bonus = (st and st.currentMission == data.name) and 1500 or 0
			local total = data.reward + bonus
			addCash(plr, total)
			notify(plr, "Napad udany! +$" .. total .. " — zgub policję (>140m)!", 5)
			if bonus > 0 then assignNextMission(plr) end
		end

		label.Text = "PUSTY (" .. data.cooldown .. "s)"; label.TextColor3 = Color3.fromRGB(160, 160, 160)
		task.wait(data.cooldown)
		label.Text = data.name .. " (+$" .. data.reward .. ")"; label.TextColor3 = Color3.fromRGB(255, 225, 95)
		prompt.Enabled = true; busy = false
	end)
end

local courierFolder = workspace:FindFirstChild("CourierJobs")
if courierFolder then courierFolder:Destroy() end
courierFolder = Instance.new("Folder"); courierFolder.Name = "CourierJobs"; courierFolder.Parent = workspace

local courierRoutes = {
	{ title = "Paczka Ekspres",   reward = 2200 },
	{ title = "Przesyłka Portowa", reward = 2800 },
}

for idx, route in ipairs(courierRoutes) do
	local pickup = Instance.new("Part"); pickup.Name = "CourierPickup_" .. idx; pickup.Size = Vector3.new(3.2, 1.2, 3.2)
	pickup.Anchored = true; pickup.CanCollide = false; pickup.Material = Enum.Material.Neon; pickup.Color = Color3.fromRGB(55, 175, 255); pickup.Parent = courierFolder

	local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0, 190, 0, 36); bb.StudsOffset = Vector3.new(0, 3, 0); bb.AlwaysOnTop = true; bb.Parent = pickup
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 0.25; lbl.BackgroundColor3 = Color3.fromRGB(16, 22, 34)
	lbl.TextColor3 = Color3.fromRGB(120, 215, 255); lbl.Font = Enum.Font.GothamBold; lbl.TextScaled = true; lbl.Text = route.title .. " (+$" .. route.reward .. ")"; lbl.Parent = bb

	local dropoff = Instance.new("Part"); dropoff.Name = "CourierDropoff_" .. idx; dropoff.Size = Vector3.new(5, 1.2, 5)
	dropoff.Anchored = true; dropoff.CanCollide = false; dropoff.Transparency = 1; dropoff.Material = Enum.Material.Neon; dropoff.Color = Color3.fromRGB(90, 255, 150); dropoff.Parent = courierFolder

	local prompt = Instance.new("ProximityPrompt"); prompt.ActionText = "Odbierz paczkę"; prompt.ObjectText = route.title
	prompt.HoldDuration = 0.5; prompt.MaxActivationDistance = 14; prompt.RequiresLineOfSight = false; prompt.Parent = pickup

	prompt.Triggered:Connect(function(plr)
		local st = playerState[plr]
		if not st or st.inJail then return end
		if st.activeDelivery then notify(plr, "Masz już aktywną przesyłkę!", 3); return end
		st.activeDelivery = { route = route, dropoff = dropoff, startedAt = os.clock() }
		dropoff.Transparency = 0.35
		pcall(function() targetEvent:FireClient(plr, "Dostawa: " .. route.title, dropoff.Position) end)
		notify(plr, "Odebrano paczkę! Zawieź ją do celu.", 4)
	end)

	dropoff.Touched:Connect(function(hit)
		local char = hit.Parent; local plr = Players:GetPlayerFromCharacter(char); local st = plr and playerState[plr]
		if not st or st.inJail or not st.activeDelivery or st.activeDelivery.dropoff ~= dropoff then return end
		local active = st.activeDelivery; st.activeDelivery = nil; dropoff.Transparency = 1
		local bonus = ((os.clock() - active.startedAt) <= 25) and 600 or 0
		addCash(plr, active.route.reward + bonus)
		notify(plr, "Doręczono! +$" .. (active.route.reward + bonus), 4)
	end)
end

local pickupsFolder = workspace:FindFirstChild("CityPickups")
if pickupsFolder then pickupsFolder:Destroy() end
pickupsFolder = Instance.new("Folder"); pickupsFolder.Name = "CityPickups"; pickupsFolder.Parent = workspace

for i = 1, 4 do
	local kind = (i % 2 == 1) and "MED" or "CASH"
	local p = Instance.new("Part"); p.Name = "Pickup_" .. i; p.Size = Vector3.new(2.2, 1.4, 2.2)
	p.Anchored = true; p.CanCollide = false; p.Material = Enum.Material.Neon
	p.Color = kind == "MED" and Color3.fromRGB(60, 235, 110) or Color3.fromRGB(255, 210, 45); p.Parent = pickupsFolder

	local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0, 120, 0, 28); bb.StudsOffset = Vector3.new(0, 2.4, 0); bb.AlwaysOnTop = true; bb.Parent = p
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1; lbl.TextColor3 = p.Color
	lbl.TextStrokeTransparency = 0.3; lbl.Font = Enum.Font.GothamBold; lbl.TextScaled = true; lbl.Text = kind == "MED" and "+45 HP" or "+$1200"; lbl.Parent = bb

	local active = true
	p.Touched:Connect(function(hit)
		if not active then return end
		local char = hit.Parent; local plr = Players:GetPlayerFromCharacter(char); local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not plr or not hum or hum.Health <= 0 then return end
		if kind == "MED" then
			if hum.Health >= hum.MaxHealth then return end
			hum.Health = math.min(hum.MaxHealth, hum.Health + 45); notify(plr, "Apteczka +45 HP!", 2.5)
		else
			addCash(plr, 1200); notify(plr, "Gotówka +$1200!", 2.5)
		end
		active = false; p.Transparency = 1; lbl.Visible = false
		task.wait(20)
		p.Transparency = 0; lbl.Visible = true; active = true
	end)
end

local parkedFolder = workspace:FindFirstChild("ParkedCars")
if parkedFolder then parkedFolder:Destroy() end
parkedFolder = Instance.new("Folder"); parkedFolder.Name = "ParkedCars"; parkedFolder.Parent = workspace

local parkedCatalog = {
	{ name = "Sedan Miejski",   color = Color3.fromRGB(45, 95, 175),  speed = 65 },
	{ name = "Czarne Coupe",    color = Color3.fromRGB(28, 30, 35),   speed = 76 },
	{ name = "Czerwony Sport",  color = Color3.fromRGB(205, 38, 38),  speed = 82 },
	{ name = "Srebrne Kombi",   color = Color3.fromRGB(165, 170, 178),speed = 62 },
	{ name = "Złoty Kabriolet", color = Color3.fromRGB(225, 175, 35), speed = 78 },
}

task.spawn(function()
	local city = workspace:WaitForChild("City", 20)
	if not city then return end
	task.wait(0.8)

	local sidewalks = {}
	for _, d in ipairs(city:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Sidewalk" then table.insert(sidewalks, d.Position) end
	end
	if #sidewalks == 0 then return end

	for i, item in ipairs(spotParts) do
		local sw = sidewalks[((i - 1) % #sidewalks) + 1]
		item.part.Position = Vector3.new(sw.X + 8, 3.2, sw.Z - 8)
	end

	local pIdx = 1
	for _, p in ipairs(pickupsFolder:GetChildren()) do
		if p:IsA("BasePart") then
			local sw = sidewalks[((pIdx - 1) % #sidewalks) + 1]
			p.Position = Vector3.new(sw.X - 6, 2.2, sw.Z - 6)
			pIdx += 1
		end
	end

	for idx in ipairs(courierRoutes) do
		local swA = sidewalks[((idx * 2 - 2) % #sidewalks) + 1]
		local swB = sidewalks[((idx * 2) % #sidewalks) + 1]
		local pickup = courierFolder:FindFirstChild("CourierPickup_" .. idx)
		local dropoff = courierFolder:FindFirstChild("CourierDropoff_" .. idx)
		if pickup then pickup.Position = Vector3.new(swA.X + 5, 2.2, swA.Z + 5) end
		if dropoff then dropoff.Position = Vector3.new(swB.X - 5, 2.2, swB.Z - 5) end
	end

	for i, carDef in ipairs(parkedCatalog) do
		local sw = sidewalks[((i - 1) % #sidewalks) + 1]
		local parkPos = Vector3.new(sw.X, 1.1, sw.Z - 23.5)
		local parkCf = CFrame.new(parkPos) * CFrame.Angles(0, math.rad(90), 0)
		createParkedCar(carDef.name, carDef.color, carDef.speed, parkCf).Parent = parkedFolder
	end
end)

task.spawn(function()
	local traffic = workspace:WaitForChild("TrafficCars", 20)
	if not traffic then return end

	local function attachHijack(carModel)
		if not carModel:IsA("Model") or carModel:GetAttribute("HijackReady") then return end
		carModel:SetAttribute("HijackReady", true)
		local root = carModel.PrimaryPart or carModel:FindFirstChildWhichIsA("BasePart")
		if not root then return end
		carModel.PrimaryPart = root

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Ukradnij auto"; prompt.ObjectText = "Auto z ruchu"
		prompt.HoldDuration = 0.35; prompt.MaxActivationDistance = 16; prompt.RequiresLineOfSight = false; prompt.Parent = root

		prompt.Triggered:Connect(function(plr)
			local char = plr.Character; local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then return end
			carModel:SetAttribute("Stolen", true); carModel.Parent = parkedFolder
			for _, d in ipairs(carModel:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = false
					if d ~= root then d.CanCollide = false; d.Massless = true end
				end
			end
			local seat = carModel:FindFirstChildWhichIsA("VehicleSeat", true)
			if not seat then
				seat = Instance.new("VehicleSeat"); seat.Size = Vector3.new(2.2, 0.8, 2.2)
				seat.CFrame = root.CFrame * CFrame.new(0, 1.2, 0); seat.CanCollide = false; seat.Massless = true; seat.Parent = carModel
				local w = Instance.new("WeldConstraint"); w.Part0 = root; w.Part1 = seat; w.Parent = seat
			end
			attachSmoothCarDrive(carModel, seat, root, 72, 1.85)
			seat:Sit(hum); prompt:Destroy()
			addStars(plr, 1)
			notify(plr, "Ukradziono auto z ulicy! (+1 ★) Jedź WASD!", 4)
			spawnPoliceSquad(plr, root.Position, playerState[plr] and playerState[plr].stars or 1)
		end)
	end

	for _, c in ipairs(traffic:GetChildren()) do attachHijack(c) end
	traffic.ChildAdded:Connect(attachHijack)
end)

local function hookPlayer(plr)
	if playerState[plr] then return end
	playerState[plr] = { stars = 0, escapeTimer = 0, inJail = false, currentMission = nil, activeDelivery = nil }
	ensureCash(plr)

	local function onChar(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if hum then
			hum.Died:Connect(function()
				local curSt = playerState[plr]
				if curSt and curSt.stars > 0 and not curSt.inJail then
					task.wait(1.5)
					sendToJail(plr, "Zginąłeś w starciu z policją!")
				end
			end)
		end
	end

	if plr.Character then task.spawn(onChar, plr.Character) end
	plr.CharacterAdded:Connect(onChar)
	task.wait(1.5)
	assignNextMission(plr); syncWanted(plr)
end

for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
Players.PlayerAdded:Connect(hookPlayer)

Players.PlayerRemoving:Connect(function(plr)
	clearCopsForPlayer(plr)
	playerState[plr] = nil
end)
