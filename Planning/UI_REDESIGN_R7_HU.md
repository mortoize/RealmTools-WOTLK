# R7: a teljes Realm Tools UI újratervezése

Dátum: 2026-12-12. Állapot: a felhasználó által jóváhagyott terv, a 0.3.0-alpha1-ben megvalósítva; natív játékbeli elfogadás külön. A felhasználó a 0.2.0-alpha1 felületét elutasította: nem elég kompakt, nem áttekinthető, nem követi megfelelően a design guide-okat, és hiányzik a minimapikon. A funkcionális regressziók sikere nem UI-elfogadás. Ez a dokumentum felülírja a korábbi R6 elrendezési döntéseket; az action-, célpont-, jogosultság-, adatgazda- és protokollszerződések megmaradnak.

## 1. Ellenőrzött kiindulás és a szabályok

A futó World of Warcraft ablakról csak olvasó képernyőkép készült; játékbeli kattintás, parancs, újratöltés vagy telepítés nem történt. A kép privát helyi referencia: `_Knowledge/RealmToolsUIRedesign_20261212/native-alpha1-baseline.png`. A képen a főablak kb. 1380 x 945 képpontot foglal el az 1920 x 1080 felületből. Ez képpontbecslés, nem a WoW UI-egységeinek mérése.

| Tapasztalt probléma | Tervezési következmény |
|---|---|
| Nagy, lapos menüben keveredik a modul és a GM-feladat | Modulfülek + az aktív modul rövid navigációja |
| Állandó névmező, széles Selected és modulvizsgálat gomb | Feladathoz kötött célsáv; modulvizsgálat a Modulok oldalon |
| 65 egységes űrlapsorlépés, 90 egységes modulsorok, nagy fix szekciómagasságok | Tartalomhoz és profilfonthoz méretezett, általában 24–28 magas sorok |
| Súgómondatok és általános figyelmeztetések uralják a munkateret | Rövid, releváns inline jelzés; részletes magyarázat csukott részben/EC-súgóban |
| A képen a dropdownok aktuális értéke nem olvasható | Külön natív dropdown-szerződés és kattintásos renderellenőrzés szükséges; oka még nem bizonyított |
| Szinte minden felirat arany/sárga, sok nagy keret | Arany csak név/szakaszcím; rendes szöveg a profilból, kék kijelölés/fókusz |
| Erősen átlátszó munkafelület és játék mögötti elemek | Olvasható, natív ElvUI Default háttér a tényleges ablakon |
| Hiányzó minimap launcher | Kötelező, alapból látható saját launcher |

Irányadó: `D:/WotLK/Addons/AGENTS.md`; `_Knowledge/STANDARDS.md` 2026-11-27-es ElvUI/font/súgó elvei, 2026-11-29-es fókusz- és címes arany szakaszkeret-szabályai, 2026-12-09-es minimap- és márkanév-pontosításai. A GuildDKP és MRC natív megoldásai referenciák, nem új kötelező runtime-függőségek. A régi R2 launcher-menü ötletet a frissebb, gyorsmenüt tiltó szabály felülírja.

## 2. Ajánlott szerkezet: Kompakt műhely

Egy főablak, egy aktív munkalap, szükség esetén egy részletező. Alapméret: **900 x 560 UI-egység**, a tényleges UIParent/scale/profilfont alapján korlátozva. Ez javasolt kezdőméret, nem hardcoded garantált pixelszám. Kis képernyőn és nagy fontnál az elrendezés változik, a szöveg nem zsugorodik.

1. **Címsor, kb. 28:** kék Mortoize's + arany Realm Tools; valódi GM mód checkbox, kis Beállítások, Súgó és Bezárás gomb. Verzió és technikai kapcsolatadat nem állandó főcím.
2. **Modulfülek, kb. 28:** GM, Playerbots, FastForward, Dungeon Master, Továbbiak. A modulvizsgálat nem fő művelet. A helyi GM/Játékos nézet a megjelenést változtatja, nem ad jogosultságot.
3. **Modulon belüli navigáció:** kb. 152 széles, soronként 24–28 magas, tartós kék kijelöléssel. Csak az aktuális modul feladatai látszanak.
4. **Munkalap:** rövid cím, szükség esetén helyi célsáv, egy fő tartalomterület, alul az elsődleges művelet. A napi munkalap alapállapotban végiggörgetés nélkül érthető.
5. **Státuszsor, kb. 24:** aktuális művelet egy sorban; Leállítás csak tényleges saját aktív sor esetén; Előzmények külön megnyitható részlet.

