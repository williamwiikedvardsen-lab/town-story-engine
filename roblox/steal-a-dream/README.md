# Steal a Dream

A Roblox game. Take a dream from a sleeping puppy, run home before it catches you, and pop the bubble to see what's
inside. Level 1 (Cozy Bedroom) is built. Levels 2 to 6 are planned in the settings.

## Play it

1. Install **Roblox Studio** (free) from create.roblox.com and sign in.
2. Open **StealADream.rbxl** (double-click it).
3. Press the **Play** button at the top, or F5.

## Put it on Roblox

1. In Studio: **File > Publish to Roblox**.
2. Set the biggest server size to **6 players**, because the map has 6 bases.
3. To save progress, turn on **Enable Studio Access to API Services** in Game Settings > Security. Until the game is
   published, the Output window says "Progress is NOT being saved yet". That is normal.

## Change things

Almost every number is in `src/shared/Config.luau`: speeds, prices, luck, pay, mutations.

| file | what it does |
|---|---|
| `src/shared/Config.luau` | all the numbers |
| `src/shared/Rules.luau` | luck, pay and training math |
| `src/shared/Models.luau` | what every character, hat and shoe looks like |
| `src/shared/Poses.luau` | every animation |
| `src/server/` | the real game: chasing, paying, shop, saving |
| `src/client/` | what players see: animation, effects, screen |
| `tools/world.luau` | the map |
| `tools/build.luau` | packs everything into `StealADream.rbxl` |
| `tests/` | plays the game with pretend players to check it |

Building and testing use [Lune](https://github.com/lune-org/lune) (`cargo install lune --locked`), run from this folder:

```
lune run tools/build
lune run tests/game
lune run tests/looks
```

**Careful:** `tools/build` replaces `StealADream.rbxl`. If you changed the map by hand in Studio, save that under another
name first.

Sounds are simple ones that come with Roblox. Swap them in `src/client/Fx.luau`.
