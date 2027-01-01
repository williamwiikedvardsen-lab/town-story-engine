# Slapshot Legends 🏒

Et Roblox-spill: 3 mot 3 ishockey med superkrefter.

**Spille:** åpne `SlapshotLegends.rbxl` i Roblox Studio og trykk **Play**.

| Knapp | Gjør |
|---|---|
| WASD | Gå på skøyter |
| Hold og slipp venstre museknapp | Lad og skyt dit musa peker |
| E | Sentre |
| F | Takle |
| Q | Superkraft |

**Endre tall** (fart, sjanser, kamptid): `ReplicatedStorage > Shared > Config` i Studio, eller `src/Config.luau` her.

Bygge og teste med [Lune](https://github.com/lune-org/lune), fra denne mappen:

    lune run tools/build       # lager SlapshotLegends.rbxl av src/
    lune run tools/test_sim    # roboter spiller hele kamper
    lune run tools/test_game   # kjører spillkoden i et liksom-Roblox
