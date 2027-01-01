-- The commentator's brain: follows the play and decides what to say. Uses only plain data, so it can be tested.
-- Change or add lines below. {a} {b} {c} are player names.
local Commentator = {}
Commentator.__index = Commentator

local LINES = {
	Start = { "Welcome to Slapshot Legends! Red against blue. Here we go!", "The crowd is ready, the ice is ready. Let's play hockey!" },
	StartTeam = { "Welcome to Slapshot Legends! Tonight: {a} against {b}. Here we go!", "The ice is ready! {a}, {b}, let's play hockey!" },
	Mvp = { " Player of the match: {a}! Take a bow!", " And your player of the match is {a}! What a star!" },
	Carry = { "Here comes {a} with the puck...", "{a} has the puck, and {a} is flying!", "Watch out, {a} is on the move!" },
	Steal = { "{a} steals it from {b}!", "Oh, {b} loses it! {a} takes over!" },
	Pass = { "{a} passes to {b}!", "Lovely pass! {a} finds {b}!" },
	Save = { "What a save by {a}!", "{a} says no! Big save!" },
	SaveFrom = { "{b} shoots... and {a} saves it! Unbelievable!", "{a} stops {b}! How did that stay out?" },
	Hit = { "Boom! {a} flattens {b}!", "Ouch! {b} gets crushed by {a}!", "Oh! {b} will feel that one tomorrow!" },
	Fooled = { "{a} flicks it right past {b}! Oh, that is nasty!", "{b} falls for it! Beautiful move by {a}!" },
	SavePass = { "{a} passes to {b}... {b} SHOOTS! Ohhh, and {c} saves it!", "Nice pass from {a}... {b} SHOOTS! No! Stopped by {c}!" },
	Miss = { "{b} SHOOTS! Ahhh, {b} misses!", "{b} SHOOTS! Ohhh, just wide!", "{b} goes for it... Ahhh! Past the net!" },
	MissPass = { "A nice pass from {a}... and {b} SHOOTS! Ahhh, {b} misses!", "{a} finds {b}... {b} SHOOTS! Ohhh, so close!" },
	PostShot = { "{b} SHOOTS! Ahhh, off the post!", "{b} SHOOTS! Ohhh no! It hits the post!" },
	MissOver = { "{b} lifts it... Ohhh, over the bar!", "{b} SHOOTS! Ahhh, way too high!" },
	BarShot = { "{b} SHOOTS! Off the crossbar! Ohhh!", "{b}... hits the bar! So close!" },
	Post = { "Off the post! So close!", "Ohhh! It hits the post!" },
	Power = { "{a} uses {c}! Here we go!", "Watch this! {a} has {c}!" },
	-- goals are put together from three pieces
	BuildUp = { "Here comes {a} with the puck... ", "{a} looks up... ", "Look at {a}! " },
	GoalPass = { "{a} passes to {b}, and {b} SCOOOORES!", "{a} finds {b}... {b} shoots... SCOOOORES!" },
	GoalSolo = { "{b} shoots... and {b} SCOOOORES!", "{b} goes alone... {b} SCOOOORES!" },
	GoalOneTimer = { "{a} passes to {b}, first touch, SCOOOORES!", "{a} to {b}... BOOM! {b} SCOOOORES!" },
	GoalLift = { "{b} lifts it... over the goalie... SCOOOORES!", "{b} chips the puck, up and in! {b} SCOOOORES!" },
	GoalPassLift = { "{a} finds {b}... {b} lifts it... SCOOOORES!", "{a} passes to {b}, {b} chips the goalie! SCOOOORES!" },
	GoalCannon = { "{b} fires the cannon... SCOOOORES!" },
	OwnGoal = { "Oh no! {b} puts it in the wrong net! It's an own goal!" },
	Left = { " Right in the left corner!", " Into the left side of the net!" },
	Right = { " Just inside the right post!", " Into the right side of the net!" },
	Middle = { " Straight down the middle!", " Right past the goalie!" },
	Again = { " What a goal! Let's see that again!", " Oh my goodness! Watch this one again!", " I can't believe it! Show me that one more time!" },
	Overtime = { "It's all tied up! Overtime! The next goal wins!" },
	Win = { "It's all over! {a} take the win, {c}! What a game!" },
	Tie = { "It's all over, and nobody wins! {c}. What a battle!" },
}
-- how often a small thing is worth talking about
local CHANCE = { Carry = 0.25, Steal = 0.3, Pass = 0.35, Hit = 0.5, Fooled = 1, Power = 0.35,
	Save = 1, SaveFrom = 1, SavePass = 1, Miss = 1, MissPass = 1, Post = 1, PostShot = 1, BarShot = 1, MissOver = 1 }

-- say(text, big) is called with every finished line; big = shout it
function Commentator.new(config, random, say)
	return setmetatable({ cfg = config, random = random, say = say, tokens = 2, filled = 0, last = {}, time = 0, teams = {} }, Commentator)
end

-- Roblox allows 1 + 6 x players voice requests per minute, and every player's device makes its own request.
-- Two lines in the bank and one new line every 12 seconds stays inside that.
function Commentator:pay(keep)
	local gained = (self.time - self.filled) / self.cfg.VOICE_EVERY
	self.tokens, self.filled = math.min(2, self.tokens + gained), self.time
	if self.tokens < 1 + keep then
		return false
	end
	self.tokens -= 1
	return true
end

