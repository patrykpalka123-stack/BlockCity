-- Script: ServerScriptService > CityGenerator
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local C = require(SSS:WaitForChild("CityConfig"))

local P = math.max(C.PITCH or 80, 92)
local N = math.max((C.N or 5) + 2, 7)
local T = (N + 1) * P
local rng = Random.new(7)
local V3 = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

Lighting.GlobalShadows = true
Lighting.Brightness = 2.1
Lighting.EnvironmentDiffuseScale = 0.65
Lighting.EnvironmentSpecularScale = 0.7

local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
atmo.Density = 0.16
atmo.Offset = 0.12
atmo.Color = rgb(212, 222, 235)
atmo.Decay = rgb(135, 150, 170)
atmo.Glare = 0.08
atmo.Haze = 0.9

local city = Instance.new("Folder"); city.Name = "City"; city.Parent = workspace
local lightsF = Instance.new("Folder"); lightsF.Name = "Lights"; lightsF.Parent = city
local shopsF = Instance.new("Folder"); shopsF.Name = "Shops"; shopsF.Parent = city
local interiorsF = Instance.new("Folder"); interiorsF.Name = "BuildingInteriors"; interiorsF.Parent = city

local oldMini = RS:FindFirstChild("MiniMap")
if oldMini then oldMini:Destroy() end
local mini = Instance.new("Folder"); mini.Name = "MiniMap"
mini:SetAttribute("MapTotalSize", T)
mini:SetAttribute("MapCenterX", T / 2)
mini:SetAttribute("MapCenterZ", T / 2)

local function mk(parent, name, size, pos, mat, col, collide, miniToo, transp)
	local p = Instance.new("Part")
	p.Name = name; p.Anchored = true; p.Size = size; p.Position = pos
	p.Material = mat; p.Color = col
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	if transp then p.Transparency = transp end
	if collide == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
	else
		p.CastShadow = (size.Y >= 12)
	end
	p.Parent = parent
	if miniToo then
		local c = Instance.new("Part")
		c.Name = name
		c.Anchored = true
		c.Size = V3(size.X, 1, size.Z)
		c.Position = V3(pos.X, 0, pos.Z)
		c.Color = col
		c.Material = Enum.Material.SmoothPlastic
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.CastShadow = false
		c.Parent = mini
	end
	return p
end

mk(city, "Ground", V3(T + 600, 1, T + 600), V3(T / 2, -0.5, T / 2), Enum.Material.Grass, rgb(72, 122, 56), true, true)
for k = 1, N do
	mk(city, "RoadZ", V3(26, 0.2, T), V3(k * P + 12, 0.1, T / 2), Enum.Material.Asphalt, rgb(42, 44, 49), true, true)
	mk(city, "RoadX", V3(T, 0.2, 26), V3(T / 2, 0.11, k * P + 12), Enum.Material.Asphalt, rgb(42, 44, 49), true, true)
end

local YEL, WHT = rgb(230, 182, 36), rgb(232, 232, 228)
for k = 1, N do
	for l = 1, N - 1 do
		for _, off in ipairs({ -0.5, 0.5 }) do
			mk(city, "LineZ", V3(0.4, 0.05, 26), V3(k * P + 12 + off, 0.24, l * P + 44), Enum.Material.SmoothPlastic, YEL, false)
			mk(city, "LineX", V3(26, 0.05, 0.4), V3(l * P + 44, 0.25, k * P + 12 + off), Enum.Material.SmoothPlastic, YEL, false)
		end
	end
end

local function zebraZ(k, zc)
	for i = 0, 5 do mk(city, "Zebra", V3(2, 0.05, 6), V3(k * P + 2 + 4 * i, 0.26, zc), Enum.Material.SmoothPlastic, WHT, false) end
end
local function zebraX(l, xc)
	for i = 0, 5 do mk(city, "Zebra", V3(6, 0.05, 2), V3(xc, 0.27, l * P + 2 + 4 * i), Enum.Material.SmoothPlastic, WHT, false) end
