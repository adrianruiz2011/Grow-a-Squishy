local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local MAX_PLOTS = 8
local MAX_UPGRADE = 5
local gardens = {
	{ name = "Squish & Grow", color = Color3.fromRGB(153, 226, 130), squishy = Color3.fromRGB(255, 135, 174), shape = Enum.PartType.Ball, material = Enum.Material.SmoothPlastic, cost = 0, reward = 10, time = 12 },
	{ name = "Goo Garden", color = Color3.fromRGB(108, 218, 198), squishy = Color3.fromRGB(89, 234, 210), shape = Enum.PartType.Block, material = Enum.Material.Glass, cost = 30, reward = 20, time = 16 },
	{ name = "Bounce Garden", color = Color3.fromRGB(255, 213, 106), squishy = Color3.fromRGB(255, 143, 81), shape = Enum.PartType.Ball, material = Enum.Material.Neon, cost = 80, reward = 35, time = 20 },
	{ name = "Mochi & Squish Garden", color = Color3.fromRGB(227, 185, 241), squishy = Color3.fromRGB(255, 222, 235), shape = Enum.PartType.Ball, material = Enum.Material.SmoothPlastic, cost = 160, reward = 55, time = 24 },
}

local oldWorld = workspace:FindFirstChild("GrowASquishy")
if oldWorld then
	oldWorld:Destroy()
end
local world = Instance.new("Folder")
world.Name = "GrowASquishy"
world.Parent = workspace

local function part(parent, name, size, position, color, material)
	local result = Instance.new("Part")
	result.Name = name
	result.Size = size
	result.Position = position
	result.Color = color
	result.Material = material or Enum.Material.SmoothPlastic
	result.Anchored = true
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	result.Parent = parent
	return result
end

local function label(adornee, text, width)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(width or 200, 70)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 70
	gui.Parent = adornee
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.TextColor3 = Color3.new(1, 1, 1)
	textLabel.TextStrokeTransparency = 0
	textLabel.TextScaled = true
	textLabel.Font = Enum.Font.GothamBold
	textLabel.Text = text
	textLabel.Parent = gui
	return textLabel
end

local function prompt(parent, action, object)
	local result = Instance.new("ProximityPrompt")
	result.ActionText = action
	result.ObjectText = object
	result.MaxActivationDistance = 12
	result.HoldDuration = 0
	result.RequiresLineOfSight = false
	result.Parent = parent
	return result
end

local function nearby(player, target)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - target.Position).Magnitude <= 15
end

local playerData = {}
local plots = {}

local function notify(player, message)
	local data = playerData[player]
	if not data or not data.message then
		return
	end
	data.messageId = data.messageId + 1
	local messageId = data.messageId
	data.message.Text = message
	data.message.Visible = true
	task.delay(5, function()
		if playerData[player] == data and data.messageId == messageId then
			data.message.Text = ""
			data.message.Visible = false
		end
	end)
end

local function updatePlot(plot)
	local owner = plot.owner
	local data = owner and playerData[owner]
	for index, bed in ipairs(plot.beds) do
		local garden = gardens[index]
		if not data then
			bed.sign.Text = "Available plot"
			bed.prompt.Enabled = false
		elseif not data.unlocked[index] then
			bed.sign.Text = owner.DisplayName .. "'s plot\nUnlock: " .. garden.cost .. " coins"
			bed.prompt.ActionText = "Unlock (" .. garden.cost .. ")"
			bed.prompt.Enabled = true
		elseif bed.ready then
			bed.sign.Text = owner.DisplayName .. "'s plot\n" .. (bed.mutated and "Sparkly mutation!" or "Ready to harvest!")
			bed.prompt.ActionText = "Harvest"
			bed.prompt.Enabled = true
		elseif bed.squishy then
			bed.sign.Text = owner.DisplayName .. "'s plot\nGrowing..."
			bed.prompt.Enabled = false
		else
			bed.sign.Text = owner.DisplayName .. "'s plot\nReady to plant"
			bed.prompt.ActionText = "Plant"
			bed.prompt.Enabled = true
		end
	end
end

