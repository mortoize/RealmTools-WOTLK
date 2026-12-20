# RealmTools 0.6.4-RC1: szerverfelismerés és helyreállítás

A 2026-12-20-i forrásalapú javítási terv megvalósítása külön `fix/server-capability-refresh` ágon. A kiinduló saját main ab853a3421e7984093cb886f0c59e08e2b342248, verziója0.6.3-RC1. A javítás a felhasználó által elfogadott0.7.0-RC1 kiadás része; az eredeti0.6.4 jelölt és bizonyítékai történetileg megőrzöttek. Részletes natív kliens-/szerverelfogadás külön.

## Megvalósított működés

- A nyitott vagy kért PB/FF/DM/GM oldal lejárt jogadatát egyetlen összevont, csak olvasó kéréscsomag frissíti. Foglalt broker mellett egy függő igény marad; író művelet nem ismétlődik.
- A korábbi űrlap és beviteli fókusz megmarad. A frissítés alatt a működési terület nem kattintható állapotjelzést kap; a küldés előtti friss jogellenőrzés továbbra kötelező. Az új navigáció elsőbbséget kap a késői régi válasszal szemben.
- A PB runtimeReady=false és a PB/DM not_ready állapot külön inicializálás. Egy felhasználói megnyitás után legfeljebb három sajátstátusz-olvasás indul2/5/10 másodperces késleltetéssel,120 másodperces batch-határral. A szállítás35 másodperces timeoutja külön marad. Bezárás/Stop/identitásváltás megszünteti az ütemezést. Új, kifejezett megnyitás új korlátos próbát enged.
- A lejárt adat, kezdeti ismeretlenség, szerveres/helyi kikapcsolás, saját jog megtagadása, inicializálás, nem támogatott válasz és kapcsolati hiba külön állapot. A sikertelen frissítés nem indít végtelen próbálkozást.
- A Modulok oldal másolható diagnózisa fix állapotkódot, adatkort és utolsó sikeres megfigyelés korát mutatja. Nincs benne accountazonosító, név, nyers parancs vagy privát válasz; a másolóablak bezáráskor ürül.
- A megszűnt `stance` parancs kikerült az encoderből és választóból. A korábbi vázlatot nem alakítjuk át másik parancsra; új választás szükséges.
- A follow és addclass mai mozgási viselkedése, valamint a Playerbot chat/core GM/open-world admin summon különbsége bekerült mind a tíz súgóba. A talent build, AI-stratégia, felszerelés és raid assignment továbbra külön adat.

## Szerződések és határok

Az elfogadott Core/PB/FF/DM forráspineket és fájlhash-eket a `Development/server-contracts.json` egyesíti. Az FF jelenlegi master fájltartalma egyezik az addon korábbi ismert forrásával; a lapos JSON, a32 rekordos accountnapló és a natív job/recovery-azonosítás nem változott. A profiles válasz nem bizonyítja az Enable/Preparation.Enable/AllowBots configot vagy a célpont alkalmasságát.

A DM.Use és groupCoverage, a csoportgeneráció, a saját run hint és a kilépés/jutalom/belépés eltérő natív feltételei megmaradnak. A statikus difficulty/theme lista referencia; a nyitott NPC valódi menüje az aktuális kliensoldali kínálat. Nincs új sajátfutás-DTO vagy kitalált sessionlista.

Az InspectData inspect-sora/tárolása, a GearLens GS/GLS-számítása és az MRC invitation-tulajdona változatlan. Az új AccessRecovery csak RAM-adatot tart; a saját SavedVariables-nevek és sémák nem változnak. Wrath API-jelenlét vagy LuaJIT nem helyettesíti a natív szerverjogot.

## Ellenőrzés és elfogadás

A `test_access_recovery.py` az aktuális addon teljes TOC-ját futtatja külön Lua5.1 és LuaJIT motoron. A fix szerverválasz-fixture a natív C++ help- és státuszkód alapján készült, szándékosan korlátozott RBAC-nézettel; nem a kliens katalógusából generálódik, és nem élő Monster-capture.

Az új próbák a többszörös lejáratot, foglalt brokert, fókusz/vázlat megőrzését, PB/DM inicializálást, próbakeretet/deadline-t, helyi tiltást, jogvisszavonást, hibás választ, Stop/bezárás/reset és késői navigáció versenyét, a stance kivezetését és a diagnózis adatvédelmét ellenőrzik. A forrás és a tényleges ZIP teljes regressziója, a Lua-fordítók és a rögzített ElvUI-peer külön kiadási kapu.

Natív próba: belépés után PB/FF/DM megnyitása; nyitva hagyott ablakban31/62/124 másodperc körül frissítés és lapváltás; beírt név/mező megőrzése; saját botvezérlés; DM-csoportváltozás és kilépés; FF natív üzleti válasz. Játékbeli művelet csak a felhasználó által indított próbában történik. A mostani munka nem telepítés, szerverbuild, deploy vagy újraindítás; a futó Monster állapota nincs újra igazolva.

Az elkészült jelölt elfogadása után a közös WotLK-szabályok szerinti main-integrálás, integrált ellenőrzés és verziózott Release következik. A kiadási csatorna a teljesített elfogadási kapukat követi.
