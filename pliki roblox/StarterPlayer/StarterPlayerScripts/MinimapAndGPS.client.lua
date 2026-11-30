-- LocalScript: StarterPlayerScripts > MinimapAndGPS
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer
local playerGui = plr:WaitForChild("PlayerGui")
local miniFolder = RS:WaitForChild("MiniMap", 25)

local mapTotalSize = (miniFolder and miniFolder:GetAttribute("MapTotalSize")) or 736
local mapCenterX = (miniFolder and miniFolder:GetAttribute("MapCenterX")) or (mapTotalSize / 2)
local mapCenterZ = (miniFolder and miniFolder:GetAttribute("MapCenterZ")) or (mapTotalSize / 2)

local gui = Instance.new("ScreenGui")
gui.Name = "CityNavGPS_GUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function addStroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1.5
	s.Parent = parent
	return s
end

-- MINIMAPA W PRAWYM DOLNYM ROGU
local miniCard = Instance.new("Frame")
miniCard.Name = "MiniMapCard"
miniCard.Size = UDim2.fromOffset(196, 220)
miniCard.Position = UDim2.new(1, -214, 1, -238)
miniCard.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
miniCard.BackgroundTransparency = 0.08
miniCard.BorderSizePixel = 0
miniCard.Parent = gui
addCorner(miniCard, 14)
addStroke(miniCard, Color3.fromRGB(70, 95, 130), 1.5)

local miniHeader = Instance.new("TextLabel")
miniHeader.Size = UDim2.new(1, -16, 0, 22)
miniHeader.Position = UDim2.fromOffset(8, 4)
miniHeader.BackgroundTransparency = 1
miniHeader.Text = "MAPA  •  [M] Pełna"
miniHeader.TextColor3 = Color3.fromRGB(220, 232, 248)
miniHeader.Font = Enum.Font.GothamBold
miniHeader.TextSize = 11
miniHeader.TextXAlignment = Enum.TextXAlignment.Left
miniHeader.Parent = miniCard

local miniViewport = Instance.new("Frame")
miniViewport.Name = "MiniViewport"
miniViewport.Size = UDim2.fromOffset(172, 172)
miniViewport.Position = UDim2.fromOffset(12, 28)
miniViewport.BackgroundColor3 = Color3.fromRGB(36, 56, 38)
miniViewport.BorderSizePixel = 0
miniViewport.ClipsDescendants = true
miniViewport.Parent = miniCard
addCorner(miniViewport, 10)
addStroke(miniViewport, Color3.fromRGB(48, 66, 92), 1)

local gpsInfoLabel = Instance.new("TextLabel")
gpsInfoLabel.Size = UDim2.new(1, -12, 0, 16)
gpsInfoLabel.Position = UDim2.new(0, 6, 1, -18)
gpsInfoLabel.BackgroundTransparency = 1
gpsInfoLabel.Text = "GPS: brak celu"
gpsInfoLabel.TextColor3 = Color3.fromRGB(130, 215, 255)
gpsInfoLabel.Font = Enum.Font.GothamMedium
gpsInfoLabel.TextSize = 10
gpsInfoLabel.TextXAlignment = Enum.TextXAlignment.Center
gpsInfoLabel.Parent = miniCard

-- DUŻA MAPA POD KLAWISZEM [M]
local bigBackdrop = Instance.new("TextButton")
bigBackdrop.Name = "BigMapBackdrop"
bigBackdrop.Size = UDim2.fromScale(1, 1)
bigBackdrop.BackgroundColor3 = Color3.fromRGB(6, 9, 14)
bigBackdrop.BackgroundTransparency = 0.45
bigBackdrop.Text = ""
bigBackdrop.AutoButtonColor = false
bigBackdrop.Visible = false
bigBackdrop.ZIndex = 20
bigBackdrop.Parent = gui

local bigPanel = Instance.new("Frame")
bigPanel.Name = "BigMapPanel"
bigPanel.Size = UDim2.fromOffset(540, 585)
bigPanel.Position = UDim2.fromScale(0.5, 0.5)
bigPanel.AnchorPoint = Vector2.new(0.5, 0.5)
bigPanel.BackgroundColor3 = Color3.fromRGB(18, 23, 33)
bigPanel.BorderSizePixel = 0
bigPanel.ZIndex = 21
bigPanel.Parent = bigBackdrop
addCorner(bigPanel, 16)
addStroke(bigPanel, Color3.fromRGB(85, 120, 165), 2)

