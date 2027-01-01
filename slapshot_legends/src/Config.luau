--!strict
-- All the numbers you may want to change live here.
local Config = {}

Config.MATCH_SECONDS = 180
Config.OVERTIME_SECONDS = 60
Config.WAIT_SECONDS = 8 -- time for friends to join before the match
Config.TEAM_SIZE = 3 -- bots fill empty places
Config.TEAM_NAMES = { "RED", "BLUE" }

-- Rink (studs, measured from the middle)
Config.RINK_X = 95
Config.RINK_Z = 45
Config.CORNER = 26

-- The goal. The puck only counts when it crosses the line between the posts and under the bar.
Config.GOAL_X = 80
Config.GOAL_HALF = 6.5
Config.GOAL_H = 7 -- the middle of the crossbar
Config.GOAL_DEPTH = 6
Config.POST_R = 0.38

-- Skating
Config.SPEED = 27
Config.CARRY_SPEED = 25
Config.CHARGE_SPEED = 15
Config.ACCEL = 72 -- how fast you get up to speed and turn. Lower = more slippery
Config.GLIDE = 20 -- how fast you slow down when you let go
Config.BODY_R = 1.9 -- how wide a player's hitbox is
Config.BOT_SPEED = 0.94
Config.BOT_TACKLE_WAIT = 11 -- seconds between tackles from a team of bots. Lower = rougher
Config.CHECK_REACH = 4.6
Config.CHECK_WAIT = 2
Config.FALL_TIME = 1.05 -- seconds on the ice after a tackle
Config.SAFE_TIME = 1.2 -- nobody can tackle you again right after you get up
-- The flick: pull the puck back, flick it over the sticks, dash after it and catch it again
Config.FLICK_WAIT = 2.5 -- seconds before you can do it again
Config.FLICK_SAFE = 0.5 -- seconds a flick protects you from tackles
Config.FLICK_SNAP = 0.18 -- seconds from the button to the flick (the animation fits this)
Config.FLICK_AIR = 0.55 -- seconds until you have the puck again
Config.FLICK_UP = 14 -- higher = a higher flick
Config.FLICK_FAR = 4.4 -- how far in front of you the puck goes
Config.FLICK_WIDE = 1.8 -- how far to the right it curves, so you can see it past your own player
Config.FLICK_DASH = 22 -- how much faster you get
Config.FLICK_TOP = 46 -- but never faster than this

-- Puck
Config.PUCK_R = 0.6
Config.PUCK_TOUCH = 0.35 -- this close to a hitbox is a touch
Config.STICK_CATCH = 1.4 -- how far from the blade you can catch a loose puck
Config.STICK_PASS = 2.7 -- a pass to you
Config.STICK_STEAL = 0.8 -- a pass to the other team
Config.GRAVITY = 60
Config.SHOT_MIN = 70
Config.SHOT_MAX = 125
Config.CHARGE_TIME = 0.8
Config.LIFT_SPEED = 56 -- a lifted puck is slow, but it flies over sticks and over the goalie
Config.LIFT_HEIGHT = 5.95 -- how high it is when it reaches the goal
Config.LIFT_WAIT = 0.6
Config.PASS_SPEED = 66
Config.HEAT_STEP = 0.03 -- the puck gets this much faster for every shot...
Config.HEAT_MAX = 1.25 -- ...up to this
Config.BURN_SPEED = 128 -- faster than this = on fire
Config.CATCH_SPEED = 88 -- skaters cannot catch a faster puck
Config.AIM_HELP = 3 -- a shot this close to the goal is pulled inside the posts

-- Goalies
Config.GOALIE_SPEED = 9 -- lower = more goals
Config.GOALIE_DIVE = 15 -- how fast it throws itself at a shot
Config.GOALIE_SKILL = 0.55 -- how often the goalie reads a shot (0 = never, 1 = nearly always)
Config.GOALIE_LATE = 0.3 -- seconds too late when it does not

