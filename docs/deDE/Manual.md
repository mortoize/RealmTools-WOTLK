# Mortoize's Realm Tools · deDE

## Einstieg

Realm Tools 0.4.0-alpha4: kompakter ElvUI-Arbeitsbereich für WotLK3.3.5a/12340. /mrealm oder das blaue/goldene Minimap-Symbol öffnet ihn, Rechtsklick die Einstellungen. Beim Login werden Verbindung und Module automatisch einmal geprüft. GM mode sendet .gm on/off direkt; nur der Server bestätigt das Häkchen. Apply/OK führt ohne zweite Bestätigung aus.  Vorhandene Namen werden eingegeben; für neue Charaktere gibt es ein Class-Dropdown.

## GM-Abläufe

Der Katalog enthält 714 geprüfte native Routen:665 Core und 49 Modulregistrierungen. Kategorien, Suche, Favoriten und typisierte Formulare decken auch seltene GM-Befehle ab. Item-Suche ist manuell; ID/Link funktioniert ohne vollständigen Cache. Ausgewählte Ziele werden vor dem Senden geprüft. Für Berufe zuerst einen der 88 geprüften Rangzauber lernen, danach current/max getrennt setzen. Rezepte, all-crafts und unlearn bleiben getrennt; Riding endet 300. Geld ist eine Gold/Silver/Copper-Differenz. Der native Cap-Fehler blockiert direkte Gutschriften an andere Spieler und unsichere Eigenbeträge; Geldpost ist die Alternative. Serverrechte gelten weiterhin. SELF wählt deinen Charakter über eine originale sichere Schaltfläche aus, prüft das Serverziel mit guid und sendet den ursprünglichen Befehl einmal. Währenddessen das Ziel nicht wechseln. Vorheriges Ziel benötigt einen eigenen Klick. Keine Serveränderung; nur außerhalb des Kampfes.

## Playerbots und Teams

Playerbots bietet Steuerung, Liste, Teamaufbau, erweiterte Funktionen, InspectData/GearLens, Einladungen und Welt-/Accountverwaltung. Sechs editierbare Rollenprofile für Party 5/Raid 10/Raid 25 berücksichtigen vorhandene Menschen und Bots. Class-Kontingente und geplante Specs prüfen; addclass wartet jeweils auf passende GUID/Class und eine frische native Liste. Geplant bedeutet nicht kampfbereit. Optionales FastForward bearbeitet nur neue Bots und wartet auf native Fertigstellung. Stop/Timeout wiederholt keine Änderung; offene Aufnahme bleibt nach normalem Reload überprüfbar. InspectData besitzt Inspect/Cache, GearLens berechnet getrennte GS/GLS, optional RaidCooldowns besitzt Einladungen. Kein Ersatz bei fehlendem Partner. Weltbot-Ausgaben können nur im Serverlog stehen.

## FastForward

FastForward 0.4.0-alpha4: FastForward: vorhandenen Namen eingeben oder eigenen Charakter wählen, Level/Ausrüstung/Spec festlegen und Apply klicken. Class wird lokal oder automatisch bestimmt; Spec legt die Rolle fest. Preview ist optional. Neue Charaktere: Account, Class/Spec und Prepare; du erstellst den Charakter, der erste passende Login startet die Vorbereitung. Reservierungen laufen nicht ab. Serveraufträge: Filter für Account/Charakter/Class/Status/Herkunft,20 Aufträge pro Seite, manuelles Aktualisieren und separate Details. Status zeigt Revision, Versuche, Verwendung, fehlende Ziele und UTC-Zeiten. Verlauf hat eigene Seiten und kennzeichnet unvollständige Altbestände. Cancel/Retry/Restore sind nur nach frischen Serverflags verfügbar; Rechte prüft der Server. Eindeutige operationID pro Aktion; Timeout liest nur Status, wiederholt keine Änderung. Alte abgelaufene Reservierungen benötigen explizites Restore. Lokale Verfolgung bleibt getrennt, maximal32 Einträge; Forget löscht nur diese. Interne Preview/GUID-Prüfungen neuer Bots bleiben erhalten.

## Dungeon Master und Module

Dungeon Master trennt Spielerreise/NPC-Menü und GM-Verwaltung. In/Out erhalten den Lauf; Leave fordert dessen Ende nach Serverregeln an. Für neue Expeditionen und Statistiken zuerst mit dem NPC sprechen. Eine ausdrücklich geprüfte Auswahl gilt nur für dieselbe NPC-GUID und das unveränderte Menü. Globaler Status ist kein persönlicher Laufstatus. Inspect benötigt eine sessionID, Gear einen Online-Charakternamen. Ein beobachteter aktiver Lauf blockiert Teamaufbau auch nach vorübergehendem Ausgang; nach Abschluss erneut mit dem NPC sprechen. Instance Tools übernimmt nur das offene Reset-/VoA-Menü mit nativen Preisen und Grenzen. Treasure hat fünf echte Befehle.

## Daten und Wiederherstellung

Charaktereinstellungen und eigenes Account-FF-Journal (maximal32 Einträge) sind getrennt. Accountnamen, Rohbefehle/Antworten und100 Verlaufseinträge bleiben im RAM. Neuere Schemata und Konflikte werden bewahrt. Reload/Logout speichert; ein Absturz kann ungespeicherte Daten verlieren. Stop macht gesendete Änderungen nicht rückgängig. Vertrauliche Ergebnisse verfallen nach60s oder beim Schließen. Keine fremden SavedVariables werden geändert. Native Darstellung, Combat und Charakterergebnisse erfordern eigene Abnahme.
