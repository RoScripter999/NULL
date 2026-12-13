local HttpService = game:GetService("HttpService")
local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

type Command = {
	Args: { any }?,
	Alias: { string }?,
	OnlyInGame: (number | { number })?,
	Execute: (sender: Player, ...any) -> (),
}

if _G.NULLCommandConnection then
	_G.NULLCommandConnection:Disconnect()
	_G.NULLCommandConnection = nil
end

local Player = Players.LocalPlayer

local Games = {
	WorkAtPizzaPlace = 47545,
}

local NULLSpecialists = { 4502140235 }
local Prefix = "."

local States = {
	HeadSit = nil :: RBXScriptConnection?,
}

local GameID = game.GameId

local function GetPlayer(query: string): Player?
	if not query or query == "" then
		return nil
	end

	local usernameOnly = string.sub(query, 1, 1) == "@"
	if usernameOnly then
		query = string.sub(query, 2)
	end
	if query == "" then
		return nil
	end

	query = string.lower(query)
	local len = #query

	for _, plr in ipairs(Players:GetPlayers()) do
		if string.lower(plr.Name) == query or (not usernameOnly and string.lower(plr.DisplayName) == query) then
			return plr
		end
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if
			string.sub(string.lower(plr.Name), 1, len) == query
			or (not usernameOnly and string.sub(string.lower(plr.DisplayName), 1, len) == query)
		then
			return plr
		end
	end

	return nil
end

local function IsMeSender(sender: Player): boolean
	return sender == Player
end

local function Notify(title: string, description: string, ...: any)
	if GameID == Games.WorkAtPizzaPlace then
		Workspace.MessageService.Dialog.Dialog:Fire(title, description, "Okay", ...)
	end
	warn(title, description, ...)
end

