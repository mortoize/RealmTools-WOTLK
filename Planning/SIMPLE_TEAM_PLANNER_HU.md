# Egyszerű, pontos csapattervező —0.8.0-RC1

A felhasználó szerint a korábbi Team plan nem követte a módosításokat, és jelentősen egyszerűbb szerkesztőt kért. A régi felület külön Class-kvótát, szerepkvótát és újragenerált slotsorszámhoz kötött Spec-editeket tárolt. A matcher ezekből újraosztotta a csapatot; a felület több egymásra utaló lapból állt.

## Felület és egyetlen terv

- Egy Class/Spec/darabszám táblázat, közvetlen szerkesztéssel, sor hozzáadásával/törlésével. A szerepek száma a választott Spec-ekből következik. Gépelés közben friss összesítés, fókuszvesztés és külön „újratervezés” nélkül. Hibás vagy nem teljes létszámnál a végrehajtás nem elérhető.
- A saját karakter külön egy hely. Class, aktív Talent group és három Talent-fa ponteloszlása eredeti helyi WotLK API-ból olvasott; nincs inspect, hálózat vagy karakterátállítás. Hiányzó aktív-group API esetén a legacy első group működik. Hibás/hiányzó/0 pontos/döntetlen adat nem ad kitalált Specet. Feral elsődleges fa nem különíti el megbízhatóan Bear/Cat célját: kézi választás szükséges. A kézi tervezett override megmarad, a „Saját Talent újraolvasása” visszaállítja az automatikus felismerést.
- A kért Raid10 minta kilenc további hely: Marksmanship Hunter, Shadow Priest, Balance Druid, Protection/Retribution/Holy Paladin, Restoration Shaman, Demonology Warlock és Blood DK. A DBK sort Blood tanknak értelmezzük. Minden sor tovább szerkeszthető. A saját Talenttől függ a teljes Tank/Healer/DPS összesítés; a minta nem állítja át a játékost.
- Party5/Raid10/Raid25 külön szerkesztett listája a munkamenet RAM-jában megmarad. Minta csak kifejezett betöltéskor kerül vissza. A régi Class/role-elosztás API-ja a korábbi belső kompatibilitási és őrtesztekhez megmarad; az új UI pontos sorlistából hajt végre, sorszámhoz kötött Spec-editek nélkül.

## Meglévő tagok és végrehajtás

A meglévő emberek és botok megfelelő Class/Spec-tervhelyet foglalnak, nem kapnak még egyszer behívást. Több azonos Class-spec lehetőségnél a tervezett Specet egyértelműen ki kell választani. Ez nem igazolja és nem módosítja a meglévő tag Talentjét, AI-ját vagy felszerelését. Új, natív csoport- és botnévsorral igazolt GUID pontosan a már választott tervsor szándékát kapja meg.

A terv immutábilis slotsorrendet és a teljes aktuális draft aláírását/revízióját rögzíti. Szerkesztés, identitás-/Talent-/csoport-/combat-változás leállítja az el nem küldött munkát. A meglévő single-flight broker, friss jogosultság, vezető/instance/DM-korlátok, raidkonverzió, natív GUID/Class-visszaolvasás és tartós bizonytalansági rekord marad. Nincs módosításismétlés vagy visszagörgetési ígéret.

Az opcionális FastForward az új botok pontosan kiválasztott Spec-jét/Level/felszerelésprofilját használja, a meglévő Preview/GUID/engedély/szervereredmény őrökkel. Kikapcsolt előkészítésnél csak Class szerinti behívás történik: a Spec terv marad, Talent/AI/gear nem változik. Ez a felületen és az összesítésben is szerepel. A meglévő Spec/felszerelés munkalap külön funkció marad. Nincs szerverkódváltozás.

## Accounts / World Bots Who

A régi World Bots Who a főablak névmezőjére küldött whisperes `who` parancsot; alapértelmezett saját névnél a GM saját magának írt. Most a World Bots a meglévő, jogosultságvédett natív admin botlistához vezet, ahonnan részlet választható. WHO whisper nincs ezen az útvonalon. Az általános botmegfigyelő is visszautasítja a saját nevet/GUID-ot, még küldés és rate-limit állapotírás előtt. A célzott másik bot WHO megfigyelése és szigorú válaszvalidátora megmarad.

## Ellenőrzés és kiadási állapot

44 célzott Lua5.1/LuaJIT eset: valódi TOC-ordered Lua, kérés szerinti Raid10, szerkesztés/újrarajzolás/méretváltás, minden Class Talent-fa mappingje, aktív group, Feral/hibás/hiányzó API, meglévő tagok/ambiguitás, friss GUID-szándék, küldés előtti revízió, leállítás, FF-pontos Spec, fókusz és offline oszlopkorlát, World Bots botlista és ön-Who tiltása. A régi UI-folyamtesztek az új vezérlőket használják; a pool ellenőrzése újrarajzolások közötti stabil keretszámot is követel. Natív kliensprimitívek modellek, nem játékbeli render/server/gear elfogadás.

Új feature/simple-team-planner ág saját mainből, történetőrző merge az előfeltétel fix/native-command-discovery ágról. Ez az RC2 javítást megőrzi a jelöltben, de nem jelenti mainbe integrálását vagy külön natív elfogadását. Kötelező teljes regresszió, pontos commit source/ZIP CI, ellenőrzött csomag és a korábban engedélyezett, zárt klienses mentett telepítés. Felhasználói elfogadásig nincs új main merge vagy Release.
