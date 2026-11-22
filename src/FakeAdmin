local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")

if _G.NULLCommandConnection then
	_G.NULLCommandConnection:Disconnect()
	_G.NULLCommandConnection = nil
end

local Player = Players.LocalPlayer
local NULLSpecialists = { 4502140235 }
local Prefix = "."

local Commands = {
	["kick"] = {
		Args = {
			"A Higher rank of NULL has commanded to kick you.",
		},
		Execute = function(message: string)
			Player:Kick(message)
		end,
	},
	["fling"] = {
		Args = nil,
		Execute = function()
			local character = Player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local rootPart = character and character:FindFirstChild("HumanoidRootPart")

			if humanoid and rootPart then
				local force = 800
				humanoid.Sit = true

				rootPart.AssemblyLinearVelocity =
					Vector3.new(math.random(-force, force), force, math.random(-force, force))
				rootPart.AssemblyAngularVelocity =
					Vector3.new(math.random(-50, 50), math.random(-50, 50), math.random(-50, 50))
			end
		end,
	},
}

local function findPlayer(query: string): Player?
	if query == "" then
		return nil
	end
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

_G.NULLCommandConnection = TextChatService.MessageReceived:Connect(function(message)
	if not message.TextSource or not table.find(NULLSpecialists, message.TextSource.UserId) then
		return
	end

	if string.sub(message.Text, 1, #Prefix) ~= Prefix then
		return
	end

	local cleanText = string.sub(message.Text, #Prefix + 1)
	local words = string.split(cleanText, " ")
	local commandName = string.lower(words[1] or "")

	local command = Commands[commandName]
	if not command then
		return
	end

	local secondWord = string.lower(words[2] or "")
	local matchedPlayer = findPlayer(secondWord)

	local targetPlayer = matchedPlayer or Player
	if targetPlayer ~= Player then
		return
	end

	local argOffset = if matchedPlayer then 2 else 1
	local resolvedArgs = {}

	if command.Args then
		for index, defaultVal in ipairs(command.Args) do
			local userInput = if index == #command.Args
				then table.concat(words, " ", argOffset + index)
				else words[argOffset + index]

			resolvedArgs[index] = if userInput and userInput ~= "" then userInput else defaultVal
		end
	end

	command.Execute(table.unpack(resolvedArgs))
end)
