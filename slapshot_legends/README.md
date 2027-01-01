# Slapshot Legends 🏒

Et Roblox-spill: 3 mot 3 ishockey med superkrefter, og en vinterby som lobby.

**Spille:** åpne `SlapshotLegends.rbxl` i Roblox Studio og trykk **Play**. Du starter i lobbyen: trykk **PLAY**, eller gå på en av platene foran stadion.

| Knapp | Gjør |
|---|---|
| WASD | Gå på skøyter |
| Hold og slipp venstre museknapp | Lad og skyt dit musa peker |
| R eller høyre museknapp | Løft pucken: saktere, men den flyr over køller og keeper |
| E | Med pucken: sentre. Uten pucken: be om pasning |
| F | Uten pucken: takle. Med pucken: drible til siden |
| Q | Superkraft |

**Navn og kommentator:** du velger et navn når du blir med, og kommentatoren roper det. Roblox lager stemmen mens du spiller. Replikkene ligger i `src/Commentator.luau`, og stemmen velger du i `Config` (`VOICE`). Hører du ingenting, må spillet publiseres til Roblox først (File > Publish to Roblox).

**Endre tall** (fart, sjanser, kamptid): `ReplicatedStorage > Shared > Config` i Studio, eller `src/Config.luau` her.

**Kodefiler:** `Sim` (hockeyreglene: skøyting, kollisjoner, puck, mål, roboter), `Rig` (spillerne og animasjonene), `Net` (pakker kampen til små meldinger), `Server` (kamper, lobby, lagring), `Client` (kamera, knapper, effekter), `HUD` (alt på skjermen), `tools/build` (modellene og banen).

Bygge og teste med [Lune](https://github.com/lune-org/lune), fra denne mappen:

    lune run tools/build       # lager SlapshotLegends.rbxl av src/
    lune run tools/test_sim    # roboter spiller hele kamper
    lune run tools/test_game   # kjører spillkoden i et liksom-Roblox
    lune run tools/test_game - 200 - 140   # det samme med tregt internett
