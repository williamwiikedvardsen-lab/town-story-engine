-- Numbers that are easy to change. Speeds are in studs per second.

return {
	Night = {
		HourSeconds = 90, -- one hour in the park takes this long. The night has six of them.
		ReturnSeconds = 20, -- with friends: this long after getting caught you come back
		EndingSeconds = 12,
	},

	Player = { Walk = 12, Run = 22, Swim = 9, SwimFast = 12, Wade = 0.7, RunSeconds = 5, RestSeconds = 7 },

	Soggy = {
		Walk = 7.5,
		Search = 10,
		Chase = 15.5,
		ChaseGain = 0.3, -- he gets this much faster for every second of a chase
		ChaseMost = 21,
		PerHour = 0.35, -- every hour he gets this much faster
		Slide = 24,
		SeeDark = 33, -- how far he sees you with your light off...
		SeeLight = 70, -- ...and with it on
		Feel = 11, -- this close he knows you are there, even behind him
		Hear = 48, -- running this close makes him come and look
		Forget = 4, -- seconds without seeing you before he starts searching
		Reach = 4.6,
		WakeAfter = 14, -- seconds of someone standing near the pool
		WakeNear = 62,
	},

	-- He can't see. He feels you move in the water.
	Chomps = {
		WakeHour = 1,
		Drift = 6.5,
		Stalk = 14.5,
		PerHour = 0.6,
		Feel = 28, -- he feels you from this far away...
		FeelMore = 1.5, -- ...plus this much for every stud per second you swim
		Strike = 15, -- this close he dives, if you are still moving
		DiveSeconds = 1.05, -- from diving until he jumps...
		AimSeconds = 0.35, -- ...and this long before the jump he can't change his mind
		Reach = 4.8,
		Listen = 3.2, -- seconds he waits when you stop moving
		Rest = 3.5, -- seconds after a miss
	},

	-- Five of them. They only move while nobody looks at them.
	Penguins = {
		WakeHour = 2,
		Out = { 2.5, 3, 3.5, 4, 4.5 }, -- the time from which each of them also leaves the tunnel
		Walk = 15,
		PerHour = 0.8,
		Near = 15, -- this close they start to sneak...
		Creep = 6, -- ...this fast...
		Follow = 0.4, -- ...plus this much for every stud per second you walk
		Brave = 6, -- if nobody looks for some seconds, they get braver: up to this much faster
		Notice = 60,
		Most = 2, -- so many come for one player at two o'clock, and one more every hour. The others only watch.
		Watch = 17,
		Reach = 3.3,
		Pause = 0.4, -- after you look away they wait this long...
		Hesitate = 0.5, -- ...or up to this much longer
		BlinkEvery = { 13, 21 }, -- seconds until the lights in the tunnel go out for a moment
		BlinkSeconds = 0.7,
	},

	-- He can't see, but he hears you. Loud things can be heard from far away: steps are your speed times Walk or Run.
	Guard = {
		WakeHour = 3, -- the door of the staff basement opens
		UpHour = 4, -- he comes up into the park
		Walk = 1.9, -- walking: you can hear it from about 23 studs away...
		Run = 3.3, -- ...and running from 73
		Splash = 1.6, -- in a puddle it is this much louder
		Jump = 38,
		Click = 15, -- the switch of your flashlight
		Still = 3, -- slower than this makes no noise
		Ears = { Sleep = 0.8, Snore = 0.25, Wake = 1, Walk = 0.45, Listen = 1.15, Hunt = 0.5, Sweep = 0.3 }, -- how well he hears
		Snore = { 7, 4 }, -- every 7 seconds he snores for 4
		Grace = 0.7, -- and this long after it he still hears nothing
		WakeSeconds = 1.6,
		Listen = { 3, 5 }, -- so many seconds he stands still
		Slow = 7,
		Hunt = 11.5,
		Fast = 16,
		PerHour = 0.5,
		Touch = 3.3,
		Sweep = 6.4, -- how far his hook reaches
	},

	-- Once a night a garbage truck comes to the dumpster.
	Truck = { At = 4.72, Seconds = 25, Arrive = 4 },

	-- The wave machine, halfway through every hour (from one o'clock). Nobody can feel anything in these waves.
	Waves = { At = 0.5, Seconds = 26, Every = 3.6, Speed = 17, Push = 9, Warning = 4 },

	-- The ways out of the park. Players have to find them by themselves, so the game never tells.
	Ways = { Dawn = "you made it through the night", Drain = "down the drain", Truck = "out with the garbage", Staff = "you took the staff bus" },

	-- Tickets for the gift shop: for every hour you are still in the park when the bell rings, and for every way out.
	Tickets = {
		Hour = { 5, 10, 15, 20, 30 },
		Way = 40,
		NewWay = 100, -- and this much more the first time
		Studio = 3000, -- in Studio you have this many, to try everything
	},

	-- What you can buy. The first of each kind is free.
	Shop = {
		-- range and bright: compared to the old one. seen: how far Soggy sees it, compared to the old one.
		Light = {
			{ id = "Old", name = "Old flashlight", price = 0, about = "It works. Most of the time.", color = Color3.fromRGB(255, 244, 222), range = 1, bright = 1, seen = 1 },
			{ id = "Ice", name = "Ice light", price = 60, about = "Cold and blue, like the tunnel.", color = Color3.fromRGB(150, 205, 255), range = 1, bright = 1, seen = 1 },
			{ id = "Swamp", name = "Swamp light", price = 60, about = "Green, like the water in the big pool.", color = Color3.fromRGB(165, 255, 140), range = 1, bright = 1, seen = 1 },
			{ id = "Red", name = "Red light", price = 150, about = "You see less. But Soggy sees you less, too.", color = Color3.fromRGB(255, 84, 64), range = 0.8, bright = 0.9, seen = 0.62 },
			{ id = "Search", name = "Searchlight", price = 250, about = "You see everything. Everything sees you.", color = Color3.fromRGB(255, 252, 240), range = 1.6, bright = 2, seen = 1.35 },
		},
		Swim = {
			{ id = "Park", name = "Park ring", price = 0, about = "From 1998. It smells like it, too.", model = "SwimRing" },
			{ id = "Donut", name = "Donut ring", price = 80, about = "Please don't bite it.", model = "RingDonut" },
			{ id = "Melon", name = "Melon ring", price = 80, about = "A slice of summer.", model = "RingMelon" },
			{ id = "Croc", name = "Baby croc ring", price = 150, about = "Don't show it to its father.", model = "RingCroc" },
		},
		-- who: the mascot you look like. size: compared to the real one. ring: how big the swim ring has to be to fit.
		Costume = {
			{ id = "Me", name = "No costume", price = 0, about = "Just you." },
			{ id = "Penguin", name = "Penguin costume", price = 200, about = "Warm feet. Nobody looks at you for long.", who = "Penguin", size = 0.78, ring = 1.2 },
			{ id = "Soggy", name = "Soggy costume", price = 350, about = "Your friends will run away from you.", who = "Soggy", size = 0.54, ring = 1.15 },
			{ id = "Guard", name = "Lifeguard costume", price = 500, about = "You can see out of it. He can't.", who = "Guard", size = 0.52, ring = 1.45 },
		},
	},

	-- The pads in the lobby.
	Lobby = {
		Most = 5, -- players in one game
		Wait = 30, -- seconds for others to join you...
		Full = 4, -- ...but when the pad is full it goes this fast
		Alone = 2,
		Gather = 25, -- in the park: the night waits this long for the rest of the group
		Walk = 16,
	},

	CatchSeconds = 1.9,
	SafeSeconds = 8, -- after being caught, he leaves you alone for a moment

	-- Free sounds from Roblox's own library and from its music partners.
	Sounds = {
		Night = { "rbxassetid://138890398994853", 0.45 },
		-- everybody has their own music when they hunt you: number of the song, how loud, how fast
		ChaseSoggy = { "rbxassetid://1846862303", 0.6, 1.05 }, -- Horror Race
		ChaseChomps = { "rbxassetid://1848090337", 0.6, 0.85 }, -- Intense Chase, a bit deeper
		ChasePenguins = { "rbxassetid://119285499667468", 0.5, 1 }, -- Level Fun+. Happy party music, and it stops when you look at them
		ChaseGuard = { "rbxassetid://9041745502", 0.65, 1 }, -- 80s Horror Throwback
		Lobby = { "rbxassetid://1836009626", 0.35, 1 }, -- Halloween Horrors Waltz
		Scream = { "rbxassetid://9043345732", 1.4 },
		Splash = { "rbxasset://sounds/impact_water.mp3", 0.7 },
		Step = { "rbxasset://sounds/action_footsteps_plastic.mp3", 0.5 },
		Rush = { "rbxasset://sounds/action_falling.ogg", 0.5 },
		Click = { "rbxasset://sounds/clickfast.wav", 0.5 },
		Thud = { "rbxasset://sounds/bass.wav", 0.6 },
		Bell = { "rbxasset://sounds/electronicpingshort.wav", 1 }, -- played very slowly it sounds like a big old bell
		Surf = { "rbxassetid://76350635489391", 0.7 },
		Cave = { "rbxassetid://9125351901", 0.5 },
		Wade = { "rbxasset://sounds/impact_water.mp3", 0.16 },
		Rattle = { "rbxasset://sounds/action_footsteps_plastic.mp3", 0.8 },
		Coin = { "rbxasset://sounds/electronicpingshort.wav", 0.5 }, -- tickets!
		Scrape = { "rbxasset://sounds/unsheath.wav", 0.5 }, -- his hook on the floor
		Swing = { "rbxasset://sounds/swordslash.wav", 0.7 },
		Whistle = { "rbxasset://sounds/electronicpingshort.wav", 0.8 },
		Snore = { "rbxasset://sounds/action_swim.mp3", 0.5 },
		Pipes = { "rbxassetid://9112775175", 0.6 },
		Free = { "rbxassetid://99445078556609", 0.7 },
	},
}
