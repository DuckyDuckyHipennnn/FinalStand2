-- deobfuscated by boronide

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Zombies = Workspace:WaitForChild("Zombies")
local PacketRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PacketRemote")
getgenv().AimSettings = {
	Enabled = true,
	TriggerBot = false,
	TargetMode = "Mouse",
	FOV = 150,
	MaxDistance = 100000,
	TargetPart = "Head",
	DistributePellets = true,
}
getgenv().NoRecoil = false
getgenv().AutoFarmMode = false
local CurrentGunName = nil
local CurrentTarget = nil
local CurrentTargets = {}
local FireButton = nil
local IsShooting = false
local IsReequipping = false
local SelectedMode = nil
local AutoFarmEnabled = false
local AutoFarmSelectedWeapon = nil
local AutoFarmConnections = {}
local function ReequipCurrentGun()
	local char = LocalPlayer.Character
	if not char then
		return
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool then
		return
	end
	local toolName = tool.Name
	IsReequipping = true
	humanoid:UnequipTools()
	task.wait(0.1)
	local backpackTool = LocalPlayer.Backpack:FindFirstChild(toolName)
	if backpackTool then
		humanoid:EquipTool(backpackTool)
	end
	task.wait(0.1)
	IsReequipping = false
end
local function GatherCandidates()
	local settings = getgenv().AimSettings
	if not settings.Enabled then
		return {}
	end
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return {}
	end
	local mousePos = UserInputService:GetMouseLocation()
	local candidates = {}
	for _, zombie in ipairs(Zombies:GetChildren()) do
		local part = zombie:FindFirstChild(settings.TargetPart) or zombie:FindFirstChild("HumanoidRootPart") or zombie:FindFirstChild("Head")
		if not part then
			continue
		end
		if zombie:FindFirstChild("ForceField") then
			continue
		end
		local humanoid = zombie:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health <= 0 then
			continue
		end
		local priority = 1
		if zombie.Name == "SniperZombie" then
			priority = 4
		elseif zombie.Name == "Boss" then
			priority = 3
		elseif zombie.Name == "Hunter" then
			priority = 2
		end
		local dist
		local inRange = false
		if settings.TargetMode == "Mouse" then
			local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
			if onScreen then
				dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
				if dist < settings.FOV then
					inRange = true
				end
			end
		else
			dist = (part.Position - root.Position).Magnitude
			if dist < settings.MaxDistance then
				inRange = true
			end
		end
		if inRange then
			table.insert(candidates, {
				part = part,
				dist = dist,
				priority = priority
			})
		end
	end
	table.sort(candidates, function(a, b)
		if a.priority ~= b.priority then
			return a.priority > b.priority
		end
		return a.dist < b.dist
	end)
	return candidates
end
RunService.Heartbeat:Connect(function()
	local candidates = GatherCandidates()
	CurrentTarget = candidates[1] and candidates[1].part or nil
	local parts = {}
	for _, c in ipairs(candidates) do
		table.insert(parts, c.part)
	end
	CurrentTargets = parts
end)
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
	local method = getnamecallmethod()
	if method == "FireServer" and self == PacketRemote then
		local args = {
			...
		}
		local packet = args[1]
		if packet and type(packet) == "table" and packet.WeaponAttack and getgenv().AimSettings.Enabled then
			local settings = getgenv().AimSettings
			local weaponData = packet.WeaponAttack[1]
			if weaponData and weaponData[2] and weaponData[3] then
				local pelletCount = #weaponData[2]
				local targetsToHit = {}
				if settings.DistributePellets and #CurrentTargets > 0 then
					targetsToHit = CurrentTargets
				elseif CurrentTarget then
					targetsToHit = {
						CurrentTarget
					}
				end
				if #targetsToHit > 0 then
					local targetCount = #targetsToHit
					for i = 1, pelletCount do
						local targetIndex = ((i - 1) % targetCount) + 1
						local target = targetsToHit[targetIndex]
						if target then
							local pos = target.Position
							local hitPos = vector.create(pos.X, pos.Y, pos.Z)
							weaponData[2][i] = {
								target,
								hitPos,
								true
							}
						end
					end
					local refPos = targetsToHit[1].Position
					local refHitPos = vector.create(refPos.X, refPos.Y, refPos.Z)
					weaponData[3].RayOriginPos = refHitPos
					packet.CharPos = refHitPos
					packet.LookPos = refHitPos
					if weaponData[3].CriticalRolls then
						for i = 1, pelletCount do
							weaponData[3].CriticalRolls[i] = true
						end
					end
				end
			end
		end
		return oldNamecall(self, unpack(args))
	end
	return oldNamecall(self, ...)
end)
local Theme = {
	Background = Color3.fromRGB(10, 10, 15),
	LightBackground = Color3.fromRGB(20, 20, 28),
	ElementBackground = Color3.fromRGB(30, 30, 40),
	Text = Color3.fromRGB(255, 255, 255),
	TextDim = Color3.fromRGB(140, 140, 160),
	Accent = Color3.fromRGB(60, 130, 255),
	Outline = Color3.fromRGB(50, 50, 70),
	Gradient = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(50, 120, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 80, 255))
	}),
	AccentFarm = Color3.fromRGB(80, 200, 120),
	GradientFarm = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 200, 120)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 180, 255))
	})
}
local Library = {}
local Utility = {}
function Utility:Tween(instance, properties, duration, style, direction)
	TweenService:Create(instance, TweenInfo.new(duration or 0.3, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out), properties):Play()
end
function Library:Create(class, props)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		obj[k] = v
	end
	return obj
