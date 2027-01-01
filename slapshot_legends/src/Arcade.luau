-- The two mini games in the town, as you see them: Target Shoot and Ice Race.
local Shared = script.Parent
local Config = require(Shared.Config)
local HUD = require(Shared.HUD)
local K = HUD.kit
local Arcade = {}

local WALL = Config.FIELD[2] - 22.6 -- where the shooting wall is (z)
local MID = Config.FIELD[1] + 300 -- (x)
local SPOT = Vector3.new(MID, 0.6, WALL + 40)

-- ctx: player, remotes, camera, sound, ball(at, color, from, to, seconds), controls() -> the movement controls or nil, mouse() -> x, y
function Arcade.new(ui, ctx)
	local self = { mode = nil }
	local player = ctx.player

	local top = ui.group("ArcadeTop", 0.5, 0, 0, 24, 900, 170)
	local plate = K.outline(K.round(K.box(top, 150, 0, 600, 120, HUD.INK), 24), HUD.GOLD, 6)
	local left = K.text(plate, "", 24, 0, 260, 118, 62, HUD.CREAM, nil, "Left")
	local right = K.text(plate, "", 316, 0, 260, 118, 62, HUD.GOLD, nil, "Right")
	local tip = K.inkText(K.text(top, "", 0, 126, 900, 44, 32, HUD.CREAM, HUD.BODY), 4)
	local middle = ui.group("ArcadeBig", 0.5, 0.36, 0, 0, 1000, 170)
	local big = K.inkText(K.text(middle, "", 0, 0, 1000, 160, 140, HUD.GOLD), 9)
	local low = ui.group("ArcadeStop", 0, 1, 30, -34, 200, 62)
	local stop = ui.push(K.chunky(low, "ArcadeLeave", "STOP", 0, 8, 160, 54, HUD.CREAM, HUD.INK, 32))
	local function show(on)
		top.Visible, middle.Visible, low.Visible = on, on, on
	end
	show(false)

	-- ------------------------------------------------ target shoot
	local points, hits, combo, ends, readyAt = 0, 0, 0, 0, 0
	local targets, pucks, nextTarget = {}, {}, 0
	local function newPart(name, size, color, material, shape)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material = name, size, color, material or Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		if shape then
			p.Shape = shape
		end
		p.Parent = workspace
		return p
	end
	local FACE = CFrame.Angles(0, math.pi / 2, 0)
	local function addTarget(now)
		local gold = math.random() < 0.18
		local size = if gold then 4.2 else 6.4
		local t = { x = math.random(-24, 24), y = math.random(5, 24), size = size, gold = gold, born = now, stay = if gold then 2.2 else 2.8, move = if math.random() < 0.5 then math.random(-9, 9) else 0, parts = {} }
		for i = 0, 3 do
			local color = if i % 2 == 0 then (if gold then HUD.GOLD else HUD.RED) else HUD.CREAM
			t.parts[i + 1] = newPart("Target", Vector3.new(0.3 + i * 0.1, size * (1 - i * 0.25), size * (1 - i * 0.25)), color, if gold then Enum.Material.Neon else nil, Enum.PartType.Cylinder)
		end
		table.insert(targets, t)
	end
	local function removeTarget(i)
		for _, p in targets[i].parts do
			p:Destroy()
		end
		table.remove(targets, i)
	end
	local function clear()
		for i = #targets, 1, -1 do
			removeTarget(i)
		end
		for _, p in pucks do
			p.part:Destroy()
		end
		table.clear(pucks)
	end
	local function placeOf(t, now)
		return math.clamp(t.x + t.move * (now - t.born), -27, 27), t.y
	end
	function self.shoot()
		local now = os.clock()
		if self.mode ~= "Target" or now < readyAt or now > ends then
			return
		end
		readyAt = now + 0.32
		local x, y = ctx.mouse()
		local ray = ctx.camera:ViewportPointToRay(x, y)
		if ray.Direction.Z > -0.05 then
			return
		end
		local at = ray.Origin + ray.Direction * ((WALL - ray.Origin.Z) / ray.Direction.Z)
		at = Vector3.new(math.clamp(at.X, MID - 34, MID + 34), math.clamp(at.Y, 0.6, 32), WALL)
		local p = newPart("ArcadePuck", Vector3.new(0.5, 1.5, 1.5), Color3.fromRGB(18, 18, 22), nil, Enum.PartType.Cylinder)
		table.insert(pucks, { part = p, from = SPOT, to = at, born = now })
		ctx.sound("swordslash.wav", 0.5, 1)
	end
	local function startTarget()
		self.mode = "Target"
		points, hits, combo, nextTarget = 0, 0, 0, 0
		ends, readyAt = os.clock() + Config.TARGET_SECONDS + 1.5, os.clock() + 1.5
		tip.Text, big.Text = "Click the targets! Gold ones give more. Hit many in a row!", "GET READY"
		show(true)
		local c = ctx.controls()
		if c then
			c:Disable()
		end
	end
	local function stopTarget(finished)
		clear()
		ctx.remotes.Action:FireServer(if finished then "TargetEnd" else "QuitGame", points, hits)
		self.leave()
	end
	local function stepTarget(now)
		ctx.camera.CameraType = Enum.CameraType.Scriptable
		ctx.camera.FieldOfView = 60
		ctx.camera.CFrame = CFrame.lookAt(Vector3.new(MID, 11, WALL + 54), Vector3.new(MID, 13, WALL))
		if now > readyAt and big.Text == "GET READY" then
			big.Text = ""
		end
		if now > ends + 0.5 then
			stopTarget(true)
			return
		end
		local left_ = math.max(ends - now, 0)
		left.Text, right.Text = `TIME {math.ceil(left_)}`, tostring(points)
		if now > ends - Config.TARGET_SECONDS and now > nextTarget and left_ > 0 and #targets < 4 then
			nextTarget = now + 0.35 + left_ / Config.TARGET_SECONDS * 0.5
			addTarget(now)
		end
		for i = #targets, 1, -1 do
			local t = targets[i]
			local age = now - t.born
			if age > t.stay then
				removeTarget(i)
				combo = 0
			else
				local grow = math.min(age / 0.15, 1, (t.stay - age) / 0.15)
				local x, y = placeOf(t, now)
				for k, p in t.parts do
					p.Size = Vector3.new(0.3 + k * 0.1, math.max(t.size * (1.25 - k * 0.25) * grow, 0.05), math.max(t.size * (1.25 - k * 0.25) * grow, 0.05))
					p.CFrame = CFrame.new(MID + x, y, WALL + 0.3) * FACE
				end
			end
		end
		for i = #pucks, 1, -1 do
			local p = pucks[i]
			local u = (now - p.born) / 0.3
			if u >= 1 then
				p.part:Destroy()
				table.remove(pucks, i)
				local best, near = nil, 1e9
				for k, t in targets do
					local x, y = placeOf(t, now)
					local d = math.sqrt((MID + x - p.to.X) ^ 2 + (y - p.to.Y) ^ 2)
					if d < t.size / 2 + 0.8 and d < near then
						best, near = k, d
					end
				end
				if best then
					local gold = targets[best].gold
					combo += 1
					hits += 1
					local won = if gold then 3 else math.min(1 + combo // 4, 3)
					points += won
					ctx.ball(p.to, if gold then HUD.GOLD else HUD.RED, 1, 9, 0.35)
					ctx.sound("electronicpingshort.wav", 0.35, 1 + math.min(combo, 10) * 0.08)
					big.Text = if won > 1 then `+{won}` else ""
					local shown = big.Text
					task.delay(0.5, function()
						if big.Text == shown then
							big.Text = ""
						end
					end)
					removeTarget(best)
				else
					combo = 0
					ctx.ball(p.to, HUD.CREAM, 0.6, 3, 0.25)
					ctx.sound("electronicpingshort.wav", 0.12, 0.5)
				end
			else
				local at = p.from:Lerp(p.to, u) + Vector3.yAxis * math.sin(u * math.pi) * 2.5
				p.part.CFrame = CFrame.new(at) * CFrame.Angles(now * 20, 0, math.pi / 2)
			end
		end
	end

	-- ------------------------------------------------ race
	local speed, lastWay, guide = 0, Vector3.zero, nil
	local function startRace()
		self.mode = "Race"
		speed = 0
		guide = guide or newPart("RaceGuide", Vector3.new(1.4, 20, 20), HUD.GOLD, Enum.Material.Neon, Enum.PartType.Cylinder)
		guide.Transparency = 0.75
		tip.Text = `{Config.RACE_LAPS} laps. Keep your speed in the turns!`
		show(true)
		ctx.camera.CameraType = Enum.CameraType.Custom
	end
	local function stepRace(dt)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local wait = (player:GetAttribute("RaceAt") or 0) - workspace:GetServerTimeNow()
		local done = player:GetAttribute("RaceTime")
		local lap = math.min(player:GetAttribute("RaceLap") or 1, Config.RACE_LAPS)
		left.Text = `LAP {lap}/{Config.RACE_LAPS}`
		right.Text = string.format("%.2f", if done then done else math.max(-wait, 0))
		big.Text = if done then "FINISH!" elseif wait > 3 then `STARTS IN {math.ceil(wait)}` elseif wait > 0 then tostring(math.ceil(wait)) elseif wait > -1 then "GO!" else ""
		local p = Config.TRACK[player:GetAttribute("RaceNext") or 2]
		guide.CFrame = CFrame.new(Config.FIELD[1] + p[1], 0.4, Config.FIELD[2] + p[2]) * CFrame.Angles(0, 0, math.pi / 2)
		if humanoid then -- you pick up speed slowly, and lose some when you turn hard: like on skates
			local way = humanoid.MoveDirection
			if wait > 0 or done then
				speed = 0
			elseif way.Magnitude > 0.1 then
				local turn = if lastWay.Magnitude > 0.1 then math.clamp(way.Unit:Dot(lastWay), 0, 1) else 1
				speed = math.min(math.max(speed, 14) * (0.55 + 0.45 * turn) + 15 * dt, Config.RACE_SPEED)
				lastWay = (lastWay * 0.8 + way.Unit * 0.2)
				lastWay = if lastWay.Magnitude > 0.05 then lastWay.Unit else way.Unit
			else
				speed = math.max(speed - 30 * dt, 0)
			end
			humanoid.WalkSpeed = speed
		end
	end

	-- ------------------------------------------------ both
	function self.leave() -- everything back to normal
		if not self.mode then
			return
		end
		clear()
		if guide then
			guide:Destroy()
			guide = nil
		end
		local c = ctx.controls()
		if c and self.mode == "Target" then
			c:Enable()
		end
		self.mode = nil
		show(false)
		big.Text = ""
		ctx.camera.CameraType = Enum.CameraType.Custom
		ctx.camera.FieldOfView = 70
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 16
		end
		player:SetAttribute("RaceTime", nil)
	end
	function self.step(dt)
		if self.mode == "Target" then
			stepTarget(os.clock())
		elseif self.mode == "Race" then
			stepRace(dt)
		end
	end
	stop.Activated:Connect(function()
		if self.mode == "Target" then
			stopTarget(false)
		elseif self.mode == "Race" then
			ctx.remotes.Action:FireServer("QuitGame")
		end
	end)
	player:GetAttributeChangedSignal("Game"):Connect(function()
		local game_ = player:GetAttribute("Game")
		if game_ == "Race" and not self.mode then
			player:SetAttribute("RaceTime", nil)
			startRace()
		elseif game_ == "Target" and not self.mode then
			startTarget()
		elseif game_ == nil then
			self.leave()
		end
	end)
	return self
end

return Arcade
