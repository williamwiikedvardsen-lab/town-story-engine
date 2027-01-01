# Slapshot Legends 🏒

Et Roblox-spill: 3 mot 3 ishockey med superkrefter, og en vinterby som lobby.

**Spille:** åpne `SlapshotLegends.rbxl` i Roblox Studio og trykk **Play**. Du starter i lobbyen: trykk **PLAY**, eller gå på en av platene foran stadion.

| Knapp | Gjør |
|---|---|
| WASD | Gå på skøyter |
| Hold og slipp venstre museknapp | Lad og skyt dit musa peker |
| E | Sentre |
| F | Uten pucken: takle. Med pucken: drible til siden |
| Q | Superkraft |

**Navn og kommentator:** du velger et navn når du blir med, og kommentatoren roper det. Roblox lager stemmen mens du spiller. Replikkene ligger i `src/Commentator.luau`, og stemmen velger du i `Config` (`VOICE`).

**Endre tall** (fart, sjanser, kamptid): `ReplicatedStorage > Shared > Config` i Studio, eller `src/Config.luau` her.

**Kodefiler:** `Sim` (hockeyreglene), `Server` (kamper, lobby, lagring), `Client` (kamera, knapper, effekter), `HUD` (alt på skjermen), `Gear` (hockeyutstyr), `tools/build` (modellene og banen).

Bygge og teste med [Lune](https://github.com/lune-org/lune), fra denne mappen:

    lune run tools/build       # lager SlapshotLegends.rbxl av src/
    lune run tools/test_sim    # roboter spiller hele kamper
    lune run tools/test_game   # kjører spillkoden i et liksom-Roblox