-- The training hall beside the town square
Config.TRAINING = {
	x = 142, z = 190, -- where the middle of its ice is
	keepers = { 10, 30 }, -- the goals with a goalie (the places come from GOALS below)
	dummies = { { 4, -13 }, { 4, 13 } },
	power = 3, -- seconds between powers
	door = 9, -- half the width of the door
	rules = { RINK_X = 40, RINK_Z = 44, CORNER = 12, GOAL_X = 28, GOALS = { -30, -10, 10, 30 } },
}

-- Your own sounds: upload the files in the sounds folder to Roblox and write the ID numbers here.
-- 0 = use a simple built-in sound.
Config.SOUNDS = {
	shot = 0,
	check = 0,
	goal = 0,
	reveal = 0,
}

-- The commentator (Roblox makes the voice while you play)
-- Voices: 1 British man, 2 British woman, 3 and 5 American man, 4 and 6 American woman, 7 Australian man,
-- 8 Australian woman, 9 and 10 retro, 11 show host (sounds like a woman)
Config.VOICE = "3"
Config.VOICE_PITCH = -2 -- lower = deeper (-12 to 12)
Config.VOICE_SHOUT = 2 -- how much higher the voice goes when somebody scores
Config.VOICE_EVERY = 12 -- seconds for one new line. Lower than 12 goes over Roblox's free limit
Config.NAME_MAX = 12
Config.BOT_NAMES = { "Rocket", "Moose", "Ziggy", "Blaze", "Pepper", "Turbo", "Waffles", "Frosty", "Nugget", "Bandit", "Pickles", "Comet" }
Config.GOALIE_NAMES = { "Big Walter", "Iron Mike" }

-- Spins
Config.SPIN_PRICE = 950 -- coins
Config.FREE_SPINS = 3 -- every player gets these once
Config.SAME_STYLE = 25 -- coins back when you get a style you already have
Config.START_COINS = 250 -- what a new player starts with
Config.DAILY_COINS = 50 -- a little gift the first time you play every day
Config.PITY = 50 -- a Legendary or better is guaranteed by this spin

Config.RARITIES = {
	{ name = "Common", chance = 55, color = { 128, 150, 166 } },
	{ name = "Rare", chance = 30, color = { 47, 134, 224 } },
	{ name = "Epic", chance = 12, color = { 150, 62, 200 } },
	{ name = "Legendary", chance = 2.5, color = { 246, 165, 28 } },
	{ name = "Mythic", chance = 0.5, color = { 216, 38, 47 } },
}

Config.STYLES = {
	Flash = { name = "Flash", rarity = 1, cooldown = 14, info = "A quick burst of speed" },
	Wall = { name = "Wall", rarity = 1, cooldown = 18, info = "An ice wall that stops enemy shots" },
	Bruiser = { name = "Bruiser", rarity = 1, cooldown = 12, info = "A huge body check" },
	Cannon = { name = "Cannon", rarity = 2, cooldown = 16, info = "Your next shot blasts players away" },
	Grappler = { name = "Grappler", rarity = 2, cooldown = 14, info = "Hooks a loose puck from far away" },
	Magnet = { name = "Magnet", rarity = 3, cooldown = 18, info = "Pulls the puck to your stick" },
	Cyclone = { name = "Cyclone", rarity = 3, cooldown = 16, info = "Spin and push everyone away" },
	Phantom = { name = "Phantom", rarity = 4, cooldown = 18, info = "Nobody can touch you" },
	TimeKeeper = { name = "Time Keeper", rarity = 4, cooldown = 18, info = "Slows nearby opponents" },
	BlackHole = { name = "Black Hole", rarity = 5, cooldown = 22, info = "Pulls in the puck and opponents" },
} :: { [string]: { name: string, rarity: number, cooldown: number, info: string } }

