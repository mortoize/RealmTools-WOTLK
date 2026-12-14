# 0.6.0-RC1: automatikus elérhetőség és korlátozott PB/DM adminisztráció

Az elfogadott R11/R12 terv addonoldali megvalósítása. A szerver, Core, modulok, konfiguráció és adatbázis nem változik. A játék indítása és irányítása a felhasználóé. Natív kliens-/szerverelfogadás továbbra függő; az offline Lua5.1- és valódi peer-kódot használó teszt nem helyettesíti.

## Automatikus felület

- Belépéskor kapcsolat, saját PB/DM hozzáférés, saját rang és natív, jogszűrt parancslista olvasása fut. A saját account-lekérdezés esetleges privát kimenete nem kerül exportba vagy megjelenített eredménybe.
- Nincs Player/GM/Admin szerepválasztó. A korábbi `gmView` mentés nem ad és nem vesz el jogot. A checkbox kizárólag az igazolt `.gm on/off` kapcsoló; a kikapcsolt GM mód mellett a megadott eszközök megmaradnak.
- Ugyanaz a kapu szűri a fület, lapot, műveletet, keresést, kedvencet, gyorslinket, általános űrlapot, botbart, slash megnyitást, Prepare/Execute és a küldés előtti lépést. Üres szülő eltűnik; átmeneti célpont-/combat-/online akadály tiltott, indokolt gombot adhat.
- A jogadat karakterhez/realmhez kötött,30 másodperces RAM-adat. A natív parancs adatbázisban felülírt joga is számít. A látható alparancság nem igazolja a szülő alapértelmezett végrehajtóját. A katalógus csak megnyitva bontja tovább a ténylegesen látható ágakat, legfeljebb16 opcionális függő olvasással.
- Lejárt adatnál az eredeti változatlan kattintás olvasó jogfrissítést kaphat. Célpont-, actor-, input-, lapváltás, combat vagy Stop törli a folytatást. Korábbi bizonytalan módosítás nem ismétlődik. GM kapcsolásnál sincs kézi Check connection követelmény.
- FF Apply/olvasás és adminisztrátori Reserve/Restore külön szűrődik. Az FF hiánya nem kapcsolja ki a Class-csapatépítőt. Korábbi FF-terv elvesztett joga leállítja a szándékot; FF nélküli folytatáshoz új terv kell.

## Botkészlet

PB.Use saját csapatot enged; a globális Botkészlethez ettől külön igazolt operátori elérés szükséges. A lista online/offline botokat olvas,20 sort lapoz, legfeljebb3 lapot tart RAM-ban. Szűrők: név, állapot, típus, account, master, Class, faction, Level-sáv, map/zone, tartós beléptetési tiltás, rendezés. A cursor60 másodperces, actor/realm/pillanatképhez kötött; változó szűrőhöz új lista kell.

A részletlap friss alapadatot és külön kérésre AI-adatot ad. Pontosan négy új író művelet van: beléptetés, kiléptetés, idehívás és feltámasztás. Nem random beléptetésnél a jelenlegi karakter a master; random bot önállóan is beléphet. Emberi kliens, hiányos azonosság, elavult session vagy folyamatban lévő belépés/kilépés nem kezelhető. Tartós hold tiltja a beléptetést. Idehívás/feltámasztás csak online, nyílt világbeli boton érhető el. A művelet nem jelent saját csapattagságot és nem tesz botot a botbarra.

Nincs új bulk/hold/assign/release/resetai/selfoff központ vagy teljes auditfelület: ezek az adminisztrációs/SOAP oldalhoz tartoznak.

## Moduljogok és DM

A Moduljogok lapon PB/DM választható a ténylegesen támogatott, engedett névterekből; egy accountnév vagy `id:szám` írható be. Előbb pontos account-státusz kell. A hatályos hozzáférés, helyi realm-engedély és helyi tiltás külön látszik. A megadás/visszavonás kizárólag a realm helyi engedélyét kezeli; öröklött/globális jog vagy tiltás nem módosul. Az operátor és célpont rangját a natív szerver ellenőrzi.

DM saját hozzáférés és csoportfedezet külön adat. Csoportváltozáskor a fedezet azonnal ismeretlen,0,5 másodperces összevonás után új olvasás fut; régi csoportválasz nem állíthatja vissza. Jogosult kapcsolódó emberi csoporttag adhat vendégelérést; nem kell vezetőnek lennie. Fedezetvesztés után az új belépést/szintet a natív szabály blokkolja, a megszerzett jutalom és kilépés megmarad. Nincs kitalált szponzornév, teljes futáslista vagy élő sajátfutás DTO.

## Nyugták, tárolás, korlátok

A natív deferred válasz rendszerchatben,240 bájtos UTF-8 darabokban érkezik; az addon ACK/OK csak a szállítás nyugtája. A feldolgozó legfeljebb128KiB/640 darabot fogad,35 másodperces határidővel, beillesztett sortörés nélkül. Szigorú schema/realm/actor/target/request/payload/identity ellenőrzés választja el a nyugtát a kész eredménytől. FF régi, lapos protokollja külön marad.

Az access kezdeti queued-válasza csak operation ID-t ad: a részletes, pontos kérés-/account-/payload-/actor-egyezésig nem igazolt. PB kiléptetés csak karakter- és AI-mentési nyugtával kész. Hibás vagy hiányzó nyugta nem lesz siker. A rendszerchatnek nincs univerzális nonce-a, ezért tökéletes korrelációt nem állítunk; általános, nem korrelált író hiba bizonytalan marad.

Saját account DB schema1 alatt külön ABI1 `adminOperations`/`adminSerial` ág, legfeljebb16 minimális saját rekorddal. Accountnevek, nyers parancsok, teljes válaszok és szerverlisták nem mentődnek. Feloldatlan rekord nem dobható el a kapacitásért. Jövőbeli/hibás séma megőrzött, az érintett írás tiltott. A32 rekordos FF-napló változatlanul külön marad. Normál reload/kilépés ment, összeomláskor az el nem mentett követés elveszhet.

Műveletenként legfeljebb7 olvasás indul2/5/10/20/40/80/125 másodpercnél; az ablak nyitásakor legfeljebb4 saját ismert művelet követése folytatható. Stop/bezárás a követést állítja le, natív törlést vagy visszagörgetést nem ígér. Késői válasz mentheti a nyugtát, de nem indítja újra a leállított figyelést. Nincs módosítás-visszajátszás.

Forrásalap: Core627ae8595ca9d72ba6113e699161c976e2e506af; PB95ceb358afcb240efca09d8dfe8732fd2febf2e5; DM0a97f93a661dc4172330fe5467c0a9069c646f48; FF1239791c0d7a55322200c3d9a40d3a577dcaef9b. Ezek olvasott szerződések, nem ebben a feladatban módosított szerverforrások.
