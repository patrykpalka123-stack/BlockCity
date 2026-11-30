-- LocalScript: StarterPlayerScripts > SmoothCarClient
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer
local curSpeed = 0

RunService.RenderStepped:Connect(function(dt)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart

	if not seat or not seat:IsA("VehicleSeat") then
		curSpeed = 0
		return
	end

	local car = seat:FindFirstAncestorOfClass("Model")
	local root = (car and car.PrimaryPart) or seat
	if not root or root.Anchored then return end

	local maxSpeed = seat:GetAttribute("ClientMaxSpeed") or (seat.MaxSpeed > 10 and seat.MaxSpeed or 72)
	local turnSpeed = seat:GetAttribute("ClientTurnSpeed") or 1.85

	local throttle = seat.ThrottleFloat
	local steer = seat.SteerFloat

	local targetSpeed = throttle * maxSpeed
	local rate = (math.abs(throttle) > 0.05) and 7.5 or 8.5
	curSpeed = curSpeed + (targetSpeed - curSpeed) * math.clamp(dt * rate, 0, 1)

	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	flatLook = (flatLook.Magnitude > 0.001) and flatLook.Unit or Vector3.new(0, 0, -1)

	local vel = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(flatLook.X * curSpeed, vel.Y, flatLook.Z * curSpeed)

	local speedFactor = math.clamp(math.abs(curSpeed) / 14, 0, 1)
	local rev = (curSpeed < -1) and -1 or 1
	root.AssemblyAngularVelocity = Vector3.new(0, -steer * turnSpeed * speedFactor * rev, 0)
end)
