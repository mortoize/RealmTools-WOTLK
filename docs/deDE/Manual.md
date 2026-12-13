# Mortoize's Realm Tools · deDE

## Einstieg

Realm Tools 0.5.0-alpha1: kompakter ElvUI-Arbeitsbereich für WotLK3.3.5a/12340. /mrealm oder das blaue/goldene Minimap-Symbol öffnet ihn, Rechtsklick die Einstellungen. Beim Login werden Verbindung und Module automatisch einmal geprüft. GM mode sendet .gm on/off direkt; nur der Server bestätigt das Häkchen. Apply/OK führt ohne zweite Bestätigung aus.  Vorhandene Namen werden eingegeben; für neue Charaktere gibt es ein Class-Dropdown.

## GM-Abläufe

714 geprüfte native Befehlswege mit lokaler Suche, Formularen, Favoriten und Hilfe; Item-, Level/Talent- und geschützte Geldwerkzeuge. Berufseinrichtung verbindet Rang, aktuellen/maximalen Skill und standardmäßig Trainerrezepte. Zuerst das geprüfte Serverprofil wählen.1477 Trainer-Spells werden je Beruf geladen; unbekannte Voraussetzungen werden übersprungen. Das Spellbook anderer Spieler ist nicht verfügbar. Dies ist GM-Unterricht, kein Trainerkauf. Alle Rezepte + maximaler Skill ist eine separate native Aktion einschließlich gültiger Quest/Drop/Händler-Rezepte. Riding maximal300. SELF verwendet einen ursprünglichen sicheren Hardwareklick und guid-Nachweis. Zielwechsel, Formular/Seitenwechsel, Kampf, Stop, Fehler oder Timeout stoppen weitere Schritte ohne Wiederholung; Teilergebnisse bleiben. Vorheriges Ziel benötigt einen eigenen Klick. Eigenes Summon/Appear ist gesperrt. Ergebnisfenster passen zum Inhalt und zeigen die tatsächliche Serverantwort; Fehler bleiben im jeweiligen Arbeitsbereich. Native RBAC gilt.

## Playerbots und Teams

Playerbots bietet Steuerung, Liste, Teamaufbau, erweiterte Funktionen, InspectData/GearLens, Einladungen und Welt-/Accountverwaltung. Sechs editierbare Rollenprofile für Party 5/Raid 10/Raid 25 berücksichtigen vorhandene Menschen und Bots. Class-Kontingente und geplante Specs prüfen; addclass wartet jeweils auf passende GUID/Class und eine frische native Liste. Geplant bedeutet nicht kampfbereit. Optionales FastForward bearbeitet nur neue Bots und wartet auf native Fertigstellung. Stop/Timeout wiederholt keine Änderung; offene Aufnahme bleibt nach normalem Reload überprüfbar. InspectData besitzt Inspect/Cache, GearLens berechnet getrennte GS/GLS, optional RaidCooldowns besitzt Einladungen. Kein Ersatz bei fehlendem Partner. Weltbot-Ausgaben können nur im Serverlog stehen.

## FastForward

FastForward 0.5.0-alpha1: vorhandenen Namen oder eigenen Charakter wählen, Level/Ausrüstung/Spec einstellen und Apply. Neues Konto/Class/Spec mit Prepare reservieren; Charakter selbst erstellen, erster passender Login startet die Vorbereitung. Reservierungen laufen nicht ab. Eine gemeinsame Aufgabenliste liest beim Öffnen alle Zustände automatisch (30s Aktualität), filtert serverweit nach Charakter/Zustand/Class/Konto/Ursprung und zeigt20 Einträge pro Seite. Cancel/Retry/Restore aktualisieren Status bei Bedarf automatisch und senden genau eine Operation-ID. Timeout wiederholt keine Änderung. Alte abgelaufene Einträge bleiben bis Restore abgelaufen. UTC, Revision, Versuche und seitenweise Historie bleiben sichtbar. Höchstens32 lokale Datensätze; unbestätigte Anfragen nach exakter ID abgleichen, Forget löscht nur lokale Verfolgung. Neue Bots behalten Preview/GUID-Prüfungen.

## Dungeon Master und Module

Dungeon Master trennt Expedition, Roguelike, aktuellen Lauf, NPC/Rekorde und Administration. Expedition: Anführer, Party5/Raid10/Raid25, Normal/Heroic/Mythic. Geprüftes, nicht live abgefragtes Profil:6 benannte Levelbereiche,9 Themen plus Zufall0; eigene Server-IDs explizit. Lauf-Tier steigt separat, Affix-Schwellen3/7/10. Status liefert nur globale Zahlen, keine Sitzungsliste oder Konfigurationsprüfung. In/Out erhält den Lauf, Leave beendet die eigene Expedition; andere Sitzungen benötigen exakte IDs für Inspect/End. Letzte Beobachtung ist kein Live-Status. NPC-Rekorde/Aktionen erfordern den offenen Dialog mit unveränderter GUID/Menü. Cooldown-Löschen betrifft alle Online-Gruppenmitglieder, allein nur dich. Kein automatischer GM-Schalter. Instance Tools folgt NPC-Preisen; Treasure hat5 Befehle.

## Daten und Wiederherstellung

Charaktereinstellungen und eigenes Account-FF-Journal (maximal32 Einträge) sind getrennt. Accountnamen, Rohbefehle/Antworten und100 Verlaufseinträge bleiben im RAM. Neuere Schemata und Konflikte werden bewahrt. Reload/Logout speichert; ein Absturz kann ungespeicherte Daten verlieren. Stop macht gesendete Änderungen nicht rückgängig. Vertrauliche Ergebnisse verfallen nach60s oder beim Schließen. Keine fremden SavedVariables werden geändert. Native Darstellung, Combat und Charakterergebnisse erfordern eigene Abnahme.
