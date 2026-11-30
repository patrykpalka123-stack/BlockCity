-- Script: ServerScriptService > Economy
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local Catalog = require(RS:WaitForChild("Catalog"))
local Wanted = nil
pcall(function()
	local w = SSS:FindFirstChild("Wanted")
	if w and w:IsA("ModuleScript") then
		Wanted = require(w)
	end
end)

local function remote(name)
	local r = RS:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = RS
	end
	return r
end
local shopOpen, buy = remote("ShopOpen"), remote("Buy")
local missionEvent = remote("MissionStatus")

local function sendMsg(plr, text)
	if Wanted and type(Wanted.notify) == "function" then
		pcall(function() Wanted.notify(plr, text) end)
	end
	pcall(function() missionEvent:FireClient(plr, text, 3.5) end)
end

local owned, playerCar = {}, {}

local carColors = {
	SedanPremium  = Color3.fromRGB(35, 78, 165),
	Taxi          = Color3.fromRGB(240, 190, 28),
	SUV           = Color3.fromRGB(48, 62, 50),
	CoupeSport    = Color3.fromRGB(205, 32, 32),
	Limuzyna      = Color3.fromRGB(22, 24, 28),
	MonsterTruck  = Color3.fromRGB(225, 95, 22),
	Supersamochod = Color3.fromRGB(245, 198, 25),
}

local function attachSmoothDrive(carModel, seat, rootPart, it)
	local isFast = (it.model == "Supersamochod" or it.model == "CoupeSport")
	local isBig  = (it.model == "MonsterTruck" or it.model == "SUV")
	local maxSpeed = isFast and 88 or (isBig and 58 or 68)
	local turnSpeed = (it.model == "Limuzyna") and 1.35 or 1.8

	seat:SetAttribute("ClientMaxSpeed", maxSpeed)
	seat:SetAttribute("ClientTurnSpeed", turnSpeed)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		local plr = occ and occ.Parent and Players:GetPlayerFromCharacter(occ.Parent)
		if plr and rootPart and rootPart.Parent then
			pcall(function()
				rootPart:SetNetworkOwner(plr)
			end)
		end
	end)
end

