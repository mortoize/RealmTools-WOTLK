# Mortoize's Realm Tools · huHU

## start

A Mortoizes_RealmTools mappát az ElvUI mellé, az Interface/AddOns alá másold. Eredeti WotLK 3.3.5a, build 12340 szükséges. Megnyitás: /mrealm, majd kézzel indítsd a szervermodulok ellenőrzését. Az ablaknyitás nem küld szerverkérést. A /mrealm stop csak az el nem küldött kéréseket állítja le.

## gm

Pontos karakternévvel dolgozz. A kijelölést használó művelethez a játékban is ugyanazt a playert kell kijelölni. Item névkeresés Enterrel vagy Kereséssel indul; ID/link is beírható. Az adás és elvétel külön művelet. A Level beállítása és módosítása eltér. A Talent-pontparancs a szabad keretet állítja. A Profession minden-recept művelete rangokat és recepteket tanít; a Skill beállítása önmagában nem. Módosítás előtt nézd át a célt és a parancsot.

## bots

Playerbots: natív névsorlekérés, hozzáadás név vagy Class szerint, eltávolítás és kézi Follow/Stay/Attack whisper. Whisperhez frissen megfigyelt, jelenleg csapatban levő bot kell; az elküldés nem nyugta. A Party 5 / Raid 10 / Raid 25 előnézet saját szerepeddel számol. Az alpha1 nem építi fel automatikusan a csapatot, és nem találja ki a meglévő tagok Specjét.

## ff

FastForward alpha1: profiles, specs, meglévő karakter előnézete és job állapot. Előbb kérdezd le a pontos karakter Spec-jeit. A Class csak olvasható; a szerver által adott szerep/Spec párt válaszd a lenyílóból. Az előnézet nem módosít; a teljes nyers válasz az ElvUI konfigurációjában olvasható. Az apply és az új karakter foglalása a következő strukturált job-életciklus része, az alpha1-ben nem végrehajtható.

## dm

Dungeon Master: a visszatérés és az ideiglenes kilépés a saját aktuális expedíció dm in/out útja. A kijutás megőrzi a futamot. A lezárás az egész futamot érinti, loot/jutalom miatt késhet. A GM travel a beírt online névre hat. Vizsgálathoz és sessionlezáráshoz explicit Session ID kell. Minden kérés jogáról a szerver dönt.

## limits

A helyi alpha natív játékbeli, combat-, font/caret- és performancia-elfogadása még hátravan. A transporthandler lezárása nem bizonyít játékbeli eredményt. Timeoutnál az eredmény bizonytalan, nincs automatikus ismétlés. Pénzadás csak kijelölt saját karakternek, a natív plafon alatt engedett; más playernek adás és a hibás határág tiltott. A kezelőszöveg HU/EN; más UI-nyelv angolra esik vissza. A kézikönyv tíz nyelven elérhető. Csak az addon saját, karakterhelyi beállításait tároljuk.