Nincs kötelező dashboard. Nyitáskor az utolsó elérhető munkalap áll vissza, első indításkor Playerbots/Botok, illetve GM-nézetben Gyorsműveletek. A rejtett lap nem foglal méretet, nem frissül és nem indít szerverkérést. Jog- vagy képességvesztéskor a nyitott munkalapon olvasható ok és tiltott végrehajtás marad; a fókusz nem ugrik másik lapra.

Második, összehasonlítható változat: **Füles munkalap**. A modulokon belüli lapok egy rövid vízszintes sorban vannak, bal navigáció nélkül. Szélesebb listához jobb, több GM-aloldalnál kevésbé gyorsan áttekinthető. A két változat ugyanazt a funkciót és állapotot mutatja; nem két külön termék.

## 3. Navigáció és a teljes funkciókészlet helye

| Modul | Helyi lapok | Hosszú lista/részlet kezelése |
|---|---|---|
| GM | Gyorsműveletek; Karakter; Itemek; Szakmák; Világ és utazás; Csoportok/PvP; Üzemeltetés; Diagnosztika | Csoportos kereshető műveletlista + egy aktív típusos űrlap |
| Playerbots | Botok; Csapatépítés; Strategy; Világbotok; GM-nézetben Fiókok/admin | Névsor + kiválasztott bot részlete; az inspect nem külön főmenü |
| FastForward | Meglévő karakter; Új karakter; Feladatok | Egy profilűrlap, egy kompakt előnézet; külön feladatlista |
| Dungeon Master | Expedíció; NPC-párbeszéd; GM-nézetben GM-eszközök | Saját út és globális/session adatok szétválasztva |
| Továbbiak | Instance Tools; Treasure; Modulok | Csak valóban elérhető kliensműveletek; állapot és beállítás táblázatban |
| Közös | Előzmények; Beállítások; Súgó | Kérésre megnyíló napló; a beállítás/súgó natív EC-oldal |

A 709 meglévő action/route továbbra is elérhető. A GM-csoportokhoz tartozó natív katalógus, mezőtípus és actionID változatlan. Nincs 709 frame vagy 709 menügomb. A modulhoz tartozó natív út ugyanarra a saját moduloldalra mutat, nem duplikált második végrehajtóra.

Karakter alatt: adatok/állapot, Level, Talent/Spell/Aura, Quest/Achievement/Title, reputáció/honor, Pet, pénz és célzott reset/életciklus. Világ alatt: teleport/summon/recall, NPC/Creature, Gameobject, spawn/pool/event/worldstate/waypoint/path. Csoportok alatt: Party/Raid/Instance/bind/bossstate, Guild, PvP/Arena/BG/LFG. Üzemeltetés alatt: GM-mód/cheat, posta/kommunikáció, ticket/moderáció, account/RBAC, reload/cache/save/server/dump. Diagnosztika: lookup/list/help/debug/dev/packetlog/possess. Ritkább funkció sem tűnhet el a kompaktabb navigáció miatt.

## 4. Kontextus és műveletek

- Célválasztás csak célfüggő lapon: Saját / Kijelölt / Név. A Név mező csak név szerinti műveletnél látszik.
- Selected-only handlernél a natív kijelölés látható és küldéskor újraellenőrzött; nem fogad el egy régi beírt nevet pótlékként.
- Group/global/NPC/account hatókörnek saját rövid kontextusa van. Új karakter FF-foglalásánál nincs felesleges játékosnévmező.
- Lista egy sorának megnyitása nem módosít natív targetet és nem hajt végre parancsot. Checkbox a címzettkört változtatja, a név a részletet nyitja.
- Egy elsődleges gomb van az adott lépéshez. Rutin, célzott mozgásutasítás nem igényel újabb fölösleges modalt; a meglévő végrehajtó ellenőrzései továbbra kötelezők.
- Destruktív/tömeges/Spec- vagy gearmódosító művelet konkrét hatókörű áttekintést kap. A UI nem lazítja az action jogosultság-/actor-/GUID-/életkor-kapuit.
- A normál végrehajtás érthető nevet mutat; nyers parancs, handler, GUID és technikai válasz csukott Részletek alatt. Titkos mező és privát eredmény védelme megmarad.

