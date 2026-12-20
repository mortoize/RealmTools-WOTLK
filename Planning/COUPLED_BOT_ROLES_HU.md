> Elfogadás: a felhasználó minden korábbi RealmTools-módosítással együtt saját main merge-et és RC-kiadást kért. Az alábbi „elfogadásig” sor a jelölt készítésekor érvényes kaput írja le; a kért lezárás a teljes történetet megőrzi. Ez kódelfogadás, nem részletes natív raid/render/teljesítmény mérés.

# Bot-szerep = Talent + AI + gear —0.8.0-RC2

A felhasználó pontosítása: a csapattervező Spec-sorát használta, és szerepadáskor mindig elvárja a megfelelő Talentet és geart. Külön alkalmazógombot elutasított; a premade UI-t is túl bonyolultnak találta. Az RC1 tervezett Spec és opcionális FF-pipa nem teljesíti ezt az igényt.

## Egyszerű felület

Csoportméret, egyetlen névhez kötött Class/Spec lista, Összeállítás és Stop. A saját karakter aktív Talentből jelenik meg; bizonytalan esetben kézi tervezett Spec választható, saját karaktert nem respecelünk. Az üres helyen Class/Spec választás a jövőbeli botot határozza meg. A bent lévő saját bot Spec-választása közvetlenül elindítja a teljes műveletet, külön gomb nélkül. Az emberi csoporttagokat nem alakítjuk át. Nincs külön jelenlegi/tervezett tábla, darabszám-matematika, szerepkvóta vagy FF-pipa.

Összeállításkor a meglévő saját botok és minden új bot megkapják a kijelölt Talent/AI/gear beállítást. Egy új bot GUID/Class párosa előbb friss csoportból és natív botnévsorból igazolt; a következő behívás előtt teljes szerepbeállítás történik. A kész állapothoz minden kezelt bot szerepmenetének sikeresnek kell lennie. InspectData API3 és saját, online, élő, 80-as csoportbot szükséges. A csoport összes tagja legyen harcon kívül. A haladó FastForward munkalapok és korábbi belső builder API-k megmaradnak, de az egyszerű premade nem választja külön a Specet és geart.

A natív karaktermenü Class-specifikus gyors választásai ugyanazt a teljes menetet indítják. Paladin: Holy, Protection, Retribution. Az addon kizárólag secure post-hookot ad az eredeti UnitPopup_ShowMenu végére; nem módosít UnitPopupMenus/Buttons táblát vagy natív kattintási callbacket. Hiányzó menü/hook API mellett a teljes premade és Spec munkalap működik. Későn megjelenő API az ADDON_LOADED eseményen csatlakozhat; nincs idle polling. Aktív váltáskor új szerepindítás tiltott, nem maradhat félretett automatikus módosításismétlés. A meglévő Spec munkalap dropdownja is azonnal indít; a haladó külön főszerep-Strategy hozzáadás/toggle tiltott, mert Talent/gear nélkül adna új szerepet. Más encounter/haladó stratégiák megmaradnak.

## Szerver és adatgazdák

A natív Playerbot ChangeTalentsAction nem indít gear-resetet. AutoGearAction külön támogatja az `autogear reset [ilvl]` műveletet: a viselt felszerelés törlése után nem inkrementális újraépítés. Az addon a már meglévő ellenőrzött SpecGear menetet használja: master/Class/GUID, pontos natív presetlista, tényleges friss Talent, helyes combat/non-combat AI és Follow/Stay, majd ismételt Talent-ellenőrzés és egyszeri reset. InspectData marad az inspect-sor/tárolás és igazolt capture gazdája; GearLens a GS/GLS-é, MRC a meghívásé. Nincs párhuzamos NotifyInspect, idegen SavedVariables vagy szerverkódváltozás.

A gear-küldés után most kötelező a natív elfogadó válasz. Ismert config/altbot tiltás vagy Unknown command külön hiba; hiányzó/idegen válasz timeoutot ad, nincs újraküldés. Az elfogadás még nem kész állapot: utána szigorúan újabb, igazolt, teljes Talent/felszerelés-capture és végső Who kell. Újraépítéskor azonos itemek is szabályosan kiválaszthatók; a korábbi puszta item-ID-különbség feltételt a tényleges reset-ACK és a friss capture együtt váltja fel. A megfigyelés nem optimális stat/raidteljesítmény bizonyítéka.

Identitás-, csoport-, Class-, GUID-, instance-, combat-, natív hozzáférés- és owner-őrök minden lépés előtt. A futás a megnyitott Team vagy Spec munkalap kontextusához kötött. Stop/bezárás/munkalapváltás/hiba leállítja az el nem küldött részt és a további toborzást. Elfogadott Talent-váltást nem görget vissza; sikertelen gear esetén részleges/hibás állapot látszik, kész szerep nem. Raidtagság/MT/MA/bind nem módosul.

## Ellenőrzés és átadás

Az eredeti UnitPopup.lua pontos d0339b17b0221db76e6acd2dc2915d224a5b62ca forrása hash-rögzített külső CI-input; az actual UnitPopup_ShowMenu producer fut. Forrás: https://raw.githubusercontent.com/wowgaming/3.3.5-interface-files/d0339b17b0221db76e6acd2dc2915d224a5b62ca/UnitPopup.lua . A natív dropdown widgetek és a témán kívüli menüjogok kliensprimitív-modellek; ez nem natív render/taint elfogadás.

38 új Lua5.1/LuaJIT eset a valódi addon és InspectData API3 mellett: Spec-kiválasztás automatikus teljes menete, kész és frissen bővült premade, felszerelésre várás, config/alt tiltás, timeout/idegen ACK, navigáció, ember/self/idegen bot tiltás, pontos natív menü, egyszeri hook és natív táblák megőrzése. A meglévő60 SpecGear eset reset-ACK-ot használ; a csak bejelentett vagy elavult capture nem kész eredmény. Újabb teljes source és tényleges ZIP CI kötelező.

Külön feature/bot-role-shortcuts ág saját mainből, történetőrző előfeltétel-merge a simple-team-planner ágról. Az előző RC1 és discovery javítás megmarad a jelöltben. A korábban engedélyezett telepítés csak zárt kliensnél, teljes ellenőrzött addon/WTF mentéssel történhet. Felhasználói elfogadásig nincs main merge vagy új Release; a natív bot/raid/gear próba külön szükséges.