local function buildDrivableCar(it)
	local m = Instance.new("Model")
	m.Name = it.model or it.name or "Auto"

	local isBig = (it.model == "MonsterTruck" or it.model == "SUV")
	local isLong = (it.model == "Limuzyna")
	local isSport = (it.model == "Supersamochod" or it.model == "CoupeSport")

	local width = isBig and 7.6 or 6.8
	local height = isBig and 1.7 or (isSport and 1.25 or 1.45)
	local length = isLong and 21.5 or 15.6
	local col = carColors[it.model] or Color3.fromRGB(195, 45, 45)
	local baseY = isBig and 3.1 or 2.3

	local function makePart(name, size, cf, color, material, shape, collide, transparency, massless)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.Metal
		p.CanCollide = (collide == true)
		p.Massless = (massless ~= false)
		p.Anchored = false
		p.Transparency = transparency or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then p.Shape = shape end
		p.Parent = m
		return p
	end

	local body = makePart("Body", Vector3.new(width, height, length), CFrame.new(0, baseY, 0), col, Enum.Material.Metal, nil, true, 0, false)
	body.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.08, 0.05, 1, 1)

	local function weldToBody(part)
		local w = Instance.new("WeldConstraint")
		w.Part0 = body
		w.Part1 = part
		w.Parent = part
	end

	local frontZ = -length * 0.5
	local rearZ = length * 0.5
	weldToBody(makePart("FrontBumper", Vector3.new(width + 0.3, 0.75, 0.7), CFrame.new(0, baseY - height * 0.35, frontZ - 0.25), Color3.fromRGB(28, 30, 34), Enum.Material.SmoothPlastic, nil, false, 0, true))
	weldToBody(makePart("RearBumper", Vector3.new(width + 0.3, 0.75, 0.7), CFrame.new(0, baseY - height * 0.35, rearZ + 0.25), Color3.fromRGB(28, 30, 34), Enum.Material.SmoothPlastic, nil, false, 0, true))

	for _, xSide in ipairs({ -width * 0.34, width * 0.34 }) do
		weldToBody(makePart("Headlight", Vector3.new(1.2, 0.45, 0.2), CFrame.new(xSide, baseY + 0.1, frontZ - 0.05), Color3.fromRGB(255, 248, 215), Enum.Material.Neon, nil, false, 0, true))
		weldToBody(makePart("Taillight", Vector3.new(1.35, 0.42, 0.2), CFrame.new(xSide, baseY + 0.1, rearZ + 0.05), Color3.fromRGB(225, 25, 25), Enum.Material.Neon, nil, false, 0, true))
	end

	local cabinLen = isLong and (length * 0.62) or (isBig and (length * 0.56) or (length * 0.46))
	local cabinH = isSport and 1.25 or 1.55
	local cabinZ = isBig and 0.6 or 0.9
	local cabinY = baseY + height * 0.5 + cabinH * 0.5 - 0.05

	weldToBody(makePart("Roof", Vector3.new(width - 1.3, 0.28, cabinLen * 0.78), CFrame.new(0, cabinY + cabinH * 0.5, cabinZ), col, Enum.Material.Metal, nil, false, 0, true))
	weldToBody(makePart("CabinGlass", Vector3.new(width - 1.45, cabinH - 0.1, cabinLen * 0.76), CFrame.new(0, cabinY, cabinZ), Color3.fromRGB(25, 34, 46), Enum.Material.Glass, nil, false, 0.2, true))

	local seat = Instance.new("VehicleSeat")
	seat.Name = "VehicleSeat"
	seat.Size = Vector3.new(2.2, 0.8, 2.2)
	seat.CFrame = CFrame.new(0, baseY + height * 0.5 + 0.2, cabinZ)
	seat.Anchored = false
	seat.CanCollide = false
	seat.Massless = true
	seat.Parent = m
	weldToBody(seat)

	local wheelDiameter = isBig and 3.4 or 2.4
	local wheelX = width * 0.5 + 0.35
	local wheelZ = length * 0.33
	local wheelY = wheelDiameter * 0.5 + 0.15
	for _, x in ipairs({ -wheelX, wheelX }) do
		for _, z in ipairs({ -wheelZ, wheelZ }) do
			weldToBody(makePart("Tire", Vector3.new(1.15, wheelDiameter, wheelDiameter), CFrame.new(x, wheelY, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(22, 22, 25), Enum.Material.Rubber, Enum.PartType.Cylinder, false, 0, true))
			weldToBody(makePart("Rim", Vector3.new(1.22, wheelDiameter * 0.58, wheelDiameter * 0.58), CFrame.new(x, wheelY, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(195, 200, 210), Enum.Material.Metal, Enum.PartType.Cylinder, false, 0, true))
		end
	end

	m.PrimaryPart = body
	attachSmoothDrive(m, seat, body, it)
	return m
end

local function setupPlayer(plr)
	if owned[plr] then return end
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
	owned[plr] = { car = { [1] = true }, gun = {} }
end

for _, plr in ipairs(Players:GetPlayers()) do setupPlayer(plr) end
Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(plr)
	owned[plr] = nil
	if playerCar[plr] then
		playerCar[plr]:Destroy()
		playerCar[plr] = nil
	end
end)

task.spawn(function()
	local city = workspace:WaitForChild("City", 20)
	local shops = city and city:WaitForChild("Shops", 20)
	if not shops then return end
	for _, part in ipairs(shops:GetDescendants()) do
		if part:IsA("ProximityPrompt") then
			local ownerPart = part.Parent
			part.Triggered:Connect(function(plr)
				local shopType = ownerPart and ownerPart:GetAttribute("Shop") or "car"
				shopOpen:FireClient(plr, shopType)
			end)
		end
	end
end)

buy.OnServerEvent:Connect(function(plr, kind, rawIndex)
	setupPlayer(plr)
	if kind ~= "car" and kind ~= "gun" then return end
	local list = Catalog[kind]
	if not list then return end

	local idx = tonumber(rawIndex)
	if not idx and type(rawIndex) == "string" then
		for k, entry in ipairs(list) do
			if entry.name == rawIndex or entry.model == rawIndex then
				idx = k
				break
			end
		end
	end
	if not idx or not list[idx] then return end

	local it = list[idx]
	local ls = plr:FindFirstChild("leaderstats")
	local cash = ls and ls:FindFirstChild("Cash")
	if not cash or not cash:IsA("IntValue") then return end

	local own = owned[plr]
	if not own[kind][idx] then
		if cash.Value < it.price then
			sendMsg(plr, "Za mało pieniędzy!")
			return
		end
		cash.Value -= it.price
		own[kind][idx] = true
	end

	if kind == "gun" then
		local tool = SS:FindFirstChild("Weapons") and SS.Weapons:FindFirstChild(it.name)
		if tool and not plr.Backpack:FindFirstChild(it.name) and not (plr.Character and plr.Character:FindFirstChild(it.name)) then
			tool:Clone().Parent = plr.Backpack
		end
		sendMsg(plr, "Wybrano broń: " .. it.name)
	else
		local folder = SS:FindFirstChild("PlayerCars")
		local tpl = folder and it.model and folder:FindFirstChild(it.model)
		local car = tpl and tpl:Clone() or buildDrivableCar(it)

		if not car.PrimaryPart then
			car.PrimaryPart = car:FindFirstChildWhichIsA("BasePart", true)
		end
		for _, d in ipairs(car:GetDescendants()) do
			if d:IsA("BasePart") then d.Anchored = false end
		end

		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and car.PrimaryPart then
			car:PivotTo(hrp.CFrame * CFrame.new(0, 3.5, -14))
		end

		local seat = car:FindFirstChildWhichIsA("VehicleSeat", true)
		if seat and car.PrimaryPart and not tpl then
			attachSmoothDrive(car, seat, car.PrimaryPart, it)
		end

		if playerCar[plr] then playerCar[plr]:Destroy() end
		car.Parent = workspace
		playerCar[plr] = car
		sendMsg(plr, "Zespawnowano auto: " .. it.name .. " (wsiądź i użyj WASD!)")
	end
end)