## 5. GM munkalapok

**Gyorsműveletek:** legfeljebb 6 kedvenc + 6 gyakori művelet, rövid felirattal. Újraélesztés, appear/summon/recall és GM-mód csak a tényleges saját szerződés alapján. Nincs minden parancsot és állapotot felsoroló áttekintőkártya-rács.

**Itemek:** fent Név / ID vagy link + kereső + Keresés; középen 8–12 kompakt találatsor. A kiválasztott item neve, ID-je és mennyiségmezője ugyanitt, közvetlenül a Tárgy adása mellett; Elvétel elkülönített másodlagos művelet, megerősítéssel. Nincs teljes adatbáziskeresés gépelésre. A natív itemtooltip a valós linket adja, cache-hiánynál ID marad. Item set/javítás/inventory/bank/posta kapcsolódó feladatként nyílik, nem állandó hatsoros gombfal.

**Karakter/Level/Talent/pénz:** egyszerre egy feladat rövid formja. Abszolút Level és delta külön mód; Talent pont/reset/Pet/FF külön művelet. Pénznél Gold/Silver/Copper mezők egy sorban, előjeles copper-hatás alatta; a natív cap-hiba védelme megmarad. Biztonságos alternatíva a pénzposta; ismeretlen egyenleg nem jelenik meg nullaként.

**Szakmák:** Profession/Skill választó, Rang dropdown, cél és egy konkrét művelet. A 88 rank Spell továbbra külön van a current/max értéktől és a receptektől. Skillérték és Receptek külön feladat; nincs automatikus 450/450. Riding és Cold Weather Flying szabálya megmarad. A kiválasztott Alchemy/Engineering/stb. eredeti angol név marad.

**Teljes katalógus:** helyi feladat-/parancskeresés, keskeny csoportlista, egy kiválasztott típusos űrlap. Accountjelszó maszkolva; destruktív művelet külön megerősítéssel; szerveroldali fájlút nem kliens-filepicker. A forrásból ismert scope/selection/readonly/delegate marad az alap.

A keresés relevancia szerint rendezett: pontos feladatnév, konkrét műveleti alias, parancs, végül tág csoportegyezés. A pénz keresés először a Pénz munkalapot és a valódi money műveleteket kínálja, nem az összes modify parancsot. A csoportszintű alias nem nyomhatja el a konkrét találatot.

## 6. Playerbots

**Botok:** egy arany címes névsor, felette egy rövid toolbar: Csoport / Saját lista, helyi név/Class kereső és Frissítés. Alaposzlopok: jelölő, név, Class/Spec, állapot. Spec csak megfigyelt adattal; ismeretlen esetben ?. Megfigyelt/tervezett/irányítható és online állapot külön fogalom.

A lista alatt egyetlen műveletsor: címzettösszegzés, Follow, Stay, Flee; Attack külön és csak megfelelő egybot-/natív target-környezetben aktív. További vezérlés a kiválasztott bot részletében. Behívás, kiléptetés, leave/logout, Pet/Spell/item és Strategy megmarad, de nem mind látható minden pillanatban. A sor végi Részletek a névhez/GUID-hoz kötött, nem a pillanatnyi sorszámhoz.

**Botrészlet:** Strategy, felszerelés/Talent, InspectData és meghívás egy helyi részletezőben. Nem állandó harmadik oszlop. A külön GS/GLS, eredet/idő és részleges adat megmarad. Explicit inspect az InspectData natív sorába kerül, meghívás a kompatibilis MRC saját API-jára; hiánynál nincs rejtett feladatátvétel.

**Csapatépítés:** Party 5 / Raid 10 / Raid 25 jól látható méretválasztó, szerkeszthető Tank/Healer/DPS számlálók, rövid presetlista. Alatta kompakt Class/tervezett Spec/kvóta/meglévő/új táblázat; hosszú Raid25-lista egy viewportban, 8–12 poolozott sorral. A meglévő emberek és botok külön jelöltek és beleszámítanak. Nincs kitalált kész raid-subgroup elrendezés, ha a végrehajtó csak Class szerint toboroz.