Config.STYLE_ORDER = {
	"Flash", "Wall", "Bruiser", "Cannon", "Grappler", "Magnet", "Cyclone", "Phantom", "TimeKeeper", "BlackHole",
}

-- Style levels: every style has its own level. You keep it, also when you spin away the style and get it back later.
Config.STYLE_LEVELS = { 0, 80, 190, 330, 500, 720, 1000, 1350, 1800, 2400 } -- XP you need in all for level 1, 2, 3...
Config.STYLE_XP = { power = 5, goal = 25, assist = 15, play = 30, win = 20 }
Config.LEVEL_POWER = 0.05 -- every level makes the power this much bigger and longer (level 10 = 45% more)
Config.LEVEL_COOLDOWN = 0.02 -- every level makes the wait this much shorter (level 10 = 18% less)

-- Teams with your friends
Config.TEAM_NAME_MAX = 14
Config.TEAM_MEMBERS = 8

-- Player of the match. The one with the most points stands on the podium.
Config.MVP_POINTS = { goal = 3, assist = 2, tackle = 0.5, fooled = 0.5 }
Config.MVP_HUMAN = 3 -- real players get these points for free, so a bot has to be a lot better to win
Config.MVP_COINS = 20
Config.PODIUM_TIME = 7.5 -- seconds

-- ---------------------------------------------------------------- coins, ranks, quests and the gear shop
-- Coins are earned by playing, or bought with Robux. They buy gear and spins.
-- Spins are random and can be paid with bought coins, so Roblox has rules: the chance of every single thing must be
-- shown before you spin (Spins.odds does that), and players in some countries may not use bought coins for it
-- (the server asks Roblox with PolicyService). Do not take that away.
-- Make one Developer Product for every pack (create.roblox.com > your game > Monetization > Developer Products)
-- and write its ID number here. 0 = the button says COMING SOON. The price you pick on the website is the real one.
Config.COIN_PACKS = {
	{ coins = 250, robux = 25, id = 0 },
	{ coins = 700, robux = 59, id = 0 },
	{ coins = 1600, robux = 119, id = 0 },
	{ coins = 4000, robux = 249, id = 0 },
}
Config.COINS = { goal = 10, assist = 6, win = 30, tie = 18, play = 12 }
Config.POINTS = { goal = 3, assist = 2, win = 25, tie = 10, loss = -10, quit = -10 }
Config.MIN_PLAYED = 40 -- seconds on the ice before a match counts for your rank
Config.RANKS = {
	{ name = "Bronze", from = 0, color = { 190, 118, 66 } },
	{ name = "Silver", from = 100, color = { 168, 184, 200 } },
	{ name = "Gold", from = 250, color = { 246, 184, 28 } },
	{ name = "Platinum", from = 500, color = { 64, 190, 180 } },
	{ name = "Diamond", from = 900, color = { 84, 150, 255 } },
	{ name = "Legend", from = 1500, color = { 226, 60, 200 } },
}

-- Three of these are picked for every player every day
Config.QUESTS = {
	goal = { text = "Score %d goals", need = 3, coins = 80 },
	liftGoal = { text = "Score %d lifted goals", need = 2, coins = 80 },
	assist = { text = "Get %d assists", need = 2, coins = 90 },
	pass = { text = "Make %d passes", need = 15, coins = 40 },
	tackle = { text = "Tackle %d opponents", need = 5, coins = 50 },
	flick = { text = "Flick the puck %d times", need = 10, coins = 40 },
	power = { text = "Use your power %d times", need = 6, coins = 50 },
	match = { text = "Finish %d matches", need = 2, coins = 80 },
	win = { text = "Win %d match", need = 1, coins = 80 },
	target = { text = "Hit %d targets in Target Shoot", need = 20, coins = 50 },
	race = { text = "Finish %d ice races", need = 2, coins = 50 },
}
Config.QUEST_ORDER = { "goal", "liftGoal", "assist", "pass", "tackle", "flick", "power", "match", "win", "target", "race" }

