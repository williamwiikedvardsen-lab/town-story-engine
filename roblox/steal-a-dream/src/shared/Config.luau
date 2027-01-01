-- All the numbers in the game live here. Change them to make the game easier, harder or richer.

local Config = {}

Config.BaseSpeed = 16 -- normal Roblox walking speed
Config.BaseJump = 50
Config.CarryJump = 78 -- holding a dream makes you jump higher...
Config.CarryFloat = 0.45 -- ...and fall slower (0 = normal gravity, 1 = no gravity)

Config.HeadStart = 2 -- seconds before the monster starts running
Config.CatchDistance = 6
Config.NightmareSpeedBoost = 1.25 -- nightmares make the monster this much faster
Config.NightmareChance = 0.15
Config.NewDreamDelay = 3 -- seconds before a monster that is back in bed gets a new dream

-- The safe line: everything with Z above 0 is home.
Config.SafeZ = 0

-- SpeedNeeded is the speed that just barely escapes a normal dream.
Config.Levels = {
	{ Name = "Cozy Bedroom", Monster = "Sleepy Puppy", MonsterSpeed = 18, SpeedNeeded = 16, Built = true },
	{ Name = "Candy Land", Monster = "Giant Gummy Bear", MonsterSpeed = 26, SpeedNeeded = 23, Built = false },
	{ Name = "Spooky Forest", Monster = "Snoring Troll", MonsterSpeed = 36, SpeedNeeded = 32, Built = false },
	{ Name = "Under the Sea", Monster = "Sea Monster", MonsterSpeed = 48, SpeedNeeded = 43, Built = false },
	{ Name = "Lava Castle", Monster = "Dragon", MonsterSpeed = 62, SpeedNeeded = 55, Built = false },
	{ Name = "Outer Space", Monster = "Moon Giant", MonsterSpeed = 78, SpeedNeeded = 69, Built = false },
}

-- Zs per second for a level 1 dream. Each level after that pays 5 times more.
Config.RarityPay = { Common = 1, Rare = 3, Nightmare = 6, SuperRare = 10 }
Config.LevelPayMultiplier = 5
Config.RareChance = 0.20
Config.SuperRareChance = 0.05 -- without a hat

Config.RarityNames = { Common = "Common", Rare = "Rare", Nightmare = "Nightmare", SuperRare = "Super Rare" }
Config.RarityColors = {
	Common = Color3.fromRGB(150, 205, 255),
	Rare = Color3.fromRGB(190, 130, 255),
	Nightmare = Color3.fromRGB(255, 80, 95),
	SuperRare = Color3.fromRGB(255, 205, 70),
}

Config.Dreams = {
	FlyingSheep = { Name = "Flying Sheep", Level = 1, Rarity = "Common" },
	TalkingToothbrush = { Name = "Talking Toothbrush", Level = 1, Rarity = "Common" },
	DancingSock = { Name = "Dancing Sock", Level = 1, Rarity = "Common" },
	PillowPenguin = { Name = "Pillow Penguin", Level = 1, Rarity = "Rare" },
	GrumpyAlarmClock = { Name = "Grumpy Alarm Clock", Level = 1, Rarity = "Rare" },
	PancakeCat = { Name = "Pancake Cat", Level = 1, Rarity = "SuperRare" },
	HomeworkMonster = { Name = "Homework Monster", Level = 1, Rarity = "Nightmare" },
	UnderBedHand = { Name = "Under-the-Bed Hand", Level = 1, Rarity = "Nightmare" },
}

-- Checked from the top down, so the rarest one comes first.
Config.Mutations = {
	{ Id = "Rainbow", Chance = 1 / 500, Pay = 15, Color = Color3.fromRGB(255, 120, 200) },
	{ Id = "Golden", Chance = 1 / 50, Pay = 4, Color = Color3.fromRGB(255, 200, 50) },
	{ Id = "Cloudy", Chance = 1 / 20, Pay = 2, Color = Color3.fromRGB(235, 245, 255) },
}

Config.Slots = 8 -- how many dreams fit in one base
Config.SellSeconds = 30 -- a dream that does not fit is sold for this many seconds of its pay

-- Training: the first point of speed needs this much training, and each one after needs 13% more.
Config.TrainFirst = 6
Config.TrainGrowth = 1.13

Config.ShopTiersOpen = 3 -- the rest open when more levels are built
Config.Shop = {
	Treadmill = {
		{ Name = "Squeaky Treadmill", Price = 0, Value = 1 },
		{ Name = "Candy Treadmill", Price = 1000, Value = 2 },
		{ Name = "Mushroom Treadmill", Price = 6000, Value = 4 },
		{ Name = "Wave Treadmill", Price = 35000, Value = 8 },
		{ Name = "Lava Treadmill", Price = 200000, Value = 16 },
		{ Name = "Rocket Treadmill", Price = 1000000, Value = 32 },
	},
	Shoes = {
		{ Name = "Fuzzy Slippers", Price = 100, Value = 2 },
		{ Name = "Jelly Sneakers", Price = 1000, Value = 5 },
		{ Name = "Troll Boots", Price = 6000, Value = 9 },
		{ Name = "Turbo Flippers", Price = 35000, Value = 14 },
		{ Name = "Dragon Boots", Price = 200000, Value = 20 },
		{ Name = "Rocket Boots", Price = 1000000, Value = 27 },
	},
	Hat = {
		{ Name = "Striped Nightcap", Price = 100, Value = 0.06 },
		{ Name = "Cupcake Hat", Price = 1000, Value = 0.08 },
		{ Name = "Owl Hat", Price = 6000, Value = 0.10 },
		{ Name = "Octopus Hat", Price = 35000, Value = 0.13 },
		{ Name = "Dragon Hood", Price = 200000, Value = 0.16 },
		{ Name = "Moon Crown", Price = 1000000, Value = 0.20 },
	},
}
Config.StartGear = { Treadmill = 1, Shoes = 0, Hat = 0 }

return Config