local bigTitle = Instance.new("TextLabel")
bigTitle.Size = UDim2.new(1, -170, 0, 32)
bigTitle.Position = UDim2.fromOffset(16, 10)
bigTitle.BackgroundTransparency = 1
bigTitle.Text = "NAWIGACJA GPS — kliknij na mapie, aby ustawić cel"
bigTitle.TextColor3 = Color3.fromRGB(238, 244, 255)
bigTitle.Font = Enum.Font.GothamBold
bigTitle.TextSize = 14
bigTitle.TextXAlignment = Enum.TextXAlignment.Left
bigTitle.ZIndex = 22
bigTitle.Parent = bigPanel

local clearBtn = Instance.new("TextButton")
clearBtn.Size = UDim2.fromOffset(82, 28)
clearBtn.Position = UDim2.new(1, -150, 0, 12)
clearBtn.BackgroundColor3 = Color3.fromRGB(145, 45, 45)
clearBtn.Text = "Wyczyść"
clearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clearBtn.Font = Enum.Font.GothamBold
clearBtn.TextSize = 12
clearBtn.ZIndex = 22
clearBtn.Parent = bigPanel
addCorner(clearBtn, 8)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(56, 28)
closeBtn.Position = UDim2.new(1, -62, 0, 12)
closeBtn.BackgroundColor3 = Color3.fromRGB(45, 62, 88)
closeBtn.Text = "[M] ✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.ZIndex = 22
closeBtn.Parent = bigPanel
addCorner(closeBtn, 8)

local bigMapCanvas = Instance.new("TextButton")
bigMapCanvas.Name = "BigMapCanvas"
bigMapCanvas.Size = UDim2.fromOffset(508, 508)
bigMapCanvas.Position = UDim2.fromOffset(16, 50)
bigMapCanvas.BackgroundColor3 = Color3.fromRGB(36, 56, 38)
bigMapCanvas.Text = ""
bigMapCanvas.AutoButtonColor = false
bigMapCanvas.ClipsDescendants = true
bigMapCanvas.ZIndex = 22
bigMapCanvas.Parent = bigPanel
addCorner(bigMapCanvas, 12)
addStroke(bigMapCanvas, Color3.fromRGB(65, 92, 125), 1.5)

local function worldToNorm(wx, wz)
	local minX = mapCenterX - mapTotalSize / 2
	local minZ = mapCenterZ - mapTotalSize / 2
	return math.clamp((wx - minX) / mapTotalSize, 0, 1), math.clamp((wz - minZ) / mapTotalSize, 0, 1)
end

local function normToWorld(nx, nz)
	local minX = mapCenterX - mapTotalSize / 2
	local minZ = mapCenterZ - mapTotalSize / 2
	return Vector3.new(minX + math.clamp(nx, 0, 1) * mapTotalSize, 2.5, minZ + math.clamp(nz, 0, 1) * mapTotalSize)
end

