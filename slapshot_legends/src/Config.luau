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
Config.DRIBBLE_WAIT = 2.2
Config.DRIBBLE_SAFE = 0.5 -- seconds a dribble protects you from tackles

-- Puck
Config.PUCK_R = 0.6
Config.GRAVITY = 60
Config.SHOT_MIN = 70
Config.SHOT_MAX = 125
Config.CHARGE_TIME = 0.8
Config.LIFT_SPEED = 56 -- a lifted puck is slow, but it flies over sticks and over the goalie
Config.LIFT_HEIGHT = 5.7 -- how high it is when it reaches the goal
Config.LIFT_WAIT = 0.6
Config.PASS_SPEED = 66
Config.HEAT_STEP = 0.03 -- the puck gets this much faster for every shot...
Config.HEAT_MAX = 1.25 -- ...up to this
Config.BURN_SPEED = 128 -- faster than this = on fire
Config.CATCH_SPEED = 88 -- skaters cannot catch a faster puck
Config.AIM_HELP = 3 -- a shot this close to the goal is pulled inside the posts

-- Goalies
Config.GOALIE_SPEED = 9 -- lower = more goals
Config.GOALIE_DIVE = 17 -- how fast it throws itself at a shot
Config.GOALIE_SKILL = 0.6 -- how often the goalie reads a shot (0 = never, 1 = nearly always)
Config.GOALIE_LATE = 0.26 -- seconds too late when it does not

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
Config.START_SPINS = 10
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

return Config
