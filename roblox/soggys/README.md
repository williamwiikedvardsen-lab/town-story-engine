# Soggy's Splash Park

A scary Roblox game. You are locked inside an old water park at night, and the duck on the podium is not a statue.

There are no tasks. The night is the game: it starts at midnight, and every hour (90 seconds) something new wakes up.
If you get caught, the night starts over. With friends it only starts over when everybody is caught; until then you
watch somebody else and come back after a while.

You begin in the lobby, the dark parking lot in front of the park. Step on a pad, choose how many players your game is
for (1 to 5, or friends only), and the whole pad goes into a park of its own.

Built so far: the lobby, the big pool with **Soggy**, **Wave Bay** with **Chomps** (the gate opens by itself at 1 AM),
**Penguin River** with **the Penguins** (the shutters roll up at 2 AM), and the **staff basement** with **the Lifeguard** (something
kicks the door out at 3 AM). Every one of them has their own music when they hunt you.

## Play it

1. Install **Roblox Studio** (free) from create.roblox.com and sign in.
2. Open `SoggysSplashPark.rbxl` (double-click it).
3. Press **F5** (or the blue Play button). The 3D models take a few seconds to load.
4. Walk onto a pad and press **Play alone**. (In Studio the night then begins in the same place, because Studio can't
   travel. In the real game every group gets its own copy of the park.)

| key | what |
|---|---|
| W A S D and mouse | walk and look (scroll in all the way to see through your own eyes) |
| Shift | run (you get tired) |
| F | flashlight |
| E | hide in a cabin, and come out again |

Phones get buttons on the screen instead.

If it says the models could not load: in Studio open **Game Settings > Security** and turn on
**Allow Mesh / Image APIs**. You also need that switch when you publish the game.

## How the lobby works

- The first one on a pad chooses: 1, 2, 3, 4 or 5 players, and everyone or **friends only**.
- Others step on the same pad to join. Too many players, or not a friend? Then the pad gently pushes you off.
- It starts after 30 seconds, 4 seconds after the pad is full, or when the one who chose presses **Start now**.
- Walk off the pad to leave. If the one who chose walks away, the next player on the pad may choose.
- In the park, the night waits until the whole group has arrived.
- The game must be **published** on Roblox for this. Then it works by itself, there is nothing to set up.

## The gift shop

A small shop on the parking lot. You pay with **tickets**, and you only get those by staying alive. (No Robux.)

- Every hour you are still in the park: 5, 10, 15, 20 and then 30 tickets. Every way out: 40, and 100 more the first time.
- **Costumes**: walk around as a Penguin, as Soggy or as the Lifeguard. They move just like the real ones, so your friends
  can't be sure who is coming around the corner.
- **Lights**: Soggy sees the red light from less far away. The searchlight shows you more, and he sees it from farther away.
  The ice light and the swamp light are only pretty.
- **Swim rings**: they all swim the same. You still have to take the ring from the island first.
- You can try everything on before you buy it. Only you can see that.
- Don't look away from the shopkeeper for too long.
- In Studio you have 3000 tickets to try everything, and nothing gets saved.

Prices and everything else are in `Shop` and `Tickets` in `src/shared/Config.luau`.

## How Soggy thinks

- Your flashlight helps you see, and it helps **him** see you from much farther away.
- He hears you run.
- If he did not see you go into a cabin, he will not find you. If he did, he opens the door.
- He follows you up the tower. He also follows you down the slide.
- If you stay quiet for too long, he comes closer to look for you.

## How Chomps thinks (spoiler!)

- He is as good as blind, but he feels you **move** in the water. The rings on the water show how far.
- Lie still, and he swims past you. Sometimes he waits right next to you first.
- When you see bubbles, he is below you and jumps to where you are *going*. Turn around!
- While the wave machine runs he feels nothing.

## How the Penguins think (spoiler!)

- In the ice tunnel stand 13 penguins. Eight are plastic. Five are not.
- They never move while **anybody** looks at them. As soon as nobody does, they run. Look back often!
- The longer nobody looks, the braver and faster they get. The closer they are, the worse they look when you turn around.
- At first two come for you, and every hour one more.
- Now and then the lights in the tunnel go out for a moment. Then they come closer.
- Your eyes don't count while you hide. So from inside a cabin you can see how they really walk.
- From 2:30 they also leave the tunnel, one after the other. They don't follow you into the wave pool.
- Soggy is too tall for the tunnel. He bends down and looks in. That makes it a good place to run to... almost.

## How the Lifeguard thinks (spoiler!)

