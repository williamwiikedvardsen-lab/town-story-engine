-- The clock of the park. Everybody is in the same night: it starts at midnight and ends at six.
-- Players' computers read the time from workspace's attributes, so nothing has to be sent every second:
--   Night = when midnight was, Waves = when the wave machine started, Dawn = when the sun came up.

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)

local Night = {}
Night.__index = Night

-- calls: midnight(), hour(number), waves(on), dawn()
function Night.new(calls)
	return setmetatable({ calls = calls, running = false, hour = 0, waves = false }, Night)
end

function Night:start()
	self.running, self.over, self.hour, self.waves = true, false, 0, false
	self.midnight = workspace:GetServerTimeNow()
	workspace:SetAttribute("Night", self.midnight)
	workspace:SetAttribute("Waves", nil)
	workspace:SetAttribute("Dawn", nil)
	self.calls.midnight()
end

function Night:stop()
	self.running = false
	workspace:SetAttribute("Night", nil)
end

-- What time is it? 1.5 means half past one.
function Night:time()
	return if self.running then math.min(6, (workspace:GetServerTimeNow() - self.midnight) / Config.Night.HourSeconds) else 0
end

function Night:setWaves(on)
	if on ~= self.waves then
		self.waves = on
		workspace:SetAttribute("Waves", if on then workspace:GetServerTimeNow() else nil)
		self.calls.waves(on)
	end
end

function Night:update()
	if not self.running or self.over then
		return
	end
	local time = self:time()
	while self.hour < math.floor(time) do
		self.hour += 1
		if self.hour >= 6 then
			self.over = true
			self:setWaves(false)
			workspace:SetAttribute("Dawn", workspace:GetServerTimeNow())
			self.calls.dawn()
			return
		end
		self.calls.hour(self.hour)
	end
	local seconds = (time % 1 - Config.Waves.At) * Config.Night.HourSeconds
	self:setWaves(self.hour >= 1 and seconds >= 0 and seconds < Config.Waves.Seconds)
end

return Night
