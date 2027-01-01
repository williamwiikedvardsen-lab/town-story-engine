-- Numbers that are easy to change. Speeds are in studs per second.

return {
	Night = {
		HourSeconds = 90, -- one hour in the park takes this long. The night has six of them.
		ReturnSeconds = 20, -- with friends: this long after getting caught you come back
		EndingSeconds = 12,
	},

	Player = { Walk = 12, Run = 22, Swim = 9, SwimFast = 12, RunSeconds = 5, RestSeconds = 7 },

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

	-- The wave machine, halfway through every hour (from one o'clock). Nobody can feel anything in these waves.
	Waves = { At = 0.5, Seconds = 26, Every = 3.6, Speed = 17, Push = 9, Warning = 4 },

	-- The ways out of the park. Players have to find them by themselves, so the game never tells.
	Ways = { Dawn = "you made it through the night", Drain = "down the drain" },

	CatchSeconds = 1.9,
	SafeSeconds = 8, -- after being caught, he leaves you alone for a moment

	-- Free sounds from Roblox's own library and from its music partners.
	Sounds = {
		Night = { "rbxassetid://138890398994853", 0.45 },
		Chase = { "rbxassetid://1846862303", 0.6 },
		Scream = { "rbxassetid://9043345732", 1.4 },
		Splash = { "rbxasset://sounds/impact_water.mp3", 0.7 },
		Step = { "rbxasset://sounds/action_footsteps_plastic.mp3", 0.5 },
		Rush = { "rbxasset://sounds/action_falling.ogg", 0.5 },
		Click = { "rbxasset://sounds/clickfast.wav", 0.5 },
		Thud = { "rbxasset://sounds/bass.wav", 0.6 },
		Bell = { "rbxasset://sounds/electronicpingshort.wav", 1 }, -- played very slowly it sounds like a big old bell
		Surf = { "rbxassetid://76350635489391", 0.7 },
		Free = { "rbxassetid://99445078556609", 0.7 },
	},
}
