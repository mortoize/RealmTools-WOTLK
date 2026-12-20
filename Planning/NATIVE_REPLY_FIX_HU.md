# Natív crash és darabolt chatválaszok —0.7.1-RC2

A felhasználó RC1 alatt teljes klienskilépést jelzett csapatépítéskor, később kattintgatás közben is. Lua-hibaablak nem volt. A megvizsgált11:55:50-es minidump C0000005 írási hibát tartalmaz a stack határán, a kliens natív chatkezelésében. A hivatkozott csomagban egy FF list-válasz van,33 összes feladattal,20-as lapmérettel,15751 bájtos deklarált csomaghosszal. Az EXE és a dump debugazonossága egyezik; a rendelkezésre álló PDB eltér, ezért pontos szimbolikus C-függvényt nem állítunk. A fault függvény saját forráshivatkozása ChatFrame.cpp. A második jelzett crash azonos oka külön friss dump nélkül nem bizonyított.

A privát dump és nyers memória nem repository-tartalom. A tesztadat szintetikus. A részletes, helyi bizonyíték az Analysis/RealmTools-CommandDiscovery-2026-12-20/Crash-20261220-115550 könyvtárban marad.

## Szerverforrásból ellenőrzött szerződés

- FastForward List/History: egy teljes JSON `SendSysMessage` válasz, támogatott `--limit 1` és csökkenő `--before` kurzor. A húsz rekordos válasz a Lua-feldolgozás előtt kerül a natív chathez; Lua-bájthatár vagy chatfilter nem védi ki ezt a konkrét nagy csomagot.
- Core deferred PB/DM/admin: `CommandReplyFormatting::ClientLines`, legfeljebb240 bájtos, UTF-8 kódpontot megőrző darabok. Ezeket a kliensoldali adapter illeszti össze. A státuszválasz is hosszabb lehet240 bájtnál; az RC1 teljes-üzenetes szűrése ezt elmulasztotta.
- A vizsgált core e1796dbe3d5f96352bd148c326772e1d3d6ebfd4; FF7ba68768599c881e21ef7c4993b2978c3bf7c3dd. Kizárólag olvasott szerverkód; nincs szervermódosítás.

## Megvalósítás

FF list/history vezetékes lapméret1. A felület legfeljebb20 soros lapját soros, csak olvasó kérés állítja össze, legfeljebb20 válaszból/120 másodperc alatt. Minden válasz típusa, darabszáma, csökkenő ID-ja és következő kurzora ellenőrzött. Hibás vagy megszakadt sorozat nem írja felül az előző teljes lapot. Új szűrő a legutolsó szándékra vált; identitás-, kijelölés-, munkalapváltás, bezárás és Stop leállítja a még el nem küldött kéréseket. Nincs automatikus polling vagy módosításismétlés. A több olvasás miatt a lap betöltése hosszabb lehet; külön időpontokból összeállított lista nem atomikus szerverpillanatkép. A módosítások előtti friss Status-ellenőrzés megmarad.

Csak aktív, ackolt, identitáshoz kötött, ismert saját PB/DM státusz- és admin lista/részletolvasás JSON-ja rejthető el. A natív prefix alapján rövid ideig félretett darabokat a teljes envelope és műveleti validator igazolja. Hiba/timeout esetén minden chatframe pontosan a saját félretett darabjait visszakapja a saját eseménykezelőjén keresztül. Idegen rövid közbeékelt üzenet azonnal látható. A két eseménysorrendet egyetlen teljes válaszhoz/identitáshoz kötött,1 másodperces RAM-nyugta kezeli. Méret/darabszám/idő korlátok érvényesek; szűrő API nélkül a feldolgozás megmarad, a szöveg látható. Az unframed rendszerchat továbbra nem rendelkezik univerzális nonce-szal, ezért nem állítunk tökéletes korrelációt.

A sikeres belső felderítés és FF-részlapok nem cserélik le a felhasználó eredményét és nem készítenek húsz előzménybejegyzést. Egy teljes FF-lap egy előzmény; hiba továbbra látható. Nincs új mentési séma, idegen SavedVariables-írás, szerver- vagy kliensbináris-csere. A Spec/AI/felszerelés menet változatlan.

## Ellenőrzés és átadás

24 új Lua5.1/LuaJIT próba a valódi addon Lua-kódján, szintetikus kliensprimitívekkel: több mint15KB-os húszfeladatos logikai lap helyett húsz kis natív válasz, kurzorok/határok/részlap-hiba, munkalapváltás, előzmény, natív UTF-8 darabolás, mindkét eseménysorrend, idegen üzenet, több chatframe timeout-visszaadása, botlista és csendes háttérfelderítés. Kötelező a teljes regresszió és a tényleges telepítő újrafuttatása is.

A megoldás az ismert nagy FF-listaválaszt kerüli el; ettől még nem állítunk minden natív crashre javítást. Telepítés csak bezárt kliensnél, teljes ellenőrzött addon/WTF mentéssel, a korábbi kifejezett felhatalmazás alapján. Natív visszateszt: /mrealm, Playerbots csapatoldal, FF feladatlista/részletek/előzmény és lapozás, GM-kapcsoló; a normál chatet ne töltsék meg saját státuszok. Friss crash esetén az új dump külön elemzendő. A jelölt felhasználói elfogadásáig nincs saját main merge és új Release.