-- The first item of every kind is free
Config.GEAR = {
	{ id = "Stick", name = "STICKS", items = {
		{ id = "Wood", name = "Wood", price = 0 }, { id = "Candy", name = "Candy Cane", price = 80 }, { id = "Ice", name = "Icicle", price = 150 },
		{ id = "Toxic", name = "Glow Stick", price = 250 }, { id = "Lava", name = "Lava", price = 400 }, { id = "Gold", name = "Solid Gold", price = 800 },
	} },
	{ id = "Helmet", name = "HELMETS", items = {
		{ id = "Classic", name = "Classic", price = 0 }, { id = "Mohawk", name = "Mohawk", price = 100 }, { id = "TopHat", name = "Top Hat", price = 180 },
		{ id = "Viking", name = "Viking", price = 300 }, { id = "Halo", name = "Halo", price = 450 }, { id = "Crown", name = "Crown", price = 900 },
	} },
	{ id = "Jersey", name = "JERSEYS", items = {
		{ id = "Classic", name = "Classic", price = 0 }, { id = "Stripes", name = "Stripes", price = 80 }, { id = "Checker", name = "Checkers", price = 150 },
		{ id = "Midnight", name = "Midnight", price = 250 }, { id = "Bolt", name = "Lightning", price = 400 }, { id = "Royal", name = "Royal Gold", price = 800 },
	} },
	{ id = "Trail", name = "PUCK TRAILS", items = {
		{ id = "Frost", name = "Frost", price = 0 }, { id = "Gold", name = "Gold Dust", price = 100 }, { id = "Toxic", name = "Slime", price = 180 },
		{ id = "Fire", name = "Fire", price = 300 }, { id = "Galaxy", name = "Galaxy", price = 450 }, { id = "Rainbow", name = "Rainbow", price = 900 },
	} },
	{ id = "Dance", name = "CELEBRATIONS", items = {
		{ id = "ArmsUp", name = "Arms Up", price = 0 }, { id = "Wiggle", name = "Wiggle", price = 120 }, { id = "Flex", name = "Strong Arms", price = 200 },
		{ id = "KneeSlide", name = "Knee Slide", price = 350 }, { id = "Guitar", name = "Stick Guitar", price = 500 }, { id = "IceMachine", name = "Ice Machine", price = 1200 },
	} },
}
Config.DANCE_CHANCE = 10 -- % chance that a spin also gives you a celebration you do not have yet

-- Rinks: a new one is picked for every match
Config.RINKS = { "Stadium", "Lake", "Rooftop", "Pirate" }
Config.RINK_NAMES = { Stadium = "LEGENDS STADIUM", Lake = "FROZEN LAKE", Rooftop = "CITY ROOFTOP", Pirate = "PIRATE SHIP" }

-- After a goal
Config.CHEER_TIME = 3.2 -- seconds of celebration
Config.REPLAY_BACK = 1.6 -- the replay starts this long before the goal
Config.REPLAY_SPEED = 0.45 -- 1 = normal speed
Config.REPLAY_TIME = 4.6

-- Mini games in the lobby
Config.ARCADE_MAX = 150 -- most coins from mini games in one day
Config.TARGET_SECONDS = 30
Config.RACE_LAPS = 2
Config.RACE_WAIT = 8 -- seconds for friends to join
Config.RACE_LIMIT = 75 -- seconds
Config.RACE_SPEED = 44
Config.FIELD = { 0, 1400 } -- the mini games are far away from the town (x, z)
Config.TRACK = { { -20, 62 }, { 40, 62 }, { 88, 50 }, { 104, 12 }, { 70, -14 }, { 40, -2 }, { 10, -18 }, { -8, -56 }, { -52, -66 }, { -92, -44 }, { -84, -4 }, { -104, 34 }, { -72, 60 } }

return Config
