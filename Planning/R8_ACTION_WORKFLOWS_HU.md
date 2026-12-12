# R8: addon-munkafolyamatok

Ebben a projektben kizárólag az addon fejlődik. A szervermodulok és a FastForward reservation szabályai külön fejlesztéshez tartoznak. Az addon a meglévő GM-parancsokat használja; nem vezet be szerveres parancsot vagy saját szerverprotokollt.

Az Apply/OK egy explicit műveletet küld, külön Preview/jóváhagyó ablak nélkül. Az opcionális tervnézet megmarad. A GM mód checkbox a meglévő gm on/off parancsot küldi, és csak a szerver válasza után igazolja az állapotot. Belépéskor egyszeri, olvasó kapcsolat- és modulfelderítés fut; módosításismétlés nincs.

FastForward: meglévő karakternél beírható név és Saját karakter gomb; új karakter előkészítésénél accountnév és Class dropdown. A helyi Class/Spec-katalógus és az automatikus névfeloldás megszünteti a kézi Read Specs kaput. A Spec adja a szerepet. A natív szerver ellenőrzi a végső profilt és hajtja végre az Apply/Prepare műveletet.

A Talent-válasz pontonkénti lépéssorozat. Ismétlődő Talent ID növekvő ranggal érvényes; a UI a végső rangokat összesíti. A művelet állapota és az opcionális terv részletei külön ellenőrzést kapnak, ezért egy részlethiba nem veszíti el a completed/expired eredményt. Üres hibaszöveg esetén látható alapüzenet jelenik meg.

Saját accountszintű napló legfeljebb32 rekorddal, konzervatív karakterhelyi migrációval. Accountnév és teljes parancs/válasz nem mentődik. A szerver reservation-szabályát az addon nem módosítja és nem helyettesíti helyi lejárattal. Meglévő opcionális metaadatot megjeleníthet; hiányzó adatot nem talál ki. Az új karaktert a felhasználó hozza létre, feldolgozását a natív modul vezérli.

Egy aktív parancs; korlátos queue, név-cache és olvasó utánkövetés. Névfeloldás400ms debounce, munkán kívül nincs új polling. Stop/bezárás leállítja a függő saját munkát; elküldött módosítást nem von vissza. Timeout nem küldi újra az Apply-t.

A kliensoldali regresszió Lua5.1-et, az eredeti addonfüggőségeket és archivált JSON-adatmintákat használ. Nem fordít vagy futtat szerverkódot. A natív játékbeli render, combat és tényleges szerverhatás külön elfogadási feladat. A játék indítása és irányítása kizárólag a felhasználóé.