local function buildMapVisuals(parentFrame, zBase)
	for _, child in ipairs(parentFrame:GetChildren()) do
		if child:GetAttribute("MapItem") then child:Destroy() end
	end
	if not miniFolder then return end
	for _, part in ipairs(miniFolder:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "Ground" then
			local nx, nz = worldToNorm(part.Position.X, part.Position.Z)
			local nw = math.max(part.Size.X / mapTotalSize, 0.008)
			local nh = math.max(part.Size.Z / mapTotalSize, 0.008)

			local item = Instance.new("Frame")
			item:SetAttribute("MapItem", true)
			item.BorderSizePixel = 0
			item.AnchorPoint = Vector2.new(0.5, 0.5)
			item.Position = UDim2.fromScale(nx, nz)
			item.Size = UDim2.fromScale(nw, nh)
			item.ZIndex = zBase

			if part.Name == "RoadZ" or part.Name == "RoadX" then
				item.BackgroundColor3 = Color3.fromRGB(58, 62, 70)
				item.ZIndex = zBase + 1
			elseif part.Name == "Sidewalk" then
				item.BackgroundColor3 = Color3.fromRGB(132, 134, 138)
				item.ZIndex = zBase + 2
			elseif part.Name == "CityHallBody" then
				item.BackgroundColor3 = Color3.fromRGB(245, 205, 75)
				item.ZIndex = zBase + 4
			else
				item.BackgroundColor3 = Color3.fromRGB(155, 162, 175)
				item.ZIndex = zBase + 3
			end
			item.Parent = parentFrame
		end
	end
end

buildMapVisuals(miniViewport, 2)
buildMapVisuals(bigMapCanvas, 23)

local function createMarker(parent, color, sizePx, zIdx)
	local m = Instance.new("Frame")
	m.Size = UDim2.fromOffset(sizePx, sizePx)
	m.AnchorPoint = Vector2.new(0.5, 0.5)
	m.BackgroundColor3 = color
	m.BorderSizePixel = 0
	m.ZIndex = zIdx
	m.Parent = parent
	addCorner(m, 999)
	addStroke(m, Color3.fromRGB(255, 255, 255), 1.5)
	return m
end

local miniPlayerDot = createMarker(miniViewport, Color3.fromRGB(65, 170, 255), 10, 10)
local miniTargetPin = createMarker(miniViewport, Color3.fromRGB(255, 75, 75), 11, 11)
miniTargetPin.Visible = false

local bigPlayerDot = createMarker(bigMapCanvas, Color3.fromRGB(65, 170, 255), 14, 30)
local bigTargetPin = createMarker(bigMapCanvas, Color3.fromRGB(255, 75, 75), 16, 31)
bigTargetPin.Visible = false

local gpsFolder = workspace:FindFirstChild("PlayerGPS_Trail")
if gpsFolder then gpsFolder:Destroy() end
gpsFolder = Instance.new("Folder")
gpsFolder.Name = "PlayerGPS_Trail"
gpsFolder.Parent = workspace

local activeWaypoint = nil
local trailParts = {}
local NUM_SEGMENTS = 8

for i = 1, NUM_SEGMENTS do
	local seg = Instance.new("Part")
	seg.Name = "GPS_Seg_" .. i
	seg.Anchored = true; seg.CanCollide = false; seg.CanQuery = false; seg.CanTouch = false; seg.CastShadow = false
	seg.Material = Enum.Material.Neon; seg.Color = Color3.fromRGB(55, 215, 255)
	seg.Size = Vector3.new(0.65, 0.2, 5); seg.Transparency = 1; seg.Parent = gpsFolder
	table.insert(trailParts, seg)
end

local function clearWaypoint()
	activeWaypoint = nil
	miniTargetPin.Visible = false
	bigTargetPin.Visible = false
	gpsInfoLabel.Text = "GPS: brak celu"
	for _, seg in ipairs(trailParts) do seg.Transparency = 1 end
end

local function setWaypoint(worldPos)
	activeWaypoint = Vector3.new(worldPos.X, 1.5, worldPos.Z)
	local nx, nz = worldToNorm(activeWaypoint.X, activeWaypoint.Z)
	miniTargetPin.Position = UDim2.fromScale(nx, nz)
	miniTargetPin.Visible = true
	bigTargetPin.Position = UDim2.fromScale(nx, nz)
	bigTargetPin.Visible = true
end

clearBtn.MouseButton1Click:Connect(clearWaypoint)
closeBtn.MouseButton1Click:Connect(function() bigBackdrop.Visible = false end)
bigBackdrop.MouseButton1Click:Connect(function() bigBackdrop.Visible = false end)

bigMapCanvas.MouseButton1Click:Connect(function()
	local mousePos = UIS:GetMouseLocation()
	local absPos = bigMapCanvas.AbsolutePosition
	local absSize = bigMapCanvas.AbsoluteSize
	if absSize.X <= 0 or absSize.Y <= 0 then return end

	local relX = (mousePos.X - absPos.X) / absSize.X
	local relY = (mousePos.Y - absPos.Y - 36) / absSize.Y
	if relX >= 0 and relX <= 1 and relY >= 0 and relY <= 1 then
		setWaypoint(normToWorld(relX, relY))
	end
end)

UIS.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.M then
		bigBackdrop.Visible = not bigBackdrop.Visible
	end
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.05 then return end
	acc = 0

	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local pPos = hrp.Position
	local nx, nz = worldToNorm(pPos.X, pPos.Z)
	miniPlayerDot.Position = UDim2.fromScale(nx, nz)
	bigPlayerDot.Position = UDim2.fromScale(nx, nz)

	if activeWaypoint then
		local toTarget = Vector3.new(activeWaypoint.X - pPos.X, 0, activeWaypoint.Z - pPos.Z)
		local dist = toTarget.Magnitude
		gpsInfoLabel.Text = string.format("GPS: %d m  (cel aktywny)", math.floor(dist / 3.5))

		if dist > 7 then
			local dir = toTarget.Unit
			local lookDist = math.min(dist - 3, 55)
			for i, seg in ipairs(trailParts) do
				local frac = i / (NUM_SEGMENTS + 1)
				local stepPos = pPos + dir * (frac * lookDist)
				seg.CFrame = CFrame.lookAt(Vector3.new(stepPos.X, 0.5, stepPos.Z), Vector3.new(stepPos.X + dir.X, 0.5, stepPos.Z + dir.Z))
				seg.Transparency = 0.25 + frac * 0.45
			end
		else
			for _, seg in ipairs(trailParts) do seg.Transparency = 1 end
			gpsInfoLabel.Text = "GPS: dotarłeś do celu!"
		end
	end
end)
