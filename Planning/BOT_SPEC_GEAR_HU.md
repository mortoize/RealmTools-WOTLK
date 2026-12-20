# Ismételhető Playerbot Spec- és felszerelésváltás

Felhasználói feladat: meglévő bot Tank/Healer/DPS váltása raidben, például ICC bossok között, kizárólag addonmódosítással. Saját feature/bot-spec-gear ág a saját mainből, a telepített capability-javítás történetének átvételével. A felhasználó a telepített0.7.0-RC1 jelöltet elfogadta, és kifejezetten kérte a saját mainbe merge-et és az RC kiadást. Részletes natív ICC/combat/render elfogadást ez önmagában nem bizonyít.

## Forrás és korlátok

Áttekintett Playerbots master: 1abb4fd2262c0923b241f63154d25470e6738c36. A releváns Talent/Who/AutoGear/AI parancsok egyeznek a korábbi 61f6a5f99c4cdc56a8f77a6f7f2b007991d64ece forrással. Az új köztes ICC-javítások nem változtatják ezt a protokollt. Élő configot vagy telepített szervercommitot ez nem bizonyít.

- ChangeTalentsAction: pontos presetnév, glyph inicializálás, minden AI engine resetje; önmagában nincs gearváltás. A handler sikeres visszatérése hibás presetnél sem bizonyít eredményt.
- AutoGearAction: reset törli a viselt geart (shirt/tabard kivétel), újragenerál a szerver minőség/ilvl/accountkorlátai között. A kezdő üzenet a generálás előtt érkezik; nem befejezési nyugta. Az action nem tiltja az instance-t.
- StatsWeightCalculator: aktuális AI és Talent alapján súlyoz. AI-beállítás és visszaolvasás a reset előtt kell.
- A whisper-válaszban nincs request ID. Soros, név/GUID/Class/master/csoport/határidő ellenőrzés szükséges; a válasz önmagában nem teljes Talent- vagy gearbizonyíték.

## Megvalósítás

Állandó Playerbots / Spec és felszerelés lap, részletoldali linkkel. Egy meglévő saját, online, közeli, 80-as csoportbotot kezel. Classhoz kötött, forrásban ellenőrzött PvE presetek, élő `talents spec list` ellenőrzéssel. A nem regisztrált Subtlety AI nem választható. A megadott ilvl-korlát opcionális; alapértelmezés a szerver korlátja.

Sorrend: friss roster és biztonsági kapuk -> who/master -> combat és non-combat előállapot -> élő presetlista -> friss InspectData előállapot -> egyszeri Talent-váltás -> who és tényleges InspectData Talent -> új class AI, megőrzött aktív encounterstratégiák -> AI visszaolvasása -> Follow/Stay visszaállítása és olvasása -> egyszeri autogear reset -> friss teljes InspectData felszerelés. Nem FF-előkészítés, instance-on belül is működhet.

InspectData API3 az inspect egyetlen gazdája. Friss, capture-verified, megfelelő GUID/Class/aktív Talent group és új időbélyeg kell; régi cache nem léptethet. GearLens marad a GS/GLS gazdája. Az addon nem bizonyít BiS-t, minden stat optimumát vagy tényleges raidteljesítményt. Egyedi AI-kapcsolókat nem ígér teljesen megőrzöttnek. MT/MA, raidtagság és bind nem változik.

A pontos presetlista mellett ellenőrzött fő Talent tree kell. A Holy Priest stratégia kanonikus listaneve `holy heal`, nem a `holy` alias. A `PlayerbotAI::ContainsStrategy` minden engine-t vizsgál, a `tank assist` is Tank típust hordoz: ezért a combat és non-combat assist is követi az új szerepet. A dead engine natív resetelt alapállapota megmarad. A natív ApplyInstanceStrategies ellenőrzött neveit használjuk; csak a korábban aktívakat tesszük vissza, nem adunk globális ICC-stratégiát. Az inspect-kérések előtt1,1s várakozás biztosítja, hogy a másodperces időbélyeg tényleg új lehessen; a várakozás18s, a whisper12s, a teljes folyamat legfeljebb150s. A guard legfeljebb5Hz-en fut, nem minden frame-en; idle-ben nincs OnUpdate.

Combat bármely csoporttagnál, halál/offline, GUID/Class/master/csoport/környezet/jog változása, Stop, bezárás, reload, hiba vagy timeout leállítja a további lépéseket. Nincs automatikus módosításismétlés vagy visszaállítás; a részeredményt kiírja. Csak olvasó jog/roster megújítás engedett. Saját folyamat RAM-ban él, reload nem játszhatja újra.

## Ellenőrzés

Tényleges TOC szerinti addon két motoron (Lua5.1/LuaJIT), önálló szervernyelvtan-fixture, szerepváltások, hibás/hiányzó preset, téves/master nélküli who, késői és idegen válasz, hiányzó/visszatérő InspectData, régi/hibás/hiányos snapshot, combat/azonosság/csoportváltozás, Stop/bezárás/reload és gear-kezdő üzenet kontra tényleges új adat. Teljes regresszió, valódi ZIP újrafuttatás, pontos saját CI. Telepítés csak zárt kliensnél, teljes ellenőrzött mentéssel, WTF/egyéb addonok megőrzésével.
