# R10 – FF, GM és Dungeon Master: natív visszajelzések alapján újratervezés

Dátum: 2026-12-13. Alap: 0.4.0-alpha4, `a945daeb8d9a1caad8ce2cfb8ed913e7797700bd`.

Státusz: **kutatás és javítási terv; megvalósítás még nincs**. Nincs szerverkód-, szerverkonfiguráció-, adatbázis- vagy játékfájl-módosítás. Nincs új kiadás/telepítés és WoW-indítás/irányítás. A szerveren kizárólag konfiguráció-/bizonyítékolvasás, SELECT/SHOW és olvasó FF list/status történt.

## 1. Mit igazolt az elemzés?

| Jelenség | Igazolt ok / bizonyíték | Következmény |
|---|---|---|
| FF Apply / Prepare elcsúszik | A `ReflowSections()` azonos felső pontra teszi a 42 egység magas, címkés Spec-mezőt és a 24 egység magas gombot. A címke 18 egység. | A gomb a címkéhez igazodik, nem a tényleges beviteli vezérlőhöz. Közös elrendezési hiba, nem FF-parancshiba. |
| Server Jobs nem a teljes készletet mutatja | Alapértelmezett `state="open"`, és a nézet megnyitásakor nincs automatikus listaolvasás. | Kész/lejárt feladatok rejtve; felhasználó üres vagy használhatatlan listát lát. |
| FF adatátvitel állítólag hibás | A mostani szerver három feladatot adott: két completed, egy expired. Mindhárom rekordot és a friss státusz JSON-ját elfogadta a változatlan addon. | A bizonyított listaok az alapértelmezett szűrés és a munkafolyamat. Nem állítunk általános JSON-inkompatibilitást. |
| „Refresh Status first. Only queued or reserved…” | A régi `ff.cancel` helyi naplóútvonal továbbra is külön, mindig kattintható UI-t kap. Más szabályt használ, mint az új szerveres `ff.server_cancel`. | Két párhuzamos működés, kézi frissítési kényszer, elavult státuszszöveg. A szerver bizonyos fel nem használt failed feladatokat is megszakíthatónak jelölhet. |
| Régi expired rekord mégis „nem jár le” | A natív `neverExpires=true` az aktuális modulpolitika része a régi rekordokon is. | A státusz elsőbbséget kap: expired esetén régi lejárt foglalás, nem aktív tartós foglalás a felirat. Apply eredetű kész feladat sem „foglalás”. |
| Apró hiba hatalmas ablakban | A Lua-modellben a tartalom magassága80, az ablak mégis360 UI-egység; a `LayoutWindow()` felülírja fix mérettel. | Tartalomhoz igazodó eredményablak kell; hosszú válasznál csak szükség esetén görgetés. |
| Search/Diagnostics vagy más oldal idegen hibát mutat | A `runtime.uiError` globális, a navigáció nem választja le a forrásműveletet. A katalógus megnyitása offline próbában nulla új csomag mellett megőrizte az előző hibát. | A képen is látható Playerbots-üzenet nem lehet az FF oldal aktuális hibája. Művelethez és munkalaphoz kötött visszajelzés kell. |
| Summon saját névre | Az addon elküldi a saját névvel is; a képen a szerver pontosan ezt utasítja el. | Ezt a biztosan értelmetlen esetet küldés előtt kell tiltani. Nem szerverhibaként kezelendő. |
| Szakma és normál receptek hiányoznak | Rangtanítás, Skill és receptek külön, részben eldugott füleken vannak. A receptek gomb `learn all recipes <szakma>`. | A jelenlegi gomb nem trainer-only: rangokat, teljes natív receptkészletet és max Skillt ad. |
| Roguelike csak ID-ket kér | Az addon nem használja fel a meglévő szerverprofil-katalógust. | A saját éles konfiguráció hat nehézségi sávját és kilenc témáját nevesített dropdownként kell megjeleníteni. |

A lemezen telepített érintett runtime-fájlok egyeztek a fejlesztési forrással; TOC-verzió:0.4.0-alpha4. A korábbi273 offline teszt ettől még nem natív felületelfogadás: a beviteli címkéhez képesti gombigazítást, a rövid eredményablak méretét és a tényleges használói feladatlistát nem védte megfelelően.