local function useBed(player, plot, index)
	local bed = plot.beds[index]
	local data = playerData[player]
	if not data or plot.owner ~= player or not nearby(player, bed.base) then
		return
	end
	local garden = gardens[index]
	if not data.unlocked[index] then
		if data.coins.Value < garden.cost then
			notify(player, "You need " .. garden.cost .. " coins to unlock " .. garden.name .. ".")
			return
		end
		data.coins.Value = data.coins.Value - garden.cost
		data.unlocked[index] = true
		notify(player, garden.name .. " unlocked! Plant your first squishy.")
	elseif bed.ready then
		local reward = garden.reward * data.level.Value * (bed.mutated and 2 or 1)
		data.coins.Value = data.coins.Value + reward
		bed.squishy:Destroy()
		bed.squishy = nil
		bed.ready = false
		notify(player, "Harvested for " .. reward .. " coins!")
	elseif not bed.squishy then
		bed.mutated = math.random(1, 4) == 1
		local squishy = part(world, "Squishy", Vector3.new(1, 1, 1), bed.base.Position + Vector3.new(0, 1.5, 0), garden.squishy, garden.material)
		squishy.Shape = garden.shape
		squishy.CanCollide = false
		if bed.mutated then
			squishy.Color = Color3.fromRGB(255, 240, 150)
			local sparkles = Instance.new("Sparkles")
			sparkles.Parent = squishy
		end
		bed.squishy = squishy
		local growTime = math.max(4, garden.time - (data.level.Value - 1) * 2)
		local size = index == 4 and Vector3.new(5, 3, 5) or Vector3.new(5, 5, 5)
		TweenService:Create(squishy, TweenInfo.new(growTime, Enum.EasingStyle.Linear), {
			Size = size,
			Position = bed.base.Position + Vector3.new(0, 1 + size.Y / 2, 0),
		}):Play()
		if index == 4 then
			for _, side in ipairs({ -1, 1 }) do
				local ear = part(squishy, "Ear", Vector3.new(0.3, 0.4, 0.3), squishy.Position, squishy.Color)
				ear.Shape = Enum.PartType.Ball
				ear.CanCollide = false
				TweenService:Create(ear, TweenInfo.new(growTime, Enum.EasingStyle.Linear), {
					Size = Vector3.new(1.5, 2, 1.5),
					Position = bed.base.Position + Vector3.new(side * 1.5, 4.5, 0),
				}):Play()
			end
		end
		task.delay(growTime, function()
			if plot.owner == player and playerData[player] == data and bed.squishy == squishy then
				bed.ready = true
				updatePlot(plot)
				notify(player, garden.name .. " squishy is ready to harvest!")
			end
		end)
	end
	updatePlot(plot)
end

part(world, "Hub", Vector3.new(100, 1, 90), Vector3.new(0, 0, 0), Color3.fromRGB(247, 220, 232))
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Spawn"
spawn.Size = Vector3.new(12, 1, 12)
spawn.Position = Vector3.new(0, 1, 30)
spawn.Anchored = true
spawn.Neutral = true
spawn.Color = Color3.fromRGB(255, 255, 255)
spawn.Parent = world
label(spawn, "Welcome to Grow a Squishy!\nVisit a garden to plant.", 280)

local upgrade = part(world, "Upgrade", Vector3.new(12, 2, 12), Vector3.new(0, 1, -28), Color3.fromRGB(255, 181, 111))
label(upgrade, "Upgrade your squishies\nMore coins + faster growth", 240)
local upgradePrompt = prompt(upgrade, "Upgrade", "Costs 25 × current level")
upgradePrompt.Triggered:Connect(function(player)
	local data = playerData[player]
	if not data or not nearby(player, upgrade) then
		return
	end
	if data.level.Value >= MAX_UPGRADE then
		notify(player, "Your squishies are fully upgraded!")
		return
	end
	local cost = 25 * data.level.Value
	if data.coins.Value < cost then
		notify(player, "The next upgrade costs " .. cost .. " coins.")
		return
	end
	data.coins.Value = data.coins.Value - cost
	data.level.Value = data.level.Value + 1
	notify(player, "Upgrade level " .. data.level.Value .. "! New plants grow faster and harvests pay more.")
end)

for i = 1, MAX_PLOTS do
	plots[i] = { beds = {} }
end

