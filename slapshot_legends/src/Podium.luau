-- The player of the match: a podium in the middle of the ice, flying hats and a camera that circles around.
local Look = require(script.Parent.Look)
local Rig = require(script.Parent.Rig)
local Podium = {}

-- ctx: ball, sound, skaters (slot -> skater), colors (confetti)
function Podium.new(ctx)
	local self = { slot = 0, time = 0, height = Look.PODIUM }
	local model, hats, thrown, popped = nil, {}, 0, 0

	local function throw(from)
		if #hats >= 34 then
			return
		end
		local turn, far = math.random() * 2 * math.pi, 7 + math.random() * 7
		table.insert(hats, {
			parts = Look.hat(model), from = from, to = Vector3.new(math.cos(turn) * far, 0.15, math.sin(turn) * far), t = 0, long = 1.1 + math.random() * 0.5,
			high = 5 + math.random() * 5, spin = (math.random() - 0.5) * 14, turn = math.random() * 6,
		})
	end

	function self.start(slot)
		self.stop()
		self.slot, self.time, thrown, popped = slot, 0, 0, 0
		model = Instance.new("Model")
		model.Name = "PodiumScene"
		Look.podium(model)
		model.Parent = workspace
		ctx.sound("unsheath.wav", 0.5, 0.8)
	end
	function self.stop()
		if model then
			model:Destroy()
			model = nil
		end
		hats, self.slot = {}, 0
	end
	-- moves the hats; adds blocks and places to the two lists. Returns where the camera should be
	function self.step(dt, parts, frames)
		self.time += dt
		local t = self.time
		-- the others throw their hats, one after the other, and some come from the crowd
		if t > 1 + thrown * 0.17 and t < 6 then
			thrown += 1
			local list = {}
			for slot, s in ctx.skaters do
				if slot ~= self.slot and not s.goalie then
					table.insert(list, s)
				end
			end
			local s = #list > 0 and thrown % 3 ~= 0 and list[thrown % #list + 1]
			if s then
				Rig.play(s.state, "Lift")
				throw(Vector3.new(s.at.x, 7, s.at.z))
			else
				throw(Vector3.new(math.random(-28, 28), 16, -36))
			end
		end
		if t > 0.3 + popped * 0.16 and t < 5 then -- confetti
			popped += 1
			ctx.ball(Vector3.new(math.random(-90, 90) / 10, math.random(60, 150) / 10, math.random(-60, 30) / 10), ctx.colors[popped % #ctx.colors + 1], 0.55, 0.2, 1)
		end
		for _, h in hats do
			h.t = math.min(h.t + dt / h.long, 1)
			local k = h.t
			local at = h.from:Lerp(h.to, k) + Vector3.yAxis * (4 * h.high * k * (1 - k))
			local cf = CFrame.new(at) * CFrame.Angles(0, h.turn + h.spin * k, 0) * CFrame.Angles((1 - k) * 2.2, 0, 0)
			for _, q in h.parts do
				table.insert(parts, q.p)
				table.insert(frames, cf * q.cf)
			end
		end
		local k = 1 - math.exp(-1.3 * t)
		local turn, far = -0.5 + 0.12 * t, 36 - 13 * k
		return CFrame.lookAt(Vector3.new(math.sin(turn) * far, 15 - 7 * k, math.cos(turn) * far), Vector3.new(0, 5.2, 0))
	end
	return self
end

return Podium
