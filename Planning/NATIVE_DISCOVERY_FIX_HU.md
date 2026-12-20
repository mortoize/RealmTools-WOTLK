> Az RC1 történeti javítása alább. A natív visszateszt crash-t és további chatüzeneteket jelzett; a folytatás0.7.1-RC2 és NATIVE_REPLY_FIX_HU.md. Az RC1 szűrése csak teljes üzenetet kezelt, a darabolt natív válaszhoz nem volt elég.

# Natív parancsfelismerés javítása —0.7.1-RC1

A felhasználó0.7.0-RC1 alatt nem látta a Playerbots/FF kezelést és a GM-kapcsolót. A képen a PB és DM saját hozzáférése Detected, a közölt JSON-ban ownAccess/gmBypass/runtimeReady igaz. A telepített72 runtime/licenc/asset byte-egyezett a kiadással; csak a korábbi candidate build-manifest tért el. Betöltési vagy telepítési hibára ebből nincs bizonyíték.

## Ok és reprodukció

A core `ChatCommandNode::ResolveNames` teljes útvonallá alakítja az `_name` mezőt; `SendCommandHelp` ezt adja át a `LANG_SUBCMDS_LIST_ENTRY` / `_ELLIPSIS` formátumnak. A tényleges sor például `|- gm on`, `|- playerbots bot`, `|- ff apply`. Az addon csak egy rövid tokent várt, például `|- on`, ezért a mellé talált szóközös részt hibás végződésnek minősítette. A rootlista részben működött, de a gyermekek jogai nem jutottak el a kezelőfelületig. Emiatt lehetett GM/DM lap, elérhető műveletek nélkül, miközben a külön sajátstátusz-JSON sikeres maradt.

A korábbi szerver-fixture is hibásan rövidítette a gyermekneveket. Ez tesztlefedettségi hiba volt: a461 korábbi offline próba nem bizonyította ezt a natív szerződést. A kiadott0.7.0 kód mindkét motoron elutasította mind a négy valós alakú GM/PB/FF/DM ágat; a helyi BEFORE_REPRODUCTION.json ezt megőrzi. Javított, kézzel átírt teljes útvonalas fixture és a teljes útvonalat előállító cold-discovery helper kerül be.

## Javítás

- A parser a kért parent pontos prefixe alól egyetlen közvetlen gyermek tokent fogad. A `...` továbbra látható ágat jelent, nem végrehajtási jogot. A következetes régi rövid alak megmarad; kevert stílus, másik parent, mélyebb unoka, duplikáció, hibás whitespace vagy parancsbefecskendezés nem ad jogot.
- A jog továbbra friss, karakterhez kötött szervermegfigyelésből származik. Saját PB/DM Use és a natív parancsjog külön feltétel; nincs hardcoded GM vagy modulengedély.
- A normál chatből csak egy aktív, ackolt, saját PB/DM status olvasáshoz illeszkedő sikeres teljes JSON tűnik el. A Deferred adapter ugyanúgy feldolgozza. A két eseménykezelő futási sorrendjét egyetlen pontos üzenethez és identitáshoz kötött, azonos kliensframe-ben érvényes RAM-nyugta kezeli. Kézi/idegen/hibás/hiányos/eltérő account- vagy realm-válasz nem kerül általános elrejtésre. A hiányzó ChatFrame filter API nem blokkolja az alapműködést.

## Ellenőrzés és telepítés

36 új Lua5.1/LuaJIT eset: valódi TOC szerinti addon, hideg discovery általános engedélyező seed nélkül, mind a négy modul, tényleges GM on egyszeri küldése, szigorú parent/leaf/ellipsis, jogvesztés és legacy kompatibilitás. A chatfilter előtt és után a tényleges addon eseménykezelő fogyasztja a natív alakú státuszt. A46 korábbi recovery-próba most már a helyes teljes útvonalas fixture-rel fut.

Külön fix/native-command-discovery ág a saját mainből. Teljes regresszió, tényleges ZIP újrafuttatás és pontos HEAD CI szükséges. A szerverkód nem változik. A korábbi telepítési engedély él; fájlcsere csak bezárt kliensnél, teljes ellenőrzött mentéssel, WTF/egyéb addonok megőrzésével. Natív visszateszt után felhasználói elfogadás, saját main merge és új RC Release következik.