end
for k = 1, N do
	for l = 1, N do
		if l > 1 then zebraZ(k, l * P - 3) end
		if l < N then zebraZ(k, l * P + 27) end
		if k > 1 then zebraX(l, k * P - 3) end
		if k < N then zebraX(l, k * P + 27) end
	end
end

local lamps = {}
local function lamp(x, z)
	mk(city, "Pole", V3(0.6, 18, 0.6), V3(x, 0.8 + 9, z), Enum.Material.Metal, rgb(62, 66, 72), false, false)
	local h = mk(city, "LampHead", V3(3, 0.6, 1.6), V3(x, 0.8 + 18, z), Enum.Material.SmoothPlastic, rgb(255, 244, 200), false, false)
	local pl = Instance.new("PointLight")
	pl.Range = 42; pl.Brightness = 1.6; pl.Color = rgb(255, 226, 160); pl.Enabled = false; pl.Parent = h
	table.insert(lamps, { h = h, l = pl })
end

local function sign(x, z, kind, ry)
	mk(city, "SignPole", V3(0.5, 10, 0.5), V3(x, 0.8 + 5, z), Enum.Material.Metal, rgb(62, 66, 72), false, false)
	local isStop = (kind == "STOP")
	local s = mk(city, "Sign", V3(3.4, 3.4, 0.3), V3(x, 0.8 + 10.5, z), Enum.Material.SmoothPlastic,
		isStop and rgb(195, 32, 32) or rgb(242, 242, 242), false, false)
	s.Orientation = V3(0, ry, 0)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui"); g.Face = face; g.Parent = s
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = kind; t.TextScaled = true
		t.Font = Enum.Font.GothamBold
		t.TextColor3 = isStop and rgb(255, 255, 255) or rgb(195, 32, 32)
		t.Parent = g
	end
end

local function tree(x, z)
	mk(city, "Trunk", V3(1.6, 10, 1.6), V3(x, 0.8 + 5, z), Enum.Material.Wood, rgb(88, 60, 35), true, false)
	local l = mk(city, "Leaves", V3(10.5, 9.5, 10.5), V3(x, 0.8 + 14, z), Enum.Material.Grass, rgb(46, 112, 46), false, false)
	l.Shape = Enum.PartType.Ball
end

local FRAME_COL = rgb(40, 44, 50)
local SILL_COL  = rgb(186, 183, 175)
local function win(pos, size, axis)
	if axis == "Z" then
		mk(city, "WinFrame", V3(size.X + 0.5, size.Y + 0.5, 0.25), pos, Enum.Material.Metal, FRAME_COL, false, false)
		mk(city, "WinSill",  V3(size.X + 0.9, 0.35, 0.75), pos + V3(0, -size.Y * 0.5 - 0.15, -0.15), Enum.Material.Concrete, SILL_COL, false, false)
		local w = mk(city, "Window", V3(size.X, size.Y, 0.32), pos + V3(0, 0, -0.05), Enum.Material.Glass, rgb(105, 155, 195), false, false, 0.25)
		w.Reflectance = 0.25
	else
		mk(city, "WinFrame", V3(0.25, size.Y + 0.5, size.Z + 0.5), pos, Enum.Material.Metal, FRAME_COL, false, false)
		mk(city, "WinSill",  V3(0.75, 0.35, size.Z + 0.9), pos + V3(-0.15, -size.Y * 0.5 - 0.15, 0), Enum.Material.Concrete, SILL_COL, false, false)
		local w = mk(city, "Window", V3(0.32, size.Y, size.Z), pos + V3(-0.05, 0, 0), Enum.Material.Glass, rgb(105, 155, 195), false, false, 0.25)
		w.Reflectance = 0.25
	end
end