for index, garden in ipairs(gardens) do
	local center = Vector3.new((index - 1) * 160, 0, 180)
	part(world, garden.name, Vector3.new(110, 1, 110), center, garden.color, Enum.Material.Grass)
	if index == 3 then
		for _, offset in ipairs({ -20, 20 }) do
			local bouncePad = part(world, "Bounce Pad", Vector3.new(12, 1, 12), center + Vector3.new(0, 1, offset), Color3.fromRGB(255, 115, 145), Enum.Material.Neon)
			local bouncing = {}
			bouncePad.Touched:Connect(function(hit)
				local character = hit.Parent
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if not humanoid or humanoid.Health <= 0 or not root or bouncing[character] then
					return
				end
				bouncing[character] = true
				root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 65, root.AssemblyLinearVelocity.Z)
				task.delay(1, function()
					bouncing[character] = nil
				end)
			end)
		end
	end
	local portal = part(world, garden.name .. " Portal", Vector3.new(14, 2, 12), Vector3.new(-30 + (index - 1) * 20, 1, 0), garden.color)
	label(portal, garden.name .. (garden.cost > 0 and "\nUnlock: " .. garden.cost .. " coins" or "\nStarter garden"), 180)
	local portalPrompt = prompt(portal, "Visit", garden.name)
	portalPrompt.Triggered:Connect(function(player)
		local data = playerData[player]
		if not data or not data.plot or not nearby(player, portal) then
			return
		end
		local character = player.Character
		if character then
			character:PivotTo(CFrame.new(data.plot.beds[index].base.Position + Vector3.new(0, 4, 9)))
		end
	end)
	local back = part(world, "Return to Hub", Vector3.new(12, 2, 10), center + Vector3.new(0, 1, 48), Color3.fromRGB(255, 255, 255))
	label(back, "Return to hub", 180)
	prompt(back, "Return", "Hub").Triggered:Connect(function(player)
		if nearby(player, back) and player.Character then
			player.Character:PivotTo(CFrame.new(spawn.Position + Vector3.new(0, 4, 0)))
		end
	end)
	for slot, plot in ipairs(plots) do
		local x = (slot % 2 == 1) and -25 or 25
		local z = -32 + math.floor((slot - 1) / 2) * 20
		local base = part(world, "Planting Bed", Vector3.new(14, 2, 12), center + Vector3.new(x, 1, z), Color3.fromRGB(137, 92, 75), Enum.Material.Wood)
		local bed = { base = base, sign = label(base, "Available plot"), prompt = prompt(base, "Plant", garden.name) }
		bed.prompt.Enabled = false
		plot.beds[index] = bed
		bed.prompt.Triggered:Connect(function(player)
			useBed(player, plot, index)
		end)
	end
end

local function assignPlot(player)
	local data = playerData[player]
	if not data or data.plot then
		return
	end
	for _, plot in ipairs(plots) do
		if not plot.owner then
			plot.owner = player
			data.plot = plot
			updatePlot(plot)
			notify(player, "Your plot is ready! Visit Squish & Grow to plant.")
			return
		end
	end
	notify(player, "All plots are occupied. You'll get one when a player leaves.")
end

local initializing = {}
local function playerAdded(player)
	if initializing[player] or playerData[player] then
		return
	end
	initializing[player] = true
	player.RespawnLocation = spawn
	local leaderboard = Instance.new("Folder")
	leaderboard.Name = "leaderstats"
	leaderboard.Parent = player
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = leaderboard
	local level = Instance.new("IntValue")
	level.Name = "Level"
	level.Value = 1
	level.Parent = leaderboard

	local gui = Instance.new("ScreenGui")
	gui.Name = "SquishyMessages"
	gui.ResetOnSpawn = false
	local message = Instance.new("TextLabel")
	message.Size = UDim2.new(0.7, 0, 0, 50)
	message.Position = UDim2.new(0.15, 0, 0, 20)
	message.BackgroundColor3 = Color3.fromRGB(99, 67, 109)
	message.BackgroundTransparency = 0.2
	message.TextColor3 = Color3.new(1, 1, 1)
	message.TextScaled = true
	message.TextWrapped = true
	message.Font = Enum.Font.GothamBold
	message.Text = ""
	message.Visible = false
	message.Parent = gui
	local playerGui = player:WaitForChild("PlayerGui")
	if player.Parent ~= Players then
		gui:Destroy()
		initializing[player] = nil
		return
	end
	gui.Parent = playerGui
	playerData[player] = { coins = coins, level = level, unlocked = { true }, message = message, messageId = 0 }
	initializing[player] = nil
	assignPlot(player)
end

Players.PlayerAdded:Connect(playerAdded)
Players.PlayerRemoving:Connect(function(player)
	local data = playerData[player]
	if data and data.plot then
		local plot = data.plot
		plot.owner = nil
		for _, bed in ipairs(plot.beds) do
			if bed.squishy then
				bed.squishy:Destroy()
				bed.squishy = nil
			end
			bed.ready = false
		end
		updatePlot(plot)
	end
	playerData[player] = nil
	for _, waitingPlayer in ipairs(Players:GetPlayers()) do
		if waitingPlayer ~= player and playerData[waitingPlayer] and not playerData[waitingPlayer].plot then
			assignPlot(waitingPlayer)
		end
	end
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(playerAdded, player)
end
