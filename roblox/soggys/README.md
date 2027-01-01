# Soggy's Splash Park

A scary Roblox game. You are locked inside an old water park at night, and the duck on the podium is not a statue.

This is the first piece: one pool, one giant slide, one monster. There is no goal yet. Just survive.

## Play it

1. Install **Roblox Studio** (free) from create.roblox.com and sign in.
2. Open `SoggysSplashPark.rbxl` (double-click it).
3. Press **F5** (or the blue Play button). The 3D models take a few seconds to load.

| key | what |
|---|---|
| W A S D and mouse | walk and look (scroll in all the way to see through your own eyes) |
| Shift | run (you get tired) |
| F | flashlight |
| E | hide in a cabin, and come out again |

Phones get buttons on the screen instead.

If it says the models could not load: in Studio open **Game Settings > Security** and turn on
**Allow Mesh / Image APIs**. You also need that switch when you publish the game.

## How Soggy thinks

- Your flashlight helps you see, and it helps **him** see you from much farther away.
- He hears you run.
- If he did not see you go into a cabin, he will not find you. If he did, he opens the door.
- He follows you up the tower. He also follows you down the slide.
- If you stay quiet for too long, he comes closer to look for you.

## Change things

Easy numbers (speeds, how far he sees, sounds) are in `src/shared/Config.luau`.

| path | what |
|---|---|
| `art/soggy.py`, `art/park.py` | the 3D models, made with code (`art/kit.py` has the tools) |
| `art/make_models.py` | makes `art/models.json` and `art/layout.json` (needs `pip install bpy numpy`) |
| `art/thumbnail.png`, `art/icon.png` | the big picture and the small icon for the game's page on Roblox (made with ForgeGUI) |
| `art/poster.py`, `art/pictures.py` | make the old posters and the title picture, and pack them for the game |
| `art/check_sides.py` | makes sure no model is inside out |
| `art/night.py` | draws pictures of the park, or of moments saved by `tests/pictures` |
| `src/server/Hunter.luau` | Soggy's brain |
| `src/client/Duck.luau` | Soggy's animations |
| `tools/build.luau` | packs everything into `SoggysSplashPark.rbxl` (`lune run tools/build`) |
| `tests/` | plays the game in a pretend Roblox: `lune run tests/hunt`, `lune run tests/play you` (or `him`, `run`, `older`) |

`lune` is a free program that runs Roblox code outside Roblox: https://github.com/lune-org/lune
