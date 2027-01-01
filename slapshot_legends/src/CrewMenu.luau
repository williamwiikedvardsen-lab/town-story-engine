-- The team menu: make a team, pick a logo and colors, ask friends, and the card you get when somebody asks you.
local Players = game:GetService("Players")
local Shared = script.Parent
local Config = require(Shared.Config)
local HUD = require(Shared.HUD)
local Look = require(Shared.Look)
local Logos = require(Shared.Logos)
local K = HUD.kit
local INK, CREAM, GOLD, RED, BLUE = HUD.INK, HUD.CREAM, HUD.GOLD, HUD.RED, HUD.BLUE
local GREEN, GREY, PAPER = Color3.fromRGB(60, 160, 104), Color3.fromRGB(74, 88, 104), Color3.fromRGB(232, 222, 200)
local CrewMenu = {}

-- ctx: remotes, get() -> profile, set(profile), toast(text, kind), sound, playing()
function CrewMenu.new(gui, ui, ctx)
	local self = {}
	local me = Players.LocalPlayer
	local editing, sure = false, false
	local draft = { name = "", logo = 1, a = 8, b = 7 }
	local dollStep = nil

	local shade = K.make("Frame", gui, { Name = "TeamMenu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 12, Active = true })
	local sheet = ui.group("TeamSheet", 0.5, 0.5, 0, 0, 1420, 900, shade)
	local paper = K.outline(K.round(K.box(sheet, 0, 0, 1420, 900, CREAM), 22), INK, 8)
	K.box(paper, 50, 104, 380, 16, GREEN).Rotation = -2
	local title = K.text(paper, "YOUR TEAM", 48, 20, 900, 90, 84, INK, nil, "Left")
	local close = ui.push(K.chunky(paper, "TeamClose", "X", 1310, 26, 80, 74, RED, CREAM, 52))
	-- left: how you will look
	local stage = K.outline(K.round(K.box(paper, 48, 146, 420, 706, Color3.fromRGB(205, 226, 240)), 18), INK, 5)
	local dollBox = K.box(stage, 0, 0, 420, 706, CREAM, 1)
	local info = K.text(paper, "", 510, 842, 870, 36, 27, RED, HUD.BODY, "Left")

	local function tell(text, good)
		info.Text, info.TextColor3 = text or "", if good then GREEN else RED
	end
	local function call(what, a)
		tell("One moment...", true)
		local ok, answer = pcall(ctx.remotes.Menu.InvokeServer, ctx.remotes.Menu, "Crew", what, a)
		if not ok or not answer then
			tell("Something went wrong. Try again!")
			return false
		end
		tell(answer.problem)
		ctx.set(answer)
		return answer.problem == nil
	end

	local function drawDoll(crew)
		dollBox:ClearAllChildren()
		local p = ctx.get()
		local v = K.make("ViewportFrame", dollBox, {
			Name = "Doll", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(420, 706), BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(176, 180, 196), LightColor = Color3.fromRGB(255, 248, 232), LightDirection = Vector3.new(0.5, -1, -1),
		})
		v.CurrentCamera = K.make("Camera", v, { FieldOfView = 34, CFrame = CFrame.lookAt(Vector3.new(3, 5.4, -15), Vector3.new(0.2, 3.7, 0)) })
		dollStep = Look.doll(v, 1, 7, nil, p and p.gear, nil, crew)
		K.outline(Logos.draw(dollBox, crew, 280, 566, 120, 18), INK, 5)
	end

	-- ------------------------------------------------ making or changing a team
	local maker = K.box(paper, 510, 140, 870, 700, CREAM, 1)
	maker.Name = "Maker"
	K.text(maker, "NAME", 0, 0, 300, 44, 38, INK, nil, "Left")
	local nameBox = K.outline(K.round(K.text(maker, "", 0, 50, 860, 84, 56, INK, nil, nil, "TextBox"), 14), INK, 5)
	nameBox.Name, nameBox.BackgroundColor3, nameBox.BackgroundTransparency = "TeamNameBox", Color3.new(1, 1, 1), 0
	nameBox.PlaceholderText, nameBox.PlaceholderColor3, nameBox.ClearTextOnFocus = "ICE WOLVES?", Color3.fromRGB(160, 168, 176), false
	K.text(maker, "LOGO", 0, 152, 300, 44, 38, INK, nil, "Left")
	local logoRow = K.box(maker, 0, 202, 870, 110, CREAM, 1)
	local swatches = {}
	local function choose(text, key, y)
		K.text(maker, text, 0, y, 500, 44, 38, INK, nil, "Left")
		for i, c in Logos.COLORS do
			local b = K.round(K.text(maker, "", (i - 1) * 87, y + 52, 74, 74, 10, INK, nil, nil, "TextButton"), 37)
			b.Name, b.BackgroundColor3, b.BackgroundTransparency = key .. i, c, 0
			local line = K.make("UIStroke", b, { Color = INK, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			table.insert(swatches, { key = key, i = i, line = line, button = b })
		end
	end
	choose("LOGO AND STRIPES", "a", 330)
	choose("BACKGROUND", "b", 474)
	local create = ui.push(K.chunky(maker, "TeamSave", "MAKE TEAM", 300, 638, 560, 64, GREEN, CREAM, 50))
	local cancel = ui.push(K.chunky(maker, "TeamCancel", "BACK", 0, 638, 260, 64, PAPER, INK, 44))

	local function drawMaker()
		for _, child in logoRow:GetChildren() do
			child:Destroy()
		end
		for i, logo in Logos.LIST do
			local b = K.round(K.text(logoRow, "", (i - 1) * 109, 0, 98, 98, 10, INK, nil, nil, "TextButton"), 14)
			b.Name, b.BackgroundColor3, b.BackgroundTransparency = "Logo" .. logo.name, INK, 0
			Logos.draw(b, { logo = i, a = draft.a, b = draft.b }, 0, 0, 98, 14).Interactable = false
			K.outline(b, if draft.logo == i then GOLD else INK, if draft.logo == i then 9 else 4)
			b.Activated:Connect(function()
				draft.logo = i
				drawMaker()
			end)
		end
		for _, s in swatches do
			local on = draft[s.key] == s.i
			s.line.Color, s.line.Thickness = if on then GOLD else INK, if on then 9 else 4
		end
		drawDoll(draft)
	end
	for _, s in swatches do
		s.button.Activated:Connect(function()
			draft[s.key] = s.i
			drawMaker()
		end)
	end

	-- ------------------------------------------------ your team
	local home = K.box(paper, 510, 140, 870, 700, CREAM, 1)
	home.Name = "Home"
	local teamName = K.text(home, "", 0, 0, 870, 92, 92, INK, nil, "Left")
	local wins = K.text(home, "", 0, 92, 870, 40, 32, GREY, HUD.BODY, "Left")
	local rows = K.box(home, 0, 146, 870, 250, CREAM, 1)
	local askTitle = K.text(home, "", 0, 408, 860, 46, 38, INK, nil, "Left")
	local asks = K.box(home, 0, 460, 870, 140, CREAM, 1)
	local edit = ui.push(K.chunky(home, "TeamEdit", "CHANGE LOOK", 0, 622, 420, 72, BLUE, CREAM, 44))
	local leave = ui.push(K.chunky(home, "TeamLeave", "LEAVE TEAM", 450, 622, 410, 72, RED, CREAM, 44))

	local function drawHome(crew)
		teamName.Text = crew.name:upper()
		wins.Text = `{crew.wins} {if crew.wins == 1 then "win" else "wins"} together`
		rows:ClearAllChildren()
		asks:ClearAllChildren()
		for i = 1, Config.TEAM_MEMBERS do
			local m = crew.members[i]
			local x, y = (i - 1) % 2 * 435, (i - 1) // 2 * 62
			local row = K.round(K.box(rows, x, y, 424, 54, if m then PAPER else CREAM), 12)
			K.outline(row, if m then INK else PAPER, 3)
			K.text(row, if m then m.name else "free place", 16, 0, 270, 52, 28, if m then INK else Color3.fromRGB(176, 168, 150), HUD.BODY, "Left").TextTruncate = Enum.TextTruncate.AtEnd
			if m and i == 1 then
				K.text(row, "CAPTAIN", 290, 0, 122, 52, 28, Color3.fromRGB(190, 130, 14), nil, "Right")
			elseif m and crew.captain then
				local b = K.round(K.text(row, "X", 372, 8, 40, 38, 28, CREAM, nil, nil, "TextButton"), 10)
				b.Name, b.BackgroundColor3, b.BackgroundTransparency = "Kick" .. i, RED, 0
				b.Activated:Connect(function()
					call("Kick", m.id)
				end)
			end
		end
		local n = 0
		if crew.captain and #crew.members < Config.TEAM_MEMBERS then
			for _, p in Players:GetPlayers() do
				if p ~= me and (p:GetAttribute("Crew") or "") == "" and p:GetAttribute("InMatch") == false and n < 6 then
					n += 1
					local b = K.outline(K.round(K.text(asks, "+ " .. p.DisplayName, (n - 1) % 3 * 290, (n - 1) // 3 * 68, 278, 56, 28, CREAM, HUD.BODY, nil, "TextButton"), 12), INK, 4)
					b.Name, b.BackgroundColor3, b.BackgroundTransparency, b.TextTruncate = "Ask" .. n, GREEN, 0, Enum.TextTruncate.AtEnd
					b.Activated:Connect(function()
						if call("Invite", p.UserId) then
							tell(`We asked {p.DisplayName}!`, true)
						end
					end)
				end
			end
		end
		askTitle.Text = if not crew.captain then "ONLY THE CAPTAIN CAN ASK NEW FRIENDS"
			elseif #crew.members >= Config.TEAM_MEMBERS then "YOUR TEAM IS FULL"
			elseif n > 0 then "ASK A FRIEND TO JOIN"
			else "NOBODY TO ASK RIGHT NOW"
		edit.Parent.Visible = crew.captain
		leave.Text = if sure then "SURE?" else "LEAVE TEAM"
		drawDoll(crew)
	end

	local function draw()
		local p = ctx.get()
		local crew = p and p.crew
		if not crew then
			editing = false
		end
		local making = not crew or editing
		maker.Visible, home.Visible = making, not making
		title.Text = if not crew then "MAKE A TEAM" elseif editing then "CHANGE LOOK" else "YOUR TEAM"
		create.Text = if crew then "SAVE" else "MAKE TEAM"
		cancel.Parent.Visible = crew ~= nil
		if making then
			drawMaker()
		else
			drawHome(crew)
		end
	end
	create.Activated:Connect(function()
		draft.name = nameBox.Text
		if call(if ctx.get().crew then "Edit" else "Create", draft) then
			editing = false
			ctx.sound("unsheath.wav", 0.5, 1.3)
			draw()
		end
	end)
	cancel.Activated:Connect(function()
		editing = false
		tell()
		draw()
	end)
	edit.Activated:Connect(function()
		local crew = ctx.get().crew
		if crew then
			draft = { name = crew.name, logo = crew.logo, a = crew.a, b = crew.b }
			nameBox.Text = crew.name
			editing = true
			tell()
			draw()
		end
	end)
	leave.Activated:Connect(function()
		if not sure then
			sure = true
			leave.Text = "SURE?"
			return
		end
		sure = false
		call("Leave")
		draw()
	end)

	-- ------------------------------------------------ somebody asks you
	local card = ui.group("InviteCard", 0.5, 0, 0, 40, 860, 190)
	card.Visible, card.ZIndex = false, 25
	local back = K.outline(K.round(K.box(card, 0, 0, 860, 180, CREAM), 20), INK, 7)
	local badge = K.box(back, 20, 20, 140, 140, CREAM, 1)
	local asker = K.text(back, "", 184, 14, 650, 36, 28, GREY, HUD.BODY, "Left")
	local wanted = K.text(back, "", 184, 44, 650, 60, 56, INK, nil, "Left")
	local yes = ui.push(K.chunky(back, "InviteYes", "JOIN", 184, 118, 300, 48, GREEN, CREAM, 36))
	local no = ui.push(K.chunky(back, "InviteNo", "NO THANKS", 514, 118, 320, 48, PAPER, INK, 32))
	local offer = nil
	local function showOffer()
		card.Visible = offer ~= nil and not ctx.playing()
	end
	function self.invite(o)
		offer = o
		badge:ClearAllChildren()
		K.outline(Logos.draw(badge, o, 0, 0, 140, 18), INK, 5)
		asker.Text, wanted.Text = `{o.from} wants you in the team`, o.name:upper()
		ctx.sound("electronicpingshort.wav", 0.3, 1.5)
		showOffer()
		task.delay(85, function()
			if offer == o then
				offer = nil
				showOffer()
			end
		end)
	end
	yes.Activated:Connect(function()
		local o = offer
		offer = nil
		showOffer()
		if o then
			if call("Join", o.id) then
				ctx.toast(`WELCOME TO {o.name:upper()}!`, "Rank")
			else
				ctx.toast(info.Text, "Bad")
			end
		end
	end)
	no.Activated:Connect(function()
		offer = nil
		showOffer()
	end)

	-- ------------------------------------------------ for the other menus
	local last = nil
	function self.refresh() -- new news from the server
		local p = ctx.get()
		local crew = p and p.crew
		local now = if crew then `{Logos.write(crew)}|{crew.wins}|{crew.captain}` else ""
		for _, m in if crew then crew.members else {} do
			now ..= "|" .. m.id
		end
		if shade.Visible and now ~= last and not editing then
			draw()
		end
		last = now
	end
	function self.open()
		editing, sure = false, false
		tell()
		shade.Visible = true
		draw()
		call("Look")
	end
	function self.hide()
		shade.Visible = false
		dollBox:ClearAllChildren()
		dollStep = nil
	end
	function self.isOpen()
		return shade.Visible
	end
	function self.step(dt)
		if shade.Visible and dollStep then
			dollStep(dt)
		end
	end
	self.showOffer = showOffer
	close.Activated:Connect(self.hide)
	return self
end

return CrewMenu
