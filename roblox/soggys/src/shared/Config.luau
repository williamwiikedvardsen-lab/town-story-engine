-- Numbers that are easy to change. Speeds are in studs per second.

return {
	Player = { Walk = 12, Run = 22, RunSeconds = 5, RestSeconds = 7 },

	Soggy = {
		Walk = 7.5,
		Search = 10,
		Chase = 16.5,
		ChaseGain = 0.25, -- he gets this much faster for every second of a chase
		ChaseMost = 21,
		Slide = 24,
		SeeDark = 42, -- how far he sees you with your light off...
		SeeLight = 78, -- ...and with it on
		Feel = 11, -- this close he knows you are there, even behind him
		Hear = 48, -- running this close makes him come and look
		Forget = 4.5, -- seconds without seeing you before he starts searching
		Reach = 4.6,
		WakeAfter = 14, -- seconds of someone standing near the pool
		WakeNear = 62,
	},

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
	},
}