local Commands: { [string]: Command } = {
	["kick"] = {
		Args = {
			"", -- Player
			"A Higher rank of NULL has commanded to kick you.", -- Message
		},
		Execute = function(_sender: Player, targetName: string, message: string)
			local target = GetPlayer(targetName)
			if target ~= Player then
				return
			end

			Player:Kick(message)
		end,
	},

	["tell"] = {
		Args = {
			"", -- Player
			"", -- Message
		},
		Alias = { "notify" },
		Execute = function(sender: Player, targetName: string, message: string)
			local target = GetPlayer(targetName)
			if target ~= Player or message == "" then
				return
			end

			Notify("Message from " .. sender.Name, message)
		end,
	},

	["rejoin"] = {
		Alias = { "rj" },
		Args = {
			"", -- Player
			false, -- Save position
		},
		Execute = function(sender: Player, targetName: string, savePos: boolean)
			local target = GetPlayer(targetName)
			if target ~= Player then
				return
			end

			local data = nil

			if savePos then
				local env = getfenv()
				local queue = env.queue_on_teleport
					or (typeof(env.syn) == "table" and env.syn.queue_on_teleport)
					or (typeof(env.fluxus) == "table" and env.fluxus.queue_on_teleport)

				if queue then
					if Player.Character then
						data = Player.Character:GetPivot()
						queue([[
local ok, data = pcall(function() return game:GetService("TeleportService"):GetLocalPlayerTeleportData() end)
if ok and typeof(data) == "CFrame" then
	local Players = game:GetService("Players")
	local ME = Players.LocalPlayer
	while not ME do
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		ME = Players.LocalPlayer
	end

	local Character = ME.Character or ME.CharacterAdded:Wait()
	Character:WaitForChild("HumanoidRootPart")

	local t = tick()
	while (tick() - t) <= 0.3 do
		Character:PivotTo(data)
		task.wait()
	end
end
]])
					end
				else
					Notify("Incompatible Executor", "Missing queue_on_teleport")
				end
			end

			if #Players:GetPlayers() <= 1 then
				Player:Kick("\nRejoining...")
				task.wait(0.3)
				TeleportService:Teleport(game.PlaceId, Player, data)
			else
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Player, nil, data)
			end
		end,
	},

	["headsit"] = {
		Args = {
			"", -- Player to sit
			nil, -- Optional player target to sit on
		},
		Execute = function(sender: Player, targetName: string, sitTargetName: string?)
			local target = GetPlayer(targetName)
			if target ~= Player or IsMeSender(sender) then
				return
			end

			local sitTarget = (sitTargetName and sitTargetName ~= "" and GetPlayer(sitTargetName)) or sender
			if not sitTarget or sitTarget == Player then
				return
			end

			if States.HeadSit then
				States.HeadSit:Disconnect()
				States.HeadSit = nil
			end

			local myChar = Player.Character
			local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
			local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart") :: BasePart?

			if not myHum or not myRoot then
				return
			end

			myHum.Sit = true

			States.HeadSit = RunService.Heartbeat:Connect(function()
				local hostChar = sitTarget.Character
				local hostRoot = hostChar and hostChar:FindFirstChild("HumanoidRootPart") :: BasePart?
				local currentChar = Player.Character
				local currentHum = currentChar and currentChar:FindFirstChildOfClass("Humanoid")
				local currentRoot = currentChar and currentChar:FindFirstChild("HumanoidRootPart") :: BasePart?

				if sitTarget.Parent and hostRoot and currentRoot and currentHum and currentHum.Sit then
					currentRoot.CFrame = hostRoot.CFrame * CFrame.new(0, 1.6, 0.4)
				else
					if States.HeadSit then
						States.HeadSit:Disconnect()
						States.HeadSit = nil
					end
				end
			end)
		end,
	},

	["fling"] = {
		Args = {
			"", -- Player
		},
		Execute = function(_sender: Player, targetName: string)
			local target = GetPlayer(targetName)
			if target ~= Player or IsMeSender(_sender) then
				return
			end

			local character = Player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local rootPart = character and character:FindFirstChild("HumanoidRootPart")

			if humanoid and rootPart then
				local force = 800
				humanoid:ChangeState(Enum.HumanoidStateType.Ragdoll)

				rootPart.AssemblyLinearVelocity =
					Vector3.new(math.random(-force, force), force, math.random(-force, force))
				rootPart.AssemblyAngularVelocity =
					Vector3.new(math.random(-50, 50), math.random(-50, 50), math.random(-50, 50))
			end
		end,
	},
	["health"] = {
		Args = {
			"", -- Player
			100, -- Health
		},
		Execute = function(_sender: Player, targetName: string, healthValue: number)
			local target = GetPlayer(targetName)
			if target ~= Player or IsMeSender(_sender) then
				return
			end

			local Humanoid = Player.Character:FindFirstChildOfClass("Humanoid")
			if Humanoid then
				Humanoid.Health = healthValue
			end
		end,
	},

	["serverhop"] = {
		Args = {
			"", -- Optional player (empty = all)
			10, -- Target player count (defaults to 10)
		},
		Alias = { "shop" },
		Execute = function(_sender: Player, targetName: string, targetCount: number)
			if targetName and targetName ~= "" then
				local target = GetPlayer(targetName)
				if target ~= Player then
					return
				end
			end

			local servers = {}

			local ok, req = pcall(function()
				-- ?????? why??...
				return (game :: any):HttpGet(
					"https://roblox.com" .. GameID .. "/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true"
				)
			end)

			if not ok or not req then
				return
			end

			local body = HttpService:JSONDecode(req)
			if body and body.data then
				for _, v in ipairs(body.data) do
					if
						type(v) == "table"
						and tonumber(v.playing) == targetCount
						and tonumber(v.maxPlayers)
						and v.playing < v.maxPlayers
						and v.id ~= game.JobId
					then
						table.insert(servers, v.id)
					end
				end
			end

			if #servers > 0 then
				TeleportService:TeleportToPlaceInstance(GameID, servers[math.random(1, #servers)], Player)
			else
				Notify("Teleport Failed", "Didn't find any available servers!", "Okay")
			end
		end,
	},

	["orbit"] = {
		Args = {
			"", -- Player
			2, -- Default speed
			6, -- Default distance
		},
		Execute = function(_sender: Player, targetName: string, speed: number, distance: number)
			local target = GetPlayer(targetName)
			if target ~= Player or IsMeSender(_sender) then
				return
			end

			local character = Player.Character
			local root = character:FindFirstChild("HumanoidRootPart")
			local humanoid = character:FindFirstChildOfClass("Humanoid")

			local centerRoot = _sender.Character and _sender.Character:FindFirstChild("HumanoidRootPart")

			if not root or not humanoid or not centerRoot then
				return
			end

			local rotation = 0

			if _G.OrbitConnection then
				_G.OrbitConnection:Disconnect()
				_G.OrbitConnection = nil
			end

			_G.OrbitConnection = RunService.Heartbeat:Connect(function()
				if not centerRoot.Parent or not root.Parent or humanoid.Health <= 0 then
					_G.OrbitConnection:Disconnect()
					_G.OrbitConnection = nil
					return
				end

				rotation += speed

				local centerPosition = centerRoot.Position
				local orbitPosition = (
					CFrame.new(centerPosition)
					* CFrame.Angles(0, math.rad(rotation), 0)
					* CFrame.new(distance, 0, 0)
				).Position

				root.CFrame =
					CFrame.lookAt(orbitPosition, Vector3.new(centerPosition.X, orbitPosition.Y, centerPosition.Z))
			end)
		end,
	},

	["unorbit"] = {
		Args = {
			"", -- Optional player (empty = all)
		},
		Execute = function(_sender: Player, targetName: string)
			if targetName and targetName ~= "" then
				local target = GetPlayer(targetName)
				if target ~= Player then
					return
				end
			end

			if _G.OrbitConnection then
				_G.OrbitConnection:Disconnect()
				_G.OrbitConnection = nil
			end
		end,
	},

	["anchor"] = {
		Args = {
			"", -- Player
		},
		Alias = { "freeze" },
		Execute = function(_sender: Player, targetName: string)
			local target = GetPlayer(targetName)
			if target ~= Player then
				return
			end

			local character = Player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")

			if root and root:IsA("BasePart") then
				root.Anchored = true
			end
		end,
	},

	["unanchor"] = {
		Args = {
			"", -- Player (empty = all)
		},
		Alias = { "unfreeze" },
		Execute = function(_sender: Player, targetName: string)
			if targetName and targetName ~= "" then
				local target = GetPlayer(targetName)
				if target ~= Player then
					return
				end
			end

			local character = Player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")

			if root and root:IsA("BasePart") then
				root.Anchored = false
			end
		end,
	},

	["tp"] = {
		Args = {
			"", -- Player
			"", -- Optional destination player
		},
		Alias = { "teleport" },
		Execute = function(_sender: Player, targetName: string, destinationName: string?)
			local target = GetPlayer(targetName)
			if target ~= Player or IsMeSender(_sender) then
				return
			end

			local destination = destinationName and GetPlayer(destinationName) or _sender
			if not destination then
				return
			end

			local character = Player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")

			local destinationRoot = destination.Character and destination.Character:FindFirstChild("HumanoidRootPart")

			if root and destinationRoot then
				if humanoid and humanoid.Sit then
					humanoid.Sit = false
					task.wait()
				end

				root.CFrame = destinationRoot.CFrame * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.rad(180), 0)
			end
		end,
	},

	["stoptornado"] = {
		Args = {
			"", -- Optional player (empty = all)
		},
		OnlyInGame = Games.WorkAtPizzaPlace,
		Execute = function(_sender: Player, targetName: string)
			if targetName and targetName ~= "" then
				local target = GetPlayer(targetName)
				if target ~= Player then
					return
				end
			end

			if _G.StopTornado then
				_G.StopTornado()
			end
		end,
	},
}

_G.NULLCommandConnection = TextChatService.MessageReceived:Connect(function(message)
	if not message.TextSource or not table.find(NULLSpecialists, message.TextSource.UserId) then
		return
	end

	if string.sub(message.Text, 1, #Prefix) ~= Prefix then
		return
	end

	local words = string.split(string.sub(message.Text, #Prefix + 1), " ")
	local commandName = string.lower(words[1] or "")

	local command = Commands[commandName]
	if not command then
		for _, cmd in pairs(Commands) do
			if cmd.Alias and table.find(cmd.Alias, commandName) then
				command = cmd
				break
			end
		end
	end

	if not command then
		return
	end

	if command.OnlyInGame then
		local allowed = if typeof(command.OnlyInGame) == "table"
			then table.find(command.OnlyInGame, game.GameId) ~= nil
			else command.OnlyInGame == game.GameId

		if not allowed then
			return
		end
	end

	local args = {}

	if command.Args then
		for index, defaultVal in ipairs(command.Args) do
			local userInput = if index == #command.Args then table.concat(words, " ", index + 1) else words[index + 1]

			if userInput and userInput ~= "" then
				if typeof(defaultVal) == "number" then
					args[index] = tonumber(userInput) or defaultVal
				elseif typeof(defaultVal) == "boolean" then
					local lower = string.lower(userInput)
					if lower == "true" or lower == "1" then
						args[index] = true
					elseif lower == "false" or lower == "0" then
						args[index] = false
					else
						args[index] = defaultVal
					end
				else
					args[index] = userInput
				end
			end
		end
	end

	command.Execute(Players:GetPlayerByUserId(message.TextSource.UserId), table.unpack(args))
end)