end
function Library:InitWindow(titleText, accentColor, gradientColor)
	accentColor = accentColor or Theme.Accent
	gradientColor = gradientColor or Theme.Gradient
	if CoreGui:FindFirstChild("Freakyui") then
		CoreGui:FindFirstChild("Freakyui"):Destroy()
	end
	local ScreenGui = Library:Create("ScreenGui", {
		Name = "Freakyui",
		Parent = CoreGui,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true
	})
	local Main = Library:Create("Frame", {
		Name = "Main",
		Parent = ScreenGui,
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0.3, 0),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		ClipsDescendants = true
	})
	local UIScale = Library:Create("UIScale", {
		Parent = Main,
		Scale = 1
	})
	local function UpdateScale()
		local viewport = Camera.ViewportSize
		local targetHeight = 650
		if viewport.Y < targetHeight then
			UIScale.Scale = viewport.Y / targetHeight
		else
			UIScale.Scale = 1
		end
	end
	Camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateScale)
	UpdateScale()
	Library:Create("UICorner", {
		Parent = Main,
		CornerRadius = UDim.new(0, 8)
	})
	local MainStroke = Library:Create("UIStroke", {
		Parent = Main,
		Thickness = 2,
		Transparency = 0,
		Color = Color3.fromRGB(255, 255, 255)
	})
	local StrokeGradient = Library:Create("UIGradient", {
		Parent = MainStroke,
		Color = gradientColor,
		Rotation = 45
	})
	task.spawn(function()
		local rot = 0
		while Main.Parent do
			rot = rot + 1
			StrokeGradient.Rotation = rot
			task.wait(0.05)
		end
	end)
	local OpenSize = UDim2.new(0, 420, 0, 560)
	Utility:Tween(Main, {
		Size = OpenSize
	}, 0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local TopBar = Library:Create("Frame", {
		Parent = Main,
		Size = UDim2.new(1, 0, 0, 45),
		BackgroundTransparency = 1
	})
	local Title = Library:Create("TextLabel", {
		Parent = TopBar,
		Text = titleText or "IT'S NOT<font color=\"rgb(80,140,255)\">BULLSHIT</font>thanks ooga booga<font size=\"8\">a</font>",
		RichText = true,
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.new(0, 15, 0, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left
	})
	local Version = Library:Create("TextLabel", {
		Parent = TopBar,
		Text = "oooga",
		Size = UDim2.new(0, 30, 0, 16),
		Position = UDim2.new(1, -45, 0.5, -8),
		BackgroundColor3 = accentColor,
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
	})
	Library:Create("UICorner", {
		Parent = Version,
		CornerRadius = UDim.new(0, 4)
	})
	local MinimizeBtn = Library:Create("TextButton", {
		Parent = TopBar,
		Size = UDim2.new(0, 25, 0, 25),
		Position = UDim2.new(1, -85, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Text = "-",
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextColor3 = Theme.Text,
		ZIndex = 5
	})
	local DragSensor = Library:Create("TextButton", {
		Parent = TopBar,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = ""
	})
	local Content = Library:Create("ScrollingFrame", {
		Parent = Main,
		Size = UDim2.new(1, -16, 1, -55),
		Position = UDim2.new(0, 8, 0, 50),
		BackgroundTransparency = 1,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = accentColor,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		BorderSizePixel = 0
	})
	local isMinimized = false
	local MinimizedSize = UDim2.new(0, 50, 0, 50)
	local function ToggleMinimize()
		isMinimized = not isMinimized
		if isMinimized then
			Content.Visible = false
			Version.Visible = false
			Title.Text = "SB"
			Title.Size = UDim2.new(1, 0, 1, 0)
			Title.Position = UDim2.new(0, 0, 0, 0)
			Title.TextXAlignment = Enum.TextXAlignment.Center
			MinimizeBtn.Visible = false
			Utility:Tween(Main, {
				Size = MinimizedSize
			}, 0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		else
			Title.Text = titleText or "ASLAN<font color=\"rgb(80,140,255)\">BADUT</font> <font size=\"8\">by zealon</font>"
			Title.Size = UDim2.new(1, -20, 1, 0)
			Title.Position = UDim2.new(0, 15, 0, 0)
			Title.TextXAlignment = Enum.TextXAlignment.Left
			Version.Visible = true
			MinimizeBtn.Visible = true
			MinimizeBtn.Text = "-"
			Utility:Tween(Main, {
				Size = OpenSize
			}, 0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
			task.delay(0.25, function()
				if not isMinimized then
					Content.Visible = true
				end
			end)
		end
	end
	MinimizeBtn.MouseButton1Click:Connect(ToggleMinimize)
	Library:Create("UIListLayout", {
		Parent = Content,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6)
	})
	Library:Create("UIPadding", {
		Parent = Content,
		PaddingRight = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 10)
	})
	local dragging, dragInput, dragStart, startPos
	local hasMoved = false
	DragSensor.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			hasMoved = false
			dragStart = input.Position
			startPos = Main.Position
		end
	end)
	DragSensor.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			if isMinimized and not hasMoved then
				ToggleMinimize()
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			if delta.Magnitude > 2 then
				hasMoved = true
			end
			Utility:Tween(Main, {
				Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			}, 0.05)
		end
	end)
	return Content, ScreenGui
end
function Library:Section(parent, text)
	local Container = Library:Create("Frame", {
		Parent = parent,
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1
	})
	local Label = Library:Create("TextLabel", {
		Parent = Container,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Theme.Accent,
		Size = UDim2.new(1, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 4, 0, 0),
		BackgroundTransparency = 1
	})
	local Line = Library:Create("Frame", {
		Parent = Container,
		Size = UDim2.new(1, -(text:len() * 8) - 10, 0, 1),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.Outline,
		BorderSizePixel = 0
	})
end
function Library:Toggle(parent, text, default, callback)
	local state = default
	local Container = Library:Create("TextButton", {
		Parent = parent,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Theme.LightBackground,
		Text = "",
		AutoButtonColor = false
	})
	Library:Create("UICorner", {
		Parent = Container,
		CornerRadius = UDim.new(0, 6)
	})
	Library:Create("UIStroke", {
		Parent = Container,
		Color = Theme.Outline,
		Thickness = 1
	})
	local Title = Library:Create("TextLabel", {
		Parent = Container,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Theme.TextDim,
		Size = UDim2.new(1, -50, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1
	})
	local SwitchTrack = Library:Create("Frame", {
		Parent = Container,
		Size = UDim2.new(0, 42, 0, 22),
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.ElementBackground
	})
	Library:Create("UICorner", {
		Parent = SwitchTrack,
		CornerRadius = UDim.new(1, 0)
	})
	local SwitchKnob = Library:Create("Frame", {
		Parent = SwitchTrack,
		Size = UDim2.new(0, 18, 0, 18),
		Position = UDim2.new(0, 2, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.TextDim
	})
	Library:Create("UICorner", {
		Parent = SwitchKnob,
		CornerRadius = UDim.new(1, 0)
	})
	local function Update()
		if state then
			Utility:Tween(SwitchTrack, {
				BackgroundColor3 = Theme.Accent
			}, 0.2)
			Utility:Tween(SwitchKnob, {
				Position = UDim2.new(1, -20, 0.5, 0),
				BackgroundColor3 = Color3.new(1, 1, 1)
			}, 0.2, Enum.EasingStyle.Back)
			Utility:Tween(Title, {
				TextColor3 = Theme.Text
			}, 0.2)
			Utility:Tween(Container, {
				BackgroundColor3 = Color3.fromRGB(25, 25, 35)
			}, 0.2)
		else
			Utility:Tween(SwitchTrack, {
				BackgroundColor3 = Theme.ElementBackground
			}, 0.2)
			Utility:Tween(SwitchKnob, {
				Position = UDim2.new(0, 2, 0.5, 0),
				BackgroundColor3 = Theme.TextDim
			}, 0.2)
			Utility:Tween(Title, {
				TextColor3 = Theme.TextDim
			}, 0.2)
			Utility:Tween(Container, {
				BackgroundColor3 = Theme.LightBackground
			}, 0.2)
		end
		callback(state, Container)
	end
	Container.MouseButton1Click:Connect(function()
		state = not state
		Update()
	end)
	Container.MouseEnter:Connect(function()
		Utility:Tween(Container.UIStroke, {
			Color = Theme.Accent
		}, 0.2)
	end)
	Container.MouseLeave:Connect(function()
		Utility:Tween(Container.UIStroke, {
			Color = Theme.Outline
		}, 0.2)
	end)
	if state then
		Update()
	end
	local toggleAPI = {}
	function toggleAPI:SetState(newState)
		if state ~= newState then
			state = newState
			Update()
		end
	end
	function toggleAPI:GetState()
		return state
	end
	return Container, toggleAPI
end
function Library:Slider(parent, text, min, max, default, callback)
	local value = default
	local dragging = false
	local Container = Library:Create("Frame", {
		Parent = parent,
		Size = UDim2.new(1, 0, 0, 55),
		BackgroundColor3 = Theme.LightBackground,
	})
	Library:Create("UICorner", {
		Parent = Container,
		CornerRadius = UDim.new(0, 6)
	})
	Library:Create("UIStroke", {
		Parent = Container,
		Color = Theme.Outline,
		Thickness = 1
	})
	local Title = Library:Create("TextLabel", {
		Parent = Container,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Theme.TextDim,
		Size = UDim2.new(1, 0, 0, 25),
		Position = UDim2.new(0, 12, 0, 2),
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1
	})
	local ValueText = Library:Create("TextLabel", {
		Parent = Container,
		Text = tostring(value),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		Size = UDim2.new(1, -16, 0, 25),
		Position = UDim2.new(0, 0, 0, 2),
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1
	})
	local Track = Library:Create("Frame", {
		Parent = Container,
		Size = UDim2.new(1, -24, 0, 4),
		Position = UDim2.new(0.5, 0, 0, 40),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.ElementBackground
	})
	Library:Create("UICorner", {
		Parent = Track,
		CornerRadius = UDim.new(1, 0)
	})
	local Fill = Library:Create("Frame", {
		Parent = Track,
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Theme.Accent
	})
	Library:Create("UICorner", {
		Parent = Fill,
		CornerRadius = UDim.new(1, 0)
	})
	local FillGradient = Library:Create("UIGradient", {
		Parent = Fill,
		Color = Theme.Gradient
	})
	local Knob = Library:Create("Frame", {
		Parent = Fill,
		Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	})
	Library:Create("UICorner", {
		Parent = Knob,
		CornerRadius = UDim.new(1, 0)
	})
	local Trigger = Library:Create("TextButton", {
		Parent = Container,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = ""
	})
	local function Update(val)
		local percent = math.clamp((val - min) / (max - min), 0, 1)
		value = val
		Utility:Tween(Fill, {
			Size = UDim2.new(percent, 0, 1, 0)
		}, 0.1)
		ValueText.Text = string.format("%d", val)
		callback(val)
	end
	Trigger.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			Utility:Tween(Title, {
				TextColor3 = Theme.Text
			})
			Utility:Tween(Container.UIStroke, {
				Color = Theme.Accent
			}, 0.2)
			local inputPos = input.Position
			local relPos = inputPos.X - Track.AbsolutePosition.X
			local pct = math.clamp(relPos / Track.AbsoluteSize.X, 0, 1)
			Update(math.floor(min + (max - min) * pct))
		end
	end)
	Trigger.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			Utility:Tween(Title, {
				TextColor3 = Theme.TextDim
			})
			Utility:Tween(Container.UIStroke, {
				Color = Theme.Outline
			}, 0.2)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local inputPos = input.Position
			local relPos = inputPos.X - Track.AbsolutePosition.X
			local pct = math.clamp(relPos / Track.AbsoluteSize.X, 0, 1)
			Update(math.floor(min + (max - min) * pct))
		end
	end)
	Update(default)
	return Container
end
function Library:Button(parent, text, callback)
	local Container = Library:Create("TextButton", {
		Parent = parent,
		Size = UDim2.new(1, 0, 0, 35),
		BackgroundColor3 = Theme.LightBackground,
		Text = "",
		AutoButtonColor = false
	})
	Library:Create("UICorner", {
		Parent = Container,
		CornerRadius = UDim.new(0, 6)
	})
	local Stroke = Library:Create("UIStroke", {
		Parent = Container,
		Color = Theme.Outline,
		Thickness = 1
	})
	Library:Create("TextLabel", {
		Parent = Container,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Theme.Text,
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundTransparency = 1
	})
	Container.MouseEnter:Connect(function()
		Utility:Tween(Stroke, {
			Color = Theme.Accent
		}, 0.2)
		Utility:Tween(Container, {
			BackgroundColor3 = Theme.ElementBackground
		}, 0.2)
	end)
	Container.MouseLeave:Connect(function()
		Utility:Tween(Stroke, {
			Color = Theme.Outline
		}, 0.2)
		Utility:Tween(Container, {
			BackgroundColor3 = Theme.LightBackground
		}, 0.2)
	end)
	Container.MouseButton1Click:Connect(function()
		Utility:Tween(Container, {
			Size = UDim2.new(1, -4, 0, 31)
		}, 0.05)
		task.delay(0.05, function()
			Utility:Tween(Container, {
				Size = UDim2.new(1, 0, 0, 35)
			}, 0.1)
		end)
		callback()
	end)
	return Container
end
function Library:Box(parent, text, placeholder, default, callback)
	local Container = Library:Create("Frame", {
		Parent = parent,
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = Theme.LightBackground
	})
	Library:Create("UICorner", {
		Parent = Container,
		CornerRadius = UDim.new(0, 6)
	})
	local Stroke = Library:Create("UIStroke", {
		Parent = Container,
		Color = Theme.Outline,
		Thickness = 1
	})
	Library:Create("TextLabel", {
		Parent = Container,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Theme.TextDim,
		Size = UDim2.new(1, -10, 0, 20),
		Position = UDim2.new(0, 12, 0, 5),
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1
	})
	local InputBox = Library:Create("TextBox", {
		Parent = Container,
		Size = UDim2.new(1, -24, 0, 20),
		Position = UDim2.new(0, 12, 0, 25),
		BackgroundTransparency = 1,
		Text = default or "",
		PlaceholderText = placeholder or "...",
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Color3.fromRGB(100, 100, 120),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false
	})
	InputBox.Focused:Connect(function()
		Utility:Tween(Stroke, {
			Color = Theme.Accent
		}, 0.2)
	end)
	InputBox.FocusLost:Connect(function()
		Utility:Tween(Stroke, {
			Color = Theme.Outline
		}, 0.2)
		callback(InputBox.Text, InputBox)
	end)
	return InputBox
end
function Library:Dropdown(parent, text, options, default, callback)
	local isOpen = false
	local selected = default
	local Container = Library:Create("Frame", {
		Parent = parent,
		Size = UDim2.new(1, 0, 0, 45),
		BackgroundColor3 = Theme.LightBackground,
		ClipsDescendants = true
	})
	Library:Create("UICorner", {
		Parent = Container,
		CornerRadius = UDim.new(0, 6)
	})
	Library:Create("UIStroke", {
		Parent = Container,
		Color = Theme.Outline,
		Thickness = 1
	})
	local Header = Library:Create("TextButton", {
		Parent = Container,
		Size = UDim2.new(1, 0, 0, 45),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false
	})
	local Title = Library:Create("TextLabel", {
		Parent = Header,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Theme.TextDim,
		Size = UDim2.new(0.5, 0, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1
	})
	local SelectedLabel = Library:Create("TextLabel", {
		Parent = Header,
		Text = selected or "None",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Theme.Accent,
		Size = UDim2.new(0.5, -50, 1, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		TextTruncate = Enum.TextTruncate.AtEnd
	})
	local Arrow = Library:Create("TextLabel", {
		Parent = Header,
		Text = "Γû╝",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Theme.TextDim,
		Size = UDim2.new(0, 25, 1, 0),
		Position = UDim2.new(1, -30, 0, 0),
		BackgroundTransparency = 1
	})
	local OptionsList = Library:Create("Frame", {
		Parent = Container,
		Size = UDim2.new(1, -16, 0, 0),
		Position = UDim2.new(0, 8, 0, 45),
		BackgroundTransparency = 1
	})
	local OptionsLayout = Library:Create("UIListLayout", {
		Parent = OptionsList,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2)
	})
	local optionButtons = {}
	local function RefreshOptions(newOptions)
		for _, btn in pairs(optionButtons) do
			btn:Destroy()
		end
		optionButtons = {}
		for _, opt in ipairs(newOptions) do
			local OptBtn = Library:Create("TextButton", {
				Parent = OptionsList,
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = Theme.ElementBackground,
				Text = opt,
				Font = Enum.Font.GothamMedium,
				TextSize = 12,
				TextColor3 = (opt == selected) and Theme.Accent or Theme.TextDim,
				AutoButtonColor = false
			})
			Library:Create("UICorner", {
				Parent = OptBtn,
				CornerRadius = UDim.new(0, 4)
			})
			OptBtn.MouseEnter:Connect(function()
				if opt ~= selected then
					Utility:Tween(OptBtn, {
						BackgroundColor3 = Color3.fromRGB(40, 40, 55)
					}, 0.15)
				end
			end)
			OptBtn.MouseLeave:Connect(function()
				Utility:Tween(OptBtn, {
					BackgroundColor3 = Theme.ElementBackground
				}, 0.15)
			end)
			OptBtn.MouseButton1Click:Connect(function()
				selected = opt
				SelectedLabel.Text = opt
				for _, b in pairs(optionButtons) do
					b.TextColor3 = Theme.TextDim
				end
				OptBtn.TextColor3 = Theme.Accent
				callback(opt)
				isOpen = false
				Arrow.Text = "Γû╝"
				local totalHeight = 45
				Utility:Tween(Container, {
					Size = UDim2.new(1, 0, 0, totalHeight)
				}, 0.2)
			end)
			table.insert(optionButtons, OptBtn)
		end
		if isOpen then
			local totalHeight = 45 + (#newOptions * 30) + 8
			Utility:Tween(Container, {
				Size = UDim2.new(1, 0, 0, totalHeight)
			}, 0.2)
		end
	end
	RefreshOptions(options)
	Header.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		if isOpen then
			Arrow.Text = "Γû▓"
			local totalHeight = 45 + (#optionButtons * 30) + 8
			Utility:Tween(Container, {
				Size = UDim2.new(1, 0, 0, totalHeight)
			}, 0.2)
		else
			Arrow.Text = "Γû╝"
			Utility:Tween(Container, {
				Size = UDim2.new(1, 0, 0, 45)
			}, 0.2)
		end
	end)
	local dropdownAPI = {}
	function dropdownAPI:SetOptions(newOptions)
		RefreshOptions(newOptions)
	end
	function dropdownAPI:GetSelected()
		return selected
	end
	function dropdownAPI:SetSelected(opt)
		selected = opt
		SelectedLabel.Text = opt or "None"
	end
	return Container, dropdownAPI
end
local function GetPlayerWeapons()
	local weapons = {}
	local char = LocalPlayer.Character
	if char then
		for _, tool in pairs(char:GetChildren()) do
			if tool:IsA("Tool") then
				table.insert(weapons, tool.Name)
			end
		end
	end
	for _, tool in pairs(LocalPlayer.Backpack:GetChildren()) do
		if tool:IsA("Tool") then
			local found = false
			for _, w in pairs(weapons) do
				if w == tool.Name then
					found = true
					break
				end
			end
			if not found then
				table.insert(weapons, tool.Name)
			end
		end
	end
	return weapons
end
local function EquipWeaponByName(weaponName)
	if not weaponName then
		return
	end
	local char = LocalPlayer.Character
	if not char then
		return
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local currentTool = char:FindFirstChildOfClass("Tool")
	if currentTool and currentTool.Name == weaponName then
		return
	end
	local tool = LocalPlayer.Backpack:FindFirstChild(weaponName)
	if tool then
		humanoid:EquipTool(tool)
	end
end
local function ShowModeSelection()
	if CoreGui:FindFirstChild("Freakyui") then
		CoreGui:FindFirstChild("Freakyui"):Destroy()
	end
	if CoreGui:FindFirstChild("FreakyuiModeSelect") then
		CoreGui:FindFirstChild("FreakyuiModeSelect"):Destroy()
	end
	local SelectGui = Library:Create("ScreenGui", {
		Name = "FreakyuiModeSelect",
		Parent = CoreGui,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true
	})
	local MainFrame = Library:Create("Frame", {
		Parent = SelectGui,
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		ClipsDescendants = true
	})
	Library:Create("UICorner", {
		Parent = MainFrame,
		CornerRadius = UDim.new(0, 12)
	})
	local MainStroke = Library:Create("UIStroke", {
		Parent = MainFrame,
		Thickness = 2,
		Color = Color3.fromRGB(255, 255, 255)
	})
	local StrokeGrad = Library:Create("UIGradient", {
		Parent = MainStroke,
		Color = Theme.Gradient,
		Rotation = 45
	})
	task.spawn(function()
		local rot = 0
		while MainFrame.Parent do
			rot = rot + 1
			StrokeGrad.Rotation = rot
			task.wait(0.05)
		end
	end)
	Utility:Tween(MainFrame, {
		Size = UDim2.new(0, 350, 0, 280)
	}, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local TitleLabel = Library:Create("TextLabel", {
		Parent = MainFrame,
		Text = "IT'S NOT <font color=\"rgb(80,140,255)\">BULLSHIT</font>",
		RichText = true,
		Size = UDim2.new(1, 0, 0, 50),
		Position = UDim2.new(0, 0, 0, 15),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Center
	})
	local SubTitle = Library:Create("TextLabel", {
		Parent = MainFrame,
		Text = "Select Mode",
		Size = UDim2.new(1, 0, 0, 25),
		Position = UDim2.new(0, 0, 0, 60),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Center
	})
	local NormalBtn = Library:Create("TextButton", {
		Parent = MainFrame,
		Size = UDim2.new(0.8, 0, 0, 55),
		Position = UDim2.new(0.1, 0, 0, 110),
		BackgroundColor3 = Theme.LightBackground,
		Text = "",
		AutoButtonColor = false
	})
	Library:Create("UICorner", {
		Parent = NormalBtn,
		CornerRadius = UDim.new(0, 8)
	})
	local NormalStroke = Library:Create("UIStroke", {
		Parent = NormalBtn,
		Color = Theme.Accent,
		Thickness = 1.5
	})
	Library:Create("TextLabel", {
		Parent = NormalBtn,
		Text = "Normal Mode",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Theme.Text,
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.new(0, 0, 0, 5),
		BackgroundTransparency = 1
	})
	Library:Create("TextLabel", {
		Parent = NormalBtn,
		Text = "All features",
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Theme.TextDim,
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.new(0, 0, 0, 32),
		BackgroundTransparency = 1
	})
	local FarmBtn = Library:Create("TextButton", {
		Parent = MainFrame,
		Size = UDim2.new(0.8, 0, 0, 55),
		Position = UDim2.new(0.1, 0, 0, 180),
		BackgroundColor3 = Theme.LightBackground,
		Text = "",
		AutoButtonColor = false
	})
	Library:Create("UICorner", {
		Parent = FarmBtn,
		CornerRadius = UDim.new(0, 8)
	})
	local FarmStroke = Library:Create("UIStroke", {
		Parent = FarmBtn,
		Color = Theme.AccentFarm,
		Thickness = 1.5
	})
	Library:Create("TextLabel", {
		Parent = FarmBtn,
		Text = "Auto Farm Mode (Career Only)",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Theme.Text,
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.new(0, 0, 0, 5),
		BackgroundTransparency = 1
	})
	Library:Create("TextLabel", {
		Parent = FarmBtn,
		Text = "AFK farming",
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Theme.TextDim,
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.new(0, 0, 0, 32),
		BackgroundTransparency = 1
	})
	NormalBtn.MouseEnter:Connect(function()
		Utility:Tween(NormalBtn, {
			BackgroundColor3 = Color3.fromRGB(30, 30, 45)
		}, 0.2)
		Utility:Tween(NormalStroke, {
			Thickness = 2
		}, 0.2)
	end)
	NormalBtn.MouseLeave:Connect(function()
		Utility:Tween(NormalBtn, {
			BackgroundColor3 = Theme.LightBackground
		}, 0.2)
		Utility:Tween(NormalStroke, {
			Thickness = 1.5
		}, 0.2)
	end)
	FarmBtn.MouseEnter:Connect(function()
		Utility:Tween(FarmBtn, {
			BackgroundColor3 = Color3.fromRGB(25, 35, 30)
		}, 0.2)
		Utility:Tween(FarmStroke, {
			Thickness = 2
		}, 0.2)
	end)
	FarmBtn.MouseLeave:Connect(function()
		Utility:Tween(FarmBtn, {
			BackgroundColor3 = Theme.LightBackground
		}, 0.2)
		Utility:Tween(FarmStroke, {
			Thickness = 1.5
		}, 0.2)
	end)
	NormalBtn.MouseButton1Click:Connect(function()
		SelectedMode = "normal"
		Utility:Tween(MainFrame, {
			Size = UDim2.new(0, 0, 0, 0)
		}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.35, function()
			SelectGui:Destroy()
			LoadNormalMode()
		end)
	end)
	FarmBtn.MouseButton1Click:Connect(function()
		SelectedMode = "autofarm"
		Utility:Tween(MainFrame, {
			Size = UDim2.new(0, 0, 0, 0)
		}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.35, function()
			SelectGui:Destroy()
			LoadAutoFarmMode()
		end)
	end)
end
function LoadNormalMode()
	local Container, ScreenGui = Library:InitWindow("IT'S NOT <font color=\"rgb(80,140,255)\">BULLSHIT</font> <font size=\"8\">thanks ooga booga</font>", Theme.Accent, Theme.Gradient)
	Library:Section(Container, "Aim Configgy")
	Library:Toggle(Container, "Silent Aim", getgenv().AimSettings.Enabled, function(val)
		getgenv().AimSettings.Enabled = val
	end)
	Library:Toggle(Container, "Trigger Bot", getgenv().AimSettings.TriggerBot, function(val)
		getgenv().AimSettings.TriggerBot = val
	end)
	local ModeToggle = Library:Toggle(Container, "Target Mode: Mouse", (getgenv().AimSettings.TargetMode == "Mouse"), function(val, btn)
		local mode = val and "Mouse" or "Distance"
		getgenv().AimSettings.TargetMode = mode
		for _, v in pairs(btn:GetChildren()) do
			if v:IsA("TextLabel") then
				v.Text = "Target Mode: " .. mode
			end
		end
	end)
	Library:Slider(Container, "FOV Radius", 10, 800, getgenv().AimSettings.FOV, function(val)
		getgenv().AimSettings.FOV = val
	end)
	Library:Toggle(Container, "Distribute Bullets (try with shotguns)", getgenv().AimSettings.DistributePellets, function(val)
		getgenv().AimSettings.DistributePellets = val
	end)
	Library:Section(Container, "Weapon Configgy")
	local NoRecoilConnection = nil
	Library:Toggle(Container, "No Recoil", false, function(val)
		getgenv().NoRecoil = val
		if val then
			NoRecoilConnection = RunService.RenderStepped:Connect(function()
				if CurrentGunName then
					local folder = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(CurrentGunName)
					if folder then
						local cv = folder:FindFirstChild("CurrentValues")
						if cv then
							if cv:FindFirstChild("SpreadIncrease") then
								cv.SpreadIncrease.Value = 0
							end
							if cv:FindFirstChild("ZoomSpreadIncrease") then
								cv.ZoomSpreadIncrease.Value = 0
							end
						end
					end
				end
			end)
			task.spawn(ReequipCurrentGun)
		else
			if NoRecoilConnection then
				NoRecoilConnection:Disconnect()
				NoRecoilConnection = nil
			end
			task.spawn(ReequipCurrentGun)
		end
	end)
	local FullAutoConnection = nil
	local FireTypeHistory = {}
	Library:Toggle(Container, "Force Full Auto", false, function(val)
		if not val then
			if FullAutoConnection then
				FullAutoConnection:Disconnect()
				FullAutoConnection = nil
			end
			for gunName, originalMode in pairs(FireTypeHistory) do
				local gunFolder = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(gunName)
				if gunFolder then
					local cv = gunFolder:FindFirstChild("CurrentValues")
					if cv then
						local ft = cv:FindFirstChild("FireType")
						if ft then
							ft.Value = originalMode
						end
					end
				end
			end
			FireTypeHistory = {}
			task.spawn(ReequipCurrentGun)
		else
			FullAutoConnection = RunService.Heartbeat:Connect(function()
				if CurrentGunName then
					local gunFolder = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(CurrentGunName)
					if gunFolder then
						local cv = gunFolder:FindFirstChild("CurrentValues")
						if cv then
							local ft = cv:FindFirstChild("FireType")
							if ft then
								if not FireTypeHistory[CurrentGunName] then
									FireTypeHistory[CurrentGunName] = ft.Value
								end
								if ft.Value ~= "FullAuto" then
									ft.Value = "FullAuto"
								end
							end
						end
					end
				end
			end)
			task.spawn(ReequipCurrentGun)
		end
	end)
	Library:Section(Container, "Melee Configgy")
	local MeleeAuraConnection = nil
	Library:Toggle(Container, "Melee Aura", false, function(val)
		if val then
			local Remote = ReplicatedStorage:FindFirstChild("RemoteFireMelee", true)
			MeleeAuraConnection = RunService.Heartbeat:Connect(function()
				local char = LocalPlayer.Character
				if not char or not char:FindFirstChild("HumanoidRootPart") then
					return
				end
				if not Remote then
					return
				end
				local myPos = char.HumanoidRootPart.Position
				local closestZom = nil
				local shortestDist = 40
				if Zombies then
					for _, z in ipairs(Zombies:GetChildren()) do
						if z:FindFirstChild("Zombie") and z.Zombie.Health > 0 and z:FindFirstChild("Head") and z:FindFirstChild("Torso") then
							local dist = (z.Torso.Position - myPos).Magnitude
							if dist < shortestDist then
								shortestDist = dist
								closestZom = z
							end
						end
					end
				end
				if closestZom then
					local equippedTool = char:FindFirstChildOfClass("Tool")
					if equippedTool then
						local args = {
							[1] = equippedTool,
							[2] = {
								[1] = {
									[1] = closestZom.Head,
									[2] = {
										["Critical"] = true,
										["OverDamage"] = true,
										["ActiveAnimation"] = "Over",
										["AltDamage"] = true
									}
								}
							},
							[3] = {
								["ActiveAnimation"] = "Over"
							}
						}
						Remote:FireServer(unpack(args))
					end
				end
			end)
		else
			if MeleeAuraConnection then
				MeleeAuraConnection:Disconnect()
				MeleeAuraConnection = nil
			end
		end
	end)
	local AutoKnifeConnection = nil
	Library:Toggle(Container, "Auto Knife", false, function(val)
		if val then
			local Remote = ReplicatedStorage:FindFirstChild("RemoteFireMelee", true)
			AutoKnifeConnection = RunService.Heartbeat:Connect(function()
				local char = LocalPlayer.Character
				if not char or not char:FindFirstChild("HumanoidRootPart") then
					return
				end
				local myPos = char.HumanoidRootPart.Position
				local closestZom = nil
				local shortestDist = 40
				if Zombies then
					for _, z in ipairs(Zombies:GetChildren()) do
						if z:FindFirstChild("Zombie") and z.Zombie.Health > 0 and z:FindFirstChild("HumanoidRootPart") then
							local dist = (z.HumanoidRootPart.Position - myPos).Magnitude
							if dist < shortestDist then
								shortestDist = dist
								closestZom = z
							end
						end
					end
				end
				if closestZom then
					local closestPart = nil
					local shortestPartDist = math.huge
					for _, part in ipairs(closestZom:GetChildren()) do
						if part:IsA("BasePart") then
							local d = (part.Position - myPos).Magnitude
							if d < shortestPartDist then
								shortestPartDist = d
								closestPart = part
							end
						end
					end
					if closestPart and Remote then
						local args = {
							"Melee",
							{
								{
									closestPart,
									{
										Critical = true
									}
								}
							},
							{}
						}
						Remote:FireServer(unpack(args))
					end
				end
			end)
		else
			if AutoKnifeConnection then
				AutoKnifeConnection:Disconnect()
				AutoKnifeConnection = nil
			end
		end
	end)
	Library:Section(Container, "Misc")
	local AntiAfkConnection = nil
	Library:Toggle(Container, "Anti AFK", false, function(val)
		if val then
			if getconnections then
				for _, connection in pairs(getconnections(LocalPlayer.Idled)) do
					if connection["Disable"] then
						connection["Disable"](connection)
					elseif connection["Disconnect"] then
						connection["Disconnect"](connection)
					end
				end
			else
				AntiAfkConnection = LocalPlayer.Idled:Connect(function()
					local VirtualUser = game:GetService("VirtualUser")
					VirtualUser:CaptureController()
					VirtualUser:ClickButton2(Vector2.new())
				end)
			end
		else
			if AntiAfkConnection then
				AntiAfkConnection:Disconnect()
				AntiAfkConnection = nil
			end
		end
	end)
	local HeadshotStackConnection = nil
	Library:Toggle(Container, "Max headshot stack", false, function(val)
		if val then
			local perkValues = LocalPlayer:WaitForChild("PlayerValues"):WaitForChild("PerkValues")
			local StackHeadshot = perkValues:WaitForChild("StackHeadshot")
			local function enforce()
				if StackHeadshot.Value ~= 670000 then
					StackHeadshot.Value = 670000
				end
			end
			enforce()
			HeadshotStackConnection = RunService.Heartbeat:Connect(enforce)
		else
			if HeadshotStackConnection then
				HeadshotStackConnection:Disconnect()
				HeadshotStackConnection = nil
			end
		end
	end)
	local AutoSkipConnection = nil
	Library:Toggle(Container, "Auto Ready Up", false, function(val)
		if val then
			AutoSkipConnection = RunService.RenderStepped:Connect(function()
				local pGui = LocalPlayer:FindFirstChild("PlayerGui")
				local sGui = pGui and pGui:FindFirstChild("ScreenGui")
				local gFrame = sGui and sGui:FindFirstChild("GameFrame")
				local core = gFrame and gFrame:FindFirstChild("Core")
				local wFrame = core and core:FindFirstChild("WeaponFrame")
				local voteBtn = wFrame and wFrame:FindFirstChild("VoteSkip")
				if voteBtn and voteBtn.Visible then
					if voteBtn.Text:find("Ready Up") then
						local col = voteBtn.BackgroundColor3
						local r = math.floor(col.R * 255 + 0.5)
						local g = math.floor(col.G * 255 + 0.5)
						local b = math.floor(col.B * 255 + 0.5)
						if r == 31 and g == 31 and b == 31 then
							for _, conn in pairs(getconnections(voteBtn.MouseButton1Click)) do
								conn:Fire()
							end
						end
					end
				end
			end)
		else
			if AutoSkipConnection then
				AutoSkipConnection:Disconnect()
				AutoSkipConnection = nil
			end
		end
	end)
	local AutoBoxConnection = nil
	Library:Toggle(Container, "Auto Use Ammo Box", false, function(val)
		if val then
			AutoBoxConnection = RunService.RenderStepped:Connect(function()
				if not CurrentGunName then
					return
				end
				local pGui = LocalPlayer:FindFirstChild("PlayerGui")
				local sGui = pGui and pGui:FindFirstChild("ScreenGui")
				local gFrame = sGui and sGui:FindFirstChild("GameFrame")
				local interactBtn = gFrame and gFrame:FindFirstChild("Interaction")
				if interactBtn and interactBtn.Visible then
					local gunFolder = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(CurrentGunName)
					if gunFolder then
						local cv = gunFolder:FindFirstChild("CurrentValues")
						if cv then
							local clipVal = cv:FindFirstChild("Clip")
							local ammoVal = cv:FindFirstChild("Ammo")
							local maxClipVal = cv:FindFirstChild("MaxClip")
							if clipVal and ammoVal and maxClipVal then
								local clip = clipVal.Value
								local ammo = ammoVal.Value
								local maxClip = maxClipVal.Value
								local shouldBuy = false
								if ammo == 0 then
									if clip < (maxClip * 0.3) then
										shouldBuy = true
									end
								else
									if (clip >= ammo) or ((clip + ammo) < maxClip) then
										shouldBuy = true
									end
								end
								if shouldBuy then
									for _, conn in pairs(getconnections(interactBtn.MouseButton1Click)) do
										conn:Fire()
									end
								end
							end
						end
					end
				end
			end)
		else
			if AutoBoxConnection then
				AutoBoxConnection:Disconnect()
				AutoBoxConnection = nil
			end
		end
	end)
	Library:Toggle(Container, "Remove 1st Round Shop Buy Limit", false, function(val)
		if val then
			local fw = LocalPlayer:FindFirstChild("FirstWave")
			if fw then
				fw.Value = false
			end
		end
	end)
	local DoorLoopConnection = nil
	Library:Toggle(Container, "Force Open Shop Door", false, function(val)
		if val then
			DoorLoopConnection = RunService.Stepped:Connect(function()
				local map = Workspace:FindFirstChild("Map")
				local scripted = map and map:FindFirstChild("Scripted")
				local doors = scripted and scripted:FindFirstChild("Doors")
				if doors then
					for _, part in pairs(doors:GetDescendants()) do
						if part:IsA("BasePart") then
							part.CanCollide = false
						end
					end
				end
			end)
		else
			if DoorLoopConnection then
				DoorLoopConnection:Disconnect()
				DoorLoopConnection = nil
			end
			local map = Workspace:FindFirstChild("Map")
			local scripted = map and map:FindFirstChild("Scripted")
			local doors = scripted and scripted:FindFirstChild("Doors")
			if doors then
				for _, part in pairs(doors:GetDescendants()) do
					if part:IsA("BasePart") then
						part.CanCollide = true
					end
				end
			end
		end
	end)
	local circle = Drawing.new("Circle")
	circle.Filled = false
	local function DrawLoop()
		local mode = getgenv().AimSettings.TargetMode
		local mousePos = UserInputService:GetMouseLocation()
		circle.Position = mousePos
		circle.Thickness = 1
		circle.NumSides = 64
		if getgenv().AimSettings.Enabled and mode == "Mouse" then
			circle.Visible = true
			circle.Radius = getgenv().AimSettings.FOV
		else
			circle.Visible = false
		end
		if CurrentTarget then
			circle.Color = Color3.fromRGB(255, 80, 80)
			if getgenv().AimSettings.TriggerBot then
				local btn = FireButton
				if not btn or not btn.Parent then
					local sGui = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("ScreenGui")
					local tc = sGui and sGui:FindFirstChild("TouchControls")
					local rs = tc and tc:FindFirstChild("RightSide")
					btn = rs and (rs:FindFirstChild("AttackButton"))
					FireButton = btn
				end
				if btn then
					for _, c in pairs(getconnections(btn.MouseButton1Down)) do
						c:Fire()
					end
				end
				IsShooting = true
			else
				if IsShooting then
					if FireButton and FireButton.Parent then
						for _, c in pairs(getconnections(FireButton.InputEnded)) do
							c:Fire()
						end
					end
					IsShooting = false
				end
			end
		else
			circle.Color = Color3.fromRGB(120, 255, 120)
			if IsShooting then
				if FireButton and FireButton.Parent then
					for _, c in pairs(getconnections(FireButton.InputEnded)) do
						c:Fire()
					end
				end
				IsShooting = false
			end
		end
	end
	RunService.RenderStepped:Connect(DrawLoop)
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and (input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl) then
			ScreenGui.Enabled = not ScreenGui.Enabled
		end
	end)
end
function LoadAutoFarmMode()
	local Container, ScreenGui = Library:InitWindow("STRAIGHT <font color=\"rgb(80,140,255)\">BULLSHIT</font> <font size=\"8\">by oooga booga</font>", Theme.Accent, Theme.Gradient)
	local weaponDropdownAPI = nil
	local autoFarmToggleAPI = nil
	Library:Section(Container, "Weapon Selection")
	local currentWeapons = GetPlayerWeapons()
	local _, dropAPI = Library:Dropdown(Container, "Weapon", currentWeapons, currentWeapons[1] or "None", function(selected)
		AutoFarmSelectedWeapon = selected
	end)
	weaponDropdownAPI = dropAPI
	AutoFarmSelectedWeapon = currentWeapons[1] or nil
	local function RefreshWeaponList()
		local weapons = GetPlayerWeapons()
		if weaponDropdownAPI then
			weaponDropdownAPI:SetOptions(weapons)
			if AutoFarmSelectedWeapon then
				local found = false
				for _, w in pairs(weapons) do
					if w == AutoFarmSelectedWeapon then
						found = true
						break
					end
				end
				if not found then
					if AutoFarmEnabled then
						weaponDropdownAPI:SetSelected(AutoFarmSelectedWeapon)
					elseif #weapons > 0 then
						AutoFarmSelectedWeapon = weapons[1]
						weaponDropdownAPI:SetSelected(weapons[1])
					else
						AutoFarmSelectedWeapon = nil
						weaponDropdownAPI:SetSelected("None")
					end
				end
			end
		end
	end
	task.spawn(function()
		while ScreenGui and ScreenGui.Parent do
			RefreshWeaponList()
			task.wait(2)
		end
	end)
	LocalPlayer.Backpack.ChildAdded:Connect(RefreshWeaponList)
	LocalPlayer.Backpack.ChildRemoved:Connect(RefreshWeaponList)
	if LocalPlayer.Character then
		LocalPlayer.Character.ChildAdded:Connect(RefreshWeaponList)
		LocalPlayer.Character.ChildRemoved:Connect(function(child)
			if not IsReequipping then
				RefreshWeaponList()
			end
		end)
	end
	LocalPlayer.CharacterAdded:Connect(function(char)
		char.ChildAdded:Connect(RefreshWeaponList)
		char.ChildRemoved:Connect(function(child)
			if not IsReequipping then
				RefreshWeaponList()
			end
		end)
	end)
	Library:Section(Container, "Auto Farm")
	local function StopAutoFarm()
		AutoFarmEnabled = false
		getgenv().AutoFarmMode = false
		for _, conn in pairs(AutoFarmConnections) do
			if conn and typeof(conn) == "RBXScriptConnection" then
				conn:Disconnect()
			end
		end
		AutoFarmConnections = {}
		getgenv().AimSettings.TriggerBot = false
		getgenv().AimSettings.DistributePellets = false
		getgenv().AimSettings.TargetMode = "Mouse"
		getgenv().NoRecoil = false
		local char = LocalPlayer.Character
		if char then
			for _, part in pairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = true
				end
			end
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp then
				hrp.CanCollide = true
			end
		end
	end
	local function StartAutoFarm()
		AutoFarmEnabled = true
		getgenv().AutoFarmMode = true
		getgenv().AimSettings.Enabled = true
		getgenv().AimSettings.TriggerBot = true
		getgenv().AimSettings.DistributePellets = false
		getgenv().AimSettings.TargetMode = "Distance"
		getgenv().NoRecoil = true
		local charAddedConn = LocalPlayer.CharacterAdded:Connect(function(char)
			task.spawn(function()
				char:WaitForChild("Humanoid", 10)
				char:WaitForChild("HumanoidRootPart", 10)
				task.wait(1.5)
				if AutoFarmEnabled and AutoFarmSelectedWeapon then
					EquipWeaponByName(AutoFarmSelectedWeapon)
					task.wait(0.3)
					ReequipCurrentGun()
				end
			end)
		end)
		table.insert(AutoFarmConnections, charAddedConn)
		local noclipConn = RunService.Stepped:Connect(function()
			if not AutoFarmEnabled then
				return
			end
			local char = LocalPlayer.Character
			if not char then
				return
			end
			for _, part in pairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end)
		table.insert(AutoFarmConnections, noclipConn)
		local walkConnection = RunService.Heartbeat:Connect(function()
			if not AutoFarmEnabled then
				return
			end
			local char = LocalPlayer.Character
			if not char then
				return
			end
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			local root = char:FindFirstChild("HumanoidRootPart")
			if not humanoid or not root then
				return
			end
			local map = Workspace:FindFirstChild("Map")
			local upgrades = map and map:FindFirstChild("Upgrades")
			local ammoBox = upgrades and upgrades:FindFirstChild("AmmoBox")
			local invisLid = ammoBox and ammoBox:FindFirstChild("InvisLid")
			if invisLid then
				local targetPos = invisLid.Position
				local dist = (root.Position - targetPos).Magnitude
				if dist > 5 then
					humanoid:MoveTo(targetPos)
				end
			end
		end)
		table.insert(AutoFarmConnections, walkConnection)
		local noRecoilConn = RunService.RenderStepped:Connect(function()
			if not AutoFarmEnabled then
				return
			end
			if CurrentGunName then
				local folder = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(CurrentGunName)
				if folder then
					local cv = folder:FindFirstChild("CurrentValues")
					if cv then
						if cv:FindFirstChild("SpreadIncrease") then
							cv.SpreadIncrease.Value = 0
						end
						if cv:FindFirstChild("ZoomSpreadIncrease") then
							cv.ZoomSpreadIncrease.Value = 0
						end
					end
				end
			end
		end)
		table.insert(AutoFarmConnections, noRecoilConn)
		local farmFireTypeHistory = {}
		local fullAutoConn = RunService.Heartbeat:Connect(function()
			if not AutoFarmEnabled then
				return
			end
			if CurrentGunName then
				local gunFolder = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(CurrentGunName)
				if gunFolder then
					local cv = gunFolder:FindFirstChild("CurrentValues")
					if cv then
						local ft = cv:FindFirstChild("FireType")
						if ft then
							if not farmFireTypeHistory[CurrentGunName] then
								farmFireTypeHistory[CurrentGunName] = ft.Value
							end
							if ft.Value ~= "FullAuto" then
								ft.Value = "FullAuto"
							end
						end
					end
				end
			end
		end)
		table.insert(AutoFarmConnections, fullAutoConn)
		local nearAmmoBoxSince = nil
		local autoAmmoBoxConn = RunService.RenderStepped:Connect(function()
			if not AutoFarmEnabled then
				return
			end
			if not CurrentGunName then
				return
			end
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end
			local map = Workspace:FindFirstChild("Map")
			local upgrades = map and map:FindFirstChild("Upgrades")
			local ammoBox = upgrades and upgrades:FindFirstChild("AmmoBox")
			local invisLid = ammoBox and ammoBox:FindFirstChild("InvisLid")
			if not invisLid then
				nearAmmoBoxSince = nil
				return
			end
			local distToBox = (root.Position - invisLid.Position).Magnitude
			if distToBox > 15 then
				nearAmmoBoxSince = nil
				return
			end
			if not nearAmmoBoxSince then
				nearAmmoBoxSince = tick()
			end
			if tick() - nearAmmoBoxSince < 5 then
				return
			end
			local pGui = LocalPlayer:FindFirstChild("PlayerGui")
			local sGui = pGui and pGui:FindFirstChild("ScreenGui")
			local gFrame = sGui and sGui:FindFirstChild("GameFrame")
			local interactBtn = gFrame and gFrame:FindFirstChild("Interaction")
			if interactBtn and interactBtn.Visible then
				local gunFolder = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(CurrentGunName)
				if gunFolder then
					local cv = gunFolder:FindFirstChild("CurrentValues")
					if cv then
						local clipVal = cv:FindFirstChild("Clip")
						local ammoVal = cv:FindFirstChild("Ammo")
						local maxClipVal = cv:FindFirstChild("MaxClip")
						if clipVal and ammoVal and maxClipVal then
							local clip = clipVal.Value
							local ammo = ammoVal.Value
							local maxClip = maxClipVal.Value
							local shouldBuy = false
							if ammo == 0 then
								if clip < (maxClip * 0.3) then
									shouldBuy = true
								end
							else
								if (clip >= ammo) or ((clip + ammo) < maxClip) then
									shouldBuy = true
								end
							end
							if shouldBuy then
								for _, conn in pairs(getconnections(interactBtn.MouseButton1Click)) do
									conn:Fire()
								end
							end
						end
					end
				end
			end
		end)
		table.insert(AutoFarmConnections, autoAmmoBoxConn)
		local autoSkipConn = RunService.RenderStepped:Connect(function()
			if not AutoFarmEnabled then
				return
			end
			local pGui = LocalPlayer:FindFirstChild("PlayerGui")
			local sGui = pGui and pGui:FindFirstChild("ScreenGui")
			local gFrame = sGui and sGui:FindFirstChild("GameFrame")
			local core = gFrame and gFrame:FindFirstChild("Core")
			local wFrame = core and core:FindFirstChild("WeaponFrame")
			local voteBtn = wFrame and wFrame:FindFirstChild("VoteSkip")
			if voteBtn and voteBtn.Visible then
				if voteBtn.Text:find("Ready Up") then
					local col = voteBtn.BackgroundColor3
					local r = math.floor(col.R * 255 + 0.5)
					local g = math.floor(col.G * 255 + 0.5)
					local b = math.floor(col.B * 255 + 0.5)
					if r == 31 and g == 31 and b == 31 then
						for _, conn in pairs(getconnections(voteBtn.MouseButton1Click)) do
							conn:Fire()
						end
					end
				end
			end
		end)
		table.insert(AutoFarmConnections, autoSkipConn)
		local equipConn = RunService.Heartbeat:Connect(function()
			if not AutoFarmEnabled then
				return
			end
			if not AutoFarmSelectedWeapon then
				return
			end
			if IsReequipping then
				return
			end
			local char = LocalPlayer.Character
			if not char then
				return
			end
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				return
			end
			local currentTool = char:FindFirstChildOfClass("Tool")
			if not currentTool then
				local tool = LocalPlayer.Backpack:FindFirstChild(AutoFarmSelectedWeapon)
				if tool then
					humanoid:EquipTool(tool)
				end
			end
		end)
		table.insert(AutoFarmConnections, equipConn)
		task.spawn(function()
			while AutoFarmEnabled do
				pcall(function()
					ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("SellRepair"):FireServer("AmmoBox")
					ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("UpgradeStructurePlayer"):FireServer("AmmoBox", "AmmoUpgrade")
					ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("UpgradeStructurePlayer"):FireServer("AmmoBox", "AmmoSpeed")
				end)
				task.wait(0.1)
			end
		end)
		if getconnections then
			for _, connection in pairs(getconnections(LocalPlayer.Idled)) do
				if connection["Disable"] then
					connection["Disable"](connection)
				elseif connection["Disconnect"] then
					connection["Disconnect"](connection)
				end
			end
		end
		task.spawn(function()
			task.wait(0.5)
			local char = LocalPlayer.Character
			local currentTool = char and char:FindFirstChildOfClass("Tool")
			if not currentTool then
				EquipWeaponByName(AutoFarmSelectedWeapon)
			end
			task.wait(0.3)
			ReequipCurrentGun()
		end)
	end
	local _, toggleAPI = Library:Toggle(Container, "Enable Auto Farm", false, function(val)
		if val then
			StartAutoFarm()
		else
			StopAutoFarm()
		end
	end)
	autoFarmToggleAPI = toggleAPI
	local circle = Drawing.new("Circle")
	circle.Filled = false
	local function DrawLoop()
		local mode = getgenv().AimSettings.TargetMode
		local mousePos = UserInputService:GetMouseLocation()
		circle.Position = mousePos
		circle.Thickness = 1
		circle.NumSides = 64
		if getgenv().AimSettings.Enabled and mode == "Mouse" then
			circle.Visible = true
			circle.Radius = getgenv().AimSettings.FOV
		else
			circle.Visible = false
		end
		if CurrentTarget then
			circle.Color = Color3.fromRGB(255, 80, 80)
			if getgenv().AimSettings.TriggerBot then
				local btn = FireButton
				if not btn or not btn.Parent then
					local sGui = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("ScreenGui")
					local tc = sGui and sGui:FindFirstChild("TouchControls")
					local rs = tc and tc:FindFirstChild("RightSide")
					btn = rs and (rs:FindFirstChild("AttackButton"))
					FireButton = btn
				end
				if btn then
					for _, c in pairs(getconnections(btn.MouseButton1Down)) do
						c:Fire()
					end
				end
				IsShooting = true
			else
				if IsShooting then
					if FireButton and FireButton.Parent then
						for _, c in pairs(getconnections(FireButton.InputEnded)) do
							c:Fire()
						end
					end
					IsShooting = false
				end
			end
		else
			circle.Color = Color3.fromRGB(120, 255, 120)
			if IsShooting then
				if FireButton and FireButton.Parent then
					for _, c in pairs(getconnections(FireButton.InputEnded)) do
						c:Fire()
					end
				end
				IsShooting = false
			end
		end
	end
	RunService.RenderStepped:Connect(DrawLoop)
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and (input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl) then
			ScreenGui.Enabled = not ScreenGui.Enabled
		end
	end)
end
local function OnToolEquipped(tool)
	if tool:IsA("Tool") then
		CurrentGunName = tool.Name
	end
end
local function OnCharacterAdded(char)
	char.ChildAdded:Connect(OnToolEquipped)
	char.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and child.Name == CurrentGunName then
			if IsReequipping then
				return
			end
			CurrentGunName = nil
		end
	end)
end
if LocalPlayer.Character then
	OnCharacterAdded(LocalPlayer.Character)
	local tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
	if tool then
		OnToolEquipped(tool)
	end
end
LocalPlayer.CharacterAdded:Connect(OnCharacterAdded)
ShowModeSelection()
task.spawn(function()
	game:GetService("StarterGui"):SetCore("SendNotification", {
		Title = "idk",
		Text = "im a freak.",
		Duration = 5,
	})
end)