function Commentator:pick(kind, a, b, c)
	local list = LINES[kind]
	local i = math.min(#list, math.floor(self.random() * #list) + 1)
	if i == self.last[kind] then -- not the same line twice in a row
		i = i % #list + 1
	end
	self.last[kind] = i
	local names = { a = a or "", b = b or "", c = c or "" }
	return (list[i]:gsub("{(%a)}", names))
end

-- a and b are players. Plays with only bots are talked about less.
function Commentator:small(kind, a, b, c)
	local bots = (a or b) and not (a and not a.bot) and not (b and not b.bot)
	a, b = a and a.name, b and b.name
	c = if type(c) == "table" then c.name else c
	if self.random() < CHANCE[kind] * (if bots then 0.15 else 1) and self:pay(1) then -- always keep one line for a goal
		self.say(self:pick(kind, a, b, c), false)
	end
end

function Commentator:big(text)
	if self:pay(0) then
		self.say(text, true)
	end
end

function Commentator:faceoff()
	self.pass, self.holder, self.shot, self.told, self.lastShooter, self.saveHelper = nil, nil, nil, nil, nil, nil
end

-- who passed to the shooter just now, if anybody
function Commentator:helper(e)
	local pass = self.pass
	return if pass and pass.by ~= e and pass.by.team == e.team and self.time - pass.time < 10 then pass.by else nil
end

-- the same events as the effects get
function Commentator:event(name, d)
	local e = d.ent
	if name == "Take" then
		local pass, before = self.pass, self.holder
		self.holder, self.told = e, false
		if e.goalie then
			self.pass = nil
		elseif pass and pass.by.team == e.team then
			if pass.by ~= e and not pass.to then
				pass.to = e
				self:small("Pass", pass.by, e)
			elseif pass.to ~= e then
				self.pass = nil
			end
		else
			self.pass = nil
			if before and before.team ~= e.team and not before.goalie and not self.shot then
				self:small("Steal", e, before)
			end
		end
		self.shot = nil
	elseif name == "Pass" then
		self.pass = if e.goalie then nil else { by = e, time = self.time }
	elseif name == "Shot" or name == "OneTimer" then
		self.shot = { by = e, oneTimer = name == "OneTimer", cannon = d.cannon, lift = d.lift }
	elseif name == "Save" then
		-- a save is announced after the goalie took the puck, so remember who shot
		if self.lastShooter and self.lastShooter.team ~= e.team then
			if self.saveHelper then
				self:small("SavePass", self.saveHelper, self.lastShooter, e)
			else
				self:small("SaveFrom", e, self.lastShooter)
			end
		else
			self:small("Save", e)
		end
	elseif name == "Hit" and d.by then
		self:small("Hit", d.by, e)
	elseif name == "Fooled" then
		self:small("Fooled", e, d.foe)
	elseif name == "Post" then
		if d.ent then
			self:small(if d.bar then "BarShot" else "PostShot", nil, d.ent)
		else
			self:small("Post")
		end
	elseif name == "Miss" then
		local helper = self:helper(e)
		self:small(if d.over then "MissOver" elseif helper then "MissPass" else "Miss", helper, e)
	elseif name == "Power" then
		self:small("Power", e, nil, self.cfg.STYLES[d.style].name)
	end
	if name == "Shot" or name == "OneTimer" then
		self.lastShooter, self.saveHelper = e, self:helper(e)
	elseif name == "Take" and not e.goalie then
		self.lastShooter = nil
	end
end

function Commentator:step(sim)
	self.time = sim.time
	local e = sim.puck.carrier
	if e and not e.goalie and not self.told and not sim.frozen and sim.time - e.heldAt > 1.2 then
		self.told = true
		self:small("Carry", e)
	end
end

-- team = who got the goal, e = who touched the puck last, z = where it crossed the line
function Commentator:goal(team, e, z, red, blue)
	local text
	if not e or e.team ~= team then
		text = self:pick("OwnGoal", nil, e and e.name or "Somebody")
	else
		local shot, helper = self.shot, self:helper(e)
		if helper then
			text = self:pick("BuildUp", helper.name)
				.. self:pick(if shot and shot.oneTimer then "GoalOneTimer" elseif shot and shot.lift then "GoalPassLift" else "GoalPass", helper.name, e.name)
		else
			text = self:pick(if shot and shot.cannon then "GoalCannon" elseif shot and shot.lift then "GoalLift" else "GoalSolo", nil, e.name)
		end
		local side = z * (if team == 1 then 1 else -1) -- as the shooter sees it
		text ..= self:pick(if side > 2 then "Right" elseif side < -2 then "Left" else "Middle")
	end
	if red == blue then
		text ..= ` It's {red} to {blue}!`
	else
		text ..= ` {math.max(red, blue)} to {math.min(red, blue)} for {if red > blue then self.teams[1] or "red" else self.teams[2] or "blue"}!`
	end
	if e and e.team == team and self.random() < 0.6 then
		text ..= self:pick("Again") -- the replay starts now
	end
	self:big(text)
end

function Commentator:start()
	if self.teams[1] or self.teams[2] then
		self:big(self:pick("StartTeam", self.teams[1] or "Red", self.teams[2] or "Blue"))
	else
		self:big(self:pick("Start"))
	end
end
function Commentator:overtime()
	self:big(self:pick("Overtime"))
end
-- best = the name of the player of the match, or nil
function Commentator:over(red, blue, best)
	local score = `{math.max(red, blue)} to {math.min(red, blue)}`
	local text = if red == blue then self:pick("Tie", nil, nil, score) else self:pick("Win", if red > blue then self.teams[1] or "Red" else self.teams[2] or "Blue", nil, score)
	self:big(text .. (if best then self:pick("Mvp", best) else ""))
end

return Commentator