Az FF képen látható Death Knight Apply „uncertain” eredményének konkrét nyers válasza nincs meg. A szerveren most talált legújabb feladat Priest profil, ezért nem azonosítjuk a képen látható művelettel. A formátum és a jelenlegi lista ellenőrzött; a konkrét Apply-hiba oka továbbra külön vizsgálati pont.

## 2. Közös felületi és visszajelzési szerződés

Megmarad a jóváhagyott kompakt műhely: modulfülek, rövid bal oldali munkalaplista, egy aktív tartalom. A profil betűmérete nem csökken azért, hogy egy hibás elrendezés elférjen.

- Mezőcsoportok alatt külön műveletsor: másodlagos művelet balra, elsődleges jobbra, azonos függőleges alapvonallal. Az FF Apply/Prepare nem kerül címkés dropdownnal vegyes sorba.
- A közös cellaelrendezés kap explicit felső/vezérlő/alapvonal-igazítást; a többi érintett GM/DM sor is ebből épül. A mostani fix53 egységes szűrősorok helyett mért címke- és vezérlőmagasság kell.
- Rövid eredmény: méretezett kisebb ablak, természetes nyelvű műveletnév és cél, egyértelmű Bezárás. A már lefutott műveletnél nincs megtévesztő Cancel.
- Hosszú eredmény: a szélesség után mért szövegmagasság, a főablakhoz/viewporthoz korlátozott méret és csak túlcsorduláskor görgetősáv. Fontváltás és átméretezés újramér.
- Elsődleges tartalom a tényleges szerverindok; belső actionID, teljes parancs, csomagazonosító és feldolgozási adat összecsukható Részletekben. Érzékeny útvonalakon a jelenlegi maszkolás/lejárat megmarad.
- Kis visszautasítás a saját művelet mellett jelenik meg; nem kell minden hibához nagy modal és ismétlődő piros globális üzenet.
- A főablak méretét nem változtatja meg egy rövid toast vagy válasz. A külön eredményablak igazodik a tartalmához.

Visszajelzés belső azonosítása: actor + modul + munkalap + művelet + cél + műveletgeneráció. Az Előzmények megtartja az összes eseményt; másik modul hibája nem marad az új oldal hibasávjában. A globális legutóbbi eredmény külön, forrással feliratozva elérhető.

Külön esetek:

1. Helyi érvénytelen mező/cél: nincs küldés; az érintett mező mellett olvasható ok.
2. Natív visszautasítás: a szerver eredeti indoka marad az elsődleges tartalom. Hiányzó indoknál nem találunk ki jogosultsághibát.
3. FF üzleti hiba sikeres transport mellett: a JSON állapot/hibakód/üzenet alapján külön eredmény.
4. Hibás vagy másik profilhoz tartozó válasz: konkrét feldolgozási/célazonossági diagnosztika; nem egyetlen általános „uncertain”.
5. Timeout: bizonytalan hatás, nincs módosításismétlés. Mentett requestID/jobID alapján korlátos olvasó egyeztetés és elérhető eredmény.

## 3. FastForward: egyetlen teljes feladatlista

### Előkészítési űrlapok

Meglévő karakter: beírható név + Saját karakter, mellette olvasott Class; Level, felszerelésprofil, Spec/szerep. A fölös általános Selected player sor helyett FF-hez tartozó egyértelmű célválasztás. Lent Terv megtekintése és Alkalmazás.

Új karakter: account, Class dropdown, Level, felszerelésprofil, Spec/szerep; lent Előkészítés. A tartós foglalás működése egy rövid sorban. Nincs kötelező Preview vagy második jóváhagyás.

### Lista és szűrés

Egy munkalap neve: **Előkészítési feladatok**. A Server Jobs / Local Tracking választó megszűnik a fő használói folyamatban.

