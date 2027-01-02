# Soggy's Splash Park

A scary Roblox game. You are locked inside an old water park at night, and the duck on the podium is not a statue.

There are no tasks. The night is the game: it starts at midnight, and every hour (90 seconds) something new wakes up.
If you get caught, the night starts over. With friends it only starts over when everybody is caught; until then you
watch somebody else and come back after a while.

You begin in the lobby, the dark parking lot in front of the park. Step on a pad, choose how many players your game is
for (1 to 5, or friends only), and the whole pad goes into a park of its own.

Built so far: the lobby, the big pool with **Soggy**, **Wave Bay** with **Chomps** (the gate opens by itself at 1 AM), and
**Penguin River** with **the Penguins** (the shutters roll up at 2 AM).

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

## The ways out (spoiler!)

The game never tells players about these. It remembers which ones they found.

| way | how |
|---|---|
| 6 AM | stay alive until the sun comes up |
| down the drain | take the swim ring from the island. Halfway through every hour (from 1:30) the big crocodile opens its mouth. Swim in. Without a ring you drown. |

More will come with the next pieces. Add them to `Ways` in `src/shared/Config.luau`.

## Change things

Easy numbers (speeds, how far he sees, sounds) are in `src/shared/Config.luau`.

| path | what |
|---|---|
| `art/soggy.py`, `art/chomps.py`, `art/penguin.py`, `art/park.py`, `art/wave.py`, `art/river.py`, `art/lobby.py` | the 3D models, made with code (`art/kit.py` has the tools) |
| `art/make_models.py` | makes `art/models.json` and `art/layout.json` (needs `pip install bpy numpy`) |
| `art/thumbnail.png`, `art/icon.png` | the big picture and the small icon for the game's page on Roblox (made with ForgeGUI) |
| `art/poster.py`, `art/pictures.py` | make the old posters and the title picture, and pack them for the game |
| `art/check_sides.py` | makes sure no model is inside out |
| `art/night.py` | draws pictures of the park, or of moments saved by `tests/pictures` |
| `src/server/Lobby.luau`, `src/client/Lobby.luau` | the pads, and what you see in the lobby |
| `src/server/Travel.luau` | brings a group to its own park, and back |
| `src/server/Night.luau` | the clock: hours, waves and sunrise |
| `src/server/Hunter.luau`, `src/server/Croc.luau`, `src/server/Flock.luau` | the brains of Soggy, Chomps and the Penguins |
| `src/client/Duck.luau`, `src/client/Croc.luau`, `src/client/Flock.luau` | their animations (`Puppet.luau` moves the pieces) |
| `src/client/Bay.luau` | the gate, the clock on the wall, the waves and the swim rings |
| `src/client/River.luau` | the shutters, the dark moments and the water in Penguin River |
| `src/client/Ending.luau` | the little films when you get out |
| `tools/build.luau` | packs everything into `SoggysSplashPark.rbxl` (`lune run tools/build`) |
| `tests/` | plays the game in a pretend Roblox: `lune run tests/hunt`, `lune run tests/play you` (or `him`, `run`, `older`), `lune run tests/night clock` (or `swim`, `out`, `dawn`, `friends`), `lune run tests/penguins still` (or `walk`, `back`, `outside`, `scare`, `soggy`), `lune run tests/lobby pads` (or `friends`, `travel`, `arrive`, `screen`, `studio`) |

`lune` is a free program that runs Roblox code outside Roblox: https://github.com/lune-org/lune