local STY = {
	{ mat = Enum.Material.Brick,         col = rgb(148, 82, 66),   base = rgb(110, 56, 44) },
	{ mat = Enum.Material.SmoothPlastic, col = rgb(52, 82, 108),   base = rgb(38, 60, 82) },
	{ mat = Enum.Material.Concrete,      col = rgb(198, 194, 184), base = rgb(156, 152, 142) },
	{ mat = Enum.Material.Sandstone,     col = rgb(216, 198, 156), base = rgb(172, 154, 116) },
}
local NAMES = { "KAWIARNIA", "APTEKA", "SKLEP", "PIEKARNIA", "BANK", "HOTEL", "PIZZERIA", "KWIACIARNIA" }

local function label(part, text, face, txtCol)
	local g = Instance.new("SurfaceGui"); g.Face = face; g.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Text = text; t.TextScaled = true
	t.Font = Enum.Font.GothamBold; t.TextColor3 = txtCol or rgb(255, 233, 168); t.Parent = g
end

local interiorCounter = 0
local function attachBuildingEntry(doorPart, titleText, outsidePos)
	interiorCounter += 1
	local roomCenter = V3(outsidePos.X, -80 - interiorCounter * 40, outsidePos.Z)
	local roomW, roomD, roomH = 26, 26, 13

	mk(interiorsF, "RoomFloor", V3(roomW, 1, roomD), roomCenter - V3(0, 0.5, 0), Enum.Material.WoodPlanks, rgb(135, 105, 75), true, false)
	mk(interiorsF, "RoomCeiling", V3(roomW, 1, roomD), roomCenter + V3(0, roomH, 0), Enum.Material.Concrete, rgb(215, 215, 215), true, false)
	mk(interiorsF, "RoomWallN", V3(roomW, roomH, 1), roomCenter + V3(0, roomH / 2, -roomD / 2), Enum.Material.Concrete, rgb(225, 222, 214), true, false)
	mk(interiorsF, "RoomWallS", V3(roomW, roomH, 1), roomCenter + V3(0, roomH / 2, roomD / 2), Enum.Material.Concrete, rgb(225, 222, 214), true, false)
	mk(interiorsF, "RoomWallW", V3(1, roomH, roomD), roomCenter + V3(-roomW / 2, roomH / 2, 0), Enum.Material.Concrete, rgb(225, 222, 214), true, false)
	mk(interiorsF, "RoomWallE", V3(1, roomH, roomD), roomCenter + V3(roomW / 2, roomH / 2, 0), Enum.Material.Concrete, rgb(225, 222, 214), true, false)
	mk(interiorsF, "RoomTable", V3(6, 2.6, 3), roomCenter + V3(-5, 1.3, -4), Enum.Material.Wood, rgb(95, 65, 42), true, false)

	local lampLight = mk(interiorsF, "RoomLightPart", V3(4, 0.4, 4), roomCenter + V3(0, roomH - 0.4, 0), Enum.Material.Neon, rgb(255, 245, 215), false, false)
	local pl = Instance.new("PointLight")
	pl.Range = 28; pl.Brightness = 1.6; pl.Color = rgb(255, 240, 205); pl.Parent = lampLight

	local exitPad = mk(interiorsF, "ExitDoor", V3(5, 7, 1), roomCenter + V3(0, 3.5, roomD / 2 - 1), Enum.Material.Wood, rgb(110, 68, 38), false, false)
	label(exitPad, "WYJŚCIE", Enum.NormalId.Front, rgb(255, 235, 160))

	local enterPrompt = Instance.new("ProximityPrompt")
	enterPrompt.ActionText = "Wejdź do środka"
	enterPrompt.ObjectText = titleText
	enterPrompt.MaxActivationDistance = 14
	enterPrompt.HoldDuration = 0
	enterPrompt.RequiresLineOfSight = false
	enterPrompt.Parent = doorPart

	local exitPrompt = Instance.new("ProximityPrompt")
	exitPrompt.ActionText = "Wyjdź na zewnątrz"
	exitPrompt.ObjectText = titleText
	exitPrompt.MaxActivationDistance = 12
	exitPrompt.HoldDuration = 0
	exitPrompt.RequiresLineOfSight = false
	exitPrompt.Parent = exitPad

	enterPrompt.Triggered:Connect(function(plr)
		local char = plr.Character
		if char then char:PivotTo(CFrame.new(roomCenter + V3(0, 2.5, roomD / 2 - 4.5))) end
	end)

	exitPrompt.Triggered:Connect(function(plr)
		local char = plr.Character
		if char then char:PivotTo(CFrame.new(outsidePos + V3(0, 2.5, -3.5))) end
	end)