- Alapértelmezés: **minden állapot**, minden eredet. A szerver teljes, jogosultság szerint látható eredményhalmaza elérhető lapozva, nem csak az addon32 helyi rekordja.
- Megnyitáskor egyszeri automatikus olvasás, ha nincs friss, ugyanahhoz az actorhoz és szűrőhöz tartozó lista. A puszta render/fontváltás nem indít új kérést.
- Első sor: karakter/account keresés, Állapot, Class, Frissítés. Összecsukható további szűrők: külön account/karakter és eredet. A szerver saját `--account`/`--character`/`--state`/`--class`/`--kind` lehetőségeit kell használni; a látható20 sor helyi szűrése nem helyettesíti a teljes szerverkeresést.
- A vegyes keresőmezőben célválasztóval egyértelmű, hogy karaktert vagy accountot keresünk; nem találunk ki szerveroldali OR-keresést. Alapból karakter, külön accountmező a további szűrők között. A vázlat helyi mintaadat-szűrése csak szemléltetés.
- Legfeljebb20 sor/lap, szerveres `before` kurzorral. Sor: karakter/account, Class/Spec, Level/profil, állapot, utolsó frissítés. Találatszám és aktuális tartomány látszik.
- Egyesített listában a „helyben követett” csak jelölés. Szerverrekord nem kerül automatikusan SavedVariables-ba; a magánmetaadat továbbra RAM.
- A még nem egyeztetett helyi kérés külön megjelölt egyeztetési sor lehet. Nem számítjuk szerveres feladatnak, és nem írjuk át belőle a szerver találatszámát.
- A helyi Elfelejtés csak a követést törli; nem szerveres megszakítás. Részletekben/menüben marad, nem elsődleges rivális feladatkezelőként.

### Részletek és műveletek

Sorra kattintáskor automatikus, pontos jobID-s Status. Kompakt részletek, rövid állapot, eredet és profil; technikai ID/revízió külön. Előzmények saját lapozással, részleges régi audit egyértelmű jelzéssel.

- Friss `canCancel`/`canRetry`/`canRestore` és azonos feladat esetén egy kattintás végrehajt. Ezek üzleti állapotot/proofot jeleznek; nem állítjuk, hogy minden további RBAC-feltételt is igazolnak.
- Ha a státusz elöregedett: az addon automatikusan olvas, ellenőrzi a rögzített célt/szándékot, majd legfeljebb egyszer küld. Nem kér külön „előbb Status” gombnyomást.
- Célazonosság, actor, munkalap, szándék vagy releváns állapot megváltozásakor az el nem küldött művelet megszűnik. A friss állapot és az érthető ok látszik.
- Ha a művelet nem alkalmazható: nem aktív gomb + állapotra szabott magyarázat, például „A feladat már befejeződött.” A régi általános queued/reserved szöveg eltűnik.
- Egy művelet egy operationID; dupla kattintás összevonva. Stop, bezárás és késői válasz kezelése korrelált. Timeout után csak olvasó egyeztetés, soha automatikus Apply/Prepare/Retry/Restore ismétlés.
- Új, reserved eredetű foglalás: Nem jár le. Régi expired: Korábban lejárt; engedélyezett Restore külön. Completed/apply eredetű rekordhoz nem írunk tévesen aktív foglalást.

## 4. GM szakmák: rang, trainerreceptek és teljes készlet

Igen: a normál és a teljes recepttanítás **külön feladat**.

Javasolt állandó főnézet: Cél, Szakma, Rang, current/max Skill. A Szakma beállítása művelet mellett **Trainer receptek megtanítása a megadott skillig** opció, alapból bejelölve. Ez jól látható rész a műveletben, nem eldugott másik fül.

Külön receptműveletek:

| Művelet | Pontos jelentés |
|---|---|
| Rang megtanítása | Meglévő ellenőrzött rang-Spell; önmagában nem minden recept. |
| Skill beállítása | Külön current/max érték, a megadott szándék szerint. |
| Trainer receptek | A kiválasztott szakma traineradatokból összeállított, adott skillig tartozó receptkészlete; nem quest/drop/vendor-unió. |
| Összes recept + maxrang | A meglévő natív `learn all recipes <szakma>` teljes készlete és a parancs tényleges maxrang/Skill mellékhatása. Nem pusztán néhány extra recept. |
| Összes craft szakma (GM) | A `learn all crafts` önmagára ható, több szakmát érintő külön adminművelet; nem keverhető a kiválasztott szakma vagy másik cél műveletével. |