A Class egy sor szerkesztésekor dropdown; a tervezett Spec szereppel együtt validált. Az FF opció csak új botokra vonatkozik, alapból kikapcsolt. Kiválasztása nem készít elő meglévő embert/botot. Elsődleges gomb Előnézet; annak konkrét áttekintéséből indul a soros hozzáadás. Futás közben az aktuális Class, valóban megfigyelt csatlakozás, kész/várakozó/hibás/függő állapot látszik. Stop nem rollback. Dungeon Master aktív pozitív hint továbbra blokkolja az építést.

**Világbotok/fiókok:** olvasó megfigyelés és GM-admin feladat külön. A who nem irányíthatósági vagy teljes spec/gear-igazolás. Random-bot, linked account, BG, GTask és PMon a tényleges típusos natív űrlapokon marad, server-log-only eredmény egyértelmű jelzéssel.

**Kompakt botbar:** opcionális, külön mozgatható kis sáv, világos címzettkörrel és négy fő utasítással. A főablak nélkül használható; nincs automatikus összes-bot scope. Protected gombkötés/mozgatás nem változik harcban; a meglévő nem védett műveletek tényleges kapui döntenek. A sáv nyitása nem indít inspectet vagy rosterpollt.

## 7. FastForward

**Meglévő karakter:** név beírós. Lekérdezett Class csak olvasható. Egy sorban Level és gearcél, utána a szerver által igazolt Role/Spec-pár egy választóban. Nem lehet Holy Talentet véletlenül Protection gearhez társítani. Profilolvasás/Spec-lekérdezés explicit; profilváltás az előnézetet érvényteleníti, szerverkérést nem indít.

**Előnézet:** egy kompakt összefoglaló és Itemek / Talentek / Statcélok / Gem-enchant helyi lapok. Alkalmazás előtt mindig látható cél, Level, tényleges Role/Spec, gearprofil és a régi gear mailbe kerülésének hatása. A hosszú Talentlista nem tölti ki alapból a teljes főablakot. A frissesség és a szerveres tervkorlát látszik; az expected-hash CAS hiányát nem lehet színnel kész garanciává változtatni.

**Új karakter:** account beírós, Class dropdown; nincs meglévőkarakter-dropdown. Role/Spec a választott Class szerveres listájából. Röviden látható: a karaktert a játékos hozza létre, a foglalás az első megfelelő belépéskor alkalmazódik. Teljes felszerelésterv nem állítható a még nem kötött karakterről. Elsődleges gomb Foglalás áttekintése.

**Feladatok:** legfeljebb 32 saját követési rekord kompakt táblázatban. Kijelölt rekordhoz Status, csak érvényes állapotban Cancel, és külön helyi Elfelejtés. Az Elfogadva/Várakozik/Foglalt/Kész/Bizonytalan/Ismeretlen külön felirat. Normál reload/logout mentési korlát és automatikus mutation-retry tilalma marad.

## 8. Dungeon Master és további modulok

**Expedíció:** a leggyakoribb Vissza az expedícióba és Ideiglenes kilépés két normál méretű közvetlen gomb. Expedíció lezárása külön veszélyes művelet. Saját ismeretlen állapot nem helyettesíthető a globális status eredményével. Nincs óriás állapotdashboard.

**NPC-párbeszéd:** a valóban nyitott NPC szövege és elérhető választásai, tényleges árakkal/feltételekkel. Ha nincs megfelelő párbeszéd, egy rövid állapot és helyi útmutatás látszik. Nincs kitalált távoli indítás. NPC/GUID/szöveg/opció/epoch váltás érvényteleníti az előző áttekintést.

**GM-eszközök:** a 13 DM-parancs három témában: utazás/célzott játékos; session/gear; adminisztráció. Név és session ID beírós. Reload/cooldown/end/start/rogue elkülönített, hatókörös megerősítésű. Globális, saját és megadott session adata nem keverhető.

**Instance Tools/Treasure:** az actual NPC-opciók és az öt Treasure út maradnak. Modulhiba, tiltott jog és ismeretlen jelenlét nem ugyanaz az állapot. Modulok oldalon soronként név, bizonyított állapot, helyi engedélyezés és utolsó ellenőrzés; nem öt darab nagy kétgombos panel.

## 9. Minimap launcher

Kötelező, alapból látható **saját 32 x 32 teljes grafika**, a jelenlegi saját MRC/GuildDKP/GearLens ikonok vizuális családjában. A prototípus RT jelölése helyőrző, nem végleges ikonasset. Ne kapjon normál négyzetes ablakgomb-skint, dupla Blizzard-keretet vagy szükségtelen cropot. A háttér nélküli ikon/dock-környezetet tiszteletben tartja.

