-- The sleeping monsters: who they chase, how fast, and when they get a new dream.
-- This only decides WHERE they are. The player's own computer draws and animates them (see client/Monsters).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)

local Monsters = {}
local all = {}
local random = Random.new()

local function roll()
	return random:NextNumber()
end

local function setState(monster, state)
	monster.state = state
	monster.time = 0
	monster.root:SetAttribute("State", state)
	monster.root:SetAttribute("StateAt", workspace:GetServerTimeNow())
end

local function newDream(monster)
	monster.kind = Rules.rollBubble(roll)
	monster.mutation = Rules.rollMutation(roll)
	monster.root:SetAttribute("Bubble", monster.kind)
	monster.root:SetAttribute("Mutation", monster.mutation)
	monster.prompt.Enabled = true
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart")
end

-- events: canSteal(player), stole(player, kind, mutation), caught(player, direction), isCarrying(player)
function Monsters.start(level, beds, events)
	local info = Config.Levels[level]
	for _, bed in beds:GetChildren() do
		local monster = {
			root = bed.Monster,
			prompt = bed.Monster.Prompt,
			home = bed.Monster.Position,
			at = bed.Monster.Position,
			speed = info.MonsterSpeed,
			events = events,
		}
		setState(monster, "Sleep")
		newDream(monster)
		monster.prompt.Triggered:Connect(function(player)
			if monster.state ~= "Sleep" or monster.kind == "" or not events.canSteal(player) then
				return
			end
			monster.target = player
			monster.speed = info.MonsterSpeed * (if monster.kind == "Nightmare" then Config.NightmareSpeedBoost else 1)
			monster.root:SetAttribute("Target", player.UserId)
			monster.root:SetAttribute("Angry", monster.kind == "Nightmare")
			events.stole(player, monster.kind, monster.mutation)
			monster.kind = ""
			monster.root:SetAttribute("Bubble", "")
			monster.prompt.Enabled = false
			setState(monster, "Wake")
		end)
		table.insert(all, monster)
	end
end

-- Moves toward a spot. Returns how far is left.
local function walk(monster, goal, distance)
	local gap = Vector3.new(goal.X - monster.at.X, 0, goal.Z - monster.at.Z)
	if gap.Magnitude <= distance then
		monster.at = Vector3.new(goal.X, monster.at.Y, goal.Z)
		return 0
	end
	monster.at += gap.Unit * distance
	return gap.Magnitude - distance
end

local function step(monster, dt)
	monster.time += dt
	local state = monster.state
	if state == "Sleep" then
		if monster.kind == "" and monster.time > Config.NewDreamDelay then
			newDream(monster)
		end
	elseif state == "Wake" then
		if monster.time >= Config.HeadStart then
			setState(monster, "Chase")
		end
	elseif state == "Chase" then
		local target = rootOf(monster.target)
		if not target or not monster.events.isCarrying(monster.target) then
			setState(monster, "GiveUp")
			return
		end
		local goal = target.Position
		if goal.Z >= Config.SafeZ then
			setState(monster, "GiveUp")
			return
		end
		local gap = walk(monster, goal, monster.speed * dt)
		if gap < Config.CatchDistance then
			local away = Vector3.new(goal.X - monster.home.X, 0, goal.Z - monster.home.Z)
			monster.events.caught(monster.target, if away.Magnitude > 1 then away.Unit else Vector3.zAxis)
			setState(monster, "Caught")
		end
	elseif state == "GiveUp" then
		if monster.time > 2.2 then
			setState(monster, "Return")
		end
	elseif state == "Caught" then
		if monster.time > 1.6 then
			setState(monster, "Return")
		end
	elseif state == "Return" then
		if walk(monster, monster.home, 34 * dt) == 0 then
			monster.root:SetAttribute("Angry", false)
			setState(monster, "Sleep")
		end
	end
end

function Monsters.step(dt)
	for _, monster in all do
		local before = monster.at
		step(monster, dt)
		if monster.at ~= before then
			monster.root.CFrame = CFrame.new(monster.at)
		end
	end
end

return Monsters