end

local function buildCityHall(x0, z0)
	local cx, cz = x0 + 24, z0 + 26
	local w, d, h = 28, 22, 24
	local yBase = 0.8

	mk(city, "HallSteps", V3(w + 2, 1.2, d + 4), V3(cx, yBase + 0.6, cz - 1), Enum.Material.Limestone, rgb(185, 180, 170), true, true)
	mk(city, "CityHallBody", V3(w, h, d), V3(cx, yBase + 1.2 + h / 2, cz), Enum.Material.Limestone, rgb(214, 206, 190), true, true)
	mk(city, "CityHallRoof", V3(w + 2.2, 1.4, d + 2.2), V3(cx, yBase + 1.2 + h + 0.7, cz), Enum.Material.Concrete, rgb(78, 84, 94), true, false)

	local fz = cz - d / 2
	for _, ox in ipairs({ -9, -3.2, 3.2, 9 }) do
		mk(city, "HallColumn", V3(1.5, h - 1, 1.5), V3(cx + ox, yBase + 1.2 + (h - 1) / 2, fz - 1.4), Enum.Material.Marble, rgb(232, 228, 220), true, false)
	end

	local door = mk(city, "HallDoor", V3(6.5, 10, 0.6), V3(cx, yBase + 1.2 + 5, fz - 0.1), Enum.Material.Wood, rgb(68, 46, 32), false, false)
	local banner = mk(city, "CityHallSign", V3(20, 3.6, 0.5), V3(cx, yBase + 1.2 + h - 3.2, fz - 1.6), Enum.Material.SmoothPlastic, rgb(28, 36, 52), false, false)
	label(banner, "URZĄD MIASTA", Enum.NormalId.Front, rgb(245, 215, 115))

	for fl = 0, 1 do
		local wy = yBase + 7.5 + fl * 9.5
		for _, ox in ipairs({ -11.5, -6.5, 6.5, 11.5 }) do
			win(V3(cx + ox, wy, fz), V3(3.4, 4.8, 0.3), "Z")
		end
	end

	local spawnPos = V3(cx, yBase + 2.2, fz - 5.5)
	attachBuildingEntry(door, "Urząd Miasta", spawnPos)
	return spawnPos
end