| Gesztus | Művelet |
|---|---|
| Bal kattintás | Utolsó elérhető főablak megnyitása/bezárása |
| Jobb kattintás | Realm Tools Beállítások az ElvUI konfigurációban |
| Húzás | Pozícióváltoztatás, csak amíg saját Minimap-parent alatt van és a natív szabály megengedi |

**Nincs kontextmenü vagy gyorsmenü.** Tooltipben a valódi két kötés látszik, röviden. Középső/Shift/Ctrl/Alt gesztus nem szükséges alapfunkcióhoz. Drag utáni kattintás elnyomott. Az ikon a főablak elrejtésekor is látszik.

LDB/LibDBIcon meglévő kompatibilis szolgáltatón át, egyedi saját broker/frame névvel; hiánynál saját natív fallback, új kötelező addon nélkül. Carbonite vagy más gombsáv tulajdonába adás után nincs saját anchor-, scale- vagy Refresh-felülírás. Visszaadáskor helyes natív geometria/eredeti owner; globálisan tiltott libraryt nem kapcsolunk vissza. EC-ben Láthatóság, Pozíció visszaállítása és saját elrendezési preferenciák. A tervben ez új, saját karakterhelyi UI-preferencia, nem idegen SV-írás.

## 10. Konkrét vizuális és méretezési szabályok

| Elem | Alapjavaslat | Szabály |
|---|---|---|
| Ablak | 900 x 560 UI-egység | Képernyőhöz clamp, profilfont szerinti reflow |
| Navigáció | 152 széles; 24–28 magas sor | Nem 13 nagyméretű globális gomb |
| Normál gomb/input | kb. 24–28 magas | Profil body-font + megfelelő padding; nem automatikusan félablak széles |
| Lista | 24–28 magas sor; 8–12 látható sor | Teljes címke/tooltip; stabil row ID, pooling |
| Térköz | 8 külső, 6 belső alap | Tényleges font és kontrollgeometria felülírja |
| Címes szakasz | Jellemzően 1–2 logikai csoport/lap | Arany keret és cím; nem cellánként vagy minden apró lépéshez |
| Szöveg | ElvUI profil font/size/style | Nincs olvashatatlan zsugorítás, hardcoded sárga gombfelirat |
| Kijelölés | Kék, tartós | Nem csak hover, nem csak szín: felirat/kijelölt állapot is |
| Háttér | Natív ElvUI Default | Olvasható, a játékbeli szöveg nem keveredik bele |
| Súgó | Kicsi ? belépés, natív EC | Nyelv/fejezetfa/keresés/tartalom egy oldalon |

Nagy profilfontnál kétsoros sor vagy kevesebb oszlop; kisebb munkatérben a bal navigáció rövid helyi választóra válthat. A valódi WoW nézet nem mobil-weboldal. A prototípus 320 px-ig tartó tördelése csak a beszélgetésbeli olvashatóság.

Egysoros/többsoros textbox: valódi natív caret, 0,5 s villogás ahol támogatott, tartós kék fókusz és saját owner; blur/disable/hide/pool után teljes eredeti stílus vissza. A játékbeli szövegben nincs Unicode nyíl. A beállításokat és a kézikönyvet nem helyettesíti külön saját ablak.

## 11. Előzmények, részletek, hibák

A footer egy rövid eredményt mutat, részletes napló csak megnyitva. Naplóoszlopok: idő, feladat, cél/hatókör, állapot. Kijelölésre eredményrészlet; titkos válasz alapból rejtett, legfeljebb 60 s és nem normál export. Előzmény legfeljebb 100, a jelenlegi adatvédelem megmarad.

Hiba a konkrét mező vagy akció mellett, egy sorban; teljes magyarázat lenyitható. Sikertelen frissítés nem üres eredmény. Figyelmeztető fal és ismétlődő modal helyett szükséges döntési információ: pontos címzett, mi változik, mi bizonytalan. Leállítás az elküldetlen saját munkát állítja meg; a szerverjob Cancel külön művelet.

## 12. Performancia és megvalósítási határok