A natív „összes recept” is megőrzi a szerver saját érvényességi, Class/race és felülírt rangokra vonatkozó szűrését. A felirat nem ígér minden történelmi/érvénytelen SpellID-t.

### Trainer-only megvalósíthatóság szervermódosítás nélkül

A meglévő `learn all my trainer` **Class-trainer** művelet; nem általános szakmarecept-parancs. Nem használjuk helyettesítőként.

Az éles world adatbázisban3946, szakmakövetelményt hordozó trainer_spell sor van81 trainerhez,15 skillhez; ezek nem3946 egyedi receptet jelentenek. Fejlesztéskor ebből és az eredeti3.3.5a Spell/Skill adatokból verziózott, deduplikált klienskatalógus készíthető:

- TrainerId, SpellId, ReqSkillLine/Rank, ReqLevel, ReqAbility-k; trainer Class/race/Spell-előfeltételek;
- tanító wrapper és ténylegesen tanult Spell szétválasztása, ranglánc és normál receptforrás megőrzése;
- meglévő `learn <spell>` parancsok, soros és leállítható GM-munkafolyamatban;
- saját karakteren ismert Spell/skill/level alapján kihagyás; másik célnál csak a ténylegesen elérhető információ használható;
- a jelenlegi `character check profession` skillértékeket ad, nem teljes Spellbookot és nem minden trainerfeltételt. Ismeretlen előfeltételt nem állítunk igazoltnak;
- a GM katalógus szerinti tanítás nem azonos a natív trainer vásárlási folyamatával: árak, NPC-kapcsolat és tetszőleges szerverhook nem rekonstruálható pusztán kliensből. Eltérő szerverhez ellenőrzött katalógusprofil kell;
- nincs játék közbeni SQL vagy szerveroldali kiegészítés. Normál rangbeállítás nem tanítja meg véletlenül a teljes drop/vendor/Quest készletet.

Sorrend: rang → szükséges Skill → megfelelő trainerreceptek. Soronkénti eredmény és előrehaladás, Megállítás, részleges eredmény jelölése. Nincs rollback- vagy atomikusságígéret. A natív SELF-célzás megmarad; a teljes köteg ugyanahhoz a célhoz kötött és célváltáskor leáll. A broker soros; a köteg kap külön ütemezési plafont, nem tölti egyszerre több száz paranccsal a32-es sort.

## 5. GM keresés és diagnosztika

- A bal oldali név **Parancskereső**: a helyi katalógus keresése soha nem szerverkérés.
- A kiválasztott művelet saját űrlapot és konkrét előfeltételeket kap. A lekérdezések csak a saját Lekérés gombjukkal futnak.
- Üres kötelező mező, saját Summon/Appear, rossz enum/cél, hiányzó sessionID helyben felismerendő. A saját Summon/Appear gomb ilyenkor tiltott és magyarázott; a jogszerű SELF pénz/szakma/Talent ettől függetlenül megmarad.
- A szerveres elutasítások megmaradó eseteihez pontos eredmény és nyers válasz kell. Külön vizsgálandó a konkrét parancs, argumentumkódolás, cél és RBAC; a jelenlegi képekből nem állítjuk, hogy minden rejection oka azonos.
- Nem diagnosztizálunk módosító próbaparancsokkal. Hiányzó modul és jogosultsági elutasítás külön marad.

## 6. Dungeon Master: feladatok szerinti munkalapok

### Expedíció

Vezető/cél, Party5 / Raid10 / Raid25, Normal / Heroic / Mythic. Rövid összefoglaló és egy Indítás. Belépési feltételek natív eredményből; nincs mesterséges „minden készen áll” zöld státusz. A GM mód nem kapcsolódik át automatikusan: aktív GM-védelemnél rövid harcteszt-figyelmeztetés jelenhet meg.

### Roguelike

A saját telepített konfigurációból olvasott kínálat:

| ID | Nehézségi sáv | Level |
|---|---|---|
| 1 | Novice | 10–19 |
| 2 | Apprentice | 20–29 |
| 3 | Journeyman | 30–44 |
| 4 | Expert | 45–59 |
| 5 | Master | 60–69 |
| 6 | Grandmaster | 70–80 |

Témák: Beast Hunt; Dragon's Lair; Demonic Invasion; Elemental Chaos; Giant's Keep; Undead Rising; Humanoid Stronghold; Mechanical Mayhem; Random Chaos. Külön Véletlen téma választás értéke0, amelyet a szerver támogat, a mostani addon viszont a minimum1 ellenőrzéssel kizár.

Főmezők: vezető, névvel jelzett nehézségi sáv, téma. ID-k csak technikai részletekben/egyedi szerverprofilnál. A kezdő nehézségi sáv nem ugyanaz, mint a futás közben emelkedő Roguelike tier. A növekvő nehézség és az Affixküszöbök rövid súgója elérhető: a jelenlegi profilban3/7/10; nem ígérünk előre konkrét véletlen Affixot vagy helyszínt.

A katalógus adatprofil, nem kitalált élő API. A `.dm status` csak a nehézségek/témák darabszámát adja, a név–ID párokat nem. A saját éles konfiguráció most ellenőrzött; publikus addonban más konfigurációhoz explicit adatprofil/ellenőrzött import szükséges. A darabszám-egyezés nem bizonyít teljes konfigurációegyezést.

### Aktuális futás

Be / Ki (haladás megtartása), Lezárás, ismert futás rövid állapota. Részletekben az ismert Run/Session ID, skálázás és nyers inspect-válasz. Saját és másik játékos futása nem keveredik.

A meglévő natív `dm end` sessionID nélkül is tud dolgozni, de a saját futást keresi először, csak utána a kijelölt játékosét. Ezért nem készülhet megtévesztő „kijelölt futás lezárása” gomb puszta `.dm end` paranccsal, ha saját futás is létezhet. Saját expedícióhoz a megfelelő natív player művelet, másik futáshoz pontos azonosító kell. Csak friss, pontos válaszhoz kötött sessionazonosság használható; globális darabszám nem saját futásállapot.

### NPC és rekordok

Csak a ténylegesen megnyitott The Dungeon Master párbeszéd adhat aktuális műveleteket/statisztikát/rekordot. Az eredeti NPC GUID/menu-generációs védelem megmarad. Egy átlátható panelen a natív szöveg és a natív választások; nem második általános parancskatalógus.

### Adminisztráció

Modulállapot, natív aktív darabszám, csoporthatókörrel jelölt Cooldown-törlés és elkülönített konfiguráció-újratöltés.

**Valódi korlát:** a jelenlegi `.dm list` kizárólag aktív darabszámot ad. Nincs teljes futásfelsorolási API. Szervermódosítás nélkül csak az addon által ténylegesen megfigyelt saját/indított futásokat és a kézzel megadott session vizsgálatát szabad megjeleníteni; „teljes szerveres futáslistát” nem ígérünk.

## 7. Performancia és tulajdonosi határok

- Egy aktív parancs; nincs háttérben teljes FF-lista- vagy DM-polling.
- Jobs-megnyitás és releváns explicit szűrőváltás egy-egy korlátos olvasás; azonos kérések összevonva, elavult válasz generációval eldobva. Gépelésnél csak debounce/Enter után kérünk, nem karakterenként.
- Oldalméret20; nem töltjük memóriába előre a teljes szerver-adatbázist. Minden találat elérhető lapozva.
- Ugyanazon szűrő lapjainak/részleteinek korlátos RAM-cache-e és widgetpoolja. Nincs végtelen böngészési előzmény-cache.
- Nincs frame-enkénti újramérés: új tartalom, font-/méretváltozás után egyszeri/debounce layout. Az aktív köteg kivételével nincs új OnUpdate.
- Gépelés, dropdown és fókusz nem vész el háttérválasztól. A lapozás és szűrés nem változtatja meg észrevétlenül egy függő módosítás célját.
- Protected/SELF attribútum- és geometriaszabályok combatban megmaradnak. Nem vesszük át InspectData/GearLens/MRC feladatait, nem írunk idegen SavedVariables-ba.

