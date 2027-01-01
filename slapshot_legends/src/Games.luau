-- The two mini games, seen from the server: Target Shoot and Ice Race.
-- The devices show the games; the server keeps the time, checks the result and hands out coins.
local Games = {}
Games.__index = Games

-- hooks: profile(player), notice(player, text), pay(player, coins, text), count(player, quest, n), home(player), name(player)
function Games.new(config, hooks)
	return setmetatable({ cfg = config, hooks = hooks, racers = {}, phase = "Idle", clock = 0, startAt = 0, place = 0, shooters = {} }, Games)
end

local function rootOf(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root
end
function Games:busy(player)
	return self.racers[player] ~= nil or self.shooters[player] ~= nil
end

-- ---------------------------------------------------------------- race
function Games:race(player)
	if self:busy(player) or not rootOf(player) then
		return
	end
	if self.phase == "Race" then
		self.hooks.notice(player, "A race is going on. Try again in a moment!")
		return
	end
	local n = 0
	for _ in self.racers do
		n += 1
	end
	if n >= 8 then
		self.hooks.notice(player, "The race is full. Try the next one!")
		return
	end
	if self.phase == "Idle" then
		self.phase, self.startAt = "Wait", self.clock + self.cfg.RACE_WAIT
	end
	local field, a, b = self.cfg.FIELD, self.cfg.TRACK[1], self.cfg.TRACK[2]
	local lane, back = n % 4, n // 4
	self.racers[player] = { next = 2, lap = 1, lane = n }
	local at = Vector3.new(field[1] + a[1] + 4 - back * 6, 4, field[2] + a[2] - 7.5 + lane * 5)
	player.Character:PivotTo(CFrame.lookAt(at, at + Vector3.new(b[1] - a[1], 0, b[2] - a[2])))
	player:SetAttribute("RaceLap", 1)
	player:SetAttribute("RaceNext", 2)
	player:SetAttribute("RaceAt", workspace:GetServerTimeNow() + self.startAt - self.clock)
	player:SetAttribute("Game", "Race")
end

-- back to the town
function Games:quit(player, stay)
	local was = self:busy(player)
	self.racers[player], self.shooters[player] = nil, nil
	if was then
		player:SetAttribute("Game", nil)
		if not stay then
			self.hooks.home(player)
		end
	end
	if next(self.racers) == nil then
		self.phase = "Idle"
	end
end

function Games:finish(player, r)
	local seconds = self.clock - self.startAt
	self.place += 1
	r.done = self.clock
	local d = self.hooks.profile(player)
	if not d then
		return
	end
	local shown = math.floor(seconds * 100) / 100
	local record = not d.bestRace or shown < d.bestRace
	if record then
		d.bestRace = shown
	end
	local first = self.place == 1 and self.count > 1
	player:SetAttribute("RaceTime", shown)
	self.hooks.count(player, "race", 1)
	self.hooks.pay(player, 8 + (if first then 10 else 0) + (if record then 5 else 0),
		(if self.count > 1 then `Place {self.place}! ` else "") .. string.format("%.2f seconds", shown) .. (if record then "  NEW RECORD!" else ""))
end

function Games:step(dt)
	self.clock += dt
	if self.phase == "Idle" then
		return
	end
	if self.phase == "Wait" then
		if self.clock < self.startAt then
			return
		end
		self.phase, self.place, self.count = "Race", 0, 0
		for _ in self.racers do
			self.count += 1
		end
	end
	local field, track = self.cfg.FIELD, self.cfg.TRACK
	local late = self.clock - self.startAt > self.cfg.RACE_LIMIT
	for player, r in table.clone(self.racers) do
		local root = rootOf(player)
		if r.done then
			if self.clock - r.done > 3.5 then
				self:quit(player)
			end
		elseif not root or late then
			self:quit(player)
			if late then
				self.hooks.notice(player, "Time is up!")
			end
		else
			local p = track[r.next]
			local dx, dz = root.Position.X - field[1] - p[1], root.Position.Z - field[2] - p[2]
			if dx * dx + dz * dz < 22 * 22 then
				if r.next == 1 then -- over the line
					r.lap += 1
					if r.lap > self.cfg.RACE_LAPS then
						-- nobody skates this fast: somebody is cheating
						if self.clock - r.lapAt < 5 or self.clock - self.startAt < 9 then
							self:quit(player)
						else
							self:finish(player, r)
						end
						continue
					end
					player:SetAttribute("RaceLap", r.lap)
				end
				if r.next == 1 or not r.lapAt then
					r.lapAt = self.clock
				end
				r.next = r.next % #track + 1
				player:SetAttribute("RaceNext", r.next)
			end
		end
	end
end

-- ---------------------------------------------------------------- target shoot
function Games:targetStart(player)
	if not self:busy(player) then
		self.shooters[player] = self.clock
		player:SetAttribute("Game", "Target")
	end
end
function Games:targetEnd(player, points, hits)
	local began = self.shooters[player]
	if not began then
		return
	end
	self:quit(player, true)
	local d = self.hooks.profile(player)
	if self.clock - began < self.cfg.TARGET_SECONDS - 1 or not d or type(points) ~= "number" or type(hits) ~= "number" or points ~= points or hits ~= hits then
		return -- stopped early: no coins
	end
	hits = math.clamp(math.floor(hits), 0, self.cfg.TARGET_SECONDS * 2)
	points = math.clamp(math.floor(points), 0, hits * 3)
	local record = points > d.bestTarget
	if record then
		d.bestTarget = points
	end
	self.hooks.count(player, "target", hits)
	self.hooks.pay(player, math.min(points // 3, 20), `{points} points` .. (if record then "  NEW RECORD!" else ""))
end

return Games