local blockSize = P - 26
local function building(k, l, x0, z0)
	local forced = (l == 4 and (k == 3 or k == 4))
	if (not forced) and rng:NextNumber() < 0.22 then
		for _ = 1, 3 do tree(x0 + 8 + rng:NextNumber(0, blockSize - 16), z0 + 8 + rng:NextNumber(0, blockSize - 16)) end
		return
	end
	local sizes = { 22, 26, 30 }
	local w = forced and 28 or sizes[rng:NextInteger(1, 3)]
	local d = forced and 28 or sizes[rng:NextInteger(1, 3)]
	local halfSpan = math.max(4, (blockSize - w - 12) / 2)
	local cx = x0 + blockSize / 2 + (forced and 0 or rng:NextNumber(-halfSpan, halfSpan))
	local cz = z0 + blockSize / 2 + (forced and 0 or rng:NextNumber(-halfSpan, halfSpan))
	local f = forced and 3 or rng:NextInteger(1, 5)
	local st = forced and (k == 4 and STY[1] or STY[3]) or STY[rng:NextInteger(1, 4)]
	local gh, fh = 16, 12
	local y0 = 0.8 + gh

	mk(city, "Base", V3(w, gh, d), V3(cx, 0.8 + gh / 2, cz), st.mat, st.base, true, true)
	mk(city, "Upper", V3(w, f * fh, d), V3(cx, y0 + f * fh / 2, cz), st.mat, st.col, true, true)
	mk(city, "Cornice", V3(w + 1.8, 1.1, d + 1.8), V3(cx, y0 + f * fh + 0.55, cz), Enum.Material.Concrete, rgb(208, 207, 203), false, false)

	for fl = 0, f - 1 do
		local wy = y0 + fl * fh + fh / 2 + 0.5
		if fl > 0 then
			mk(city, "FloorBand", V3(w + 0.6, 0.45, d + 0.6), V3(cx, y0 + fl * fh, cz), Enum.Material.Concrete, rgb(180, 178, 172), false, false)
		end
		local nx = math.floor(w / 9)
		for i = 0, nx - 1 do
			local ox = -w / 2 + (i + 0.5) * (w / nx)
			win(V3(cx + ox, wy, cz - d / 2), V3(4.8, 5.8, 0.3), "Z")
			win(V3(cx + ox, wy, cz + d / 2), V3(4.8, 5.8, 0.3), "Z")
		end
		local nz = math.floor(d / 9)
		for i = 0, nz - 1 do
			local oz = -d / 2 + (i + 0.5) * (d / nz)
			win(V3(cx - w / 2, wy, cz + oz), V3(0.3, 5.8, 4.8), "X")
			win(V3(cx + w / 2, wy, cz + oz), V3(0.3, 5.8, 4.8), "X")
		end
	end

	local fz = cz - d / 2
	win(V3(cx - w * 0.3, 0.8 + 8, fz), V3(w * 0.26, 7.6, 0.3), "Z")
	win(V3(cx + w * 0.3, 0.8 + 8, fz), V3(w * 0.26, 7.6, 0.3), "Z")
	mk(city, "Step", V3(7.6, 0.5, 1.8), V3(cx, 0.8 + 0.25, fz - 0.9), Enum.Material.Concrete, rgb(165, 165, 165), true, false)
	local door = mk(city, "Door", V3(7, 12, 0.5), V3(cx, 0.8 + 6, fz - 0.1), Enum.Material.Wood, rgb(60, 45, 35), false, false)
	local aw = mk(city, "Awning", V3(w * 0.9, 0.6, 5), V3(cx, 0.8 + 14, fz - 2.2), Enum.Material.Fabric, rgb(180, 56, 44), false, false)
	aw.Orientation = V3(-12, 0, 0)
	local name = forced and (k == 4 and "SALON AUT" or "SKLEP Z BRONIĄ") or NAMES[rng:NextInteger(1, #NAMES)]
	local sg = mk(city, "Sign", V3(w * 0.6, 3.5, 0.3), V3(cx, y0 + 3.5, fz - 0.3), Enum.Material.SmoothPlastic, rgb(29, 33, 39), false, false)
	label(sg, name, Enum.NormalId.Front)

	if not forced and ((k + l) % 2 == 0) then
		attachBuildingEntry(door, name, V3(cx, 2.2, fz - 2.2))
	end

	if forced then
		local kind = (k == 4) and "car" or "gun"
		local ring = mk(shopsF, "Shop_" .. kind, V3(0.3, 9, 9), V3(cx, 0.9, fz - 7), Enum.Material.Neon, rgb(255, 210, 63), false, false)
		ring.Orientation = V3(0, 0, 90); ring.Shape = Enum.PartType.Cylinder; ring.Transparency = 0.5
		ring:SetAttribute("Shop", kind)
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = (kind == "car") and "Wybierz auto" or "Kup broń"
		pp.ObjectText = name; pp.MaxActivationDistance = 12; pp.HoldDuration = 0; pp.RequiresLineOfSight = false
		pp.Parent = ring
	end
end

local hallSpawnPos = nil

for k = 1, N - 1 do
	for l = 1, N - 1 do
		local x0, z0 = k * P + 25, l * P + 25
		mk(city, "Sidewalk", V3(blockSize, 0.8, blockSize), V3(x0 + blockSize / 2, 0.4, z0 + blockSize / 2), Enum.Material.Concrete, rgb(182, 180, 174), true, true)
		lamp(x0 + blockSize / 2, z0 + 2); lamp(x0 + blockSize / 2, z0 + blockSize - 2)
		if (k + l) % 2 == 0 then sign(x0 + 2, z0 + 8, "STOP", 0) else sign(x0 + blockSize - 2, z0 + blockSize - 8, "30", 90) end
		if k == 1 and l == 1 then
			hallSpawnPos = buildCityHall(x0, z0)
		else
			building(k, l, x0, z0)
		end
	end
end

for k = 1, N do
	for l = 1, N do
		local ix, iz = k * P + 12, l * P + 12
		local corners = { { k * P - 2, l * P - 2, 0 }, { k * P + 26, l * P + 26, 0 }, { k * P + 26, l * P - 2, 1 }, { k * P - 2, l * P + 26, 1 } }
		for _, c in ipairs(corners) do
			local x, z, ax = c[1], c[2], c[3]
			local m = Instance.new("Model"); m.Name = "Light"; m:SetAttribute("Axis", ax); m.Parent = lightsF
			mk(m, "Pole", V3(0.8, 16, 0.8), V3(x, 8, z), Enum.Material.Metal, rgb(62, 66, 72), false, false)
			mk(m, "Housing", V3(2.2, 6, 2.2), V3(x, 14, z), Enum.Material.SmoothPlastic, rgb(20, 20, 22), false, false)
			local dx = (ix - x > 0) and 1.3 or -1.3
			local dz = (iz - z > 0) and 1.3 or -1.3
			local cols = { R = rgb(70, 10, 10), Y = rgb(70, 55, 0), G = rgb(10, 60, 25) }
			local ys = { R = 15.8, Y = 14, G = 12.2 }
			for _, nm in ipairs({ "R", "Y", "G" }) do
				local b = mk(m, nm, V3(1.6, 1.6, 1.6), V3(x + dx, ys[nm], z + dz), Enum.Material.SmoothPlastic, cols[nm], false, false)
				b.Shape = Enum.PartType.Ball
			end
		end
	end
end

local spawnTarget = hallSpawnPos or V3(C.SPAWN.X, 2.2, C.SPAWN.Z)
local sp = Instance.new("SpawnLocation")
sp.Name = "CityHallSpawn"; sp.Anchored = true; sp.Size = V3(6, 0.5, 6); sp.Position = spawnTarget - V3(0, 1.2, 0)
sp.Transparency = 1; sp.CanCollide = false; sp.Neutral = true; sp.Duration = 0; sp.Parent = workspace

local function placeAtCityHall(plr, char)
	local hrp = char:WaitForChild("HumanoidRootPart", 5)
	if not hrp then return end
	for _ = 1, 5 do
		if not hrp.Parent or not char.Parent then break end
		if (hrp.Position - V3(900, 4, 900)).Magnitude > 50 then
			char:PivotTo(CFrame.new(spawnTarget))
		end
		task.wait(0.15)
	end
end

local function hookPlayer(plr)
	if plr:GetAttribute("CityHallHooked") then return end
	plr:SetAttribute("CityHallHooked", true)
	plr.RespawnLocation = sp
	if plr.Character then
		task.spawn(placeAtCityHall, plr, plr.Character)
	end
	plr.CharacterAdded:Connect(function(char)
		placeAtCityHall(plr, char)
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do
	hookPlayer(plr)
end
Players.PlayerAdded:Connect(hookPlayer)

mini.Parent = RS

Lighting.ClockTime = 9.5
task.spawn(function()
	while true do
		local dt = task.wait(1)
		local isDay = (Lighting.ClockTime >= 6 and Lighting.ClockTime <= 18.5)
		local cycleSeconds = isDay and 960 or 480
		Lighting.ClockTime = (Lighting.ClockTime + dt * 24 / cycleSeconds) % 24
		local night = Lighting.ClockTime < 6 or Lighting.ClockTime > 18.5
		for _, l in ipairs(lamps) do
			l.l.Enabled = night
			l.h.Material = night and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
end)
