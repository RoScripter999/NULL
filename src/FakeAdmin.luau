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
	WorkAtPizzaPlace = 192800,
}

local NULLSpecialists = { 4502140235 }
local Prefix = "."

local GameID = game.GameId

local function GetPlayer(query: string): Player?
	if not query or query == "" then
		return nil
	end
	query = string.lower(query)
	local len = #query

	for _, plr in ipairs(Players:GetPlayers()) do
		if string.lower(plr.Name) == query or string.lower(plr.DisplayName) == query then
			return plr
		end
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if
			string.sub(string.lower(plr.Name), 1, len) == query
			or string.sub(string.lower(plr.DisplayName), 1, len) == query
		then
			return plr
		end
	end

	return nil
end

local function IsMeSender(sender: Player): boolean
	return sender == Player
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
				if GameID == Games.WorkAtPizzaPlace then
					Workspace.MessageService.Dialog.Dialog:Fire(
						"Teleport Failed",
						"Didn't find any available servers!",
						"Okay"
					)
				end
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
		},
		Alias = { "teleport" },
		Execute = function(_sender: Player, targetName: string)
			local target = GetPlayer(targetName)
			if target ~= Player or IsMeSender(_sender) then
				return
			end

			local character = Player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")

			local senderRoot = _sender.Character and _sender.Character:FindFirstChild("HumanoidRootPart")

			if root and senderRoot then
				if humanoid and humanoid.Sit then
					humanoid.Sit = false
					task.wait()
				end

				root.CFrame = senderRoot.CFrame * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.rad(180), 0)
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
				else
					args[index] = userInput
				end
			else
				args[index] = defaultVal
			end
		end
	end

	command.Execute(Players:GetPlayerByUserId(message.TextSource.UserId), table.unpack(args))
end)
