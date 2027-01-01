-- Teams you make with your friends ("crews" in the code, because red and blue are also called teams).
-- Only the server uses this. It gets everything it needs from outside, so it can be tested without Roblox.
local Logos = require(script.Parent.Logos)
local Crews = {}
Crews.__index = Crews

-- hooks: profile(player) -> saved data, check(player, text) -> name or nil and the problem,
--        read(id) -> ok, record; update(id, change) -> ok, record; id(player) -> number; username(player);
--        nameOf(player); playing(player); changed(player); invite(to, crew, from, id); clock(); newId(player)
function Crews.new(config, hooks)
	return setmetatable({ cfg = config, h = hooks, list = {}, busy = {}, invites = {}, sent = {} }, Crews)
end

local function spot(crew, userId)
	for i, m in crew.members do
		if m.id == userId then
			return i
		end
	end
	return nil
end
local function clean(config, r) -- a record from the save, or nil if it is broken or empty
	if type(r) ~= "table" or type(r.name) ~= "string" or type(r.members) ~= "table" or #r.members == 0 then
		return nil
	end
	local function number(n, most)
		return if type(n) == "number" and n >= 1 and n <= most and n % 1 == 0 then n else 1
	end
	r.logo, r.a, r.b = number(r.logo, #Logos.LIST), number(r.a, #Logos.COLORS), number(r.b, #Logos.COLORS)
	r.wins = tonumber(r.wins) or 0
	return r
end

-- the team of a player, or nil
function Crews:of(player)
	local d = self.h.profile(player)
	local crew = d and d.crew and self.list[d.crew]
	return if crew and spot(crew, self.h.id(player)) then crew else nil
end
-- what the player's own screen gets to know
function Crews:public(player)
	local crew = self:of(player)
	if not crew then
		return nil
	end
	local members = {}
	for i, m in crew.members do
		members[i] = { id = m.id, name = m.name }
	end
	return { id = crew.id, name = crew.name, logo = crew.logo, a = crew.a, b = crew.b, wins = crew.wins, members = members, captain = crew.members[1].id == self.h.id(player) }
end

-- change(record) -> new record, or nil and a problem. The save may call it more than once.
function Crews:update(id, change)
	local problem
	local ok, record = self.h.update(id, function(old)
		local new
		problem = nil
		new, problem = change(clean(self.cfg, old))
		return new
	end)
	if problem then
		return problem
	elseif not ok then
		return "Could not save. Try again soon!"
	end
	if record then
		local known = self.list[id]
		record = clean(self.cfg, record)
		if record then
			record.id = id
			if known and known.saved == record.name then -- a name that was already checked
				record.name, record.saved = known.name, known.saved
			else
				record.saved = record.name
			end
		end
		self.list[id] = record
	end
	return nil
end

-- reads the team of somebody who just joined the game, or again when a friend on another server changed it
function Crews:load(player)
	local d = self.h.profile(player)
	local id = d and d.crew
	if not id then
		return
	end
	local ok, r = self.h.read(id)
	if not ok then
		return -- keep what we know, and try again next time
	end
	r = clean(self.cfg, r)
	if not r or not spot(r, self.h.id(player)) then
		if d.crew == id then
			d.crew = nil
		end
		self.h.changed(player)
		return
	end
	r.id, r.saved = id, r.name
	local known = self.list[id]
	if known and known.saved == r.saved then
		r.name = known.name
	else -- the rules for names can change, so an old name is checked again
		r.name = self.h.check(player, r.name) or "Team"
	end
	self.list[id] = r
	self.h.changed(player)
end

local function looks(a) -- logo and colors from a player's device: never trust them
	local function good(n, most)
		return type(n) == "number" and n >= 1 and n <= most and n % 1 == 0
	end
	return type(a) == "table" and good(a.logo, #Logos.LIST) and good(a.a, #Logos.COLORS) and good(a.b, #Logos.COLORS) and a.a ~= a.b
end

local ACTIONS = {}
function ACTIONS:Create(player, d, a)
	if d.crew then
		return if self:of(player) then "You already have a team" else "Your team is loading. Try again soon!"
	elseif not looks(a) then
		return "Pick two different colors"
	end
	local name, problem = self.h.check(player, a.name)
	if not name then
		return problem
	end
	local id, me = self.h.newId(player), { id = self.h.id(player), name = self.h.username(player) }
	problem = self:update(id, function()
		return { name = name, logo = a.logo, a = a.a, b = a.b, wins = 0, members = { me } }
	end)
	if not problem then
		d.crew = id
	end
	return problem
end
function ACTIONS:Edit(player, d, a)
	local crew = self:of(player)
	if not crew or crew.members[1].id ~= self.h.id(player) then
		return "Only the captain can do that"
	elseif not looks(a) then
		return "Pick two different colors"
	end
	local name, problem = crew.name, nil
	if a.name ~= crew.name then
		name, problem = self.h.check(player, a.name)
		if not name then
			return problem
		end
	end
	local me = self.h.id(player)
	return self:update(d.crew, function(r)
		if not r or r.members[1].id ~= me then
			return nil, "Only the captain can do that"
		end
		r.name, r.logo, r.a, r.b = name, a.logo, a.a, a.b
		return r
	end)
end
function ACTIONS:Invite(player, d, a, others)
	local crew, me = self:of(player), self.h.id(player)
	if not crew or crew.members[1].id ~= me then
		return "Only the captain can do that"
	elseif #crew.members >= self.cfg.TEAM_MEMBERS then
		return "Your team is full"
	end
	for _, p in others do
		local other = self.h.profile(p)
		if self.h.id(p) == a and p ~= player and other then
			local key = `{me}>{a}`
			if other.crew then
				return "They already have a team"
			elseif self.h.playing(p) then
				return "They are in a match. Ask again after it!"
			elseif self.h.clock() - (self.sent[key] or -99) < 20 then
				return "You asked them just now. Wait a little!"
			end
			self.sent[key] = self.h.clock()
			self.invites[p] = self.invites[p] or {}
			self.invites[p][d.crew] = self.h.clock()
			self.h.invite(p, crew, self.h.nameOf(player), d.crew)
			return nil
		end
	end
	return "They left the game"
end
function ACTIONS:Join(player, d, id)
	local list = self.invites[player]
	if d.crew then
		return "You already have a team"
	elseif type(id) ~= "string" or not list or self.h.clock() - (list[id] or -999) > 90 then
		return "That invite is too old"
	end
	list[id] = nil
	local me = { id = self.h.id(player), name = self.h.username(player) }
	local problem = self:update(id, function(r)
		if not r then
			return nil, "That team is gone"
		elseif spot(r, me.id) then
			return r
		elseif #r.members >= self.cfg.TEAM_MEMBERS then
			return nil, "That team is full"
		end
		table.insert(r.members, me)
		return r
	end)
	if not problem then
		d.crew = id
	end
	return problem
end
function ACTIONS:Leave(player, d)
	local id, me = d.crew, self.h.id(player)
	if not id then
		return nil
	end
	local problem = self:update(id, function(r)
		local i = r and spot(r, me)
		if i then
			table.remove(r.members, i) -- the next one in the list becomes captain
		end
		return r
	end)
	if not problem then
		d.crew = nil
	end
	return problem
end
function ACTIONS:Kick(player, d, who, others)
	local me = self.h.id(player)
	if not self:of(player) or who == me then
		return "Only the captain can do that"
	end
	local problem = self:update(d.crew, function(r)
		local i = r and spot(r, who)
		if not i or r.members[1].id ~= me then
			return nil, "Only the captain can do that"
		end
		table.remove(r.members, i)
		return r
	end)
	if not problem then
		for _, p in others do
			local other = self.h.profile(p)
			if self.h.id(p) == who and other and other.crew == d.crew then
				other.crew = nil
				self.h.changed(p)
			end
		end
	end
	return problem
end

-- everything a player can do with a team. others = all players in this server. Returns what went wrong, or nil
function Crews:act(player, what, a, others)
	local d, f = self.h.profile(player), ACTIONS[what]
	if not d or type(what) ~= "string" or not f then
		return "Try again"
	elseif self.busy[player] then
		return "One moment..."
	end
	self.busy[player] = true
	local id = d.crew
	local ok, problem = pcall(f, self, player, d, a, others)
	self.busy[player] = nil
	if not ok then
		warn("Team", what, problem)
		problem = "Something went wrong. Try again!"
	end
	for _, p in others do -- friends see the change at once
		local other = self.h.profile(p)
		if p == player or (other and other.crew and (other.crew == id or other.crew == d.crew)) then
			self.h.changed(p)
		end
	end
	return problem
end

-- red or blue plays as the team most of its players are in. ids = one team id (or false) for every player
function Crews:side(ids, now)
	local count, best = {}, nil
	for _, id in ids do
		if id and self.list[id] then
			count[id] = (count[id] or 0) + 1
		end
	end
	for id, n in count do
		if not best or n > count[best] or (n == count[best] and (id == now or (best ~= now and id < best))) then
			best = id
		end
	end
	return best and self.list[best], best
end
function Crews:won(id)
	return self:update(id, function(r)
		if r then
			r.wins += 1
		end
		return r
	end)
end
function Crews:forget(player)
	self.busy[player], self.invites[player] = nil, nil
end

return Crews