## 8. Megvalósítási sorrend és elfogadás

1. Közös visszajelzések és elrendezés: címke/vezérlő alapvonal, tartalomhoz mért eredményablak, forráshoz kötött hibák, saját Summon/Appear tiltás.
2. FF lista és életciklus: egy lista, all alapállapot, automatikus első betöltés, kurzorok, részletek és automatikus friss státuszkezelés. A régi helyi Cancel felület megszüntetése.
3. Szakmamunkalap és ellenőrzött trainerkatalógus: külön normál/teljes mód, pontos mellékhatások, soros és leállítható köteg.
4. DM munkalapok és ellenőrzött nehézség-/témaprofil, megfigyelt futásállapot és NPC-tulajdonosi útvonal.
5. Aktuális kézikönyvek, új regressziók és csomagellenőrzés; később külön felhasználói natív próba. Most nincs publikálás/telepítés.

Kötelező ellenőrzések a majdani javításhoz:

- FF mindkét űrlap elsődleges gombja a vezérlőkhöz igazodik13/16/20 profilfonttal, kis/nagy ablakkal.
- Üres/1/20/21/nagy találatszám, completed/expired alapból látható, szűrés az egész szerverhalmazon, oldalhatárok és frissítés.
- Régi helyi kérés és szerveres job korrelációja; nincs kettős Cancel és nincs kézi Status-előfeltétel. Unchanged/changed cél, időtúllépés, dupla kattintás, tiltott művelet és késői válasz.
- Rövid/tördelt/hosszú eredményablak: valódi fontmérés, maximum méret, görgetősáv szükség szerint, Bezárás-felirat.
- Helyi katalóguskeresés nulla csomaggal; FF → GM → DM oldalváltás nem örököl idegen hibát; saját Summon/Appear nulla módosító csomag.
- Trainer-only készlet nem tartalmaz drop/vendor/Quest-only receptet; wrapper/rang/prerequisite és célguard; all-recipes pontos natív parancs és mellékhatás.
- DM nevesített mapping és theme0; saját/named/ID-s futás külön; NPC menüváltás és csoporthatókör; nincs kitalált teljes futáslista.
- A mostani natív list/status/history adatokból anonimizált, megőrzött regressziós esetek. A screenshotbeli konkrét DK-válaszhoz külön érvényes hibaosztályozás kell, nem nem kapcsolódó Priest-rekordból következtetés.

Offline modell és HTML-vázlat nem natív klienselfogadás. A tényleges képernyős/font/caret/combat/taint és karakterhatás ellenőrzése továbbra a felhasználó által indított játékban történhet; az addon telepítése önmagában ezt nem igazolja.

## 9. Források és kutatási bizonyíték

Addon: `UI/FastForward.lua`, `UI/FastForwardManagement.lua`, `UI/Window.lua`, `UI/Workspaces.lua`, `UI/GM.lua`, `UI/ServerModules.lua`, `UI/NativeForms.lua`, `Modules/FastForwardJobs.lua`, `Modules/FastForwardManagement.lua`, `Modules/GM.lua`.

Olvasott natív forrás: Core `cs_learn.cpp`, `Trainer.cpp`, `cs_character.cpp`, `Chat.cpp`; FF `1239791c0d7a55322200c3d9a40d3a577dcaef9b` `FFPreparation.cpp`; DM `cd8150584b930f8c164b2876d273c6d10917f4c2` `dm_command_script.cpp`, `npc_dungeon_master.cpp`, `DMConfig.cpp`, `RoguelikeMgr.cpp`; a telepített `mod_dungeon_master.conf` kiválasztott adatprofil-mezői.

Magánadatot is tartalmazó nyers natív referencia kizárólag a publikus repón kívüli `_Knowledge/RealmToolsR10Research_20261213` könyvtárban marad. A nyilvános terv csak összesítéseket és nem érzékeny konfigurációs neveket tartalmaz. E könyvtár `offline-findings.json` és `live-analysis.json` állománya rögzíti a változatlan addonon végzett megfigyeléseket. A kattintható vázlat mintaadatokkal, kizárólag helyi felületi interakcióval dolgozik.