- His eyes are sewn shut. He hears every step: running from very far away, walking from close by, and standing still not at all.
- Puddles, jumping, the switch of your flashlight and the old lock of the staff exit make noise too.
- At three o'clock he sleeps in his chair. While he **snores** he hears nearly nothing. When it gets quiet, stand still!
- When he walks or drags his hook he hears badly. When he stops, he listens. Stop too.
- He runs to the last noise and swings his hook there. So make a noise, and be somewhere else when he comes.
- From four o'clock he also walks around in the park. Cabins, the ice tunnel and the wave pool are safe from him.
- Soggy and the Penguins never go down there. One of the costumes in the store room turns its head when you don't look.

## The ways out (spoiler!)

The game never tells players about these. It remembers which ones they found.

| way | how |
|---|---|
| 6 AM | stay alive until the sun comes up |
| down the drain | take the swim ring from the island. Halfway through every hour (from 1:30) the big crocodile opens its mouth. Swim in. Without a ring you drown. |
| out with the garbage | at a quarter to five a garbage truck comes to the dumpster in the corner, for 25 seconds. Climb in. The Lifeguard hears the beeping too. |
| the staff bus | take the key from the wall behind the sleeping Lifeguard, and open the STAFF EXIT at the other end of the basement. It is loud. |

If you make more of them, add them to `Ways` in `src/shared/Config.luau`.

## Change things

Easy numbers (speeds, how far he sees, sounds, and the music: `Lobby` and `ChaseSoggy`, `ChaseChomps`, `ChasePenguins`, `ChaseGuard`) are in `src/shared/Config.luau`.

| path | what |
|---|---|
| `art/soggy.py`, `art/chomps.py`, `art/penguin.py`, `art/guard.py`, `art/park.py`, `art/wave.py`, `art/river.py`, `art/under.py`, `art/lobby.py`, `art/shop.py` | the 3D models, made with code (`art/kit.py` has the tools) |
| `art/make_models.py` | makes `art/models.json` and `art/layout.json` (needs `pip install bpy numpy`) |
| `art/thumbnail.png`, `art/icon.png` | the big picture and the small icon for the game's page on Roblox (made with ForgeGUI) |
| `art/poster.py`, `art/pictures.py` | make the old posters and the title picture, and pack them for the game |
| `art/check_sides.py` | makes sure no model is inside out |
| `art/night.py` | draws pictures of the park, or of moments saved by `tests/pictures` |
| `src/server/Lobby.luau`, `src/client/Lobby.luau` | the pads, and what you see in the lobby |
| `src/server/Wallet.luau`, `src/client/Gifts.luau` | tickets and buying, and what you see in the gift shop |
| `src/client/Wear.luau` | draws the costumes and swim rings that players wear |
| `src/server/Saves.luau` | remembers tickets, costumes and the ways out |
| `src/server/Travel.luau` | brings a group to its own park, and back |
| `src/server/Night.luau` | the clock: hours, waves and sunrise |
| `src/server/Hunter.luau`, `src/server/Croc.luau`, `src/server/Flock.luau`, `src/server/Guard.luau` | the brains of Soggy, Chomps, the Penguins and the Lifeguard |
| `src/client/Duck.luau`, `src/client/Croc.luau`, `src/client/Flock.luau`, `src/client/Guard.luau` | their animations (`Puppet.luau` moves the pieces) |
| `src/client/Bay.luau` | the gate, the clock on the wall and the waves |
| `src/client/River.luau` | the shutters, the dark moments and the water in Penguin River |
| `src/client/Cellar.luau` | the door, lights, key and costumes of the basement, and the garbage truck |
| `src/client/Mood.luau` | the music, sounds and lamps |
| `src/client/Ending.luau` | the little films when you get out |
| `tools/build.luau` | packs everything into `SoggysSplashPark.rbxl` (`lune run tools/build`) |
| `tests/` | plays the game in a pretend Roblox: `lune run tests/hunt`, `lune run tests/play you` (or `him`, `run`, `older`), `lune run tests/night clock` (or `swim`, `out`, `dawn`, `friends`), `lune run tests/penguins still` (or `walk`, `back`, `outside`, `scare`, `soggy`), `lune run tests/guard key` (or `door`, `ears`, `hunt`, `walls`, `up`, `staff`, `truck`, `music`), `lune run tests/lobby pads` (or `friends`, `travel`, `arrive`, `screen`, `studio`), `lune run tests/shop buy` (or `save`, `earn`, `light`, `menu`, `wear`, `studio`) |

`lune` is a free program that runs Roblox code outside Roblox: https://github.com/lune-org/lune