- A shell egyszer készül el. Címsor/célsáv/státusz és egy listasor változása nem hívhat teljes Render-t és nem dobhatja el a fókuszt.
- Lazy aktív munkalap, meglévő poolok és korlátok; nincs 709 űrlapframe, minden oldalhoz külön időzítő vagy rejtett inspect.
- Egy listsnapshot és helyi search/sort vetület; viewportnyi sor. Lookup továbbra explicit, helyi keresés nem hálózati kérés.
- Új launcher idle állapotban nem pollolja a kurzort. Drag alatt szükséges geometriafrissítés, drag végén megszüntetve.
- Látható FF-előnézet életkorának 1 Hz frissítése csak címkét ír; rejtés/lapváltás után megszűnik. Aktív szerverjob követése saját, meglévő szerződés; ablakrejtés nem hamis cancellation.
- Modulállapot-válasz csak érintett jelzést frissít. Piszkozat, dropdown, tooltip és selection nem épül újra minden callbackre.
- Nincs új NotifyInspect, GS/GLS számoló, InviteUnit fallback, közös ElvUI widget-prototípus-patch vagy idegen SavedVariables-írás.
- Meglévő funkcionális action tesztek megmaradnak; az elrendezést kötő régi teszteket az új szerződés szerint tételesen felül kell vizsgálni, nem vakon átírni zöldre.

## 13. Megvalósítási sorrend és elfogadás

1. Natív widget próbalap: dropdown érték/nyíl/pullout, gomb, input és profilfont tényleges megjelenése. A mostani üresnek látszó választókat előbb reprodukálni kell. Itt még nincs működésváltozás.
2. Új shell és minimap launcher; saját régi geometria megőrzése mellett külön kompakt kezdőméret és visszaállítás. Meglévő ffJobs/teamRecovery/favorites/DM hint és más személyes adatok érintetlenek.
3. GM napi lapok és a teljes natív katalógus bekötése; 709 meglévő út helyének ellenőrzése.
4. Botnévsor/részletező, Strategy/világbotok, csapatépítő és opcionális botbar.
5. FF három lap, DM és tényleges NPC/modulnézetek; előzmények/EC/beépített súgó frissítése.
6. Geometria/fókusz/pooling/profil/hiányzó owner és action regressziók; actual peer installer, Source/ZIP és kiadási bizonyíték. Ez a tervezési kör nem új kiadás/telepítés.
7. Eredeti kliensben vizuális elfogadás: nem helyettesíthető a sikeres Lupa-modellel vagy a jelenlegi HTML tervvel. Megvalósításkor csak a ténylegesen ellenőrzött állapotot jelöljük készre.

Kötelező natív helyzetek: 1280x720 / 1920x1080 / 2560x1440, a tényleges UI-scale és 12/14/16/nagyobb profilfont; hideg első megnyitás, hosszú HU/EN felirat, Player/GM és ismeretlen/hiányzó/tiltott modul. Egyetlen natív dropdown sem lehet üresen rajzolt; checkbox, szöveg, nyíl, fókusz, tooltip és pullout nem fedheti egymást. Keresés közben érkező esemény nem ránthatja el a caret-et.

Minimap: alapláthatóság, két kattintás, húzás utáni kattintáselnyomás, library hiány/tiltás, Carbonite dock átadás/visszaadás, főablak zárása, combat és reload. A 25 fős lista, FF gear/Talent előnézet, natív NPC-szöveg és hosszú hibaválasz maradjon olvasható. Elsődleges művelet és státusz nem kerülhet a képernyő alá.

UX-feladatok: 20 Saronite Bar adása pontos célnak; Profession rang külön skillértékkel; két kijelölt bot Follow; Party/Raid25 terv meglévő emberrel; új FF-foglalás Class/Role/Spec párral; saját DM in/out; ritka admin route keresése; ablak megnyitása minimapikonról. Az elvárt lépések és az ellenőrzések valódi kattintási úton vizsgálandók, nem csak belső függvényhívással.

Az R7 státusza addig **tervezett / natív UI-elfogadás függő**, amíg a megvalósított addon valódi képe és interakciói nem teljesítik ezeket. A funkciószám önmagában nem igazolja az áttekinthetőséget.

A jóváhagyás pontosítása: a GM mód natív CheckButton checkbox, ki/be kapcsolható, a helyi GM-felületek láthatóságát szabályozza. Nem `.gm on/off` parancs, RBAC-jogot nem ad. Saját natív32px launcher + opcionális LDB presentation; nincs új LibDBIcon-függőség. Carbonite dock tulajdonában nincs saját pozicionálás.
