# R9: FastForward-kezelés és addonoldali SELF

Az addon a másik fejlesztés meglévő FF-parancsaira épít. Ebben a munkában nincs szerverkód-, konfiguráció- vagy adatbázismódosítás.

A reservation tartós, csak felhasználás vagy kézi megszakítás zárja le. Az új szerver account/Class szerint köti az első megfelelő új karakterhez, eseménytörténetet és revíziót tart, kezeli a törölt/újrafelhasznált célazonosságot. A megszakítás auditált állapotváltás. A Retry kizárólag bizonyítottan fel nem használt sikertelen előkészítéshez, a Restore kizárólag megfelelő régi lejárt foglaláshoz érhető el; a végső engedélyezés szerveroldali.

## FastForward-felület

- Meglévő karakter: beírható név/Saját karakter, Level, gear, Spec; közvetlen Apply. Új karakter: account, Class dropdown, Spec, Level, gear; közvetlen Előkészítés.
- Feladatok: a szerver saját listája, alapból nyitott feladatok. Account/karakter, Class, állapot és eredet szűrhető;20 rekord/lap, kézi Frissítés és előre/vissza lapozás. A teljes találatszám és állapotösszesítés szerveradat, nem a helyi napló mérete.
- Sorra kattintva pontos jobID-s Status; account/karakter, profil, állapot, felhasználtság, várakozási ok és időbélyegek. A reservationnél Nincs lejárat. Hiányzó/törölt cél és részleges régi történet külön látszik.
- Eseménytörténet külön, szerveres lapozással. A megszakítás/újrapróbálás/visszaállítás csak friss Status által engedélyezett gomb; nincs automatikus módosítás. Egy kattintás egy rögzített szándék, operationID-val, timeout után csak olvasó visszaellenőrzéssel.
- Helyi követés külön nézet, legfeljebb32 saját accountrekord; Elfelejtés csak ezt törli. Szerverlista nem kerül automatikusan SavedVariables-ba. Accountnevek, részletes tervek és auditadatok RAM-ban maradnak.

## SELF szervermódosítás nélkül

A névvel címezhető GM-parancs saját névvel fut. A valódi kijelölést igénylő player-művelet saját secure kattintási gombot kap az eredeti3.3.5a kliensben. A gomb kijelöli a saját karaktert, az addon a meglévő olvasó guid paranccsal ellenőrzi a szerver célját, és csak egyező player GUID után küldi a változatlan eredeti parancsot.

A célpont és a chatparancs eltérő szerveres feldolgozási körben jár, ezért nincs vak target-self/command/target-last egy makróban. A saját kijelölés a végrehajtás alatt megmarad; az előző célpont külön secure kattintással visszavehető. Nem kell kézzel magadra kattintani, nincs új GM-parancs. Combatban nincs ilyen GM-módosítás vagy protected attribútum-/geometriaváltoztatás. Actor-, cél-, lap-, Stop- vagy bezárásváltozás megszakítja az el nem küldött szándékot.

## Performancia és ellenőrzés

Egy aktív wire-parancs, korlátos RAM/cache/queue, kézi listafrissítés, nincs nyugalmi listapolling. Aszinkron válasz nem veheti el a gépelés vagy picker fókuszát. ISO UTC/null metaadatok megőrzése, hibás válasz nem jelent üres/sikeres eredményt. Forrás- és ZIP-tesztek a tényleges Lua-kódot ellenőrzik; natív kliensrender/hardverkattintás és tényleges szerverhatás külön elfogadási feladat.

SELF-forrás: [eredeti3.3.5a SecureTemplates](https://github.com/wowgaming/3.3.5-interface-files/blob/main/SecureTemplates.lua), [secure XML](https://github.com/wowgaming/3.3.5-interface-files/blob/main/SecureTemplates.xml). FF-forrás: a saját mod-fastforward fork aktuális FFPreparation.cpp és FFJobPolicy.h állománya; a rögzített commit/hash a fejlesztési provenance-ban található.
