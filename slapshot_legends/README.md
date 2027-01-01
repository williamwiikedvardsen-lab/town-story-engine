# Slapshot Legends 🏒

Et Roblox-spill: 3 mot 3 ishockey med superkrefter, og en vinterby som lobby.

**Spille:** åpne `SlapshotLegends.rbxl` i Roblox Studio og trykk **Play**. Du starter i lobbyen: trykk **PLAY**, eller gå på en av platene foran stadion.

| Knapp | Gjør |
|---|---|
| WASD | Gå på skøyter |
| Hold og slipp venstre museknapp | Lad og skyt dit musa peker |
| R eller høyre museknapp | Løft pucken: saktere, men den flyr over køller og keeper |
| E | Med pucken: sentre. Uten pucken: be om pasning |
| F | Uten pucken: takle. Med pucken: flick. Pucken løftes over køllene, du skyter fart fremover og tar den igjen (kan stjeles i lufta) |
| Q | Superkraft |

**Etter et mål:** scoreren feirer, og så vises målet en gang til i sakte film.

**Mynter, rank og oppdrag:** du får mynter og poeng for mål, pasninger og seire. Mynter brukes i **GEAR** (køller, hjelmer, drakter, puckspor og feiringer). Poeng gir rank fra Bronze til Legend, og den vises over hodet ditt. **QUESTS** gir tre nye oppdrag hver dag. En spin har også 10 % sjanse for en ny feiring. 

**Mynter for Robux:** lag fire «Developer Products» på create.roblox.com (spillet ditt > Monetization > Developer Products) og skriv ID-numrene i `Config.COIN_PACKS`. Til da står det COMING SOON. Mynter kjøper utstyr og spins. Alle får 3 gratis spins én gang (`Config.FREE_SPINS`). Etter det koster en spin 950 mynter (`Config.SPIN_PRICE`), og du får 25 tilbake hvis du allerede har stilen. Spins er tilfeldige, så Roblox krever at alle sjansene vises (det gjør de), og i noen land kan man ikke kjøpe mynter til dette. Spillet spør Roblox om det selv. Husk å svare ja på spørsmålet om «paid random items» når du fyller ut skjemaet om spillet på create.roblox.com.

**Stilnivåer:** hver stil har sitt eget nivå, 1 til 10. Du får XP når du bruker superkraften, scorer, sentrer og spiller kamper. Hvert nivå gjør kraften 5 % større og lengre og ventetiden 2 % kortere. Fra nivå 4 lyser det under spilleren, på nivå 10 i gull. Du beholder nivået selv om du spinner bort stilen.

**Lag:** trykk **TEAM** for å lage et lag med navn, logo og farger, og be inn venner som er på samme server (opptil 8). Logoen vises på draktene og resultattavla, og kommentatoren sier lagnavnet. Trykker dere PLAY eller den gule sirkelen, havner venner på samme lag på samme side. Velger du rød eller blå selv, får du alltid det laget, hvis det er plass. Ellers står det TEAM FULL!

**Spilleren av kampen:** den beste danser på en pall etter kampen, mens de andre kaster hatter.

**Baner:** hver kamp spilles på et nytt sted: stadion, frossen innsjø, bytak eller piratskip.

**Minispill i byen:** gå til en av bodene og trykk E. **TARGET SHOOT** (skyt på blinker i 30 sekunder) og **ICE RACE** (to runder på skøyter, opptil 8 venner).

**Trening:** gå inn porten med **TRAINING** ved siden av byen. Fire mål på rad: to er tomme og to har keeper. Kraften din er klar igjen etter 3 sekunder. Trykk E (PUCK) for en ny puck, og gå ut døra eller trykk LEAVE. Ingen mynter her. Tallene står i `Config.TRAINING`.

**Navn og kommentator:** du velger et navn når du blir med, og kommentatoren roper det. Roblox lager stemmen mens du spiller. Replikkene ligger i `src/Commentator.luau`, og stemmen velger du i `Config` (`VOICE`). Hører du ingenting, må spillet publiseres til Roblox først (File > Publish to Roblox).

**Endre tall** (fart, sjanser, kamptid): `ReplicatedStorage > Shared > Config` i Studio, eller `src/Config.luau` her.

**Kodefiler:** `Sim` (hockeyreglene: skøyting, kollisjoner, puck, mål, roboter), `Rig` (spillerne og animasjonene), `Net` (pakker kampen til små meldinger), `Server` (kamper, lobby, lagring), `Client` (kamera, knapper, effekter), `HUD` (alt på skjermen), `Menus` (butikk, oppdrag, rank), `Progress` (mynter, poeng, kjøp), `Games` og `Arcade` (minispillene: server og skjerm), `Look` (bygger spillerne), `Rinks` (bytter bane), `Crews`, `CrewMenu` og `Logos` (lag), `Podium` (pallen), `tools/build` og `tools/rinks` (modellene og banene).

Bygge og teste med [Lune](https://github.com/lune-org/lune), fra denne mappen:

    lune run tools/build       # lager SlapshotLegends.rbxl av src/
    lune run tools/test_sim    # roboter spiller hele kamper
    lune run tools/test_game   # kjører spillkoden i et liksom-Roblox
    lune run tools/test_game - 200 - 140   # det samme med tregt internett
